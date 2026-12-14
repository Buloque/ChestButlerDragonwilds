-- Regras puras da rede de baús. Nada aqui toca o jogo: recebe o estado e devolve movimentos.
--
-- container = { id, class?, mode?, capacity, slots = { [0..capacity-1] = { item, count?, ... } } }
-- mode      = "default" (padrão) | "strict_type" | "same_items" | "blocked"
-- info(item) -> { category?, max_stack?, name? }
-- movimento = { from, from_slot, to, to_slot, count }  ou  { swap = true, from, from_slot, to, to_slot }
--
-- Contrato do adaptador: `chests` nunca inclui o depósito do Mordomo; `capacity` é a capacidade
-- real do baú e `info` sempre traz max_stack dos itens empilháveis.
-- Nenhuma função altera as tabelas recebidas.
local search = require("domain.search")

local M = {}

-- O baú privado nunca é lido: nem listar, guardar, extrair, organizar ou contar.
local PRIVATE = { BP_BaseBuilding_PersonalChest_C = true }
local MODES = { default = true, strict_type = true, same_items = true }

local function clone(c)
  -- Nem o conteúdo é lido: vira um container sem slots, como origem ou destino.
  if PRIVATE[c.class] then return { id = c.id, mode = "blocked", capacity = 0, slots = {} } end
  local slots = {}
  for i, st in pairs(c.slots) do
    local copy = {}
    for k, v in pairs(st) do copy[k] = v end
    copy.count = copy.count or 1
    slots[i] = copy
  end
  return { id = c.id, mode = c.mode or "default", capacity = c.capacity, slots = slots }
end

