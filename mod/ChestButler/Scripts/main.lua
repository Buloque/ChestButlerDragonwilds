-- ChestButler: o Baú Mordomo guarda o conteúdo nos baús ao redor (botão na janela ou Ctrl+F7).
-- Regras em domain/ (copiada para Scripts/domain na instalação). Aqui só se lê o jogo e se move.
local HERE = debug.getinfo(1, "S").source:sub(2):match("^(.*)[\\/]") or "."
package.path = HERE .. "/?.lua;" .. package.path
local net = require("domain.network")
local category = require("domain.category")
local i18n = require("i18n")

local RADIUS = 2400 -- 24 m a partir do Mordomo
local REACH = 500 -- distância máxima do jogador ao Mordomo
local ASH_CLASS = "BP_BaseBuilding_Chest_Small_C"
local CHESTS = {
  [ASH_CLASS] = true,
  BP_BaseBuilding_Chest_C = true,
  BP_BaseBuilding_Chest_Iron_C = true,
  BP_BaseBuilding_Crate_C = true,
}

local running = false

-- "Misturar" e o filtro de cada baú (pela chave SpudGuid).
-- shortcut: um arquivo só para todos os mundos; separar por mundo quando houver como identificá-lo.
local SETTINGS = HERE .. "/../settings.txt"
local settings = { mix = true, auto_store = true, include_hotbar = false, lang = nil, modes = {} }
do
  local file = io.open(SETTINGS, "r")
  if file then
    for line in file:lines() do
      local key, value = line:match("^([%w_]+)=([%w_%-]+)")
      if key == "mix" then
        settings.mix = value == "on"
      elseif key == "auto_store" then
        settings.auto_store = value == "on"
      elseif key == "include_hotbar" then
        settings.include_hotbar = value == "on"
      elseif key == "lang" then
        settings.lang = value
      elseif key then
        settings.modes[key] = value
      end
    end
    file:close()
  end
end

local function save_settings()
  local file = io.open(SETTINGS, "w")
  if not file then return end
  file:write("mix=", settings.mix and "on" or "off", "\n")
  file:write("auto_store=", settings.auto_store and "on" or "off", "\n")
  file:write("include_hotbar=", settings.include_hotbar and "on" or "off", "\n")
  if settings.lang then file:write("lang=", settings.lang, "\n") end
  for key, mode in pairs(settings.modes) do file:write(key, "=", mode, "\n") end
  file:close()
end

local function log(message)
  print("[ChestButler] " .. message .. "\n")
  local file = io.open(HERE .. "/../butler.log", "a")
  if file then
    file:write(os.date("%H:%M:%S "), message, "\n")
    file:close()
  end
end

-- Indexar membro ausente derruba o jogo mesmo dentro de pcall: sempre validar antes.
local function valid(o)
  local ok, result = pcall(function() return o ~= nil and o:IsValid() end)
  return ok and result
end

-- Inventário de um baú que o mod pode tocar, ou nil e o motivo. Na dúvida sobre privacidade, não toca.
-- open: é o baú da janela do jogador; o jogo o tranca enquanto está aberto.
local function usable(actor, open)
  local ownership = actor.OwnershipComponent
  if not valid(ownership) or ownership.bIsPrivatelyOwned ~= false then return nil, "privado" end
  local linked = actor.LinkedInventoryComponent
  if not open and valid(linked) and linked.bIsLocked then return nil, "trancado" end
  local inventory = actor.BP_Components_WorldItemInventory
  if not valid(inventory) then return nil, "sem inventário" end
  return inventory
end

-- Chave estável do baú; nil enquanto o jogo não lhe deu um identificador.
local function chest_key(actor)
  local ok_g, g = pcall(function() return actor.SpudGuid end)
  if not ok_g or not g then return nil end
  local ok_k, key = pcall(function()
    return string.format("%08X%08X%08X%08X",
      g.A & 0xFFFFFFFF, g.B & 0xFFFFFFFF, g.C & 0xFFFFFFFF, g.D & 0xFFFFFFFF)
  end)
  if ok_k and key ~= string.rep("0", 32) then return key end
end

local function mode_of(actor)
  local key = chest_key(actor)
  local mode = key and settings.modes[key]
  if mode == "butler" then return "default" end
  return mode or "default"
end

local function is_butler(actor)
  if not valid(actor) then return false end
  local ok_p, piece = pcall(function() return actor.BuildingPieceData end)
  if ok_p and valid(piece) then
    local ok_n, name = pcall(function() return piece:GetFName():ToString() end)
    if ok_n and type(name) == "string" and name:find("DA_ChestButler", 1, true) then return true end
    local ok_id, pid = pcall(function() return piece.PersistenceID:ToString() end)
    if ok_id and pid == "ChestButler_AshChest_v1" then return true end
  end
  return false
