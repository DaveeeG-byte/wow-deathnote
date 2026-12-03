-- 1.9.0 fixer (D6): the ranking rolls on opening so that the own row is in sight. With 41 players the head said
-- "Place 25 of 41" and the rows showed places 1 to 7; the own row needed the wheel. The head row with the own place
-- stays the first row of the list; at the top of the list (place 3) nothing rolls; another source rolls again.
-- Usage: luajit tests/ui/fix190_rangliste_rollen.lua <project>. Names made up.
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_mv164.lua")
local check = J.check
local now = 1700000000 + 1000

local function db(above)
  local rows = {}
  for i = 1, 40 do
    local total = i <= above and (2000 - i * 10) or (150 - i)
    local name = ("Kollege%02d Ast"):format(i)
    rows[name:lower()] = { name = name, tier = 5, path = "e", total = total, notch = 0, t = now - 60, src = i % 3 == 0 and "friends" or "guild" }
  end
  return { version = 5, settings = { welcomed = true, firstRun = "done" }, enemies = {}, deaths = {},
    ledger = { v = 1, victims = {}, log = {}, acc = { r = 4, e = 190, j = 0, s = 0 }, mood = { r = 4, e = 190, j = 0, s = 0 },
      n = 50, counted = 50, tier = 6, path = "e" },
    ranking = { rows = rows } }
end

local function ownVisible(W)
  for _, f in ipairs(W.BM.frames) do
    if f._kind == "Button" and f.item and f.item.rkItem and f.item.me and f:IsVisible() then return true end
  end
  return false
end
local function headFirst(W)
  local data = W.ns.UI.Kit.Data()
  return data[1] and data[1].rkHead == true
end

for _, code in ipairs({ "deDE", "enUS" }) do
  local W = J.world(code, { db = db(24) })
  local ns = W.ns
  ns:Fire("TOGGLE_UI"); W.tick(1); W.settle()
  ns.UI.ShowRecord(); W.tick(); W.settle()
  ns.UI.SetRecordList("ranking"); W.tick(); W.settle()
  check(code .. ": Platz 25 von 41: eigene Zeile im Bild", ownVisible(W), ns.UI.Kit.state.offset)
  check(code .. ": Kopfzeile bleibt erste Zeile der Liste", headFirst(W))
  ns.UI.SetRankSource("guild"); W.tick(); W.settle()
  check(code .. ": andere Quelle: wieder im Bild", ownVisible(W), ns.UI.Kit.state.offset)
  ns.UI.SetRankSource("all"); W.tick(); W.settle()
  ns.UI.SetRecordList("victims"); W.tick(); W.settle()
  ns.UI.SetRecordList("ranking"); W.tick(); W.settle()
  check(code .. ": wieder geoeffnet: im Bild", ownVisible(W))
  local n, first = W.errors()
  check(code .. ": keine Fehler", n == 0, first)
  -- near the top: nothing rolls, the head row stays in sight
  W = J.world(code, { db = db(2) })
  ns = W.ns
  ns:Fire("TOGGLE_UI"); W.tick(1); W.settle()
  ns.UI.ShowRecord(); W.tick(); W.settle()
  ns.UI.SetRecordList("ranking"); W.tick(); W.settle()
  check(code .. ": Platz 3: kein Rollen", ns.UI.Kit.state.offset == 0 and ownVisible(W), ns.UI.Kit.state.offset)
end
J.done("fix190 rangliste rollen")
