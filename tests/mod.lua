-- Rodar da raiz do projeto: lua tests/mod.lua   (mod do jogo contra um jogo simulado)
package.path = "./?.lua;./mod/ChestButler/Scripts/?.lua;" .. package.path

local function str(v) return { ToString = function() return v end } end
local function obj(t) t.IsValid = function() return true end return t end
local missing = setmetatable({ IsValid = function() return false end },
  { __index = function(_, k) error("CRASH: membro ausente " .. tostring(k)) end })

local DATA = {}
local function data(id, max, cat)
  DATA[id] = obj({ PersistenceID = str(id), Name = str(id), MaxStackSize = max, Category = { TagName = str(cat) },
    Icon = "ICON_" .. id,
    ItemFilterTags = { GameplayTags = { ForEach = function() end } } })
end
data("food", 10, "Item.Food")
data("pie", 10, "Item.Food")
data("wood", 10, "ItemFilter.Material.Wood")
data("apple", 10, "Item.Food")
DATA["apple"].Name = str("Maçã")

local calls
local function inventory(capacity, content, private_data)
  local inv = obj({ MaxSlotCount = capacity, content = content })
  inv.GetItemFromSlot = function(self, i)
    assert(not private_data, "leu um baú privado")
    local s = self.content[i]
    return s and obj({ Count = s[2], ItemData = DATA[s[1]] or missing }) or missing
  end
  return inv
end

local serial = 0
local function chest(class, x, inv, private, piece)
  serial = serial + 1
  local id = serial
  return obj({ GetAddress = function() return id end, SpudGuid = { A = id, B = -1, C = 0, D = 0 }, bIsPreview = false, bIsGhosted = false, BP_Components_WorldItemInventory = inv, OwnershipComponent = obj({ bIsPrivatelyOwned = private or false }),
    LinkedInventoryComponent = obj({ bIsLocked = false }),
    BuildingPieceData = obj({ GetFName = function() return str(piece or "BUILDPIECE_Chest_Small") end }),
    K2_GetActorLocation = function() return { X = x, Y = 0, Z = 0 } end,
    GetClass = function() return { GetFName = function() return str(class) end } end })
end

local function transfer(s, i, d, j, n)
  local x, y = s.content[i], d.content[j]
  assert(x and (not y or y[1] == x[1]), "movimento impossível")
  d.content[j] = { x[1], (y and y[2] or 0) + n }
  x[2] = x[2] - n
  if x[2] == 0 then s.content[i] = nil end
end

