-- Most Wanted: when somebody was heard last survives a /reload (Realm.Stats, state live or alone); one number in the data.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local N = require("_kanal200")
local M, test, eq, ok = N.M, N.test, N.eq, N.ok
local V = "Vera Opfer-Forever"

-- the client loads its addons again; still = it stands in the channel as before (a /reload, else a new login)
local function again(W, X, a, still)
  local new = W.client("Anton", "Wurst", "Metzger", { fullSender = true, files = N.FILES, db = a.env.DeathNoteDB })
  local slots = X.clients[a].slots
  X.replace(a, new); a.online = false
  if still then X.clients[new].slots = slots; slots[3] = N.ROOM; X.rooms[N.ROOM:lower() .. "/Horde"].members[new] = true end
  new.login()
  return new
end
local function heard()
  local W, X, a = N.world(1)
  N.raw(a, "1D40H\tGrimm Zorn\t93-0000BBBB\tr\t60\tNacht\t" .. (time() - 60) .. "\t1434\t40\tMorgen\t9\t000", V)
  eq(N.count(a, "deed.ok"), 1); eq(N.state(a), "live")
  return W, X, a, time()
end

test("after a /reload the time and the state are the ones of before; live ends when it would have", function()
  local W, X, a, t = heard(); W.run(300)
  a = again(W, X, a, true); eq(a.ns.Realm.Stats().last, t); W.run(20)
  eq(a.ns.Realm.Stats().last, t); eq(a.ns.Realm.Stats().senders, 1); eq(N.state(a), "live"); eq(a.ns.Realm.Stats().state, "live")
  W.run(N.net(a).C.LIVE_FOR - 340); eq(N.state(a), "live"); W.run(30); eq(N.state(a), "alone")
end)

test("a new login keeps the time, but nobody has been heard yet", function()
  local W, X, a, t = heard(); a = again(W, X, a, false); W.run(20)
  eq(a.ns.Realm.Stats().last, t); eq(N.state(a), "alone")
end)

test("every kind of message counts, the own ones do not", function()
  local W, _, a, b = N.world(2); N.kind(a, "z"); N.kind(b, "z")
  N.net(a).Send("z", { "x" }); W.run(5); eq(a.ns.Realm.Stats().last, nil); ok(b.ns.Realm.Stats().last)
end)

test("the repair: only a whole number of the last 14 days", function()
  local _, _, a = N.world(1); local R, at = a.ns.Realm, time()
  local function clean(v) return R.Sanitize({ heard = v }, at).heard end
  eq(clean(at - 5), at - 5); eq(clean(at + 60), at + 60)
  for _, v in ipairs({ "x", {}, true, 0 / 0, math.huge, at - 0.5, at - 14 * N.DAY, at + 3600, -1 }) do eq(clean(v), nil, tostring(v)) end
  eq(clean(nil), nil)
end)

M.done("test_wunsch200_gehoert")
