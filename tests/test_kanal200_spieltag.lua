-- Most Wanted, channel: five clients, one day of play (over the change of the list's day) in fast motion, with fights, a
-- relog hours later and one direction deaf for a while. In the end all have the same list.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local N = require("_kanal200")
local M, test, eq, ok, no = N.M, N.test, N.eq, N.ok, N.no

local function copy(v)
  if type(v) ~= "table" then return v end
  local o = {}
  for k, x in pairs(v) do o[k] = copy(x) end
  return o
end
local function line(c)
  local out = {}
  for i, r in ipairs(c.ns.Realm.List()) do
    out[i] = ("%d %s %s t%d v%d g%d d%d s%.3f"):format(r.place, r.name, tostring(r.class), r.tier, r.victims, r.guilds, r.days, r.score)
  end
  return table.concat(out, "\n")
end

test("five clients, one day: the same list everywhere, budgets kept, nobody muted", function()
  local W, X, a, b, c, d, e = N.world(5)
  local cs = { a, b, c, d, e }
  local old = {}
  local GRIMM = {}
  local RABE = { name = "Rabe", surname = "Schwarz", guid = "Player-93-0000CCCC", guild = "Mond", class = "MAGE" }
  local DACHS = { name = "Dachs", surname = "Grau", guid = "Player-93-0000DDDD", guild = "" }
  local H = 3600
  for i = 1, 3 do N.die(W, cs[i], GRIMM); W.run(0.3 * H) end
  for i = 2, 5 do N.die(W, cs[i], RABE); W.run(0.2 * H) end
  -- Curt logs out for five hours
  local db = copy(c.env.DeathNoteDB)
  c.ns.Realm.SetJoin(false); c.online = false; old[#old + 1] = c
  N.die(W, d, DACHS); X.deaf(a, b); N.die(W, a, RABE); W.run(3 * H); X.deaf(a, b, false)
  b.combat = true; W.run(H); b.combat = false; b.fire("PLAYER_REGEN_ENABLED"); W.run(H)
  c = W.client("Curt", "Brot", nil, { fullSender = true, files = N.FILES, db = db }); cs[3] = c
  X.replace(old[1], c); c.login()
  W.run(8 * H)
  -- the next day of the list
  for i = 5, 1, -1 do N.die(W, cs[i], i % 2 == 0 and RABE or GRIMM); W.run(0.4 * H) end
  N.die(W, d, GRIMM); N.die(W, e, DACHS)
  W.run(7 * H)
  local first = line(a)
  local _, n = first:gsub("\n", "")
  eq(n + 1, 2, first); ok(first:find("Grimm Zorn", 1, true) and first:find("Rabe Schwarz", 1, true), first); no(first:find("Dachs", 1, true), "two victims: no name")
  for i = 2, 5 do eq(line(cs[i]), first, "client " .. i) end
  for i, x in ipairs(cs) do
    eq(N.count(x, "mutes"), 0); eq(N.count(x, "moves"), 0, "client " .. i)
    local l = N.calls(X, x, true)
    ok(N.most(l, 60) <= 8 and N.most(l, H) <= 50)
  end
  eq(#M.errors, 0)
end)

M.done("test_kanal200_spieltag")
