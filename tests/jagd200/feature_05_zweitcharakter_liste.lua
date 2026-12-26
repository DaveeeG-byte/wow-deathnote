-- Hunt 200 (feature), finding 5: the list is kept per account, not per side and not per rule set. DeathNoteDB.realm.killers
-- (and realm.bounty.heard, realm.honor.av) carry neither the side nor the game world of the character that heard them.
-- A Horde character hears who kills Horde players (Alliance players). The player logs in with his Alliance character
-- (or one in another rule set of the game): the tab "In reach" shows him the same names, players of his OWN side there,
-- as "Wanted in your reach", Most Wanted ones with the button "Bounty for all". Plan 14: no list of the own faction, no
-- list across realms; plan 9: "in your reach". Red while a second character of the other side sees the first one's list.
package.path = "tests/?.lua;" .. package.path
local K = require("_kern200")
local M = K.M
local bad = 0
local function check(what, ok, more) if not ok then bad = bad + 1; print("FAIL: " .. what .. (more and (" [" .. tostring(more) .. "]") or "")) else print("ok:   " .. what) end end

-- the Horde character (the mock's player) hears ten victims of five guilds on three days: Grimm Zorn is most wanted
local ns, R = K.load()
assert(UnitFactionGroup("player") == "Horde")
K.toNoon()
K.gank("Grimm Zorn", 10, 5, 3)
assert(R.Tier("Grimm-Zorn") == 2)
local db = DeathNoteDB

-- the same account, an Alliance character (Grimm Zorn is of HIS side now), a day later
local at = time() + 3600
local ns2, R2 = K.load({ db = db, before = function()
  local p = M.units.player
  p.name, p.surname, p.faction, p.guid = "Lisa", "Licht", "Alliance", "Player-93-0000CCCC"
  M.epoch = at
end })
M.Advance(5)
assert(UnitFactionGroup("player") == "Alliance" and ns2.Util.PlayerFullName() == "Lisa Licht")
check("the Alliance character does not see the Horde character's list", #R2.List() == 0, #R2.List())
check("a player of the own side is no Most Wanted for him", R2.Tier("Grimm-Zorn") == 0, R2.Tier("Grimm-Zorn"))
local B = ns2.RealmBounty
if B then
  local ok, why = B.CanPost("Grimm-Zorn", 10)
  check("he cannot post a bounty for all on a player of his own side", ok ~= true, tostring(ok) .. " " .. tostring(why))
end
os.exit(bad == 0 and 0 or 1)
