-- Hunt 200 (feature), finding 6 (low): the sentence "From reports of {count} players in your reach" (plan 9: the number
-- is the senders heard). Realm.Stats().senders counts the player himself (his own death) and every sender whose
-- statement was refused (too young, too old) or who only sent another kind of message (Realm.LevelOK). With one refused
-- statement of one other player the page says "from reports of 2 players" while no report of anybody else is in the list.
-- Red while the number is more than the others whose statements count.
package.path = "tests/?.lua;" .. package.path
local K = require("_kern200")
local bad = 0
local function check(what, ok, more) if not ok then bad = bad + 1; print("FAIL: " .. what .. (more and (" [" .. tostring(more) .. "]") or "")) else print("ok:   " .. what) end end
local ns, R = K.load()
K.toNoon()
K.die()                                                     -- my own death, a statement of mine
check("my own statement is no report of a player in my reach", R.Stats().senders == 0, R.Stats().senders)
local ok, why = K.hear("Vaaaa Opfer", { vl = 5 }, { level = 5 })   -- refused: below the level for victims
assert(ok == false and why == "young")
check("a sender whose statement was refused is not counted", R.Stats().senders == 0, R.Stats().senders)
os.exit(bad == 0 and 0 or 1)
