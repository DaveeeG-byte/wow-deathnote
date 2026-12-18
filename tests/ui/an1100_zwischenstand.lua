-- 1.10.0 announce: an update while the game ran. The client knows only the files it loaded at start: the new code of
-- the old files (Alert.lua, Extras.lua, UI.lua, Bounty.lua, Sync.lua) runs, Notice.lua is missing until a restart.
-- Then nothing breaks and nothing promises what is missing: no switch for the notice board on the sheet Alert, the
-- hit list keeps its chat line of 1.2.0, a new bounty stays silent as in 1.9.0 (no error), the alarm shows its wanted
-- version (that is Alert.lua). All names are made up.
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_an1100.lua")
local check = X.check

for _, code in ipairs({ "deDE", "enUS" }) do
  local W = X.world(code, { noNotice = true })
  local ns, L, F = W.ns, W.L, W.F
  check(code .. ": ohne Notice.lua", ns.Notice == nil)
  W.bounty("Still-Ziel", "Anna", 50)
  W.tick(70); W.settle()
  check(code .. ": Kopfgeld still wie 1.9.0", W.board() == nil and not W.chatHas(F(L.AN_POST, { name = "Anna", gold = W.gold(50), target = "Still Ziel" })))
  W.hunt("Jagd-Ziel", "Bert", "Grund zwei")
  W.tick(10)
  check(code .. ": Abschussliste: Chatzeile wie bisher", W.chatHas("Grund zwei"))
  -- the House Rules, sheet Alert: no row for the notice board
  ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
  pcall(ns.UI.OpenPanel, "settings")
  W.tick(); W.settle()
  local row = false
  for _, f in ipairs(W.BM.frames) do
    if f.label and f.label._text == L.AN_OPT_BOARD then row = true end
  end
  check(code .. ": kein Schalter fuer etwas, das fehlt", not row)
  -- the line of 1.10.0 says nothing of the notice board before the restart
  W.BM.Load(X.DIR .. "/DeathNote/Start.lua", ns)
  local line = ns.Start and ns.Start.NewsLine1100 and ns.Start.NewsLine1100() or ""
  check(code .. ": news1100 ohne den Satz des Aushangs", not tostring(line):find(L.NEWS1100_ANNOUNCE, 1, true), line)
  local n, e = W.errs()
  check(code .. ": keine Fehler", n == 0, e)
end

-- with Notice.lua the row is there
do
  local W = X.world("deDE")
  local ns, L = W.ns, W.L
  ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
  pcall(ns.UI.OpenPanel, "settings")
  W.tick(); W.settle()
  local row = false
  for _, f in ipairs(W.BM.frames) do
    if f.label and f.label._text == L.AN_OPT_BOARD then row = true end
  end
  check("deDE: mit Notice.lua: Schalter auf dem Blatt Alarm", row)
  W.BM.Load(X.DIR .. "/DeathNote/Start.lua", ns)
  local line = ns.Start.NewsLine1100() or ""
  check("deDE: news1100 mit dem Satz des Aushangs", line:find(L.NEWS1100_ANNOUNCE, 1, true) ~= nil, line)
end

X.done("an1100 zwischenstand")
