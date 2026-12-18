-- 1.10.0 announce (P7 of the orchestrator's notes): three packages wrap the same doors of the notice (Extras.PlainMode,
-- Extras.ShowPayday). In every order of the notices board (announce), "Bounty due" (debts), "Bounty cashed" (1.9.0)
-- and a plain slip, with an alarm in between and a notice without a queue pushing one away within two seconds, the slip
-- ends clean: height, buttons, flags (board, debt, payday) belong to the notice on the screen only. All names made up.
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_an1100.lua")
local check = X.check

local function perms(t)
  local out = {}
  local function go(a, n)
    if n == 0 then local c = {}; for i = 1, #a do c[i] = a[i] end; out[#out + 1] = c; return end
    for i = 1, n do a[i], a[n] = a[n], a[i]; go(a, n - 1); a[i], a[n] = a[n], a[i] end
  end
  go(t, #t)
  return out
end

local W = X.world("deDE")
local ns, Xt = W.ns, W.ns.Extras
local function shown(b) return b ~= nil and b.IsShown ~= nil and b:IsShown() end
local SHOW = {
  board = function() Xt.Board({ board = true, kicker = "Kopfgeld", big = "50g", gold = true, line = "Anna setzt 50g aus",
    info = "Stufe 40", adopt = function() end, bid = function() end }) end,
  due = function() if Xt.Debt then Xt.Debt({ kind = "due", kicker = "Fällig", sum = "50g", line = "Du schuldest Anna 50g",
    small = "klein", button = { "Bezahlt", function() end } }) end end,
  payday = function() Xt.Payday({ sum = "50g", line = "von Anna", say = function() return true end }) end,
  slip = function() Xt.Slip("Zettel", "Grimm Bart", nil, "eine Zeile") end,
}
-- what must be true while kind stands
local function clean(kind, tag)
  local b = W.banner()
  check(tag .. ": steht", shown(b), kind)
  if not shown(b) then return end
  local tall = kind ~= "slip"
  check(tag .. ": Hoehe", b:GetHeight() == (tall and Xt.PAY_H or 64), b:GetHeight())
  check(tag .. ": Knoepfe des Aushangs nur beim Aushang",
    (shown(b.dnBoardAdopt) and shown(b.dnBoardBid)) == (kind == "board") and (kind == "board" or not shown(b.dnBoardInfo)))
  check(tag .. ": Knopf von Zahltag/Faellig nur dort", shown(b.dnSay) == (kind == "due" or kind == "payday"), tostring(shown(b.dnSay)))
  check(tag .. ": Merker", (b.board == true) == (kind == "board") and (b.debt ~= nil) == (kind == "due"),
    tostring(b.board) .. "/" .. tostring(b.debt) .. "/" .. tostring(b.payday))
end

local n = 0
for _, order in ipairs(perms({ "board", "due", "payday" })) do
  order[#order + 1] = "slip"
  for i, kind in ipairs(order) do
    SHOW[kind]()
    W.tick(0.5)
    clean(kind, table.concat(order, ">") .. " #" .. i)
    -- an alarm in between (the popup comes, the notice makes room) and the slip runs out
    if i == 2 then
      local key = W.kill("Alarm" .. n, "Ziel")
      W.AM.AddEnemy("target", { name = "Alarm" .. n, surname = "Ziel", guid = "Player-93-A" .. n, level = 40, class = "ROGUE" })
      W.AM.FireEvent("PLAYER_TARGET_CHANGED"); W.tick(0.2)
      clean(kind, table.concat(order, ">") .. " #" .. i .. " mit Alarm")
      n = n + 1
    end
    W.settle()
  end
end

-- pushed away within two seconds by a notice without a queue (a revenge): the board comes back with its buttons
local key = W.kill("Rache", "Ziel")
SHOW.board(); W.tick(0.5)
ns:Fire("REVENGE", key); W.tick(0.5)
local b = W.banner()
check("Rache drueckt weg: Rache steht, ohne Knoepfe des Aushangs", shown(b) and b.board ~= true and not shown(b.dnBoardBid))
W.BM.Advance(6); W.BM.FinishAnims(); W.tick(1)
clean("board", "nach der Rache wieder da")
W.settle()
local m, e = W.errs()
check("keine Fehler", m == 0, e)
X.done("an1100 zettelfolge")
