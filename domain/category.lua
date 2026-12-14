-- Grupo de um item para os filtros. As tags do jogo são irregulares (ex.: armaduras com
-- Category "ItemFilter.Type...", poções sem tag de filtro), então olha as duas fontes.
local RULES = {
  { "food", "Consumable%.Food", "^Item%.Food" },
  { "potion", "Consumable%.Drink", "%.Potion" },
  { "weapon", "Equipment%.Weapon" },
  { "armour", "Equipment%.Armour", "Equipment%.Shield" },
  { "tool", "Equipment%.Tool" },
  { "material", "^ItemFilter%.Material" },
}

-- category: tag de ItemData.Category; filters: lista de ItemData.ItemFilterTags.
return function(category, filters)
  local tags = { category, table.unpack(filters or {}) }
  for _, rule in ipairs(RULES) do
    for i = 2, #rule do
      for _, tag in pairs(tags) do
        if tag:find(rule[i]) then return rule[1] end
      end
    end
  end
  -- Sem regra: só agrupa com a mesma tag exata. Sem tag: não casa por categoria.
  if category ~= "" and category ~= "None" then return category end
  return nil
end