end

-- Inventário de um baú comum, já construído, que o mod pode tocar; senão nil.
local function chest_inventory(actor, open)
  -- Baú fantasma ou de prévia parece vazio, mas o que entra nele pode sumir.
  if not valid(actor) then return end
  -- A classe vem antes: em outro tipo de ator os campos abaixo não existem.
  local class = actor:GetClass():GetFName():ToString()
  if not CHESTS[class] then return nil, class, "não é baú" end
  if actor.bIsPreview ~= false or actor.bIsGhosted ~= false then return nil, class, "fantasma ou prévia" end
  local inventory, reason = usable(actor, open)
  return inventory, class, reason
end

local function slot_state(inventory, slot)
  assert(valid(inventory), "um baú sumiu")
  local item = inventory:GetItemFromSlot(slot)
  if not valid(item) then return nil, 0 end
  -- Slot ocupado que não dá para ler não pode passar por vazio.
  assert(valid(item.ItemData), "item ilegível no slot " .. slot)
  return item.ItemData.PersistenceID:ToString(), item.Count, item.ItemData
end

local function snapshot(id, inventory, items, first_slot, last_slot)
  local slots = {}
  local lo = first_slot or 0
  local hi = last_slot ~= nil and last_slot or (inventory.MaxSlotCount - 1)
  for slot = lo, hi do
    local item, count, data = slot_state(inventory, slot)
    if item then
      slots[slot] = { item = item, count = count }
      if not items[item] then
        local filters = {}
        data.ItemFilterTags.GameplayTags:ForEach(function(_, tag)
          filters[#filters + 1] = tag:get().TagName:ToString()
        end)
        local ok_icon, icon = pcall(function() return data.Icon end)
        items[item] = {
          category = category(data.Category.TagName:ToString(), filters),
          max_stack = data.MaxStackSize,
          name = data.Name:ToString(),
          icon = ok_icon and icon or nil,
        }
      end
    end
  end
  return { id = id, capacity = inventory.MaxSlotCount, slots = slots }
end

local function distance(a, b)
  return math.sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2 + (a.Z - b.Z) ^ 2)
end

local function local_player_controller()
  local list = FindAllOf and FindAllOf("PlayerController")
  if list then
    for _, pc in pairs(list) do
      if valid(pc) then
        local ok, is_local = pcall(function() return pc.IsLocalPlayerController and pc:IsLocalPlayerController() end)
        if ok and is_local == true then return pc end
      end
    end
  end
  local pc = FindFirstOf and FindFirstOf("PlayerController")
  if valid(pc) then return pc end
end

local function player()
  local controller = local_player_controller()
  assert(valid(controller) and valid(controller.Pawn), "sem jogador")
  local bag = controller.InventoryComponent
  local mine = { [controller:GetFullName()] = true, [controller.Pawn:GetFullName()] = true }
  for _, c in pairs(FindAllOf("InventoryController") or {}) do
    if valid(c) and mine[c:GetOwner():GetFullName()] then
      return c, controller.Pawn:K2_GetActorLocation(), bag
    end
  end
  error("InventoryController do jogador não encontrado")
end

local function find_chests(chosen)
  local found = {}
  for _, actor in pairs(FindAllOf("BaseBuildingActor") or {}) do
    local open = chosen ~= nil and actor:GetAddress() == chosen:GetAddress()
    local inventory, class = chest_inventory(actor, open)
    if inventory then
      found[#found + 1] = {
        actor = actor, class = class, butler = is_butler(actor),
        inventory = inventory, location = actor:K2_GetActorLocation(),
      }
    end
  end
  return found
end

local function near_butler(actor)
  if not valid(actor) then return false end
  local loc = actor:K2_GetActorLocation()
  local addr = actor:GetAddress()
  for _, c in ipairs(find_chests(actor)) do
    if c.butler and c.actor:GetAddress() ~= addr and distance(c.location, loc) <= RADIUS then
      return true
    end
  end
  return false
end

