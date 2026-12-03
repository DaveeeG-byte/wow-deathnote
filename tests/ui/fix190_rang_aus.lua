-- 1.9.0 final fix G7 (hunt ja23): with "Share my rank" off the book neither shares nor asks, so it does not see the
-- others either. The view Ranking says that in one sentence and names the place of the switch (House Rules, sheet
-- Guild): no "Place 6 of 6", no "So far only you", no rows of others (also not stored ones); the head says "Ranking";
-- the place word in the own file says "Ranking" (D5). Switched on again: the list with the place as before. In deDE,
-- enUS and the longest languages. Usage: luajit tests/ui/fix190_rang_aus.lua <project>. Names made up.
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_mv164.lua")
local check = J.check
local now = 1700000000 + 1000

local function db(nrows, on)
  local rows = {}
  for i = 1, nrows do
    local name = ("Kollege%02d Ast"):format(i)
    rows[name:lower()] = { name = name, tier = 5, path = "e", total = 2000 - i * 10, notch = 0, t = now - 60, src = "guild" }
  end
  return { version = 5, settings = { welcomed = true, firstRun = "done", ledger = { shareRank = on } }, enemies = {}, deaths = {},
    ledger = { v = 1, victims = {}, log = {}, acc = { r = 4, e = 190, j = 0, s = 0 }, mood = { r = 4, e = 190, j = 0, s = 0 },
      n = 50, counted = 50, tier = 6, path = "e" },
    ranking = { rows = rows } }
end
local function visibleText(W, text)
  for _, f in ipairs(W.BM.frames) do
    if f._text and f.IsVisible and f:IsVisible() and f._text:find(text, 1, true) then return f end
  end
end
local function rankRows(W)
  local n, me = 0, false
  for _, f in ipairs(W.BM.frames) do
    if f._kind == "Button" and f.item and f.item.rkItem and f:IsVisible() then n = n + 1; if f.item.me then me = true end end
  end
  return n, me
end

for _, code in ipairs({ "deDE", "enUS", "ruRU", "frFR", "huHU" }) do
  for _, nrows in ipairs({ 0, 5 }) do
    local tag = ("%s, %d gespeichert"):format(code, nrows)
    local W = J.world(code, { db = db(nrows, false) })
    local ns, L = W.ns, W.ns.L
    ns:Fire("TOGGLE_UI"); W.tick(1); W.settle()
    ns.UI.ShowRecord(); W.tick(); W.settle()
    ns.UI.SetRecordList("ranking"); W.tick(); W.settle()
    local note = visibleText(W, L.RANKING_OFF)
    check(tag .. ": der Satz 'du teilst nicht' steht da", note ~= nil)
    check(tag .. ": er nennt das Blatt Gilde", L.RANKING_OFF:find(L.SHEET_GUILD, 1, true) ~= nil, L.RANKING_OFF)
    if code == "deDE" or code == "enUS" or code == "frFR" then
      check(tag .. ": er nennt die Hausordnung", L.RANKING_OFF:find(L.HEAD_RULES, 1, true) ~= nil, L.RANKING_OFF)
    end
    check(tag .. ": kein 'Bisher nur du'", visibleText(W, L.RANKING_EMPTY) == nil)
    local placeHead = ns.F(L.RANKING_PLACE, { place = 1, count = 1 }):match("^[^%d]+") or ""
    local head = ns.UI.Kit.Data()[1]
    check(tag .. ": Kopf ohne Platz", head and head.rkHead and head.place == nil and head.off == true)
    check(tag .. ": keine Zeilen der anderen, keine eigene", rankRows(W) == 0, rankRows(W))
    local word
    for _, f in ipairs(W.BM.frames) do
      if f._kind == "Button" and f.text and f.text._text == L.VIEW_RANKING and f:IsVisible() and f._scripts.OnClick then word = f end
    end
    check(tag .. ": Akte: Platz-Wort sagt Rangliste", word ~= nil and (placeHead == "" or visibleText(W, placeHead) == nil), placeHead)
    local n, first = W.errors()
    check(tag .. ": keine Fehler", n == 0, first)
  end
  -- switched on again: the place and the rows as before
  local W = J.world(code, { db = db(5, true) })
  local ns, L = W.ns, W.ns.L
  ns:Fire("TOGGLE_UI"); W.tick(1); W.settle()
  ns.UI.ShowRecord(); W.tick(); W.settle()
  ns.UI.SetRecordList("ranking"); W.tick(); W.settle()
  local head = ns.UI.Kit.Data()[1]
  local n, me = rankRows(W)
  check(code .. ": an: Platz 6 von 6 und sechs Zeilen", head.place == 6 and head.n == 6 and n == 6 and me, ("%s/%s/%d"):format(
    tostring(head.place), tostring(head.n), n))
  check(code .. ": an: kein Satz 'du teilst nicht'", visibleText(W, L.RANKING_OFF) == nil)
end
J.done("fix190 rang aus")
