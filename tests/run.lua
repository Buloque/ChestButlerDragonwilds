-- Rodar da raiz do projeto: lua tests/run.lua
package.path = "./?.lua;" .. package.path
local net = require("domain.network")
local search = require("domain.search")

local ITEMS = {
  iron = { category = "ore", max_stack = 10, name = "Minério de Ferro" },
  copper = { category = "ore", max_stack = 10, name = "Minério de Cobre" },
  bread = { category = "food", max_stack = 5, name = "Pão" },
  pie = { category = "food", max_stack = 5, name = "Torta" },
  axe = { category = "tool", max_stack = 1, name = "Machado" },
  odd = { max_stack = 3, name = "Coisa" },
}
local function info(item) return assert(ITEMS[item], item) end

local function chest(id, mode, capacity, stacks, class)
  local slots = {}
  for i, s in ipairs(stacks or {}) do
    slots[i - 1] = { item = s[1], count = s[2] or 1, durability = s.durability }
  end
  return { id = id, mode = mode, capacity = capacity, slots = slots, class = class }
end

local function copy(containers)
  local world = {}
  for _, c in ipairs(containers) do
    local slots = {}
    for i, st in pairs(c.slots) do slots[i] = { item = st.item, count = st.count, durability = st.durability } end
    world[c.id] = { capacity = c.capacity, slots = slots }
  end
  return world
end

-- Executa os movimentos como o jogo faria e falha em qualquer passo impossível.
local function apply(containers, moves)
  local world = copy(containers)
  for n, m in ipairs(moves) do
    local from, to = assert(world[m.from], "origem " .. m.from), assert(world[m.to], "destino " .. m.to)
    local st, target = from.slots[m.from_slot], to.slots[m.to_slot]
    assert(st, "slot vazio no movimento " .. n)
    assert(m.to_slot >= 0 and m.to_slot < to.capacity, "slot fora do baú")
    if m.swap then
      assert(target and target.item ~= st.item, "troca inválida")
      from.slots[m.from_slot], to.slots[m.to_slot] = target, st
    else
      assert(m.count > 0 and m.count <= st.count, "quantidade inválida")
      assert(not target or target.item == st.item, "destino com outro item")
      local total = (target and target.count or 0) + m.count
      assert(total <= info(st.item).max_stack, "pilha estourada")
      to.slots[m.to_slot] = { item = st.item, count = total, durability = st.durability }
      st.count = st.count - m.count
      if st.count == 0 then from.slots[m.from_slot] = nil end
    end
  end
  return world
end

local function count(world, id, item)
  local n = 0
  for _, st in pairs(world[id].slots) do
    if st.item == item then n = n + st.count end
  end
  return n
end

