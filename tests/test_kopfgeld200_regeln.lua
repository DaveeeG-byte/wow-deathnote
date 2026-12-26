-- Most Wanted, bounty: every rule at the receiver, each with a forged message, and the rules before posting.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local T = require("_kopf200")
local M, test, eq, ok, no, KEY = T.M, T.test, T.eq, T.ok, T.no, T.KEY
local B, W1 = "Berta Senf", "Anton Wurst"

test("B: only a running bounty with whole gold by somebody else, in time", function()
  local W = T.welt(); local c = W.neu("Cora", "Klee")
  local t = time()
  local function rein(from, f, why)
    T.falsch(from, "B", f)
    no(c.B.Has(KEY), why)
    if why then eq(T.gruende(c, "B." .. why), 1, why) end
  end
  rein("Selbst Lob", { "Selbst-Lob", 50, t }, "self")     -- (not Taeter Lamm: whoever speaks on my side leaves the list)
  rein(B, { KEY, 50, t + 700 }, "future")
  rein(B, { KEY, 50, t - 7 * T.DAY }, "old")
  rein(B, { KEY, 0, t }, "gold"); c.B.Counters()
  rein("Cora Klee", { KEY, 50, t })                      -- the own name comes back: the channel drops it, else "echo"
  local r, why = c.B.Receive("B", "Cora Klee-Forever", { key = KEY, g = 50, t = t }, { level = 60 }); no(r); eq(why, "echo")
  r, why = c.B.Receive("B", "Berta", { key = KEY, g = 50, t = t }, { level = 60 }); eq(why, "sender")
  c.R.Mute("Dora Stumm", "test"); T.falsch("Dora Stumm", "B", { KEY, 50, t }); eq(T.gruende(c, "B.muted"), 1)
  T.falsch(B, "B", { KEY, 50, t }); ok(c.B.Has(KEY))
  T.falsch(B, "B", { KEY, 40, t }); eq((c.B.Total(KEY)), 50); eq(T.gruende(c, "B.lower"), 1)
  T.falsch(B, "B", { KEY, 70, t }); eq((c.B.Total(KEY)), 70, "raised")
  T.falsch(B, "B", { KEY, 99, t - 100 }); eq((c.B.Total(KEY)), 70, "an older posting changes nothing")
  c.R.Mute(B, "test"); no(c.B.Has(KEY), "a muted poster is not shown")
end)

test("B: gold up to the limit of 1.10.0, not a coin more", function()
  local W = T.welt(); local c = W.neu("Cora", "Klee")
  T.falsch(B, "B", { KEY, 100000, time() }); no(c.B.Has(KEY)); eq(T.gruende(c, "B.gold"), 1)
  T.falsch(B, "B", { KEY, 99999, time() }); eq((c.B.Total(KEY)), 99999)
end)

