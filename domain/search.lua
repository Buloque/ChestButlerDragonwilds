-- Busca multi-palavras, sem diferenciar acentos nem maiúsculas.
local FOLD = {}
for plain, accented in pairs({
  a = "áàâãäÁÀÂÃÄ", e = "éèêëÉÈÊË", i = "íìîïÍÌÎÏ",
  o = "óòôõöÓÒÔÕÖ", u = "úùûüÚÙÛÜ", c = "çÇ", n = "ñÑ",
}) do
  for ch in accented:gmatch("[\194-\244][\128-\191]+") do FOLD[ch] = plain end
end

local M = {}

function M.norm(s)
  return (s:gsub("[\194-\244][\128-\191]+", FOLD)):lower()
end

function M.matches(name, query)
  local hay = M.norm(name)
  for word in M.norm(query or ""):gmatch("%S+") do
    if not hay:find(word, 1, true) then return false end
  end
  return true
end

return M
