-- 1.10.0 announce (A2): the wanted version of the alarm. A target with a posted bounty (of others; with them the own
-- one) or, in a book, a call of others on the hit list gets its own head ("BOUNTY 130g", "OPEN SEASON") and a line of
-- its own that says who put how much on him, never cut; the line of before below it without the bounty at its end
-- (nothing twice); the coins before the alarm sound, the pulse in gold. It follows a bounty that comes or goes while it
-- stands. A pure hit list target without gold keeps its alarm of 1.9.0. All names are made up.
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_an1100.lua")
local check = X.check

local function sight(W, name, surname, token)
  token = token or "target"
  W.AM.AddEnemy(token, { name = name, surname = surname, guid = "Player-93-" .. name .. surname, level = 40, class = "ROGUE" })
  if token == "target" then W.AM.FireEvent("PLAYER_TARGET_CHANGED") else W.AM.FireEvent("NAME_PLATE_UNIT_ADDED", token) end
  W.tick()
end
local function shown(W) local p = W.popup(); return p and p:IsShown() and p or nil end
local function close(W) W.tick(20); W.settle() end
local function soundHas(W, part)
  for _, s in ipairs(W.BM.sounds) do if tostring(s):find(part, 1, true) then return true end end
  return false
end

for _, code in ipairs({ "deDE", "enUS" }) do
  local W = X.world(code)
  local ns, L, F = W.ns, W.L, W.F
  -- (1) own book plus a bounty of Anna: head with the gold, the line of its own, the old line without the bounty
  local key = W.kill("Grimm", "Bart")
  W.bounty(key, "Anna", 50)
  W.tick(70); W.settle()
  W.BM.sounds = {}
  sight(W, "Grimm", "Bart")
  local p = shown(W)
  check(code .. ": Alarm", p ~= nil)
  check(code .. ": Kopf KOPFGELD 50g", p and p.title._text == F(L.AN_ALERT_TITLE_BOUNTY, { gold = W.gold(50) }), p and p.title._text)
  local one = F(L.AN_ALERT_ONE, { name = "Anna", gold = W.gold(50) })
  check(code .. ": eigene Zeile: Anna hat 50g auf ihn ausgesetzt", p and p.wanted:IsShown() and p.wanted._text == one and not p.wanted.cut,
    p and p.wanted._text)
  local old = F(L.ALERT_BOUNTY_BY, { gold = W.gold(50), name = "Anna" })
  check(code .. ": nichts doppelt (kein Zusatz am Zeilenende)", p and not tostring(p.line._text):find(old, 1, true), p and p.line._text)
  check(code .. ": alte Zeile darunter (Taten)", p and tostring(p.line._text):find(F(L.ALERT_LINE_KILLED, { times = ns.Look.Times(1) }), 1, true) ~= nil,
    p and p.line._text)
  check(code .. ": Muenzen vor dem Alarmton", soundHas(W, "muenzen_1"))
  W.tick(1)
  check(code .. ": danach der Alarmton", soundHas(W, "warnung") or soundHas(W, "kit:") or soundHas(W, "_3.ogg"), table.concat(W.BM.sounds, ","))
  close(W)
  -- (2) several and the own one: "Anna, Bert +1 haben ..., du 20g"; head: all of it
  W.bounty(key, "Bert", 30)
  W.bounty(key, "Cora", 10)
  ns.Guild.SetBounty(key, 20)
  W.tick(100)
  sight(W, "Grimm", "Bart", "nameplate1")
  p = shown(W)
  local many = F(L.AN_ALERT_WITH_YOU, { text = F(L.AN_ALERT_MANY, { names = F(L.NAMES_PLUS, { name = "Anna, Bert", count = 1 }), gold = W.gold(90) }),
    gold = W.gold(20) })
  check(code .. ": mehrere und eigenes", p and p.wanted._text == many, p and p.wanted._text)
  check(code .. ": Kopf: alles zusammen", p and p.title._text == F(L.AN_ALERT_TITLE_BOUNTY, { gold = W.gold(110) }), p and p.title._text)
  -- (3) the bounties go while it stands: back to the plain alarm
  for _, who in ipairs({ "Anna", "Bert", "Cora" }) do
    W.gmsg(W.P.EncodeBounty(key, who .. " Wurst", 0, _G.time()), who .. " Wurst-Forever")
  end
  ns.Guild.SetBounty(key, 0)
  W.tick(1)
  check(code .. ": Kopfgeld weg: Kopf wie immer", p and p.title._text ~= F(L.AN_ALERT_TITLE_BOUNTY, { gold = W.gold(110) })
    and not p.wanted:IsShown(), p and p.title._text)
  close(W)

  -- (4) only the own bounty on an own book target: "Du hast 40g auf ihn ausgesetzt"
  local k2 = W.kill("Rot", "Bart")
  ns.Guild.SetBounty(k2, 40)
  W.tick(1)
  sight(W, "Rot", "Bart", "nameplate2")
  p = shown(W)
  check(code .. ": nur eigenes: Du hast", p and p.wanted._text == F(L.AN_ALERT_YOU, { gold = W.gold(40) }), p and p.wanted._text)
  close(W)

  -- (5) known only by a bounty: head with the gold, the line names it, below only the level
  W.bounty("Kalt-Herz", "Anna", 80)
  W.tick(70); W.settle()
  sight(W, "Kalt", "Herz", "nameplate3")
  p = shown(W)
  check(code .. ": Nur-Kopfgeld-Ziel: Kopf", p and p.title._text == F(L.AN_ALERT_TITLE_BOUNTY, { gold = W.gold(80) }), p and p.title._text)
  check(code .. ": Nur-Kopfgeld-Ziel: Satz", p and p.wanted._text == F(L.AN_ALERT_ONE, { name = "Anna", gold = W.gold(80) }), p and p.wanted._text)
  close(W)

  -- (6) own book plus a call of Bert without gold: OPEN SEASON / ZUR JAGD, the call in its own line
  local k3 = W.kill("Jagd", "Bart")
  W.hunt(k3, "Bert", "Gankt am Hafen")
  W.tick(70); W.settle()
  sight(W, "Jagd", "Bart", "nameplate4")
  p = shown(W)
  check(code .. ": Jagd im eigenen Buch: Kopf", p and p.title._text == L.AN_ALERT_TITLE_HUNT, p and p.title._text)
  check(code .. ": Jagd: Satz mit Grund", p and p.wanted._text == F(L.AN_ALERT_HUNT, { name = "Bert", reason = "Gankt am Hafen" }), p and p.wanted._text)
  close(W)

  -- (7) a pure hit list target without gold: the alarm of 1.9.0 (its head, its line with who and why)
  W.hunt("Frei-Ziel", "Bert", "x")
  W.tick(70); W.settle()
  ns:Fire("GUILD_ENEMY_SPOTTED", "Frei-Ziel", nil, "other", "hunt"); W.tick()
  p = shown(W)
  check(code .. ": reine Abschussliste: Kopf wie 1.9.0", p and p.title._text == L.ALERT_TITLE_HUNT and not p.wanted:IsShown(), p and p.title._text)
  close(W)

  -- (8) the victim alarm keeps its calm look; the sample of the placing mode stays the plain sample
  check(code .. ": Probe im Platzier-Modus ohne Fassung", ns.Alert.ShowSample() and not W.popup().wanted:IsShown())
  ns.Alert.EndSample()
  local n, e = W.errs()
  check(code .. ": keine Fehler", n == 0, e)
end

X.done("an1100 steckbrief")
