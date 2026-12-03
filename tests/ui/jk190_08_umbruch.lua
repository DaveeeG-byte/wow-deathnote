-- jk08: Gebrauchsanweisung, Kapitel Kopfgeld, Absatz 5: {payday} wird mit STAMP_PAYDAY gefuellt, das einen Zeilenumbruch
-- traegt ("KOPFGELD\nKASSIERT"): der Satz bricht mitten im Satz hart um ("bringt KOPFGELD / KASSIERT und nennt ...").
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk.lua")
local check = J.check
for _, code in ipairs({ "deDE", "enUS", "ruRU" }) do
  local W = J.world(code)
  local D = W.ns.UI.Manual(true)
  local bad
  for _, ch in ipairs(D.chapters) do
    for i, p in ipairs(ch.paras) do if tostring(p[2]):find("\n", 1, true) then bad = ch.id .. " " .. i end end
  end
  check(code .. ": kein harter Umbruch in einem Absatz der Gebrauchsanweisung", bad == nil, bad)
end
J.done("jk08_umbruch")