-- Baús em que a rede pode mexer. Modo desconhecido conta como bloqueado.
local function open(chests, except_id)
  local net = {}
  for _, c in ipairs(chests) do
    if not PRIVATE[c.class] and MODES[c.mode or "default"] and c.id ~= except_id then
      net[#net + 1] = clone(c)
    end
  end
  return net
end

local function filter(list, accept)
  local out = {}
  for _, v in ipairs(list) do
    if accept(v) then out[#out + 1] = v end
  end
  return out
end

local function has(c, accept)
  for _, st in pairs(c.slots) do
    if accept(st.item) then return true end
  end
  return false
end

local function has_item(c, item)
  return has(c, function(i) return i == item end)
end

local function has_category(c, category, info)
  return category ~= nil and has(c, function(i) return info(i).category == category end)
end

local function used(c)
  local out = {}
  for i = 0, c.capacity - 1 do
    if c.slots[i] then out[#out + 1] = i end
  end
  return out
end

local function units(c)
  local n = 0
  for _, st in pairs(c.slots) do n = n + (st.count or 1) end
  return n
end

local function move(moves, src, from_slot, dst, to_slot, count)
  local st, target = src.slots[from_slot], dst.slots[to_slot]
  if target then
    target.count = target.count + count
  elseif count == st.count then
    dst.slots[to_slot] = st
  else
    local part = {}
    for k, v in pairs(st) do part[k] = v end
    part.count = count
    dst.slots[to_slot] = part
  end
  if count == st.count then
    src.slots[from_slot] = nil
  else
    st.count = st.count - count
  end
  moves[#moves + 1] = { item = st.item, from = src.id, from_slot = from_slot, to = dst.id, to_slot = to_slot, count = count }
end

-- Leva até `limit` unidades de um slot para os destinos: completa pilhas e depois ocupa slots vazios.
local function put(moves, info, src, slot, dests, limit)
  local st = src.slots[slot]
  if not st then return 0 end
  local item = st.item
  local max = info(item).max_stack or 1
  local want = math.min(limit or st.count, st.count)
  local left = want
  for pass = 1, 2 do
    for _, dst in ipairs(dests) do
      for i = 0, dst.capacity - 1 do
        if left == 0 then return want end
        local target, n = dst.slots[i], 0
        if pass == 1 and target and target.item == item and not (dst == src and i == slot) then
          n = math.min(left, max - target.count)
        elseif pass == 2 and not target then
          n = math.min(left, max)
        end
        if n > 0 then
          move(moves, src, slot, dst, i, n)
          left = left - n
        end
      end
    end
  end
  return want - left
end

--- "Guardar". Devolve os movimentos e quantas unidades sobraram no depósito.
function M.deposit(deposit, chests, mix, info)
  local src, net, moves = clone(deposit), open(chests, deposit.id), {}
  local function store(slot, steps)
    for _, accept in ipairs(steps) do
      if not src.slots[slot] then break end
      put(moves, info, src, slot, filter(net, accept))
    end
  end
  for _, slot in ipairs(used(src)) do
    local item = src.slots[slot].item
    local category = info(item).category
    store(slot, {
      function(c) return has_item(c, item) end,
      function(c) return c.mode == "strict_type" and has_category(c, category, info) end,
      function(c) return c.mode == "default" and has_category(c, category, info) end,
      function(c) return c.mode == "default" and next(c.slots) == nil end,
    })
  end
  -- Misturar só depois de todos: senão um item tira a vaga de outro que tinha baú da categoria.
  if mix then
    for _, slot in ipairs(used(src)) do
      store(slot, { function(c) return c.mode == "default" end })
    end
  end
  return moves, units(src)
end

--- Contador "(X livres)": só baús no modo padrão.
function M.free_slots(chests)
  local free = 0
  for _, c in ipairs(open(chests)) do
    if c.mode == "default" then free = free + c.capacity - #used(c) end
  end
  return free
end

--- Banner persistente. `prev` é o estado anterior (ou nil); `stored` indica que um "Guardar" acabou de rodar.
function M.warning(prev, free, pending, stored)
  if pending == 0 then return nil end
  if stored then return { free = free } end
  if prev and free > prev.free then return nil end
  if prev and free < prev.free then return { free = free } end
  return prev
end

--- Atalhos de mouse: pilha inteira (amount nil) ou `amount` unidades de um slot.
function M.transfer(from, slot, to, amount, info)
  local src, moves = clone(from), {}
  put(moves, info, src, slot, { clone(to) }, amount)
  return moves
end

--- Duplo clique: todas as pilhas daquele item.
function M.transfer_item(from, item, to, info)
  local src, dst, moves = clone(from), clone(to), {}
  for _, slot in ipairs(used(src)) do
    if src.slots[slot].item == item then put(moves, info, src, slot, { dst }) end
  end
  return moves
end

--- "Enviar Tudo": mochila (e barra rápida, se ligada) para o depósito.
function M.send_all(bag, hotbar, deposit, include_hotbar, info)
  local dst, moves = clone(deposit), {}
  local sources = { clone(bag) }
  if include_hotbar then sources[2] = clone(hotbar) end
  for _, src in ipairs(sources) do
    for _, slot in ipairs(used(src)) do put(moves, info, src, slot, { dst }) end
  end
  return moves
end

--- Lista agregada do Extrator: { item, name, total }, ordenada por nome.
function M.stock(chests, info, query)
  local by_item, list = {}, {}
  for _, c in ipairs(open(chests)) do
    for _, st in pairs(c.slots) do
      local row = by_item[st.item]
      if not row then
        row = { item = st.item, name = info(st.item).name or st.item, total = 0 }
        by_item[st.item] = row
        list[#list + 1] = row
      end
      row.total = row.total + st.count
    end
  end
  list = filter(list, function(row) return search.matches(row.name, query) end)
  table.sort(list, function(a, b)
    local x, y = search.norm(a.name), search.norm(b.name)
    if x ~= y then return x < y end
    return a.item < b.item
  end)
  return list
end

--- Puxa até `amount` unidades (1 ou uma pilha) dos baús para a mochila.
function M.pull(item, amount, chests, bag, info)
  local dst, moves, left = clone(bag), {}, amount
  for _, c in ipairs(open(chests, bag.id)) do
    for _, slot in ipairs(used(c)) do
      if left > 0 and c.slots[slot].item == item then
        left = left - put(moves, info, c, slot, { dst }, left)
      end
    end
  end
  return moves
end

-- Junta pilhas parciais dentro de um grupo de baús, das últimas para as primeiras.
local function consolidate(moves, info, group)
  local positions = {}
  for _, c in ipairs(group) do
    for i = 0, c.capacity - 1 do positions[#positions + 1] = { c, i } end
  end
  for j = #positions, 2, -1 do
    local src, from_slot = positions[j][1], positions[j][2]
    for k = 1, j - 1 do
      local st = src.slots[from_slot]
      -- Pilha cheia não sai do lugar: só mudaria de slot o espaço que falta.
      if not st or st.count >= (info(st.item).max_stack or 1) then break end
      local dst, to_slot = positions[k][1], positions[k][2]
      local target = dst.slots[to_slot]
      if target and target.item == st.item then
        local n = math.min(st.count, (info(st.item).max_stack or 1) - target.count)
        if n > 0 then move(moves, src, from_slot, dst, to_slot, n) end
      end
    end
  end
  return positions
end

-- Ordena os baús padrão por categoria e item, ocupando do primeiro slot em diante.
local function arrange(moves, info, positions)
  local order = {}
  for p, pos in ipairs(positions) do
    local st = pos[1].slots[pos[2]]
    if st then order[#order + 1] = { st = st, was = p } end
  end
  table.sort(order, function(a, b)
    local x, y = info(a.st.item).category, info(b.st.item).category
    if x ~= y then
      if x == nil or y == nil then return y == nil end
      return x < y
    end
    if a.st.item ~= b.st.item then return a.st.item < b.st.item end
    if a.st.count ~= b.st.count then return a.st.count > b.st.count end
    return a.was < b.was
  end)

  for k, want in ipairs(order) do
    local dst, to_slot = positions[k][1], positions[k][2]
    local there = dst.slots[to_slot]
    if there ~= want.st then
      local src, from_slot
      for p = k + 1, #positions do
        local c, i = positions[p][1], positions[p][2]
        if c.slots[i] == want.st then src, from_slot = c, i break end
      end
      assert(src, "pilha perdida ao organizar")
      if not there then
        move(moves, src, from_slot, dst, to_slot, want.st.count)
      else
        if there.item ~= want.st.item then
          moves[#moves + 1] = { swap = true, from = src.id, from_slot = from_slot, to = dst.id, to_slot = to_slot }
        elseif there.count ~= want.st.count then
          -- Parcial na frente de uma cheia: completar evita depender de troca.
          local n = want.st.count - there.count
          moves[#moves + 1] = { item = want.st.item, from = src.id, from_slot = from_slot, to = dst.id, to_slot = to_slot, count = n }
        end
        -- Depois do movimento os tamanhos se invertem, então basta trocar as referências.
        dst.slots[to_slot], src.slots[from_slot] = want.st, there
      end
    end
  end
end

--- "Organizar Baús".
function M.tidy(chests, info)
  local net, moves = open(chests), {}
  local defaults = filter(net, function(c) return c.mode == "default" end)
  local dedicated = filter(net, function(c) return c.mode ~= "default" end)

  -- Dedicados primeiro: juntar as pilhas deles abre espaço para o que vem dos padrão.
  for _, c in ipairs(dedicated) do consolidate(moves, info, { c }) end

  for _, c in ipairs(defaults) do
    for _, slot in ipairs(used(c)) do
      local item = c.slots[slot].item
      put(moves, info, c, slot, filter(dedicated, function(d) return has_item(d, item) end))
      put(moves, info, c, slot, filter(dedicated, function(d)
        return d.mode == "strict_type" and has_category(d, info(item).category, info)
      end))
    end
  end

  arrange(moves, info, consolidate(moves, info, defaults))
  return moves
end

return M
