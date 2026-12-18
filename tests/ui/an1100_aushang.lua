-- 1.10.0 announce (A1): the notice board. A new bounty or hit list call of a guildmate pops up once as a notice; a
-- repeat in a sync, a lowered bounty, an own char, a muted friend, a hidden or pardoned target never; a raised bounty
-- counts; what the book reported stays reported after /reload (saved, with a cap and expiry); a wave becomes one notice;
-- at most one per 60 s; never in combat or inside (it waits); off: one chat line. All names are made up.
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_an1100.lua")
local check = X.check

for _, code in ipairs({ "deDE", "enUS" }) do
  -- (1) one new bounty: one notice with the clear sentence, the gold large, the two buttons
  do
    local W = X.world(code)
    local ns, L, F = W.ns, W.L, W.F
    W.bounty("Grimm-Bart", "Anna", 50)
    check(code .. ": noch nicht sofort (sammelt kurz)", #W.boards == 0)
    W.tick(5)
    check(code .. ": eine Meldung", #W.boards == 1, #W.boards)
    local b = W.board()
    check(code .. ": Meldung steht", b ~= nil)
    check(code .. ": Kopfwort KOPFGELD", b and b.kicker._text == W.spaced(L.AN_KICKER_BOUNTY), b and b.kicker._text)
    check(code .. ": Summe gross", b and b.name._text == W.gold(50), b and b.name._text)
    local want = F(L.AN_POST, { name = "Anna", gold = W.gold(50), target = "Grimm Bart" })
    check(code .. ": der klare Satz", b and b.line._text == want, b and b.line._text)
    check(code .. ": Knopf Ins eigene Buch", b and b.dnBoardAdopt and b.dnBoardAdopt:IsShown())
    check(code .. ": Knopf Mitbieten", b and b.dnBoardBid and b.dnBoardBid:IsShown() and b.dnBoardBid.text._text == L.AN_ACT_BID)
    W.settle()
    -- the same message again (a sync): nothing
    W.bounty("Grimm-Bart", "Anna", 50, W.ns.Bounty and nil)
    W.tick(70)
    check(code .. ": Wiederholung: keine zweite Meldung", #W.boards == 1, #W.boards)
    -- lowered: nothing
    W.bounty("Grimm-Bart", "Anna", 30, _G.time() - 5)
    W.tick(70)
    check(code .. ": gesenkt: nichts", #W.boards == 1, #W.boards)
    -- raised within 30 min: kept quietly (1.10.0 fix L7), no notice
    W.bounty("Grimm-Bart", "Anna", 70, _G.time() - 3)
    W.tick(70)
    check(code .. ": Erhoehung binnen 30 min: still", #W.boards == 1, #W.boards)
    -- raised later: news ("raises it to 80g")
    W.tick(1800)
    W.bounty("Grimm-Bart", "Anna", 80, _G.time() - 2)
    W.tick(70)
    check(code .. ": erhoeht: neue Meldung", #W.boards == 2, #W.boards)
    W.settle()
    local s = W.boards[2]
    local raise = F(L.AN_RAISE, { name = "Anna", gold = W.gold(80), target = "Grimm Bart" })
    check(code .. ": erhoeht: Satz", s and (s.line == raise or (type(s.line) == "table" and s.line[2] == raise)), s and tostring(s.line))
    -- another poster on the same target: "now 130g in all"
    W.bounty("Grimm-Bart", "Bert", 50)
    W.tick(70)
    local t = W.boards[3]
    local total = F(L.AN_TOTAL, { text = F(L.AN_POST, { name = "Bert", gold = W.gold(50), target = "Grimm Bart" }), gold = W.gold(130) })
    check(code .. ": zweiter Auslober: jetzt gesamt", t and type(t.line) == "table" and t.line[1] == total, t and tostring(t.line and t.line[1]))
    local n, e = W.errs()
    check(code .. ": (1) keine Fehler", n == 0, e)
  end

  -- (2) the memory: after /reload (the saved data kept) the same bounty heard again is no news; a raise is
  do
    local W = X.world(code)
    W.bounty("Kalt-Herz", "Anna", 40)
    W.tick(5)
    check(code .. ": vor dem Neuladen gemeldet", #W.boards == 1)
    W.settle()
    local db = _G.DeathNoteDB
    check(code .. ": gemerkt", db.announce and db.announce.seen and next(db.announce.seen) ~= nil)
    -- after /reload "Empty guild book" (no end of a bounty: the next answer brings it back), then the same bounty
    -- again: the memory says it was reported (1.10.0 fix L4: emptying is no end, taking back is)
    local W2 = X.world(code, { db = db })
    W2.ns.Guild.Clear()
    W2.bounty("Kalt-Herz", "Anna", 40)
    W2.tick(70)
    check(code .. ": nach /reload: keine zweite Meldung", #W2.boards == 0, #W2.boards)
    W2.tick(1800)
    W2.bounty("Kalt-Herz", "Anna", 60, _G.time() - 1)
    W2.tick(70)
    check(code .. ": nach /reload: Erhoehung kommt", #W2.boards == 1, #W2.boards)
    -- expiry and cap: a record older than the days is dropped when the book loads
    local seen = db.announce.seen
    seen["Bx-y\0zz"] = { g = 5, t = _G.time() - 40 * 86400 }
    seen["kaputt"] = "x"
    W2.ns.Notice.Sanitize(seen)
    check(code .. ": Verfall und Saeuberung", seen["Bx-y\0zz"] == nil and seen["kaputt"] == nil)
    for i = 1, 400 do seen["B" .. i .. "\0a"] = { g = 1, t = _G.time() - i } end
    W2.ns.Notice.Sanitize(seen)
    local c = 0
    for _ in pairs(seen) do c = c + 1 end
    check(code .. ": Deckel", c <= W2.ns.Notice.SEEN_MAX, c)
  end

  -- (3) a wave (logging in, a sync): one notice for all; then at most one per 60 s
  do
    local W = X.world(code, { early = true })
    local L, F = W.L, W.F
    W.bounty("Eins-Ziel", "Anna", 100)
    W.bounty("Zwei-Ziel", "Bert", 80)
    W.bounty("Drei-Ziel", "Cora", 60)
    W.tick(20)
    check(code .. ": Anmeldewelle: noch nichts in der ruhigen Zeit", #W.boards == 0, #W.boards)
    W.tick(30)
    check(code .. ": Anmeldewelle: eine Meldung", #W.boards == 1, #W.boards)
    local s = W.boards[1]
    check(code .. ": Sammelmeldung", s and s.many and s.line == F(L.AN_SUM_BOUNTY, { count = 3, gold = W.gold(240) }), s and tostring(s.line))
    check(code .. ": Hoechstes", s and s.info == F(L.AN_SUM_TOP, { gold = W.gold(100), target = "Eins Ziel", name = "Anna" }), s and s.info)
    W.settle()
    -- the running game: a new one 10 s later waits for the gap of 60 s
    W.tick(10)
    W.bounty("Vier-Ziel", "Dora", 20)
    W.tick(10)
    check(code .. ": Drossel: noch keine zweite", #W.boards == 1, #W.boards)
    W.bounty("Fuenf-Ziel", "Emil", 30)
    W.tick(45)
    check(code .. ": Drossel: dann eine fuer beide", #W.boards == 2 and W.boards[2].many == true, #W.boards)
  end

  -- (4) never in combat, never inside: it waits and comes after
  do
    local W = X.world(code)
    W.BM.combat = true; W.AM.inCombat = true
    W.bounty("Kampf-Ziel", "Anna", 50)
    W.tick(70)
    check(code .. ": im Kampf: nichts", #W.boards == 0, #W.boards)
    W.BM.combat = false; W.AM.inCombat = false
    W.AM.FireEvent("PLAYER_REGEN_ENABLED"); W.tick(1)
    check(code .. ": nach dem Kampf: die Meldung", #W.boards == 1, #W.boards)
    W.settle()
    W.AM.instance = { true, "pvp" }
    W.bounty("Drin-Ziel", "Bert", 50)
    W.tick(70)
    check(code .. ": im Schlachtfeld: nichts", #W.boards == 1, #W.boards)
    W.AM.instance = { false, "none" }
    W.AM.FireEvent("PLAYER_ENTERING_WORLD"); W.tick(1)
    check(code .. ": draussen: die Meldung", #W.boards == 2, #W.boards)
  end

  -- (5) a call and a bounty of the same player on the same target in a short time: one notice
  do
    local W = X.world(code)
    local L, F = W.L, W.F
    W.hunt("Jagd-Ziel", "Anna", "Gankt am Hafen")
    W.tick(2)
    W.bounty("Jagd-Ziel", "Anna", 50)
    W.tick(10)
    check(code .. ": Aufruf und Kopfgeld: eine Meldung", #W.boards == 1, #W.boards)
    local s = W.boards[1]
    check(code .. ": beides in einem Satz", s and s.line == F(L.AN_HUNT_POST, { name = "Anna", target = "Jagd Ziel", gold = W.gold(50) }),
      s and tostring(s.line))
    check(code .. ": keine Chatzeile der Abschussliste dazu", not W.chatHas(F(L.BANNER_NEW_HUNTS, { count = 1 })) and not W.chatHas("Gankt am Hafen"))
    -- a call alone: the hit list's word
    W.settle()
    W.tick(70)
    W.hunt("Nur-Jagd", "Bert", "x")
    W.tick(10)
    local h = W.boards[2]
    check(code .. ": nur Aufruf: Kopfwort der Abschussliste", h and h.kicker == L.AN_KICKER_HUNT and h.big == "Nur Jagd", h and h.kicker)
  end

  -- (6) the switch off: no notice, one quiet chat line for the bounty; the hit list keeps its line of 1.2.0
  do
    local W = X.world(code)
    local L, F = W.L, W.F
    W.ns.Store.Setting("alert.board", false)
    W.bounty("Still-Ziel", "Anna", 50)
    W.tick(10)
    check(code .. ": aus: keine Meldung", #W.boards == 0 and W.board() == nil)
    check(code .. ": aus: eine Chatzeile", W.chatCount(F(L.AN_POST, { name = "Anna", gold = W.gold(50), target = "Still Ziel" })) == 1)
    W.hunt("Still-Jagd", "Bert", "Grund eins")
    W.tick(10)
    check(code .. ": aus: Chatzeile der Abschussliste wie bisher", W.chatHas("Grund eins"))
  end

  -- (7) never: an own char as the poster, a muted friend, a target hidden for me, a pardoned one, a guildmate
  do
    local W = X.world(code)
    local ns = W.ns
    local db = ns.Store.DB()
    db.friends = db.friends or {}
    db.friends.mine = db.friends.mine or {}
    db.friends.mine["Zweit Wurst"] = true
    W.bounty("Eigen-Ziel", "Zweit", 50)
    ns.Guild.HideHunt("Versteckt-Ziel", true)
    W.bounty("Versteckt-Ziel", "Anna", 50)
    local k = ns.Store.AddManual("Gnade", "Ziel")
    ns.Store.Get(k).status = "pardoned"
    W.bounty("Gnade-Ziel", "Bert", 50)
    W.tick(70)
    check(code .. ": eigene Chars, ausgeblendet, begnadigt: nichts", #W.boards == 0, #W.boards)
    local n, e = W.errs()
    check(code .. ": (7) keine Fehler", n == 0, e)
  end

  -- (8) the click opens Bounties > Posted with the target; the buttons do what they say
  do
    local W = X.world(code)
    local ns = W.ns
    W.bounty("Klick-Ziel", "Anna", 50)
    W.tick(5)
    local b = W.board()
    local posted
    local BU = ns.BountyUI
    local open = BU.OpenPost
    BU.OpenPost = function(key) posted = key end
    b.dnBoardBid._scripts.OnClick(b.dnBoardBid, "LeftButton")
    check(code .. ": Mitbieten oeffnet das Blatt mit dem Ziel", posted == "Klick-Ziel", posted)
    BU.OpenPost = open
    b.dnBoardAdopt._scripts.OnClick(b.dnBoardAdopt, "LeftButton")
    check(code .. ": Ins eigene Buch", ns.Store.Get("Klick-Ziel") ~= nil)
    b._scripts.OnMouseUp(b, "LeftButton")
    W.tick(1)
    check(code .. ": Klick: Kopfgeld > Ausgelobt mit dem Ziel", BU.view == "posted" and BU.sel == "Klick-Ziel", tostring(BU.view) .. "/" .. tostring(BU.sel))
    local n, e = W.errs()
    check(code .. ": (8) keine Fehler", n == 0, e)
  end
end

-- (9) P8 of the orchestrator's notes: one bounty at second 39 after logging in, one at second 41: one notice
do
  local W = X.world("deDE", { early = true })
  W.tick(39 - 0.4)
  W.bounty("Neun-Eins", "Anna", 50)
  W.tick(2)
  W.bounty("Neun-Zwei", "Bert", 60)
  W.tick(10)
  check("39 s und 41 s nach dem Anmelden: eine Meldung", #W.boards == 1 and W.boards[1].many == true, #W.boards)
  W.settle(); W.tick(70)
  check("39/41: keine zweite danach", #W.boards == 1, #W.boards)
end

-- (10) P9: two bidders raising in turn every 10 s for three minutes: at most one notice per 60 s
do
  local W = X.world("deDE")
  local t0 = W.BM.now
  local times = {}
  local orig = W.ns.Extras.Board
  W.ns.Extras.Board = function(spec) times[#times + 1] = W.BM.now; return orig(spec) end
  local g = 10
  for i = 1, 18 do
    g = g + 10
    W.bounty("Ping-Pong", i % 2 == 1 and "Anna" or "Bert", g, _G.time() - 1)
    W.tick(9.8)
    W.settle()
  end
  W.tick(70); W.settle()
  local ok = #times >= 2
  for i = 2, #times do if times[i] - times[i - 1] < 60 then ok = false end end
  check("Ping-Pong: mehrere Meldungen, nie zwei binnen 60 s", ok, #times)
  local mins = (W.BM.now - t0) / 60
  check("Ping-Pong: hoechstens eine je Minute", #times <= math.floor(mins) + 1, #times .. " in " .. mins)
end

-- (11) after the pictures: a call and a big bounty on a long name: the sentence is never cut (two lines), the second
-- line gives way
for _, code in ipairs({ "deDE", "enUS", "ptBR" }) do
  local W = X.world(code)
  W.bounty("Wilmwardwulf-Mummelwammerling", "Liora", 120)
  W.tick(10); W.settle(); W.tick(70)
  local before = #W.boards
  W.hunt("Wilmwardwulf-Mummelwammerling", "Bartholomaeus", "Gankt seit Tagen am Hafen")
  W.bounty("Wilmwardwulf-Mummelwammerling", "Bartholomaeus", 99999)
  W.tick(10)
  check(code .. ": eine Meldung fuer Aufruf und Kopfgeld", #W.boards == before + 1 and not W.boards[#W.boards].many)
  local b = W.board()
  check(code .. ": langer Satz steht", b ~= nil)
  check(code .. ": langer Satz nicht abgeschnitten", b and not b.line.cut, b and b.line._text)
  check(code .. ": zweite Zeile macht Platz", b and not (b.line._maxl == 2 and b.dnBoardInfo:IsShown()))
end

-- (12) fix L4 for calls: called off, later called again by the same player: news again (and the emptied guild book
-- keeps its call off: no window either)
do
  local W = X.world("deDE")
  W.hunt("Ab-Ruf", "Anna", "eins")
  W.tick(10); W.settle()
  check("Aufruf: gemeldet", #W.boards == 1, #W.boards)
  W.gmsg(W.P.EncodeCallOff("Ab-Ruf", "Anna Wurst"), "Anna Wurst-Forever"); W.tick(1)
  W.tick(3600); W.settle()
  W.hunt("Ab-Ruf", "Anna", "zwei", _G.time() - 5)
  W.tick(70); W.settle()
  check("abgeblasen und neu aufgerufen: wieder gemeldet", #W.boards == 2, #W.boards)
end

X.done("an1100 aushang")
