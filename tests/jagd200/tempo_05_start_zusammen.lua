-- Hunt 200 tempo, find 5: the start goes in pieces, but Realm.Init (8 killers per frame) and RealmHonor.Init (10 avengers
-- per frame) each hang their next piece on C_Timer.After(0), so both pieces run in the same frame. Each was measured
-- alone by its builder (about 2.6 and 1.9 ms here); together a frame of the start takes 3.5 to 5.4 ms on luajit without
-- its compiler, at the 5 ms of the plan and over it under load.   luajit tests/jagd200/tempo_05_start_zusammen.lua
local T = dofile((arg[0]:match("^(.*)/") or ".") .. "/_tempo.lua")
jit.off()
local realm, epoch = T.full()
realm.bounty = nil
local ns, M = T.logic(realm, epoch)
local frames, double, longest, sum = 0, 0, 0, 0
local list = {}
while true do
  local due = {}
  for i = #M.timers, 1, -1 do if M.timers[i].at <= M.now then due[#due + 1] = table.remove(M.timers, i) end end
  if #due == 0 then break end
  local c = os.clock()
  for i = #due, 1, -1 do due[i].fn() end
  local ms = (os.clock() - c) * 1e3
  frames, longest, sum = frames + 1, math.max(longest, ms), sum + ms
  -- (a frame of two timers with next to no work is no piece: the announcement of the list, not the board)
  if #due > 1 and ms > 0.5 then double = double + 1; list[#list + 1] = ms end
end
table.sort(list)
local one, two = ns.Realm.Count()
print(("  the start with 500 killers and 150 avengers: %d frames, %.0f ms in all, the longest %.2f ms"):format(frames, sum, longest))
print(("  frames with a piece of both: %d (their times: least %.2f, middle %.2f, most %.2f ms)"):format(double, list[1] or 0, list[math.ceil(#list / 2)] or 0, list[#list] or 0))
T.check("the start ran (500 killers, 50 rows of avengers)", one + two == 500 and #ns.RealmHonor.List("all") == 50, one + two)
T.check("no frame of the start carries a piece of the list and a piece of the board", double == 0, double .. " frames")
T.done()
