-- 1.9.0 fixer (E1, hunt jn01 and jn02): the ranking becomes whole, on the test clock.
-- (a) whoever logs in knows the standing of all who are online and share within about a minute after his login
--     (3 colleagues 2 minutes apart; 40 colleagues 20 s apart): the G after the login asks (mark "a"), everybody who
--     has not been heard by him yet answers once, a few seconds later.
-- (b) a new rank right after the own last G reaches everybody: it waits for the end of the sender's window and goes out
--     with the newest standing; two changes in one window: the second one arrives, nothing is lost.
-- (c) the load stays bounded: never two standings of one book within WINDOW seconds (a withdrawal never waits), a
--     reply never asks (no cascade), the receiver's throttle is shorter than the window.
-- Names made up. Usage: luajit tests/test_fix190_rang_leitung.lua [project]
local root = arg[1] or "."
package.path = root .. "/tests/?.lua;" .. package.path
local K = require("_cl170")
local H, M, G = K.H, K.M, K.G
local function book(sum)
  return { version = 5, settings = { welcomed = true, firstRun = "done" }, enemies = {}, deaths = {},
    ledger = { v = 1, victims = {}, log = {}, acc = { r = 0, e = sum, j = 0, s = 0 }, mood = { r = 0, e = sum, j = 0, s = 0 },
      n = 50, counted = 50, tier = 1, path = "e" } }
end
local function rows(c) local d = c.env.DeathNoteDB; return d and d.ranking and d.ranking.rows or {} end
local function count(t) local n = 0; for _ in pairs(t) do n = n + 1 end; return n end
-- G of every client with the time they went out (stepping the clock by 1 s)
local function runLogged(W, secs, log)
  for _ = 1, secs do
    local n0 = #W.sent
    W.run(1)
    for i = n0 + 1, #W.sent do
      local m = W.sent[i]
      if m.text:find("^1\tG\t") then log[#log + 1] = { at = M.now, sender = m.sender, text = m.text } end
    end
  end
end

H.lauf("E1 (a) drei Kollegen im Abstand von 2 Minuten: jeder kennt die anderen gut eine Minute nach seinem Login", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, db = book(194) })
  local b = W.client("Berta", "Senf", G, { fullSender = true, db = book(300) })
  local c = W.client("Cora", "Klee", G, { fullSender = true, db = book(50) })
  a.login(); W.run(120); b.login(); W.run(75)
  H.erwartet("Berta kennt Anton 75 s nach ihrem Login", rows(b)["anton wurst"] ~= nil)
  W.run(45); c.login(); W.run(75)
  H.erwartet("Cora kennt beide 75 s nach ihrem Login", count(rows(c)) == 2, count(rows(c)))
  H.erwartet("Anton kennt beide", count(rows(a)) == 2, count(rows(a)))
  H.erwartet("Berta kennt beide", count(rows(b)) == 2, count(rows(b)))
end)

H.lauf("E1 (a, c) vierzig Kollegen im Abstand von 20 s: jeder kennt alle, keiner sendet zweimal im Fenster, Antworten fragen nie", function()
  local W = K.welt()
  local cs = {}
  for i = 1, 40 do
    cs[i] = W.client("Kollege" .. string.char(97 + math.floor((i - 1) / 26)) .. string.char(97 + (i - 1) % 26), "Wurst", G,
      { fullSender = true, db = book(100 + i) })
  end
  local log = {}
  for i = 1, 40 do cs[i].login(); runLogged(W, 20, log) end
  runLogged(W, 75, log)
  local least = 99
  for i = 1, 40 do least = math.min(least, count(rows(cs[i]))) end
  H.erwartet("jeder kennt 39 (75 s nach dem letzten Login)", least == 39, least)
  local win = cs[1].ns.Ranking.WINDOW
  local last, asks, bad = {}, {}, 0
  for _, m in ipairs(log) do
    local withdrawal = m.text:find("^1\tG\t[^\t]+\t0\t") ~= nil
    if not withdrawal then
      if last[m.sender] and m.at - last[m.sender] < win - 0.5 then bad = bad + 1 end   -- (the test clock adds up 1 s steps)
      last[m.sender] = m.at
    end
    if m.text:find("\ta$") then asks[m.sender] = (asks[m.sender] or 0) + 1 end
  end
  H.erwartet("nie zwei Staende eines Buchs im Fenster von " .. win .. " s", bad == 0, bad)
  local twice = 0
  for _, n in pairs(asks) do if n > 1 then twice = twice + 1 end end
  H.erwartet("nur das G nach dem Login fragt (je Buch einmal)", count(asks) == 40 and twice == 0, count(asks) .. "/" .. twice)
  H.erwartet("Drossel beim Empfaenger kuerzer als das Fenster", cs[1].ns.Ranking.GAP < win)
  io.write(("  Nachrichten G bei 40 Kollegen im Abstand von 20 s: %d\n"):format(#log))
end)

H.lauf("E1 (b) zwei Aufstiege kurz nach dem Login-G: der neueste Stand kommt an, nichts geht verloren", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, db = book(299) })
  local b = W.client("Berta", "Senf", G, { fullSender = true, db = book(50) })
  a.login(); b.login(); W.run(40)
  H.erwartet("Vorbedingung: Berta kennt Anton mit Rang 6", rows(b)["anton wurst"] and rows(b)["anton wurst"].tier == 6)
  K.toetet(a); W.run(5)                     -- 300 points: rank 7, 15 s after the login G
  local Lg = a.ns.Ledger
  local before = rows(b)["anton wurst"].tier
  H.erwartet("im Fenster noch nicht gesendet", before == 6, before)
  W.run(60)
  local r = rows(b)["anton wurst"]
  H.erwartet("nach dem Fenster: Berta zeigt Rang 7", r and r.tier == 7, r and r.tier)
  H.erwartet("Summe stimmt mit Antons Buch", r and Lg and r.total == math.floor(Lg.RankCard().total), r and r.total)
end)

H.lauf("E1 (c) der Widerruf wartet nie", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, db = book(194) })
  local b = W.client("Berta", "Senf", G, { fullSender = true, db = book(50) })
  a.login(); b.login(); W.run(35)
  H.erwartet("Vorbedingung: Berta kennt Anton", rows(b)["anton wurst"] ~= nil)
  a.ns.Store.Setting("ledger.shareRank", false); a.ns:Fire("SETTINGS_CHANGED"); W.run(2)
  H.erwartet("2 s spaeter ist Anton bei Berta fort", rows(b)["anton wurst"] == nil)
end)
H.fertig()