-- chosen: o baú aberto na janela; sem ele, o Baú Mordomo mais próximo do jogador.
local function network_snapshot(chosen)
  local controller, here, bag = player()
  local chests, butler = find_chests(chosen), nil
  for _, c in ipairs(chests) do
    if chosen then
      if c.butler and c.actor:GetAddress() == chosen:GetAddress() then butler = c end
    else
      local d = distance(c.location, here)
      if c.butler and d <= REACH and (not butler or d < butler.distance) then
        butler = c
        butler.distance = d
      end
    end
  end
  assert(butler, "fique perto de um Baú Mordomo que não seja privado")

  local near = {}
  for _, c in ipairs(chests) do
    c.distance = distance(c.location, butler.location)
    if not c.butler and c.distance <= RADIUS then near[#near + 1] = c end
  end
  table.sort(near, function(a, b) return a.distance < b.distance end)

  local items, inventories, targets = {}, { butler = butler.inventory }, {}
  local deposit = snapshot("butler", butler.inventory, items)
  for i, c in ipairs(near) do
    local mode = mode_of(c.actor)
    -- Bloqueado nem é lido.
    local ok, result = false, nil
    if mode ~= "blocked" then ok, result = pcall(snapshot, i, c.inventory, items) end
    if ok then
      result.mode = mode
      targets[#targets + 1], inventories[i] = result, c.inventory
    elseif result then
      log("baú ignorado: " .. tostring(result))
    end
  end
  return controller, bag, deposit, targets, inventories, items
end

local function finish(message, on_done)
  running = false
  log(message)
  if on_done then pcall(on_done) end
end

-- Um movimento por vez: executa e confere na hora (instantâneo no host/solo); se ainda
-- não replicou (cliente multiplayer), aguarda com atraso curto até confirmar.
local function execute(controller, inventories, moves, i, done_msg, on_done)
  while moves[i] do
    local m = moves[i]
    local source, target = inventories[m.from], inventories[m.to]
    local item, have = slot_state(source, m.from_slot)
    local there, there_count = slot_state(target, m.to_slot)
    assert(valid(controller), "sem jogador")

    if m.swap then
      assert(item ~= nil and there ~= nil, "origem ou destino vazio na troca")
      controller:MoveItemBetweenInventories(source, m.from_slot, target, m.to_slot)
    else
      assert(item == m.item and have >= m.count, "a origem mudou")
      assert(there == nil or there == m.item, "o destino mudou")
      if have == m.count then
        controller:MoveItemBetweenInventories(source, m.from_slot, target, m.to_slot)
      else
        controller:SplitAndPutStack(source, m.from_slot, m.count, target, m.to_slot)
      end
    end

    local function is_applied()
      local now_itemA, now_have = slot_state(source, m.from_slot)
      local now_itemB, now_count = slot_state(target, m.to_slot)
      if m.swap then
        return now_itemA == there and now_have == there_count and now_itemB == item and now_count == have
      end
      return now_have == have - m.count and now_itemB == m.item and now_count == there_count + m.count
    end

    if is_applied() then
      i = i + 1
    else
      local function confirm(tries)
        ExecuteInGameThreadWithDelay(30, function()
          local ok, err = pcall(function()
            if is_applied() then
              return execute(controller, inventories, moves, i + 1, done_msg, on_done)
            end
            assert(tries > 1, "o jogo não aplicou o movimento " .. i)
            confirm(tries - 1)
          end)
          if not ok then finish("PARADO: " .. tostring(err), on_done) end
        end)
      end
      return confirm(60)
    end
  end
  finish(done_msg or "Concluído", on_done)
end

local function store(chosen, on_done)
  if running then return end
  running = true
  local ok, err = pcall(function()
    local controller, _, deposit, targets, inventories, items = network_snapshot(chosen)
    local moves, left = net.deposit(deposit, targets, settings.mix, function(id) return items[id] end)
    log(#moves .. " movimento(s) para " .. #targets .. " baú(s); sobram " .. left .. " item(ns)")
    execute(controller, inventories, moves, 1, "Guardar concluído", on_done)
  end)
  if not ok then finish("PARADO: " .. tostring(err), on_done) end
end

local function stock(chosen, query)
  local ok, list, free = pcall(function()
    local _, _, _, targets, _, items = network_snapshot(chosen)
    local rows = net.stock(targets, function(id) return items[id] end, query)
    for _, r in ipairs(rows) do
      local info = items[r.item]
      r.max_stack = info and info.max_stack or 1
      r.icon = info and info.icon or nil
    end
    return rows, net.free_slots(targets)
  end)
  if ok then return list, free end
  log("stock: " .. tostring(list))
  return {}, 0
end

local function pull(chosen, item, amount, on_done)
  if running then return end
  running = true
  local ok, err = pcall(function()
    local controller, bag_inv, _, targets, inventories, items = network_snapshot(chosen)
    assert(valid(bag_inv), "inventário do jogador indisponível")
    inventories.bag = bag_inv
    local bag = snapshot("bag", bag_inv, items)
    local moves = net.pull(item, amount, targets, bag, function(id) return items[id] end)
    log("Extrair " .. tostring(amount) .. "x -> " .. #moves .. " movimento(s)")
    execute(controller, inventories, moves, 1, "Extração concluída", on_done)
  end)
  if not ok then finish("PARADO: " .. tostring(err), on_done) end
end

local function tidy(chosen, on_done)
  if running then return end
  running = true
  local ok, err = pcall(function()
    local controller, _, _, targets, inventories, items = network_snapshot(chosen)
    local moves = net.tidy(targets, function(id) return items[id] end)
    log("Organizar -> " .. #moves .. " movimento(s)")
    execute(controller, inventories, moves, 1, "Organização concluída", on_done)
  end)
  if not ok then finish("PARADO: " .. tostring(err), on_done) end
end

local function send_all(chosen, on_done)
  if running then return end
  running = true
  local ok, err = pcall(function()
    local controller, bag_inv, deposit, _, inventories, items = network_snapshot(chosen)
    assert(valid(bag_inv), "inventário do jogador indisponível")
    inventories.bag = bag_inv
    local ok_q, q = pcall(function() return bag_inv.NumberOfQuickActionSlots end)
    local quick = (ok_q and type(q) == "number" and q > 0) and math.min(q, bag_inv.MaxSlotCount) or 0
    local bag = snapshot("bag", bag_inv, items, quick, bag_inv.MaxSlotCount - 1)
    local hotbar = snapshot("bag", bag_inv, items, 0, quick - 1)
    local moves = net.send_all(bag, hotbar, deposit, settings.include_hotbar, function(id) return items[id] end)
    log("Enviar Tudo -> " .. #moves .. " movimento(s)")
    execute(controller, inventories, moves, 1, "Enviar Tudo concluído", on_done)
  end)
  if not ok then finish("PARADO: " .. tostring(err), on_done) end
end

local rmb_pending, rmb_shift_pending = false, false
if Key and Key.RIGHT_MOUSE_BUTTON and RegisterKeyBind then
  pcall(RegisterKeyBind, Key.RIGHT_MOUSE_BUTTON, function() rmb_pending = true end)
  if ModifierKey and ModifierKey.SHIFT then
    pcall(RegisterKeyBind, Key.RIGHT_MOUSE_BUTTON, { ModifierKey.SHIFT }, function()
      rmb_pending = true
      rmb_shift_pending = true
    end)
  end
end

local function input_state()
  local pc = local_player_controller()
  local os_rmb = rmb_pending
  local os_shift = rmb_shift_pending
  if os_rmb then rmb_pending, rmb_shift_pending = false, false end
  if not valid(pc) then return os_rmb, os_shift, 0, os_rmb end
  local function down(name)
    local ok, v = pcall(function() return pc:IsInputKeyDown({ KeyName = FName(name) }) end)
    return ok and v == true
  end
  local function pressed(name)
    local ok, v = pcall(function() return pc:WasInputKeyJustPressed({ KeyName = FName(name) }) end)
    return ok and v == true
  end
  local wheel = 0
  local ok_ax, ax = pcall(function() return pc:GetInputAxisKeyValue({ KeyName = FName("MouseWheelAxis") }) end)
  if ok_ax and type(ax) == "number" and ax ~= 0 then
    wheel = ax > 0 and 1 or -1
  elseif pressed("MouseScrollUp") then
    wheel = 1
  elseif pressed("MouseScrollDown") then
    wheel = -1
  end
  local rmb = os_rmb or pressed("RightMouseButton") or down("RightMouseButton")
  local shift = down("LeftShift") or down("RightShift") or os_shift
  return rmb, shift, wheel, os_rmb
end

RegisterKeyBind(Key.F7, { ModifierKey.CONTROL }, function()
  ExecuteInGameThread(function() store() end)
end)

local function current_lang()
  return i18n.detect(valid, settings.lang)
end

local function tr(key, ...)
  return i18n.t(current_lang(), key, ...)
end

require("piece")({ log = log, valid = valid, local_player_controller = local_player_controller, tr = tr, lang = current_lang })
require("ui")({
  log = log, valid = valid, settings = settings, save = save_settings, tr = tr, lang = current_lang,
  store = store, stock = stock, pull = pull, tidy = tidy, send_all = send_all, input_state = input_state,
  chest_inventory = chest_inventory, chest_key = chest_key, is_butler = is_butler, near_butler = near_butler,
})
log("pronto: Ctrl+F7 guarda o Baú Mordomo")
