-- Hunt 200 (feature), finding 8 (low): rule 9 promised "once you have heard of his deeds on at least {days} days", the core
-- counts a day only when something NEW about him arrives on it (Realm.lua learn()). (Changed by the fixer: decided for the
-- sentence, not the core.) Red while sentence and core disagree: five statements, the same five again on two more days:
-- not on the list; a new deed on another day: on the list; and the sentence says "new".
package.path = "tests/?.lua;" .. package.path
local K = require("_kern200")
local M = K.M
local bad = 0
local function check(what, ok, more) if not ok then bad = bad + 1; print("FAIL: " .. what .. (more and (" [" .. tostring(more) .. "]") or "")) else print("ok:   " .. what) end end
local ns, R = K.load()
K.toNoon()
DeathNoteDB.realm.listened[R.DayOf(time()) - 3] = true      -- a regular, no newcomer
local base = time()
local function letters()
  for i = 1, 5 do K.hear(K.victim(i), { name = "Grimm Zorn", vg = "Gilde " .. K.word(i % 3), t = base - 86400 * (1 + i % 2) - 3600, rp = 1 }) end
end
letters()
for _ = 1, 2 do M.Advance(86400); letters() end
check("the same five statements on three days: nothing new, not on the list", R.Tier("Grimm-Zorn") == 0, R.Tier("Grimm-Zorn"))
K.hear(K.victim(6), { name = "Grimm Zorn", vg = "Gilde " .. K.word(1), t = time() - 60 })
check("something new on another day: on the list", R.Tier("Grimm-Zorn") == 1, R.Tier("Grimm-Zorn"))
for code, word in pairs({ deDE = "etwas Neues", enUS = "something new" }) do
  local h = io.open("DeathNote/Locales/" .. code .. ".lua"); local s = h:read("*a"); h:close()
  check(code .. ": the sentence says so", (s:match("\nL%.REACH_RULE_9 = ([^\n]*)") or ""):find(word, 1, true) ~= nil)
end
os.exit(bad == 0 and 0 or 1)
