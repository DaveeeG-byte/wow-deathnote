-- Hunt 200 (feature), finding 1: "killer of the other side" (plan 4.2) is only checked by the sender. On receipt nothing
-- stops statements that name a player who is provably of the receiver's own side: the receiver himself, or somebody who
-- speaks in the same channel (every message carries the side of its sender). Five throwaway senders put the player
-- himself, or an honest victim, on the list "Wanted". Red while that works.
package.path = "tests/?.lua;" .. package.path
local K = require("_kern200")
local bad = 0
local function check(what, ok) if not ok then bad = bad + 1; print("FAIL: " .. what) else print("ok:   " .. what) end end

local ns, R = K.load()
K.toNoon()
local me = ns.Util.PlayerFullName()
local myKey = R.SenderKey(me)
assert(myKey, "the mock player has a full name")
-- five made-up victims from three guilds on two days say: "<me> killed me"
for i = 1, 5 do
  K.hear(K.victim(i), { name = me, vg = "Gilde " .. K.word(i % 3), t = time() - 60 - (i % 2) * 86400 })
end
check("statements that name the receiver himself as the killer are refused (he is of the senders' side)", R.Tier(myKey) == 0)
check("the receiver does not stand on his own list", R.Get(myKey) == nil)

-- an honest victim who speaks in the channel himself (so he is of my side) is named as a killer by five others
local honest = "Vabcd Opfer"
K.hear(honest, { name = "Grimm Zorn" })   -- he was heard on my side
for i = 11, 15 do
  K.hear(K.victim(i), { name = honest, vg = "Gilde " .. K.word(i % 3), t = time() - 60 - (i % 2) * 86400 })
end
check("a player heard as a sender of my own side cannot be named as a killer", R.Tier((R.SenderKey(honest))) == 0)
os.exit(bad == 0 and 0 or 1)
