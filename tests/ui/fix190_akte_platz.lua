-- 1.9.0 fixer (D5): the own file names the place: "Place 2 of 3" (RANKING_PLACE) as a red ink word at the left of the
-- points line, a click opens the view Ranking. Alone in the list, or not sharing: the word "Ranking" leads there.
-- Without Ranking.lua (an update without a client restart, fixer E3) nothing leads to the ranking. Never cut, never
-- over the points. Usage: luajit tests/ui/fix190_akte_platz.lua <project>. Names made up.
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_mv164.lua")
local check = J.check
local now = 1700000000 + 1000
local function db(rows, share)
  return { version = 5, settings = { welcomed = true, firstRun = "done", ledger = { shareRank = share } }, enemies = {}, deaths = {},
    ledger = { v = 1, victims = {}, log = {}, acc = { r = 4, e = 190, j = 0, s = 0 }, mood = { r = 4, e = 190, j = 0, s = 0 },
      n = 50, counted = 50, tier = 6, path = "e" },
    ranking = { rows = rows } }
end
local TWO = {
  ["anna ast"] = { name = "Anna Ast", tier = 10, path = "j", total = 1600, notch = 1, t = now - 60, src = "guild" },
  ["berta senf"] = { name = "Berta Senf", tier = 4, path = "e", total = 60, notch = 0, t = now - 60, src = "friends" },
}
local function file(W)
  for _, f in ipairs(W.BM.frames) do if f.record and f.enemy then return f.record.file end end
end
local function open(W)
  W.ns:Fire("TOGGLE_UI"); W.tick(1); W.settle()
  W.ns.UI.ShowRecord(); W.tick(); W.settle()
  return file(W)
end
for _, code in ipairs({ "deDE", "enUS", "ruRU", "zhCN" }) do
  local W = J.world(code, { db = db(TWO) })
  local L = W.ns.L
  local F = open(W)
  local want = W.ns.F(L.RANKING_PLACE, { place = 2, count = 3 })
  check(code .. ": Akte nennt den Platz", F and F.place and F.place:IsVisible() and F.place.text._text == want, F and F.place and F.place.text._text)
  check(code .. ": als Tintenwort (rot, unterstrichen)", F and F.place.ul and F.place.ul:IsShown())
  check(code .. ": nicht abgeschnitten", F and not F.place.text:IsTruncated())
  check(code .. ": nicht ueber den Punkten", F and F.place:GetRight() <= F.nums:GetLeft(), F and (F.place:GetRight() .. " / " .. F.nums:GetLeft()))
  if F then F.place._scripts.OnClick(F.place); W.tick(); W.settle() end
  local K = W.ns.UI.Kit
  check(code .. ": Klick oeffnet die Rangliste", K.state.filter == "record" and K.state.rlist == "ranking")
  local n, first = W.errors()
  check(code .. ": keine Fehler", n == 0, first)
  -- alone: the word Ranking
  W = J.world(code, { db = db({}) })
  F = open(W)
  check(code .. ": allein: das Wort Rangliste", F and F.place:IsVisible() and F.place.text._text == L.VIEW_RANKING, F and F.place.text._text)
  -- not sharing: the word Ranking
  W = J.world(code, { db = db(TWO, false) })
  F = open(W)
  check(code .. ": Teilen aus: das Wort Rangliste", F and F.place:IsVisible() and F.place.text._text == L.VIEW_RANKING, F and F.place.text._text)
end
-- fixer E3: without Ranking.lua nothing leads to the ranking
do
  local W = J.world("deDE", { db = db(TWO), drop = { ["Ranking.lua"] = true } })
  local F = open(W)
  check("ohne Ranking.lua: keine Zeile zur Rangliste", F and not (F.place and F.place:IsVisible()))
  local rv
  for _, f in ipairs(W.BM.frames) do if f.items and f.items[1] and f.items[1].view == "ranking" then rv = f end end
  check("ohne Ranking.lua: kein Umschalter Rangliste", not (rv and rv:IsVisible()))
  local n, first = W.errors()
  check("ohne Ranking.lua: keine Fehler", n == 0, first)
end
J.done("fix190 akte platz")