local tests, total = {}, 0
local function test(name, fn) tests[#tests + 1] = { name, fn } end

local function guardar(stacks, chests, mix)
  local dep = chest("dep", "default", 9, stacks)
  local moves, left = net.deposit(dep, chests, mix, info)
  local all = { dep }
  for _, c in ipairs(chests) do all[#all + 1] = c end
  return apply(all, moves), left, moves
end

test("completa a pilha existente antes de abrir outra, mesmo em outro baú", function()
  local w = guardar({ { "iron", 4 } }, {
    chest("a", "default", 4, { { "iron", 10 } }),
    chest("b", "default", 4, { { "iron", 7 } }),
  }, true)
  assert(count(w, "b", "iron") == 10 and count(w, "a", "iron") == 11)
end)

test("Só Mesmo Tipo tem prioridade sobre Padrão da mesma categoria", function()
  local w = guardar({ { "iron", 2 } }, {
    chest("pad", "default", 4, { { "copper", 1 } }),
    chest("tipo", "strict_type", 4, { { "copper", 1 } }),
  }, true)
  assert(count(w, "tipo", "iron") == 2)
end)

test("Padrão da mesma categoria antes de Padrão vazio", function()
  local w = guardar({ { "iron", 2 } }, {
    chest("vazio", "default", 4),
    chest("minerio", "default", 4, { { "copper", 1 } }),
  }, true)
  assert(count(w, "minerio", "iron") == 2)
end)

test("Misturar OFF deixa o excedente no depósito", function()
  local w, left = guardar({ { "iron", 2 } }, { chest("comida", "default", 4, { { "bread", 1 } }) }, false)
  assert(left == 2 and count(w, "dep", "iron") == 2)
end)

test("Misturar ON usa Padrão, mas nunca filtrados nem bloqueados", function()
  local w, left = guardar({ { "iron", 2 } }, {
    chest("itens", "same_items", 4, { { "bread", 1 } }),
    chest("tipo", "strict_type", 4, { { "bread", 1 } }),
    chest("bloq", "blocked", 4, { { "iron", 1 } }),
    chest("comida", "default", 4, { { "bread", 1 } }),
  }, true)
  assert(left == 0 and count(w, "comida", "iron") == 2)
  assert(count(w, "bloq", "iron") == 1)
end)

test("Itens do Baú aceita só o ID exato", function()
  local w, left = guardar({ { "pie", 1 }, { "bread", 1 } }, { chest("itens", "same_items", 4, { { "bread", 1 } }) }, true)
  assert(left == 1 and count(w, "itens", "bread") == 2 and count(w, "dep", "pie") == 1)
end)

test("item sem categoria não casa por categoria", function()
  local _, left = guardar({ { "odd", 1 } }, { chest("tipo", "strict_type", 4, { { "iron", 1 } }) }, false)
  assert(left == 1)
end)

local function privado(id, stacks)
  return chest(id, "default", 12, stacks, "BP_BaseBuilding_PersonalChest_C")
end

test("baú privado nunca é lido nem escrito", function()
  local chests = { privado("priv", { { "iron", 3 } }), chest("a", "default", 4, { { "bread", 1 } }) }
  local _, _, moves = guardar({ { "iron", 2 } }, chests, true)
  for _, m in ipairs(moves) do assert(m.to ~= "priv" and m.from ~= "priv") end
  assert(net.free_slots(chests) == 3)
  assert(#net.stock(chests, info, "ferro") == 0)
  assert(#net.pull("iron", 1, chests, chest("bag", "default", 4), info) == 0)
  for _, m in ipairs(net.tidy(chests, info)) do assert(m.to ~= "priv" and m.from ~= "priv") end
end)

test("container privado passado direto também não é lido", function()
  local priv, bag = privado("priv", { { "iron", 3 } }), chest("bag", "default", 4, { { "iron", 1 } })
  assert(#net.transfer(priv, 0, bag, nil, info) == 0)
  assert(#net.transfer_item(priv, "iron", bag, info) == 0)
  assert(#net.send_all(priv, nil, bag, false, info) == 0)
  assert(#net.transfer(bag, 0, priv, nil, info) == 0)
end)

test("Misturar não tira a vaga de um item que tem baú da categoria", function()
  local w, left = guardar({ { "iron", 1 }, { "pie", 1 } }, { chest("comida", "default", 2, { { "bread", 5 } }) }, true)
  assert(count(w, "comida", "pie") == 1 and left == 1)
end)

test("Organizar termina em uma passada quando o dedicado está fragmentado", function()
  local chests = {
    chest("a", "default", 1, { { "iron", 5 } }),
    chest("s", "same_items", 3, { { "iron", 10 }, { "bread", 2 }, { "bread", 2 } }),
  }
  local w = apply(chests, net.tidy(chests, info))
  assert(count(w, "s", "iron") == 15)
end)

test("(X livres) soma só baús Padrão", function()
  assert(net.free_slots({
    chest("a", "default", 8, { { "iron", 1 } }),
    chest("b", "strict_type", 8),
    chest("c", "blocked", 8),
    chest("d", nil, 2),
  }) == 9)
end)

test("Enviar Tudo respeita a capacidade e a barra rápida", function()
  local bag = chest("bag", "default", 4, { { "iron", 10 }, { "bread", 5 } })
  local hot = chest("hot", "default", 4, { { "axe" } })
  local dep = chest("dep", "default", 2)
  local off = apply({ bag, hot, dep }, net.send_all(bag, hot, dep, false, info))
  assert(count(off, "hot", "axe") == 1 and count(off, "dep", "iron") == 10 and count(off, "dep", "bread") == 5)
  local small = chest("dep", "default", 1)
  local w = apply({ bag, hot, small }, net.send_all(bag, hot, small, true, info))
  assert(count(w, "bag", "bread") == 5 and count(w, "hot", "axe") == 1)
end)

test("clique: pilha, uma unidade e todas as iguais", function()
  local bag = chest("bag", "default", 4, { { "iron", 6 }, { "bread", 2 }, { "iron", 3 } })
  local dep = chest("dep", "default", 4)
  assert(count(apply({ bag, dep }, net.transfer(bag, 0, dep, nil, info)), "dep", "iron") == 6)
  assert(count(apply({ bag, dep }, net.transfer(bag, 0, dep, 1, info)), "dep", "iron") == 1)
  assert(count(apply({ bag, dep }, net.transfer_item(bag, "iron", dep, info)), "dep", "iron") == 9)
end)

test("busca multi-palavras sem acento nem maiúsculas", function()
  assert(search.matches("Minério de Ferro", "minerio ferro"))
  assert(search.matches("Minério de Ferro", "FERRO MINÉ"))
  assert(search.matches("Pão", "pao"))
  assert(search.matches("Pão", ""))
  assert(not search.matches("Minério de Cobre", "minerio ferro"))
end)

test("Extrator soma os totais e puxa só o pedido", function()
  local chests = {
    chest("a", "default", 4, { { "iron", 8 } }),
    chest("b", "same_items", 4, { { "iron", 8 } }),
    chest("c", "blocked", 4, { { "iron", 8 } }),
  }
  local list = net.stock(chests, info, "ferro")
  assert(#list == 1 and list[1].total == 16)
  local bag = chest("bag", "default", 4)
  local w = apply({ chests[1], chests[2], chests[3], bag }, net.pull("iron", 10, chests, bag, info))
  assert(count(w, "bag", "iron") == 10 and count(w, "c", "iron") == 8)
end)

test("Organizar consolida, envia aos dedicados e agrupa por categoria", function()
  local chests = {
    chest("a", "default", 4, { { "iron", 3 }, { "bread", 2 }, { "copper", 1 }, { "iron", 4 } }),
    chest("b", "default", 4, { { "bread", 1 }, { "pie", 1 }, { "axe", durability = 7 } }),
    chest("paes", "same_items", 4, { { "bread", 1 } }),
  }
  local moves = net.tidy(chests, info)
  for _, m in ipairs(moves) do assert(m.swap or m.item ~= nil, "movimento sem item") end
  local w = apply(chests, moves)
  assert(count(w, "paes", "bread") == 4)
  local order = {}
  for _, id in ipairs({ "a", "b" }) do
    for i = 0, 3 do
      local st = w[id].slots[i]
      if st then order[#order + 1] = st.item .. ":" .. st.count end
    end
  end
  assert(table.concat(order, " ") == "pie:1 copper:1 iron:7 axe:1", table.concat(order, " "))

  -- Parcial na frente de uma pilha cheia do mesmo item também deve emitir m.item.
  local stacks = { chest("a", "default", 3, { { "iron", 3 }, { "iron", 10 }, { "iron", 10 } }) }
  local smoves = net.tidy(stacks, info)
  for _, m in ipairs(smoves) do assert(m.swap or m.item ~= nil, "movimento parcial sem item") end
  local sw = apply(stacks, smoves)
  assert(sw.a.slots[0].count == 10 and sw.a.slots[1].count == 10 and sw.a.slots[2].count == 3)
end)

test("banner persiste até ganhar espaço ou esvaziar o depósito", function()
  local w = net.warning(nil, 0, 5, true)
  assert(w and net.warning(w, 0, 5) == w)
  assert(net.warning(w, 1, 5) == nil and net.warning(w, 0, 0) == nil)
  local low = net.warning(net.warning(nil, 3, 5, true), 0, 5)
  assert(net.warning(low, 1, 5) == nil)
end)

test("sorteio: nada some, nada estoura, bloqueado intacto", function()
  math.randomseed(20261213)
  local names = { "iron", "copper", "bread", "pie", "axe", "odd" }
  local modes = { "default", "default", "strict_type", "same_items", "blocked" }
  local function random_chest(id, mode)
    local c = chest(id, mode, math.random(1, 6))
    for i = 0, c.capacity - 1 do
      if math.random() < 0.6 then
        local item = names[math.random(#names)]
        c.slots[i] = { item = item, count = math.random(1, info(item).max_stack) }
      end
    end
    return c
  end
  local function totals(world)
    local t = {}
    for _, c in pairs(world) do
      for _, st in pairs(c.slots) do t[st.item] = (t[st.item] or 0) + st.count end
    end
    return t
  end
  local function same(a, b)
    for k, v in pairs(a) do assert(b[k] == v, "sumiu ou duplicou " .. k) end
    for k in pairs(b) do assert(a[k], "surgiu " .. k) end
  end
  for round = 1, 3000 do
    local chests = {}
    for i = 1, math.random(1, 5) do chests[i] = random_chest("c" .. i, modes[math.random(#modes)]) end
    local dep = random_chest("dep", "default")
    local all = { dep, table.unpack(chests) }
    local before = copy(all)
    local moves, left = net.deposit(dep, chests, round % 2 == 0, info)
    local tidied = apply(all, net.tidy(chests, info))
    local again = {}
    for i, c in ipairs(chests) do
      again[i] = { id = c.id, mode = c.mode, capacity = c.capacity, slots = tidied[c.id].slots }
    end
    assert(#net.tidy(again, info) == 0, "Organizar não convergiu na rodada " .. round)
    for _, after in ipairs({ apply(all, moves), tidied }) do
      same(totals(before), totals(after))
      for _, c in ipairs(chests) do
        if c.mode == "blocked" then
          for i = 0, c.capacity - 1 do
            local a, b = before[c.id].slots[i], after[c.id].slots[i]
            assert((not a and not b) or (a and b and a.item == b.item and a.count == b.count))
          end
        end
      end
    end
    local remaining = 0
    for _, st in pairs(apply(all, moves).dep.slots) do remaining = remaining + st.count end
    assert(remaining == left)
  end
end)

test("categorias dos itens reais do Save Teste (saída da sonda)", function()
  local category = require("domain.category")
  local F, T = "ItemFilter.Type.", "ItemFilter.Type.Equipment."
  local cases = {
    { "food", "Item.Food", { F .. "Consumable.Food", "Item.Farming.CanBeSummonedByHarvestSpell" } },
    { "tool", "Item.Equipment.Tool", { T .. "Tool" } },
    { "tool", "Item.Equipment.Tool.Fishing.Net", { T .. "Tool.FishingNet" } },
    { "tool", "Item.Equipment.Ammo.Bait.FeatheredLure", { T .. "Tool.FishingBait" } },
    { "tool", "Item.Equipment.Tool.Pickaxe", { T .. "Tool.Pickaxe" } },
    { "tool", "Item.Equipment.Tool.MusicalInstrument.Lyre", { "Item.Equipment.Tool" } },
    { "weapon", "Item.Equipment.Weapon.Wand", { T .. "Weapon.Magic" } },
    { "weapon", "Item.Equipment.Weapon.1H.Dagger", { T .. "Weapon.Melee" } },
    { "armour", "Item.Equipment.Shield", { T .. "Shield" } },
    { "armour", T .. "Armour.Medium", { T .. "Armour.Medium" } },
    { "material", "ItemFilter.Material.BasicMaterial", { "ItemFilter.Material.Wood", "Item.Farming.Compostable" } },
    { "material", "ItemFilter.Material.ProcessedMaterial", { "ItemFilter.Material.ProcessedMaterial" } },
    { "potion", "Item.Farming.Potion.CurePlant", {} },
    { "potion", F .. "Consumable.Drink", { F .. "Consumable.Drink" } },
  }
  for _, c in ipairs(cases) do
    local got = category(c[2], c[3])
    assert(got == c[1], c[2] .. " virou " .. tostring(got))
  end
  assert(category("Item.Coisa", {}) == "Item.Coisa" and category("None", {}) == nil and category("") == nil)
end)

local failed = 0
for _, t in ipairs(tests) do
  local ok, err = pcall(t[2])
  total = total + 1
  if not ok then
    failed = failed + 1
    print("FALHOU: " .. t[1] .. "\n  " .. tostring(err))
  end
end
print((total - failed) .. "/" .. total .. " testes passaram")
os.exit(failed == 0 and 0 or 1)
