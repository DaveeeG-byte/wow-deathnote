-- 1.9.0 fixer (E6, hunt jn07): the sheet of a target in Bounties > Posted takes level and class from the ring "Seen"
-- when no book has them, and says "In no book: class and level unknown." only when no source knows them; a skull
-- (far above you) shows as level "??". The row in Posted carries the same sighting as the sheet ("seen ..."), and a long
-- name still leaves the sub line readable (it gives up the sighting first, then nothing is cut without its tooltip).
-- Usage: luajit tests/ui/fix190_ring_blatt.lua <project>. Names made up.
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk.lua")
local check = J.check
for _, code in ipairs({ "deDE", "enUS" }) do
  local W = J.world(code)
  local ns, BU, L = W.ns, W.ns.BountyUI, W.L
  W.bounty("Hugo-Hecht", "Berta", 60)
  W.bounty("Nora-Nichts", "Berta", 40)
  W.bounty("Sven-Schaedel", "Berta", 30)
  W.tick(1)
  ns.Tracker.NoteSeen({ key = "Hugo-Hecht", name = "Hugo", surname = "Hecht", class = "MAGE", level = 46, faction = "Alliance" }, _G.GetTime())
  ns.Tracker.NoteSeen({ key = "Sven-Schaedel", name = "Sven", surname = "Schaedel", class = "WARRIOR", skull = true, faction = "Alliance" }, _G.GetTime())
  W.tick(60)
  W.open(); W.tab("bounty"); W.settle()
  local function sheetText(key)
    for _, x in ipairs(BU.Posted()) do if x.key == key then BU.Select(x); ns.UI.Refresh() end end
    W.tick(); W.settle()
    local t = {}
    for _, f in ipairs(W.BM.frames) do if f.IsVisible and f:IsVisible() and type(f._text) == "string" then t[#t + 1] = f._text end end
    return table.concat(t, "\n")
  end
  local all = sheetText("Hugo-Hecht")
  check(code .. ": Ring kennt Stufe: Blatt nennt sie", all:find(ns.F(L.POSTER_LEVEL, { level = 46 }), 1, true) ~= nil)
  check(code .. ": kein 'unbekannt', wenn der Ring es kennt", not all:find(L.BU_NO_BOOK, 1, true))
  all = sheetText("Sven-Schaedel")
  check(code .. ": Totenkopf: Stufe ??", all:find(ns.F(L.POSTER_LEVEL, { level = "??" }), 1, true) ~= nil)
  all = sheetText("Nora-Nichts")
  check(code .. ": keine Quelle: unbekannt", all:find(L.BU_NO_BOOK, 1, true) ~= nil)
  local item
  for _, x in ipairs(BU.Posted()) do if x.key == "Hugo-Hecht" then item = x end end
  check(code .. ": Zeile traegt die Sichtung und die Klasse aus dem Ring", item and item.seen ~= nil and item.class == "MAGE")
  local row
  for _, r in ipairs(W.rows()) do if r.item and item and r.item.key == item.key then row = r end end
  check(code .. ": Zeile sichtbar", row ~= nil)
  if row then
    check(code .. ": Unterzeile nennt 'gesehen'", (row.sub._text or ""):find(L.ROW_SEEN:match("^[^{]*"), 1, true) ~= nil, row.sub._text)
  end
  local n, first = W.errs()
  check(code .. ": keine Fehler", (n or 0) == 0, first)
end
J.done("fix190 ring blatt")
