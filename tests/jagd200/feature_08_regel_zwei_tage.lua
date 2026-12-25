-- Hunt 200 (feature), finding 8 (low): rule 9 of the page "Rules" and of the manual: "A name appears only once you have
-- heard of his deeds on at least {days} days." The core counts a day only when something NEW about the killer arrives on
-- it (Realm.lua learn(); a repeated statement returns "known" before it). A regular player who was away on the two days
-- of the deeds hears all five statements from the repetitions on Wednesday, hears the same five again on Thursday and on
-- Friday: he has heard of the deeds on three days, the name never appears (until a new deed). bericht-nachzug.md names
-- the behaviour; the sentence written afterwards promises something else. Red while sentence and core disagree.
package.path = "tests/?.lua;" .. package.path
local K = require("_kern200")
local M = K.M
local bad = 0
local function check(what, ok, more) if not ok then bad = bad + 1; print("FAIL: " .. what .. (more and (" [" .. tostring(more) .. "]") or "")) else print("ok:   " .. what) end end
local ns, R = K.load()
K.toNoon()
-- a regular: he listened yesterday... three days ago (so he is no newcomer), then was away for two days
local today = R.DayOf(time())
DeathNoteDB.realm.listened[today - 3] = true
local base = time()
local function letters(at)
  local n = 0
  for i = 1, 5 do
    -- deeds of Monday and Tuesday (2 and 1 days before the first hearing), said again from the senders' repetitions
    local ok, why = K.hear(K.victim(i), { name = "Grimm Zorn", vg = "Gilde " .. K.word(i % 3), t = base - 86400 * (1 + i % 2) - 3600, rp = 1 })
    if ok then n = n + 1 end
  end
  return n
end
check("Wednesday: all five statements are new", letters() == 5)
check("Wednesday: heard on one day only, not on the list yet (as the rule says)", R.Tier("Grimm-Zorn") == 0, R.Tier("Grimm-Zorn"))
M.Advance(86400); letters()
check("Thursday: heard of his deeds on a second day -> wanted (rule 9: \"on at least " .. R.C.T1.days .. " days\")", R.Tier("Grimm-Zorn") == 1, R.Tier("Grimm-Zorn"))
M.Advance(86400); letters()
check("Friday: heard on a third day", R.Tier("Grimm-Zorn") == 1, R.Tier("Grimm-Zorn"))
os.exit(bad == 0 and 0 or 1)