local function widget(class)
  local w = obj({ class = class, children = {}, checked = false, visibility = 0, Font = { Size = 24, Object = "Default" },
    Background = { DrawAs = 0, OutlineSettings = { Width = 0, Color = nil, CornerRadii = nil } },
    WidgetStyle = { CheckBoxType = 0, Font = { Size = 24, Object = "Default" }, UncheckedImage = { DrawAs = 1 }, CheckedImage = { DrawAs = 1 } } })
  local function slot()
    local n = function() end
    return obj({ SetPadding = n, SetSize = n, SetVerticalAlignment = n, SetHorizontalAlignment = n })
  end
  function w:AddChild(c) self.children[#self.children + 1] = c return slot() end
  w.AddChildToHorizontalBox = w.AddChild
  function w:SetContent(c) self.content = c end
  function w:SetText(t) self.text = t end
  function w:GetText() return str(self.text or "") end
  function w:SetHintText(t) self.hint = t end
  function w:SetMaxDesiredHeight(h) self.max_height = h end
  function w:SetHeightOverride(h) self.height_override = h end
  function w:SetMinDesiredHeight(h) self.min_height = h end
  function w:SetWidthOverride(v) self.width_override = v end
  function w:SetDesiredSizeOverride(v) self.desired_size = v end
  function w:SetBrushFromSoftTexture(tex) self.icon = tex end
  function w:SetBrushFromTexture(tex) self.icon = tex end
  function w:SetBrushColor(c) self.brush_color = c end
  function w:SetPadding(p) self.padding = p end
  function w:SetColorAndOpacity(c) self.color = c end
  function w:SetShadowOffset(o) self.shadow_offset = o end
  function w:SetShadowColorAndOpacity(c) self.shadow_color = c end
  function w:SetHorizontalAlignment(a) self.halign = a end
  function w:SetVerticalAlignment(a) self.valign = a end
  function w:SetMinValue(v) self.min_val = v end
  function w:SetMaxValue(v) self.max_val = v end
  function w:SetSliderBarColor(c) self.bar_color = c end
  function w:SetSliderHandleColor(c) self.handle_color = c end
  function w:SetValue(v) self.slider_value = v end
  function w:GetValue() return self.slider_value ~= nil and self.slider_value or 1.0 end
  function w:IsHovered() return self.hovered == true end
  function w:ClearChildren() self.children = {} end
  function w:SetFont(f) self.Font = { Size = f.Size, Object = f.Object } end
  function w:SetAutoWrapText(v) self.auto_wrap = v end
  function w:GetChildrenCount() return #self.children end
  function w:GetChildAt(i) return self.children[i + 1] or missing end
  function w:IsChecked() return self.checked end
  function w:SetIsChecked(v) self.checked = v end
  function w:SetVisibility(v) self.visibility = v end
  function w:GetVisibility() return self.visibility end
  function w:GetParent() return self.parent or missing end
  function w:AddChildToVerticalBox(c) c.parent = self return self:AddChild(c) end
  return w
end

local UI, settings_file -- painel falso e conteúdo de settings.txt entre execuções
local function typed(class)
  local w = widget(class)
  w.GetClass = function() return { GetFName = function() return str(class) end } end
  return w
end
local GAME_LANG = "pt-BR"
local NO_COLUMN = false
local function make_panel()
  local column, options, name_row = typed("VerticalBox"), typed("HorizontalBox"), typed("HorizontalBox")
  local native_label = typed("TextBlock")
  native_label.Font = { Size = 13, Object = "GameFont" }
  name_row:AddChild(native_label)
  name_row.parent = options -- como no jogo: Nome, Vinculado e Privado na mesma linha
  if not NO_COLUMN then options.parent = column end
  local canvas = typed("CanvasPanel")
  canvas.AddChildToCanvas = function(self, c)
    c.parent = self
    self.children[#self.children + 1] = c
    local nothing = function() end
    return { SetAnchors = nothing, SetAlignment = nothing, SetPosition = nothing, SetAutoSize = nothing, SetZOrder = nothing }
  end
  local footer_box = typed("HorizontalBox")
  local take_all, fill_stacks, sort_btn = typed("Widget"), typed("Widget"), typed("Widget")
  take_all.parent, fill_stacks.parent, sort_btn.parent = footer_box, footer_box, footer_box
  footer_box:AddChild(take_all)
  footer_box:AddChild(fill_stacks)
  footer_box:AddChild(sort_btn)
  return obj({ column = column, canvas = canvas, WidgetTree = obj({ RootWidget = canvas }), GetVisibility = function() return 0 end, IsActivated = function() return true end,
    WorldInventoryManagerAPI = obj({ InventoryComponent = missing }),
    InventoryInputs = obj({ InputsTakeAll = take_all, InputsFillStacks = fill_stacks, InputsSort = sort_btn, footer_box = footer_box, WidgetTree = obj({}) }),
    VerticalNavigation = obj({ CurrentInventory = missing, WorldInventoryBody = missing, LabelNameHorizontalBox = name_row, ChestNameText = typed("EditableText"), WidgetTree = obj({}) }) })
end

local function run(actors, frozen, script, bag)
  calls = {}
  local controller = obj({ GetOwner = function() return obj({ GetFullName = function() return "PC" end }) end,
    MoveItemBetweenInventories = function(_, s, i, d, j)
      calls[#calls + 1] = "move"
      if not frozen then
        local x, y = s.content[i], d.content[j]
        if y and y[1] ~= x[1] then
          s.content[i], d.content[j] = y, x
        else
          transfer(s, i, d, j, x[2])
        end
      end
    end,
    SplitAndPutStack = function(_, s, i, n, d, j)
      calls[#calls + 1] = "split"
      transfer(s, i, d, j, n)
    end })
  local pawn = obj({ GetFullName = function() return "Pawn" end, K2_GetActorLocation = function() return { X = 0, Y = 0, Z = 0 } end })
  Key, ModifierKey = { F7 = 1, RIGHT_MOUSE_BUTTON = 2 }, { CONTROL = 2, SHIFT = 4 }
  local press, rmb_cb, rmb_shift_cb
  RegisterKeyBind = function(k, mod_or_f, maybe_f)
    if k == Key.F7 then press = maybe_f or mod_or_f
    elseif k == Key.RIGHT_MOUSE_BUTTON and type(mod_or_f) == "table" then rmb_shift_cb = maybe_f
    elseif k == Key.RIGHT_MOUSE_BUTTON then rmb_cb = mod_or_f end
  end
  ExecuteInGameThread = function(f) f() end
  ExecuteInGameThreadWithDelay = function(_, f) f() end
  local panel, loop = make_panel(), nil
  local i18n_lib = obj({ GetCurrentLanguage = function() return GAME_LANG end })
  StaticFindObject = function(path)
    if path:find("KismetInternationalizationLibrary", 1, true) then return i18n_lib end
    return path:match("([^.]+)$")
  end
  StaticConstructObject = function(class) return widget(class) end
  FName, FText = function(s) return s end, function(s) return s end
  LoopInGameThreadWithDelay = function(_, f) loop = f end
  local keys = { LeftShift = false, RightMouseButton = false, MouseWheelAxis = 0 }
  FindFirstOf = function(name)
    if name ~= "PlayerController" then return panel end
    return obj({ GetFullName = function() return "PC" end, Pawn = pawn, InventoryComponent = bag or missing,
      IsInputKeyDown = function(_, k) return keys[k.KeyName] == true end,
      WasInputKeyJustPressed = function(_, k) return keys[k.KeyName] == true end,
      GetInputAxisKeyValue = function(_, k) return keys[k.KeyName] or 0 end })
  end
  FindAllOf = function(name) if name == "InventoryController" then return { controller } end return actors end
  local lines, real_print, real_open = {}, print, io.open
  print = function(s) lines[#lines + 1] = s end
  io.open = function(path, mode)
    if not path:find("settings%.txt") then return nil end
    if mode == "w" then
      settings_file = ""
      return { write = function(_, ...) settings_file = settings_file .. table.concat({ ... }) end, close = function() end }
    end
    if not settings_file then return nil end
    return { lines = function() return settings_file:gmatch("[^\n]+") end, close = function() end }
  end
  package.loaded.ui = nil
  package.loaded.piece = nil
  package.loaded.i18n = nil
  dofile("mod/ChestButler/Scripts/main.lua")
  if script then
    -- Abre a janela no inventário dado e devolve os controles criados pela interface.
    UI = { tick = loop, keys = keys, press_rmb = function() if rmb_cb then rmb_cb() end end,
      press_shift_rmb = function() if rmb_shift_cb then rmb_shift_cb() end end }
    UI.panel = panel
    function UI.open(actor)
      local inv = actor.BP_Components_WorldItemInventory
      inv.GetOwner = function() return actor end
      panel.WorldInventoryManagerAPI.InventoryComponent = inv
      -- Como no jogo: o baú aberto na janela fica trancado; o anterior destranca.
      if UI.locked then UI.locked.bIsLocked = false end
      UI.locked = actor.LinkedInventoryComponent
      UI.locked.bIsLocked = true
      loop()
      local root = panel.column.children[#panel.column.children]
      local store_box = root.children[1].content
      local store_row, opts_row = store_box.children[1], store_box.children[2]
      local filter_box = root.children[2].content
      local filter_row, summary = filter_box.children[1], filter_box.children[2]
      local ext_box = root.children[3].content
      local ext_head, search_wrap = ext_box.children[1], ext_box.children[2]
      local qty_bar, list_row = ext_box.children[3], ext_box.children[4]
      local qty_row = qty_bar.content
      local list_vbox, scrollbar = list_row.children[1], list_row.children[2]
      return { root = root, store_row = store_row, opts_row = opts_row, filter_row = filter_row, summary = summary,
        store_btn = store_row.children[1], store = store_row.children[1].content,
        tidy_btn = store_row.children[2], tidy = store_row.children[2].content,
        send_all_btn = store_row.children[3], send_all = store_row.children[3].content,
        mix = opts_row.children[1],
        auto_store = opts_row.children[2],
        include_hotbar = opts_row.children[3],
        modes = filter_row.children, extractor = root.children[3],
        ext_title = ext_head.children[1], refresh = ext_head.children[2].content,
        search = search_wrap.content,
        qty_bar = qty_bar, qty = qty_row.children[2].content.content,
        qty_ok = qty_row.children[3].content, qty_cancel = qty_row.children[4].content,
        scroll = list_vbox, scrollbar = scrollbar,
        scroll_up = scrollbar.children[1].content.content,
        slider = scrollbar.children[2].content,
        scroll_down = scrollbar.children[3].content.content }
    end
    script(UI)
  else
    press()
  end
  print, io.open = real_print, real_open
  return table.concat(lines)
end

local ASH, OAK, CRATE = "BP_BaseBuilding_Chest_Small_C", "BP_BaseBuilding_Chest_C", "BP_BaseBuilding_Crate_C"
local function butler_chest(x, inv, private)
  return chest(ASH, x, inv, private, "DA_ChestButler")
end

-- Guarda, completa pilha parcial dividindo, e não toca em baú privado, distante ou ilegível.
do
  local ash = inventory(4, { [0] = { "food", 5 }, [1] = { "wood", 3 } })
  local oak = inventory(4, { [0] = { "food", 8 } })
  local far = inventory(4, { [0] = { "wood", 1 } })
  local broken = inventory(4, { [0] = { "desconhecido", 1 } })
  local b = butler_chest(100, ash)
  settings_file = nil
  local out = run({
    b, chest(OAK, 200, oak),
    chest(CRATE, 150, inventory(4, {}, true), true),
    chest("BP_BaseBuilding_PersonalChest_C", 120, inventory(4, {}, true)),
    chest(CRATE, 9000, far), chest(CRATE, 130, broken),
  })
  assert(out:find("Guardar concluído"), out)
  assert(oak.content[0][2] == 10 and oak.content[1][1] == "food" and oak.content[1][2] == 3, "comida")
  assert(oak.content[2][1] == "wood", "Misturar ON")
  assert(not next(ash.content) and far.content[0][2] == 1 and broken.content[0][1] == "desconhecido")
  assert(calls[1] == "split", "completar pilha parcial deve dividir")
end

-- Baú fantasma e prévia de construção nunca recebem itens nem viram Mordomo.
do
  local ash, ghost_ash = inventory(4, { [0] = { "food", 5 } }), inventory(4, { [0] = { "wood", 1 } })
  local ghost, preview = inventory(4, {}), inventory(4, {})
  local a, b, c = butler_chest(10, ghost_ash), chest(OAK, 120, ghost), chest(CRATE, 130, preview)
  a.bIsGhosted, b.bIsGhosted, c.bIsPreview = true, true, true
  local real_ash = butler_chest(100, ash)
  local out = run({ a, real_ash, b, c })
  assert(out:find("sobram 5") and #calls == 0 and not next(ghost.content) and not next(preview.content), out)
  assert(ghost_ash.content[0][2] == 1)
end

-- Se o jogo não aplica o movimento, para no primeiro.
do
  local ash = inventory(4, { [0] = { "food", 5 }, [1] = { "wood", 3 } })
  local b = butler_chest(100, ash)
  local out = run({ b, chest(OAK, 200, inventory(4, {})) }, true)
  assert(out:find("PARADO") and #calls == 1, out)
end

-- Sem Baú Mordomo por perto (mesmo com freixo comum e =butler legado), não faz nada e não mostra filtros.
do
  local a = chest(ASH, 100, inventory(4, { [0] = { "food", 1 } }))
  local g = a.SpudGuid
  settings_file = string.format("%08X%08X%08X%08X=butler\n", g.A & 0xFFFFFFFF, g.B & 0xFFFFFFFF, g.C & 0xFFFFFFFF, g.D & 0xFFFFFFFF)
  local out = run({ a, chest(OAK, 150, inventory(4, {})) }, false, function(ui)
    local v = ui.open(a)
    assert(v.root.visibility == 1, "freixo comum sem Mordomo perto não mostra UI")
  end)
  local out2 = run({ a, chest(OAK, 150, inventory(4, {})) })
  assert(out2:find("PARADO") and #calls == 0, out2)
end

-- Janela: botão Guardar, Misturar e filtro salvos; baú privado e baú distante não mostram nada.
do
  local b_inv, oak = inventory(4, { [0] = { "food", 5 } }), inventory(4, { [0] = { "food", 8 } })
  local crate = inventory(4, {})
  local b, o, c = butler_chest(100, b_inv), chest(OAK, 200, oak), chest(CRATE, 300, crate)
  local ash_norm = chest(ASH, 350, inventory(4, {}))
  local far_oak = chest(OAK, 9000, inventory(4, {}))
  local private = chest(CRATE, 150, inventory(4, {}, true), true)
  local g_ash = ash_norm.SpudGuid
  settings_file = string.format("mix=on\n%08X%08X%08X%08X=butler\n",
    g_ash.A & 0xFFFFFFFF, g_ash.B & 0xFFFFFFFF, g_ash.C & 0xFFFFFFFF, g_ash.D & 0xFFFFFFFF)
  local out = run({ b, o, c, ash_norm, far_oak, private }, false, function(ui)
    local view = ui.open(private)
    assert(view.root.visibility == 1, "baú privado mostrou controles")

    view = ui.open(far_oak)
    assert(view.root.visibility == 1, "baú longe do Mordomo não pode mostrar filtros")

    view = ui.open(ash_norm)
    assert(view.root.visibility == 0 and view.store_row.visibility == 1 and view.filter_row.visibility == 0,
      "freixo comum perto do Mordomo mostra só filtros")

    view = ui.open(o)
    assert(ui.panel.VerticalNavigation.LabelNameHorizontalBox.parent.visibility == 0, "baú normal mantém Nome/Vinculado/Privado")
    assert(ui.panel.InventoryInputs.InputsTakeAll.visibility == 0, "baú normal mantém Pegar Tudo [R]")
    assert(view.root.visibility == 0 and view.store_row.visibility == 1 and view.filter_row.visibility == 0 and view.summary.visibility == 0 and view.modes[1].checked)
    view.modes[4].checked = true -- Bloquear o carvalho
    ui.tick()
    assert(view.modes[4].checked and not view.modes[1].checked)
    assert(settings_file:find("=blocked"), settings_file)
    view.modes[4].checked = false -- desmarcar o atual não muda nada
    ui.tick()
    assert(view.modes[4].checked)

    view = ui.open(b)
    assert(ui.panel.VerticalNavigation.LabelNameHorizontalBox.parent.visibility == 1, "Mordomo oculta Nome/Vinculado/Privado")
    assert(ui.panel.InventoryInputs.InputsTakeAll.visibility == 1 and ui.panel.InventoryInputs.footer_box.children[4].visibility == 0,
      "Mordomo substitui rodapé pelo tutorial")
    ui.panel.InventoryInputs.InputsTakeAll.visibility = 0 -- jogo tentou reexibir
    ui.tick()
    assert(ui.panel.InventoryInputs.InputsTakeAll.visibility == 1, "reoculta rodapé vanilla se o jogo reexibir")
    assert(view.send_all.content.content.text == "Pegar Tudo", "botão renomeado para Pegar Tudo")
    assert(view.root.visibility == 0 and view.store_row.visibility == 0 and view.store.visibility == 0 and view.mix.visibility == 0 and view.filter_row.visibility == 1)
    assert(view.mix.checked and view.mix.content.text == "Misturar: ON")
    view.mix.checked = false
    ui.tick()
    assert(view.mix.content.text == "Misturar: OFF" and settings_file:find("mix=off"))
    view.mix.checked = true
    ui.tick()
    view.store.checked = true
    ui.tick()
    assert(not view.store.checked)
    ui.panel.WorldInventoryManagerAPI.InventoryComponent = missing
    ui.tick()
    assert(ui.panel.VerticalNavigation.LabelNameHorizontalBox.parent.visibility == 0, "restaura opções ao fechar")
    assert(ui.panel.InventoryInputs.InputsTakeAll.visibility == 0 and ui.panel.InventoryInputs.footer_box.children[4].visibility == 1,
      "restaura rodapé ao fechar")
  end)
  assert(not out:find("interface:"), out)
  assert(oak.content[0][2] == 8, "bloqueado recebeu item")
  assert(crate.content[0][1] == "food" and crate.content[0][2] == 5 and not next(b_inv.content), out)

  -- O filtro salvo vale depois de reiniciar, também pelo atalho; =butler legado não bloqueia freixo comum.
  local again = inventory(4, { [0] = { "food", 1 } })
  serial = serial - 6
  local b2, o2, c2, a2 = butler_chest(100, again), chest(OAK, 200, inventory(4, { [0] = { "food", 8 } })),
    chest(CRATE, 300, inventory(4, {})), chest(ASH, 250, inventory(4, {}))
  run({ b2, o2, c2, a2 })
  assert(o2.BP_Components_WorldItemInventory.content[0][2] == 8 and not next(again.content), "esqueceu o bloqueio")
end

-- Baú novo, ainda sem SpudGuid: o filtro não pode parecer ativo.
do
  local b = butler_chest(100, inventory(4, {}))
  local fresh = chest(OAK, 200, inventory(4, {}))
  fresh.SpudGuid = { A = 0, B = 0, C = 0, D = 0 }
  local out = run({ b, fresh }, false, function(ui)
    local view = ui.open(fresh)
    view.modes[4].checked = true
    ui.tick()
    assert(view.modes[1].checked and not view.modes[4].checked)
    fresh.SpudGuid = { A = 77, B = 0, C = 0, D = 0 }
    ui.tick()
    view.modes[4].checked = true
    ui.tick()
    assert(view.modes[4].checked and settings_file:find("0000004D"), settings_file)
  end)
  assert(not out:find("interface:"), out)
end

-- Se o jogo remover os controles, eles voltam.
do
  local b = butler_chest(100, inventory(4, {}))
  local oak = chest(OAK, 200, inventory(4, {}))
  local out = run({ b, oak }, false, function(ui)
    local view = ui.open(oak)
    view.root.parent = nil
    for _ = 1, 85 do ui.tick() end
    assert(#ui.panel.column.children == 2 and ui.panel.column.children[2].visibility == 0, "não reinseriu")
  end)
  assert(not out:find("interface:") and out:find("janela vis=0"), out)
end

-- Vale o inventário da API. CurrentInventory aponta para o baú depois que a janela fecha (piscava).
do
  local b = butler_chest(100, inventory(4, {}))
  local oak = chest(OAK, 200, inventory(4, {}))
  local private = chest(CRATE, 150, inventory(4, {}, true), true)
  local out = run({ b, oak, private }, false, function(ui)
    local view = ui.open(oak)
    ui.panel.VerticalNavigation.CurrentInventory = oak.BP_Components_WorldItemInventory
    ui.panel.WorldInventoryManagerAPI.InventoryComponent = missing
    ui.tick()
    assert(view.root.visibility == 1, "visível com a janela fechada")
    ui.open(private)
    assert(view.root.visibility == 1, "baú privado mostrou o estado de outro")
  end)
  assert(out:find("bau=recusado:BP_BaseBuilding_Crate_C:privado"), out)
end

-- Trancado sem ser o da sua janela (outro jogador usando): fica de fora.
do
  local ash, busy = inventory(4, { [0] = { "food", 5 } }), inventory(4, { [0] = { "food", 1 } })
  local free = inventory(4, {})
  local a, b = butler_chest(100, ash), chest(OAK, 200, busy)
  b.LinkedInventoryComponent.bIsLocked = true
  run({ a, b, chest(CRATE, 300, free) }, false, function(ui)
    local view = ui.open(a)
    assert(view.root.visibility == 0, "o Mordomo aberto (trancado) não mostrou controles")
    view.store.checked = true
    ui.tick()
  end)
  assert(busy.content[0][2] == 1 and free.content[0][2] == 5 and not next(ash.content), "trancado de outro")
end

-- Sem coluna na janela, os controles vão para a tela, abaixo dela.
do
  NO_COLUMN = true
  local b = butler_chest(100, inventory(4, {}))
  local oak = chest(OAK, 200, inventory(4, {}))
  local out = run({ b, oak }, false, function(ui)
    local inv = oak.BP_Components_WorldItemInventory
    inv.GetOwner = function() return oak end
    ui.panel.WorldInventoryManagerAPI.InventoryComponent = inv
    ui.tick()
    assert(#ui.panel.canvas.children == 1 and ui.panel.canvas.children[1].visibility == 0)
  end)
  assert(not out:find("interface:") and out:find("janela sem coluna: LabelNameHorizontalBox > HorizontalBox"), out)
  NO_COLUMN = false
end

-- Fonte nativa herdada sem mutar o rótulo original; tamanhos e quebra de linha aplicados.
do
  local b = butler_chest(100, inventory(4, {}))
  local oak = chest(OAK, 200, inventory(4, {}))
  local out = run({ b, oak }, false, function(ui)
    local view = ui.open(oak)
    local label = ui.panel.VerticalNavigation.LabelNameHorizontalBox.children[1]
    assert(label.Font.Size == 13, "não pode mutar a fonte nativa")
    assert(view.store.content.content.Font.Object == "GameFont" and view.store.content.content.Font.Size == 11, "fonte do rótulo")
    assert(view.modes[1].content.Font.Object == "GameFont" and view.modes[1].content.Font.Size == 11, "fonte do modo")
    local summary = view.summary
    assert(summary.Font.Object == "GameFont" and summary.Font.Size == 10 and summary.auto_wrap == true, "resumo")
  end)
  assert(not out:find("interface:") and out:find("fonte nativa: 13"), out)
end

-- Baú de freixo comum recebe itens e mostra filtros; segundo Baú Mordomo não recebe itens.
do
  local butler1 = inventory(4, { [0] = { "food", 5 } })
  local normal_ash = inventory(4, {})
  local butler2 = inventory(4, {})
  local b1 = butler_chest(100, butler1)
  local ash_norm = chest(ASH, 150, normal_ash)
  local b2 = butler_chest(120, butler2)
  settings_file = nil
  local out = run({ b1, ash_norm, b2 }, false, function(ui)
    local v_ash = ui.open(ash_norm)
    assert(v_ash.root.visibility == 0 and v_ash.store_row.visibility == 1 and v_ash.filter_row.visibility == 0, "freixo comum é baú normal")
    local v_b1 = ui.open(b1)
    assert(v_b1.store_row.visibility == 0 and v_b1.filter_row.visibility == 1, "Mordomo")
    v_b1.store.checked = true
    ui.tick()
  end)
  assert(out:find("Guardar concluído"), out)
  assert(not next(butler1.content) and normal_ash.content[0][1] == "food" and normal_ash.content[0][2] == 5, "freixo comum recebeu")
  assert(not next(butler2.content), "outro Mordomo não pode receber")
end

-- Extrator da Rede: botões flat, 30px por linha, busca sem acento, Esq=1, Shift+Esq=Pilha, Dir=Qtd, Shift+Dir=Tudo e Organizar.
do
  local bag = inventory(6, {})
  local b1 = butler_chest(100, inventory(4, {}))
  local oak = chest(OAK, 150, inventory(4, { [0] = { "apple", 10 }, [1] = { "wood", 2 }, [2] = { "apple", 8 } }))
  local crate = chest(CRATE, 200, inventory(4, { [0] = { "wood", 3 } }))
  local priv = chest(CRATE, 120, inventory(4, {}, true), true)
  settings_file = nil
  local out = run({ b1, oak, crate, priv }, false, function(ui)
    local v = ui.open(b1)
    assert(v.extractor.visibility == 0 and v.tidy.visibility == 0)
    assert(v.store.WidgetStyle.CheckBoxType == 1 and v.tidy.WidgetStyle.CheckBoxType == 1 and v.send_all.WidgetStyle.CheckBoxType == 1, "botões sem caixinha")
    assert(v.store.WidgetStyle.UncheckedImage.DrawAs == 0 and v.tidy.WidgetStyle.CheckedImage.DrawAs == 0, "sem brilho branco")
    assert(v.ext_title.text == "Extrator da Rede (4 livres)", v.ext_title.text)
    assert(#v.scroll.children == 2, "2 itens agregados")
    assert(v.scroll.children[1].height_override == 30, "altura fixa 30px")
    -- Busca sem acento: "maca" encontra "Maçã", com ícone e total
    v.search.text = "maca"
    ui.tick()
    local rsize = v.scroll.children[1]
    local rcard = rsize.content
    local hit = rcard.content
    local line = hit.content
    assert(#v.scroll.children == 1 and line.children[1].icon == "ICON_apple", "ícone")
    assert(hit.WidgetStyle.UncheckedImage.DrawAs == 0, "linha sem brilho branco")
    assert(line.children[2].text == "Maçã" and line.children[3].text == "x18", "nome e total")
    -- Clique esquerdo -> puxa 1
    hit.checked = true
    ui.tick()
    assert(bag.content[0][1] == "apple" and bag.content[0][2] == 1, "esq puxou 1")
    -- Shift + Clique esquerdo -> puxa 1 pilha (10)
    ui.keys.LeftShift = true
    v.scroll.children[1].content.content.checked = true
    ui.tick()
    ui.keys.LeftShift = false
    assert(bag.content[0][2] == 10 and bag.content[1][1] == "apple" and bag.content[1][2] == 1, "shift+esq puxou pilha")
    -- Clique direito sobre a linha -> abre barra de quantidade; Qtd=3 -> puxa 3
    v.scroll.children[1].content.hovered = true
    ui.keys.RightMouseButton = true
    ui.tick()
    ui.keys.RightMouseButton = false
    assert(v.qty_bar.visibility == 0, "abriu barra de quantidade")
    v.qty.text = "3"
    v.qty_ok.checked = true
    ui.tick()
    assert(v.qty_bar.visibility == 1 and bag.content[1][2] == 4, "puxou 3")
    -- Shift + Clique direito -> puxa tudo que resta (4)
    v.scroll.children[1].content.hovered = true
    ui.keys.LeftShift, ui.keys.RightMouseButton = true, true
    ui.tick()
    ui.keys.LeftShift, ui.keys.RightMouseButton = false, false
    assert(bag.content[1][2] == 8, "shift+dir puxou tudo")
    -- Limpar busca e Organizar
    v.search.text = ""
    ui.tick()
    v.tidy.checked = true
    ui.tick()
  end, bag)
  assert(not out:find("interface:") and not out:find("PARADO:"), out)
  local oak_inv = oak.BP_Components_WorldItemInventory
  assert(oak_inv.content[0][1] == "wood" and oak_inv.content[0][2] == 5 and not oak_inv.content[1], "organizou")
end

-- Scroll virtualizado: roda do mouse e barra dourada lateral sem UScrollBox (sem sobrepor nomes).
do
  for i = 1, 8 do data("item_" .. i, 10, "Item.Food") end
  local b1 = butler_chest(100, inventory(4, {}))
  local oak = chest(OAK, 150, inventory(8, {
    [0] = { "item_1", 1 }, [1] = { "item_2", 1 }, [2] = { "item_3", 1 }, [3] = { "item_4", 1 },
    [4] = { "item_5", 1 }, [5] = { "item_6", 1 }, [6] = { "item_7", 1 }, [7] = { "item_8", 1 },
  }))
  settings_file = nil
  local out = run({ b1, oak }, false, function(ui)
    local v = ui.open(b1)
    assert(v.scrollbar.visibility == 0 and #v.scroll.children == 6, "6 linhas visíveis + scrollbar")
    assert(v.store_btn.Background.OutlineSettings.RoundingType == 0, "borda retangular")
    assert(v.slider.slider_value == 1.0, "slider no topo")
    assert(v.scroll.children[1].content.content.content.children[2].text == "item_1", "primeiro item")
    -- Hover escurece a linha; sair restaura
    local row1 = v.scroll.children[1].content
    local base_c = row1.brush_color
    row1.hovered = true
    ui.tick()
    assert(row1.brush_color.A > base_c.A, "hover escureceu")
    row1.hovered = false
    ui.tick()
    assert(row1.brush_color == base_c, "restaurou cor base")
    -- Roda do mouse e botões ▲ / ▼
    v.extractor.hovered = true
    ui.keys.MouseWheelAxis = -1
    ui.tick()
    ui.keys.MouseWheelAxis = 0
    assert(v.scroll.children[1].content.content.content.children[2].text == "item_2", "rolou com roda")
    assert(v.slider.slider_value < 1.0, "slider acompanhou")
    v.scroll_down.checked = true
    ui.tick()
    assert(v.scroll.children[6].content.content.content.children[2].text == "item_8", "clicou ▼")
    v.scroll_up.checked = true
    ui.tick()
    assert(v.scroll.children[1].content.content.content.children[2].text == "item_2", "clicou ▲")
    ui.keys.MouseWheelAxis = 1
    ui.tick()
    ui.keys.MouseWheelAxis = 0
    assert(v.scroll.children[1].content.content.content.children[2].text == "item_1", "voltou ao topo")
    -- Arrastar o Slider nativo (0.0 = fundo, 1.0 = topo)
    v.slider.slider_value = 0.0
    ui.tick()
    assert(v.scroll.children[6].content.content.content.children[2].text == "item_8", "arrastou até o fim")
    v.slider.slider_value = 1.0
    ui.tick()
    assert(v.scroll.children[1].content.content.content.children[2].text == "item_1", "arrastou até o topo")
  end)
  assert(not out:find("interface:"), out)
end

-- Auto-guardar ao fechar o Baú Mordomo (quando Auto-guardar está ligado) e não guardar quando desligado.
do
  local b_inv, oak_inv = inventory(4, { [0] = { "food", 4 } }), inventory(4, {})
  local b1, oak = butler_chest(100, b_inv), chest(OAK, 150, oak_inv)
  settings_file = nil
  local out = run({ b1, oak }, false, function(ui)
    local v = ui.open(b1)
    assert(v.auto_store.checked, "auto-guardar inicia ligado")
    ui.panel.WorldInventoryManagerAPI.InventoryComponent = missing -- fecha a janela
    ui.tick()
  end)
  assert(out:find("Guardar concluído") and not next(b_inv.content) and oak_inv.content[0][2] == 4, "guardou ao fechar")

  b_inv.content[0] = { "wood", 2 }
  local out2 = run({ b1, oak }, false, function(ui)
    local v = ui.open(b1)
    v.auto_store.checked = false
    ui.tick()
    assert(settings_file:find("auto_store=off"), settings_file)
    ui.panel.WorldInventoryManagerAPI.InventoryComponent = missing -- fecha com auto-guardar OFF
    ui.tick()
  end)
  assert(not out2:find("Guardar concluído") and b_inv.content[0][2] == 2, "não guardou com auto-guardar OFF")
end

-- Peça cozida DA_ChestButler é reconhecida automaticamente sem precisar marcar no settings.txt.
do
  local b_inv, oak_inv = inventory(4, { [0] = { "food", 3 } }), inventory(4, {})
  local b_da = chest(ASH, 100, b_inv, false, "DA_ChestButler")
  local oak = chest(OAK, 150, oak_inv)
  settings_file = nil
  local out = run({ b_da, oak }, false, function(ui)
    local v = ui.open(b_da)
    assert(v.store.visibility == 0 and v.extractor.visibility == 0, "DA_ChestButler abre direto como Mordomo")
    v.store.checked = true
    ui.tick()
  end)
  assert(out:find("Guardar concluído") and not next(b_inv.content) and oak_inv.content[0][2] == 3, "guardou via DA_ChestButler")
end

-- piece.lua carrega DA_ChestButler, copia campos do freixo, preserva índice nativo, registra no subsistema e desbloqueia.
do
  local da = obj({ DerivedData = nil, BuildingPieceDataIndex = 773, GetFullName = function() return "DA_ChestButler" end })
  local ash_da = obj({
    DerivedData = "ASH_DERIVED",
    BuildingStabilityProfileRowHandle = "ASH_STAB",
    BuildXpEvent = "ASH_XP",
    BuildingPieceProxyData = "ASH_PROXY",
    Category = "ASH_CAT",
    PieceTag = "ASH_TAG",
    BuildableActor = "ASH_ACTOR",
    Requirements = "ASH_REQ",
    ReducedRefundedMaterials = "ASH_REFUND",
    GetFullName = function() return "BUILDPIECE_Chest_Small" end,
  })
  local pid_map, pid_bp_map, idx_map = {}, {}, {}
  for _, m in ipairs({ pid_map, pid_bp_map, idx_map }) do
    function m:Find(k) return self[k] end
    function m:Add(k, v) self[k] = v end
  end
  local sub = obj({
    PersistenceIDToDataMap = pid_map, PersistenceIDToBuildingPieceDataMap = pid_bp_map,
    InternalNameToDataMap = pid_map, NumBuildingPieceDatas = 773,
    BuildingPieceDataIndexToBuildingPieceData = idx_map,
    GetFullName = function() return "BuildingPieceSubsystem_0" end,
  })
  local unlock_calls, ash_unlocked = 0, false
  local prog = obj({
    GetFullName = function() return "ProgressComponent_0" end,
    IsBuildingUnlocked = function(_, item)
      if item == ash_da then return ash_unlocked end
      return false
    end,
    UnlockBuildings = function(_, list)
      assert(#list == 1 and list[1] == da)
      unlock_calls = unlock_calls + 1
    end,
  })
  local pc = obj({ ProgressComponent = prog })
  local orig_sfo, orig_fao, orig_ffo, orig_la = StaticFindObject, FindAllOf, FindFirstOf, LoadAsset
  local mounted, ash_mounted = false, false
  LoadAsset = function(p)
    if p:find("DA_ChestButler", 1, true) then mounted = true end
    if p:find("BUILDPIECE_Chest_Small", 1, true) then ash_mounted = true end
  end
  StaticFindObject = function(p)
    if p:find("DA_ChestButler", 1, true) then return mounted and da or nil end
    if p:find("BUILDPIECE_Chest_Small", 1, true) then return ash_mounted and ash_da or nil end
  end
  FindAllOf = function(c) if c == "BuildingPieceSubsystem" then return { sub } end return {} end
  FindFirstOf = function(c) if c == "PlayerController" then return pc end end
  local logs = {}
  local reg = dofile("mod/ChestButler/Scripts/piece.lua")
  local orig_loop = LoopInGameThreadWithDelay
  local step_cb
  LoopInGameThreadWithDelay = function(_, f) step_cb = f end
  reg({ log = function(m) logs[#logs + 1] = m end, valid = function(o) return type(o) == "table" and o.IsValid and o:IsValid() end })
  assert(unlock_calls == 0, "não pode desbloquear antes do baú de freixo")
  ash_unlocked = true
  step_cb()
  step_cb()
  StaticFindObject, FindAllOf, FindFirstOf, LoadAsset, LoopInGameThreadWithDelay = orig_sfo, orig_fao, orig_ffo, orig_la, orig_loop
  assert(da.DerivedData == "ASH_DERIVED", "herdou DerivedData do freixo")
  assert(da.BuildingStabilityProfileRowHandle == "ASH_STAB", "herdou estabilidade")
  assert(da.BuildingPieceProxyData == "ASH_PROXY", "herdou proxy")
  assert(da.BuildableActor == "ASH_ACTOR", "herdou ator")
  assert(da.Requirements == "ASH_REQ" and da.ReducedRefundedMaterials == "ASH_REFUND", "herdou receita do freixo")
  assert(da.bIgnoreAutomaticUnlocks == true, "aguarda desbloqueio do freixo")
  assert(da.bOnlyAvailableToHost == false, "disponível para clientes no multiplayer")
  assert(da.BuildingPieceDataIndex == 773, "preservou índice nativo")
  assert(pid_map["ChestButler_AshChest_v1"] == da and pid_bp_map["ChestButler_AshChest_v1"] == da, "registrou PersistenceID")
  assert(idx_map[773] == da and sub.NumBuildingPieceDatas == 774, "registrou índice nativo")
  assert(unlock_calls == 1, "desbloqueou uma única vez após o freixo")
end

-- Multiplayer: com múltiplos PlayerControllers, escolhe o PlayerController local (IsLocalPlayerController == true).
do
  local remote_pc = obj({
    GetFullName = function() return "RemotePC" end,
    IsLocalPlayerController = function() return false end,
    Pawn = obj({ GetFullName = function() return "RemotePawn" end, K2_GetActorLocation = function() return { X = 99999, Y = 0, Z = 0 } end }),
  })
  local local_bag = inventory(4, {})
  local local_pc = obj({
    GetFullName = function() return "LocalPC" end,
    IsLocalPlayerController = function() return true end,
    Pawn = obj({ GetFullName = function() return "LocalPawn" end, K2_GetActorLocation = function() return { X = 0, Y = 0, Z = 0 } end }),
    InventoryComponent = local_bag,
    IsInputKeyDown = function() return false end,
    WasInputKeyJustPressed = function() return false end,
    GetInputAxisKeyValue = function() return 0 end,
  })
  local local_ic = obj({
    GetOwner = function() return local_pc end,
    MoveItemBetweenInventories = function(_, s, i, d, j)
      local x, y = s.content[i], d.content[j]
      if y and y[1] ~= x[1] then s.content[i], d.content[j] = y, x else transfer(s, i, d, j, x[2]) end
    end,
    SplitAndPutStack = function(_, s, i, n, d, j) transfer(s, i, d, j, n) end,
  })
  local b_inv = inventory(4, { [0] = { "food", 3 } })
  local oak_inv = inventory(4, {})
  local b = butler_chest(100, b_inv)
  local oak = chest(OAK, 200, oak_inv)
  local orig_fao, orig_ffo = FindAllOf, FindFirstOf
  local panel_mp = make_panel()
  Key, ModifierKey = { F7 = 1 }, { CONTROL = 2 }
  local press_mp
  RegisterKeyBind = function(_, _, f) press_mp = f end
  ExecuteInGameThread = function(f) f() end
  ExecuteInGameThreadWithDelay = function(_, f) f() end
  StaticFindObject = function(p) return p:match("([^.]+)$") end
  StaticConstructObject = function(c) return widget(c) end
  FName, FText = function(s) return s end, function(s) return s end
  LoopInGameThreadWithDelay = function() end
  FindFirstOf = function(n) if n == "PlayerController" then return remote_pc end return panel_mp end
  FindAllOf = function(n)
    if n == "PlayerController" then return { remote_pc, local_pc } end
    if n == "InventoryController" then return { local_ic } end
    return { b, oak }
  end
  package.loaded.ui = nil
  package.loaded.piece = nil
  package.loaded.i18n = nil
  dofile("mod/ChestButler/Scripts/main.lua")
  press_mp()
  FindAllOf, FindFirstOf = orig_fao, orig_ffo
  assert(not next(b_inv.content) and oak_inv.content[0][2] == 3, "guardou usando o PlayerController local no multiplayer")
end

-- Enviar Tudo: envia mochila para o Baú Mordomo respeitando a opção Barra Rápida;
-- Botão Direito / Shift+Botão Direito via RegisterKeyBind dispara no primeiro clique.
do
  local bag = inventory(6, { [0] = { "food", 2 }, [1] = { "wood", 5 }, [2] = { "apple", 4 } })
  bag.NumberOfQuickActionSlots = 2
  local b_inv = inventory(6, {})
  local b1 = butler_chest(100, b_inv)
  local oak = chest(OAK, 150, inventory(4, { [0] = { "apple", 6 } }))
  settings_file = nil
  local out = run({ b1, oak }, false, function(ui)
    local v = ui.open(b1)
    assert(not v.include_hotbar.checked, "Barra Rápida inicia desligada")
    v.send_all.checked = true
    ui.tick()
    assert(bag.content[0][2] == 2 and bag.content[1][2] == 5, "hotbar preservada com Barra Rápida OFF")
    assert(not bag.content[2] and b_inv.content[0][1] == "apple" and b_inv.content[0][2] == 4, "mochila enviada")

    v.include_hotbar.checked = true
    ui.tick()
    assert(settings_file:find("include_hotbar=on"), settings_file)
    v.send_all.checked = true
    ui.tick()
    assert(not bag.content[0] and not bag.content[1], "hotbar enviada com Barra Rápida ON")

    -- RegisterKeyBind de RIGHT_MOUSE_BUTTON funciona no 1º clique mesmo com IsInputKeyDown=false
    v.scroll.children[1].content.hovered = true
    ui.press_rmb()
    ui.tick()
    assert(v.qty_bar.visibility == 0, "clique direito via OS abriu barra de quantidade na 1ª tentativa")
    v.qty_cancel.checked = true
    ui.tick()

    v.scroll.children[1].content.hovered = true
    ui.press_shift_rmb()
    ui.tick()
    assert(bag.content[0][1] == "apple" and bag.content[0][2] == 6, "shift+clique direito via OS puxou tudo na 1ª tentativa")
  end, bag)
  assert(not out:find("interface:") and not out:find("PARADO:"), out)
end

-- i18n: todas as 12 línguas têm todas as chaves e o idioma do jogo muda UI e peça automaticamente.
do
  local i18n = dofile("mod/ChestButler/Scripts/i18n.lua")
  local locales = { "en", "pt", "es", "fr", "de", "it", "pl", "ru", "ja", "ko", "zh-Hans", "zh-Hant" }
  for _, loc in ipairs(locales) do
    assert(i18n.STRINGS[loc], "idioma ausente: " .. loc)
    for k in pairs(i18n.STRINGS.en) do
      assert(type(i18n.STRINGS[loc][k]) == "string" and i18n.STRINGS[loc][k] ~= "",
        "chave ausente em " .. loc .. ": " .. k)
    end
  end
  assert(i18n.normalize("pt-BR") == "pt" and i18n.normalize("en-US") == "en")
  assert(i18n.normalize("es-419") == "es" and i18n.normalize("zh-CN") == "zh-Hans")
  assert(i18n.normalize("zh-TW") == "zh-Hant" and i18n.normalize("xx-YY") == "en")

  GAME_LANG = "en-US"
  local b1 = butler_chest(100, inventory(4, {}))
  local oak = chest(OAK, 150, inventory(4, {}))
  settings_file = nil
  local out = run({ b1, oak }, false, function(ui)
    local v = ui.open(b1)
    assert(v.store.content.content.text == "Store", v.store.content.content.text)
    assert(v.tidy.content.content.text == "Organize", v.tidy.content.content.text)
    assert(v.send_all.content.content.text == "Take All", v.send_all.content.content.text)
    assert(v.mix.content.text == "Mix: ON", v.mix.content.text)
    assert(v.ext_title.text == "Network Extractor (4 free)", v.ext_title.text)
  end)
  assert(not out:find("interface:"), out)

  local da = obj({ DisplayName = "", Description = "", BuildingPieceDataIndex = 773, GetFullName = function() return "DA_ChestButler" end })
  local orig_sfo, orig_la = StaticFindObject, LoadAsset
  LoadAsset = function() end
  StaticFindObject = function(p)
    if p:find("DA_ChestButler", 1, true) then return da end
  end
  local reg = dofile("mod/ChestButler/Scripts/piece.lua")
  local orig_loop = LoopInGameThreadWithDelay
  LoopInGameThreadWithDelay = function() end
  reg({ log = function() end, valid = function(o) return type(o) == "table" and o.IsValid and o:IsValid() end,
    tr = function(k) return i18n.t("en", k) end, lang = function() return "en" end })
  StaticFindObject, LoadAsset, LoopInGameThreadWithDelay = orig_sfo, orig_la, orig_loop
  assert(da.DisplayName == "Butler Chest", "DisplayName em inglês")
  GAME_LANG = "pt-BR"
end

print("mod: 20/20 cenários passaram")
