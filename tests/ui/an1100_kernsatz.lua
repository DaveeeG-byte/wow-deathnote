-- 1.10.0 announce (fix O4 of the hunt): the core sentences are never cut, in all 21 languages, in the worst case
-- (posters with 12 letters, five-digit gold, three posters and your own, a long target): the line of the wanted alarm
-- ("Anna has put 50g on him"), the sentence of the board notice and its second line, the notice for several. Measured
-- with the width estimate of the proof tests (wide end of the real fonts). All names are made up.
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_an1100.lua")
local check = X.check

local POSTERS = { "Wunibaldwart", "Bartholomaeu", "Kunigundaleo" }
local TARGET, FIRST, LAST = "Wilmwardwulf-Mummelwammer", "Wilmwardwulf", "Mummelwammer"
for _, code in ipairs(X.K.CODES) do
  -- the alarm
  local W = X.world(code)
  local ns = W.ns
  local key = W.kill(FIRST, LAST)
  for i, who in ipairs(POSTERS) do W.bounty(key, who, 99999 - (i - 1) * 11111) end
  ns.Guild.SetBounty(key, 66666)
  W.tick(70); W.settle()
  W.AM.AddEnemy("target", { name = FIRST, surname = LAST, guid = "Player-93-" .. FIRST .. LAST, level = 60, class = "ROGUE" })
  W.AM.FireEvent("PLAYER_TARGET_CHANGED"); W.tick()
  local p = W.popup()
  check(code .. ": Alarm steht", p and p:IsShown())
  check(code .. ": Kernsatz im Alarm nicht abgeschnitten", p and p.wanted:IsShown() and p.wanted.cut ~= true, p and p.wanted._text)
  check(code .. ": Kopf nicht abgeschnitten", p and p.title.cut ~= true, p and p.title._text)
  check(code .. ": alte Zeile nicht abgeschnitten (oder weicht)", p and (not p.line:IsShown() or p.line.cut ~= true), p and p.line._text)
  -- the board: one big bounty on the long target by a long poster, others on him too
  local W2 = X.world(code)
  W2.bounty(TARGET, POSTERS[2], 120)
  W2.tick(10); W2.settle(); W2.tick(1900)
  W2.bounty(TARGET, POSTERS[1], 99999)
  W2.tick(70)
  local b = W2.board()
  check(code .. ": Aushang steht", b ~= nil)
  check(code .. ": Kernsatz im Aushang nicht abgeschnitten", b and b.line.cut ~= true, b and b.line._text)
  check(code .. ": zweite Zeile nicht abgeschnitten", b and (not b.dnBoardInfo:IsShown() or b.dnBoardInfo.cut ~= true), b and b.dnBoardInfo._text)
  W2.settle()
  -- the notice for several: the biggest one names the long target and poster
  local W3 = X.world(code, { early = true })
  W3.bounty(TARGET, POSTERS[1], 99999)
  W3.bounty("Kalt-Herz", POSTERS[2], 88888)
  W3.bounty("Rot-Zahn", POSTERS[3], 77777)
  W3.tick(60)
  local c = W3.board()
  check(code .. ": Welle steht", c ~= nil)
  check(code .. ": Welle: Satz nicht abgeschnitten", c and c.line.cut ~= true, c and c.line._text)
  check(code .. ": Welle: Hoechstes nicht abgeschnitten", c and (not c.dnBoardInfo:IsShown() or c.dnBoardInfo.cut ~= true), c and c.dnBoardInfo._text)
  local n, e = W.errs()
  check(code .. ": keine Fehler", n == 0, e)
end
X.done("an1100 kernsatz")