test("B: held while he is not most wanted here, shown from then on, gone after 7 days", function()
  local W = T.welt(); local c = W.neu("Cora", "Klee", { plain = true })
  T.falsch(B, "B", { KEY, 50, time() })
  no(c.B.Has(KEY)); eq(#c.B.Rows(KEY), 0); eq((c.B.Total(KEY)), 0)
  T.wanted(c, KEY, 5); eq(c.R.Tier(KEY), 1); no(c.B.Has(KEY), "wanted is not enough")
  local n = T.zahl(c, "REALM_BOUNTY_CHANGED")
  T.wanted(c, KEY, 10); eq(c.R.Tier(KEY), 2); ok(c.B.Has(KEY)); ok(T.zahl(c, "REALM_BOUNTY_CHANGED") > n)
  T.tage(6.9); ok(c.B.Has(KEY)); T.tage(0.2); no(c.B.Has(KEY))
end)

test("B: the fourth running bounty of a poster is dropped; one taken back makes room", function()
  local W = T.welt(); local c = W.neu("Cora", "Klee")
  local t = time()
  for i = 1, 4 do T.falsch(B, "B", { "Ziel-Z" .. T.word(i), 50, t }) end
  eq(T.gruende(c, "B.cap"), 1)
  T.falsch(B, "b", { "Ziel-Z" .. T.word(1), t }); T.falsch(B, "B", { "Ziel-Z" .. T.word(5), 50, t })
  eq(T.gruende(c, "B.cap"), 1)
end)

test("b: only the poster ends his bounty, and it does not come back by a repeat", function()
  local W = T.welt(); local c = W.neu("Cora", "Klee")
  local t = time()
  T.falsch(B, "B", { KEY, 50, t })
  T.falsch("Emil Rot", "b", { KEY, t }); ok(c.B.Has(KEY))
  T.falsch(B, "b", { KEY, t - 5 }); ok(c.B.Has(KEY), "another posting")
  T.falsch(B, "b", { KEY, t }); no(c.B.Has(KEY))
  T.falsch(B, "B", { KEY, 50, t }); no(c.B.Has(KEY)); eq(T.gruende(c, "B.ended"), 1)
  M.Advance(5); T.falsch(B, "B", { KEY, 60, time() }); eq((c.B.Total(KEY)), 60, "posted anew")
end)

test("C: only for the poster, his bounty, a kill while it stood", function()
  local b, _, c = T.drei(50)
  local t0 = b.B.OwnList()[1].t
  M.Advance(1000)
  local function C(from, f) T.falsch(from, "C", f); return #b.B.Claims() end
  eq(C(W1, { B, KEY, time(), t0 + 1, 0 }), 0, "another posting"); eq(T.gruende(b, "C.none"), 1)
  eq(C(W1, { B, KEY, t0 - 61, t0, 0 }), 0, "before it"); eq(T.gruende(b, "C.none"), 2)
  eq(C(W1, { B, "Rabe-Schwarz", time(), t0, 0 }), 0); eq(C(W1, { "Dora Klee", KEY, time(), t0, 0 }), 0)
  eq(T.gruende(b, "C.other"), 1); eq(#c.B.Claims(), 0)
  eq(C(W1, { B, KEY, time() + 700, t0, 0 }), 0); eq(T.gruende(b, "C.future"), 1)
  eq(C("Taeter Lamm", { B, KEY, time(), t0, 0 }), 0); eq(T.gruende(b, "C.self"), 1)
  local q = T.net.of("Q"); eq(#q, 1, "one answer an hour to one player, none about a player he had no bounty on"); eq(q[1].fields[5], "3"); eq(q[1].to, W1)
  eq(C(W1, { B, KEY, time(), t0, 0 }), 1)
end)

test("C: a kill before the taking back counts, one after it does not; too old is too old", function()
  local b = T.drei(50)
  local t0 = b.B.OwnList()[1].t
  M.Advance(3600); local t = time(); M.Advance(100)
  ok(b.B.Withdraw(KEY)); no(b.B.Withdraw(KEY)); M.Advance(500)
  T.falsch(W1, "C", { B, KEY, time(), t0, 0 }); eq(#b.B.Claims(), 0)
  T.falsch(W1, "C", { B, KEY, t, t0, 0 }); eq(#b.B.Claims(), 1)
  T.tage(14.1); T.falsch("Emil Rot", "C", { B, KEY, t, t0, 0 }); eq(#b.B.Claims(), 1); eq(T.gruende(b, "C.old"), 1)
end)

test("the first kill wins, whenever its claim comes; declined: the next moves up; paid: the others are out", function()
  local b, a, c = T.drei(50)
  local t0 = b.B.OwnList()[1].t
  M.Advance(1000); local t = time()
  T.falsch("Emil Rot", "C", { B, KEY, t, t0, 0 }); local e = b.B.Claims()[1]; eq(e.state, "open")
  T.falsch(W1, "C", { B, KEY, t - 500, t0, 0 }); local w = b.B.Claims()[1]
  eq(w.state, "open"); eq(e.state, "later"); eq(#b.D.Owed(), 1, "one bounty, one debt")
  eq(b.B.Evidence(e).rivals, 1); no(b.B.Evidence(e).first); ok(b.B.Evidence(w).first)
  no(b.B.Decide(e, "open"))
  ok(b.B.Decide(w, "declined")); eq(e.state, "open")
  ok(b.B.Decide(w, "open")); eq(w.state, "open"); eq(e.state, "later")
  -- in a dispute the poster decides against the time
  ok(b.B.Decide(e, "paid", "hand")); eq(w.state, "gone"); no(b.B.Decide(w, "paid"))
  T.falsch("Frida Blau", "C", { B, KEY, t, t0, 0 }); eq(#b.B.Claims(), 2); eq(T.gruende(b, "C.taken"), 1)
  -- open again: both wait again
  ok(b.B.Decide(e, "open")); eq(w.state, "open"); eq(e.state, "later"); eq(e.how, nil)
end)

test("Q: only from the poster of my record; the shooter's own word stays", function()
  local b, a = T.drei(50)
  b.n.online = false   -- (only the forged ones speak)
  T.toetet(a)
  local x = a.B.Earned()[1]
  T.falsch("Emil Rot", "Q", { W1, KEY, x.t, x.b, 2, 50 }); eq(x.state, "sent", "another sender")
  T.falsch(B, "Q", { "Emil Rot", KEY, x.t, x.b, 2, 50 }); eq(x.state, "sent", "for somebody else")
  T.falsch(B, "Q", { W1, KEY, x.t, x.b, 2, 50 }); eq(x.state, "declined")
  T.falsch(B, "Q", { W1, KEY, x.t, x.b, 0, 50 }); eq(x.state, "open")
  T.falsch(B, "Q", { W1, KEY, x.t, x.b, 1, 50 }); eq(x.state, "reported")
  ok(a.B.ConfirmReceived(x)); no(a.B.ConfirmReceived(x)); T.falsch(B, "Q", { W1, KEY, x.t, x.b, 2, 50 }); eq(x.state, "paid")
end)

test("R and N: only for a bounty this client heard and that stood at the kill, never for oneself", function()
  local W = T.welt(); local c = W.neu("Cora", "Klee")
  local t0 = time()
  T.falsch(W1, "R", { B, KEY, t0, t0, 50, "h" }); eq(T.gruende(c, "R.unknown"), 1)
  T.falsch(B, "B", { KEY, 50, t0 })
  T.falsch(W1, "R", { B, KEY, t0 - 500, t0, 50, "h" }); eq(T.gruende(c, "R.unknown"), 2)
  T.falsch(B, "R", { B, KEY, t0, t0, 50, "h" }); eq(T.gruende(c, "R.self"), 1); eq(c.B.Morale(B), "none")
  T.falsch(W1, "N", { B, KEY, t0, t0 }); eq(T.gruende(c, "N.early"), 1)
  T.tage(7.1)
  T.falsch(B, "N", { B, KEY, t0, t0 }); eq(T.gruende(c, "N.self"), 1)
  T.falsch("Emil Rot", "N", { B, KEY, t0 + 60, t0 + 1 }); eq(T.gruende(c, "N.unknown"), 1)
  T.falsch(W1, "N", { B, KEY, t0, t0 }); eq(T.gruende(c, "N.unproven"), 1, "the poster never named him")
  T.falsch(B, "Q", { W1, KEY, t0, t0, 1, 50 })
  T.falsch(W1, "N", { B, KEY, t0, t0 }); T.falsch(W1, "N", { B, KEY, t0, t0 }); eq(T.gruende(c, "N.repeat"), 1)
  T.falsch(W1, "R", { B, KEY, t0, t0, 50, "h" }); eq(c.B.Morale(B), "paid")
  T.falsch(W1, "N", { B, KEY, t0, t0 }); eq(T.gruende(c, "N.paid"), 1, "an old message again changes nothing")
end)

test("R before the poster says so: only noted, the claimant never books his own claim", function()
  local b, a = T.drei(50)
  T.toetet(a); T.lauf(); ok(a.B.ConfirmReceived(a.B.Earned()[1])); T.lauf()
  local c = b.B.Claims()[1]
  eq(c.state, "open"); ok(b.B.Evidence(c).received); ok(b.B.Has(KEY)); eq(T.zahl(b, "REALM_CLAIM_SETTLED"), 0)
  eq(b.B.Confirmed(KEY, W1, c.t), nil)
  ok(b.D.Pay(c, "hand")); eq(#b.D.Owed(), 0); eq(T.zahl(b, "REALM_CLAIM_SETTLED"), 1); eq(b.B.Confirmed(KEY, W1, c.t), B)
  no(b.B.Decide(c, "open"), "confirmed stays")
end)

test("only an own sure killing blow in the open world earns something", function()
  local _, a = T.drei(50)
  T.toetet(a, true); eq(#a.B.Earned(), 0, "the player behind the GUID is not known")
  M.instance = { true, "pvp" }; T.toetet(a); eq(#a.B.Earned(), 0); M.instance = { false, "none" }
  a.fire("PARTY_KILL", "Player-1-Emil", T.GUID); eq(#a.B.Earned(), 0)
  T.toetet(a); eq(#a.B.Earned(), 1); T.toetet(a); eq(#a.B.Earned(), 1)
end)

test("CanPost: every reason", function()
  local W = T.welt(); local b = W.neu("Berta", "Senf", { poor = 200 })
  local function grund(key, g, why) local r, y = b.B.CanPost(key, g); eq(r, false); eq(y, why) end
  grund("Taeter", 50, "key"); grund(KEY, 0, "gold"); grund(KEY, 1.5, "gold"); grund(KEY, 100000, "gold"); grund(KEY, "50", "gold")
  grund("Niemand-Bekannt", 50, "tier"); grund(KEY, 201, "money"); grund("Berta-Senf", 50, "ours")
  T.wanted(b, "Rabe-Schwarz", 5); eq(b.R.Tier("Rabe-Schwarz"), 1); grund("Rabe-Schwarz", 50, "tier")
  for _, k in ipairs({ "Ziel-Eins", "Ziel-Zwei", "Ziel-Drei" }) do T.wanted(b, k) end
  ok(b.B.Post("Ziel-Eins", 50)); ok(b.B.Post("Ziel-Zwei", 50)); grund("Ziel-Drei", 101, "money"); ok(b.B.Post("Ziel-Drei", 50))
  grund(KEY, 50, "cap"); ok(b.B.Post("Ziel-Eins", 60)); grund("Ziel-Eins", 50, "lower"); eq(#b.B.OwnList(), 3)
  ok(b.B.Withdraw("Ziel-Zwei")); ok(b.B.CanPost(KEY, 50))
  T.tage(7.1); eq(#b.B.OwnList(), 0, "run out")
end)

test("CanPost: a client without GetMoney does not check the gold; an own old debt blocks", function()
  local b, a = T.drei(50)
  b.env.GetMoney = nil; T.wanted(b, "Ziel-Eins")
  ok(b.B.CanPost("Ziel-Eins", 99999))
  T.toetet(a); T.lauf(); T.tage(6.9); T.wanted(b, "Ziel-Eins", 12); ok(b.B.CanPost("Ziel-Eins", 50))
  T.tage(0.2)
  local r, why = b.B.CanPost("Ziel-Eins", 50); no(r); eq(why, "debt")
  ok(b.D.Pay(b.B.Claims()[1], "hand")); ok(b.B.CanPost("Ziel-Eins", 50))
  -- a debt of guild and friends blocks as well
  table.insert(b.ns.Feud.Claims(), { key = KEY, by = W1, t = time() - 8 * T.DAY, g = 10, state = "open", char = B })
  r, why = b.B.CanPost("Ziel-Eins", 50); eq(why, "debt")
end)

test("repeats: B and b only while there is something, a round has an end", function()
  local b, _, _, net = T.drei(50)
  eq(#net.of("B"), 1)
  T.lauf(1200); local n = #net.of("B"); ok(n >= 2); eq(net.of("B")[2].prio, "repeat")
  b.B.Withdraw(KEY); T.lauf(1); eq(#net.of("b"), 1)
  T.lauf(6000); eq(#net.of("B"), n); eq(#net.of("b"), 1)
  T.lauf(2 * 3600); eq(#net.of("b"), 2)
  T.tage(7); T.lauf(1200); no(b.B.Round()); n = #net.sent; T.lauf(4000); eq(#net.sent, n, "silent")
end)

test("the longest names fit into one message", function()
  local W = T.welt(); local b = W.neu("Berta", "Senf")
  local long = ("X"):rep(24) .. " " .. ("Y"):rep(24)
  for kind, m in pairs({ C = { map = 99999 }, Q = { s = 3, g = 99999 }, R = { g = 99999, h = "m" }, N = {} }) do
    m.to, m.key, m.t, m.b = long, (long:gsub(" ", "-")), 1700000000, 1700000000
    local f = b.B.Encode(kind, m)
    ok(#table.concat(f, "\t") < 200, kind); ok(b.B.Decode(kind, f), kind)
  end
end)

M.done("test_kopfgeld200_regeln")
