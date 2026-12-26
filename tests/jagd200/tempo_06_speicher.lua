-- Hunt 200 tempo, find 6: memory with every cap reached. The plan (5) allows 5 MB more; the reports name 4.3 MB for the
-- killers and 3.0 MB for the avengers. Nobody weighed the bounty table: its 300 posters x 60 words are another 3 MB, the
-- three together 10.9 MB in luajit (more in the client's Lua 5.1), and 6.5 MB of text in the saved file.
--   luajit tests/jagd200/tempo_06_speicher.lua
local T = dofile((arg[0]:match("^(.*)/") or ".") .. "/_tempo.lua")
jit.off()
local realm, epoch = T.full()
local sizes = {}
for _, f in ipairs({ "killers", "honor", "bounty" }) do sizes[f] = T.text(realm[f]) / 2 ^ 20 end
local whole = T.text(realm) / 2 ^ 20
print(("  the saved file: %.2f MB of text for DeathNoteDB.realm (killers %.2f, avengers %.2f, bounties %.2f)"):format(whole, sizes.killers, sizes.honor, sizes.bounty))
-- the weight of a table in the heap: what a deep copy of it takes (its texts are shared and not counted again, and what
-- the modules keep beside it at run time is left out: the true figure is higher; a client each in a process of its own
-- gave killers +4.4, avengers +3.6, bounties +3.2, together +10.9 MB over the 2.1 MB of the addon with an empty realm part)
local function copy(v) if type(v) ~= "table" then return v end local o = {} for k, x in pairs(v) do o[k] = copy(x) end return o end
local function weigh(t)
  collectgarbage(); collectgarbage(); collectgarbage("stop")
  local m0 = collectgarbage("count")
  local c = copy(t)
  local mb = (collectgarbage("count") - m0) / 1024
  collectgarbage("restart")
  return mb, c
end
local k, h, b = (weigh(realm.killers)), (weigh(realm.honor)), (weigh(realm.bounty))
local m = weigh(realm.bounty.morale)
print(("  the tables alone in the heap (luajit, texts not counted): killers %.2f MB, avengers %.2f MB, bounties %.2f MB (%.2f of it the words about posters), together %.2f MB")
  :format(k, h, b, m, k + h + b))
T.check("the bounty table alone stays under 1 MB", b < 1, ("%.2f MB"):format(b))
-- The fix took the bounties down (3 MB -> 0.7 MB). The plan's 5 MB would need lower caps for killers or avengers, which
-- is the author's decision: until then these two hold what is reached.
T.check("the realm part stays under 7.5 MB with every cap reached (goal of the plan: 5)", k + h + b < 7.5, ("%.2f MB"):format(k + h + b))
T.check("the saved text of the realm part stays under 5.5 MB (goal: 3)", whole < 5.5, ("%.2f MB"):format(whole))
T.done()
