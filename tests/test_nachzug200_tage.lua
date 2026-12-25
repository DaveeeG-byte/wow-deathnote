-- Most Wanted: deeds dated back. A day counts for the tier only as far as the client learned something new about the killer
-- on as many different days; a newcomer takes the days as they are told.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local M, test, eq, ok, no = K.M, K.test, K.eq, K.ok, K.no
local G = "Grimm-Zorn"
-- a client that was in the channel on the last n days
local function regular(n)
  local _, R = K.load(); K.toNoon()
  M.epoch = M.epoch - (n or 1) * 86400
  for _ = 1, n or 1 do R.Listening(); M.epoch = M.epoch + 86400 end
  R.Listening()
  return R
end
local function db() return _G.DeathNoteDB.realm end

test("five or ten liars in one evening fill no days for somebody who was here yesterday", function()
  local R = regular()
  K.gank("Grimm Zorn", 5, 3, 2); eq(R.Tier(G), 0)
  for d = 0, 13 do for i = 1, 40 do K.hear(K.victim(i), { vg = "Gilde " .. K.word(i % 9), t = time() - 60 - d * 86400 }) end end
  eq(R.Tier(G), 0); eq(#R.List(), 0)
end)

test("they need as many days as the rule says: the second day wanted, the third most wanted", function()
  local R = regular()
  K.gank("Grimm Zorn", 10, 5, 4); eq(R.Tier(G), 0)
  for d = 1, 2 do
    M.epoch = M.epoch + 86400
    K.hear(K.victim(40 + d), { vg = "Neu" }); eq(R.Tier(G), d)
  end
  eq(R.Get(G).days, 6, "the row names the days of the deeds")
end)

test("honest victims: heard at once, a day of a deed counts for itself, also around the change of the day", function()
  local R = regular()
  for i = 1, 4 do K.hear(K.victim(i), { vg = "Gilde " .. K.word(i), t = time() - 30 }) end
  -- a minute before the change of the day, heard after it; then one more on the new day
  local turn = (R.DayOf(time()) + 2) * 86400 + R.C.DAY_SHIFT
  M.epoch = M.epoch + (turn + 30 - time())
  K.hear(K.victim(5), { vg = "Abend", t = turn - 30 }); eq(R.Tier(G), 1)
  eq(K.size(db().killers[G].seen), 2)
end)

test("honest victims, all of them heard late by letters on two evenings: wanted on the second one", function()
  local R = regular(3)
  for i = 1, 3 do K.hear(K.victim(i), { vg = "Gilde " .. K.word(i), t = time() - 8 * 3600 - i * 86400 }) end
  eq(R.Tier(G), 0); M.epoch = M.epoch + 86400
  for i = 4, 5 do K.hear(K.victim(i), { vg = "Morgen", t = time() - 9 * 3600 }) end
  eq(R.Tier(G), 1)
end)

test("a deed heard after the change of the day still belongs to its own day", function()
  local R = regular()
  local turn = (R.DayOf(time()) + 1) * 86400 + R.C.DAY_SHIFT
  M.epoch = M.epoch + (turn + 30 - time())
  for i = 1, 3 do K.hear(K.victim(i), { vg = "Gilde " .. K.word(i), t = turn - 30 }) end
  M.epoch = M.epoch + 60
  for i = 4, 5 do K.hear(K.victim(i), { vg = "Abend", t = turn + 40 }) end
  eq(R.Tier(G), 1)
end)

test("many evenings with news about one day are one day", function()
  local R = regular()
  local t = time() - 3600
  for i = 1, 6 do K.hear(K.victim(i), { vg = "Gilde " .. K.word(i), t = t + i }); M.epoch = M.epoch + 86400 end
  eq(R.Tier(G), 0); eq(K.size(db().killers[G].seen), 3)
end)

test("hearing somebody is listening: from the next day on the client is no newcomer", function()
  local _, R = K.load(); K.toNoon()
  K.hear("Anna Apfel", { name = "Ganz Anderer" }); M.epoch = M.epoch + 86400
  K.gank("Grimm Zorn", 5, 3, 2); eq(R.Tier(G), 0)
end)

test("the evening he learned of runs out while nobody looks: the history has its time", function()
  local R = regular()
  local t0 = time()
  K.hear(K.victim(1), { vg = "Eins", t = t0 - 3 * 86400 }); M.epoch = M.epoch + 3 * 86400; R.Listening()
  for i = 2, 6 do K.hear(K.victim(i), { vg = "Gilde " .. K.word(i), t = time() - 60 - (i % 2) * 86400 }) end
  eq(R.Tier(G), 1)
  M.epoch = M.epoch + 11.5 * 86400; R.Init(_G.DeathNoteDB, true)
  eq(R.Tier(G, t0 + 13.9 * 86400), 1); eq(R.Tier(G, t0 + 14.2 * 86400), 0); eq(R.Tier(G), 0)
end)

test("the same while the client runs: the tier sinks at that time", function()
  local R = regular()
  local t0 = time()
  K.hear(K.victim(1), { vg = "Eins", t = t0 - 3 * 86400 }); M.epoch = M.epoch + 3 * 86400; R.Listening()
  for i = 2, 6 do K.hear(K.victim(i), { vg = "Gilde " .. K.word(i), t = time() - 60 - (i % 2) * 86400 }) end
  M.epoch = M.epoch + 10.9 * 86400; eq(R.Tier(G), 1); M.epoch = M.epoch + 0.2 * 86400; eq(R.Tier(G), 0)
end)

test("a statement said again is nothing new", function()
  local R = regular()
  local t = time()
  K.gank("Grimm Zorn", 5, 3, 2); M.epoch = M.epoch + 86400
  for i = 1, 5 do no((K.hear(K.victim(i), { t = t - 60 - ((i - 1) % 2) * 86400 }))) end
  eq(R.Tier(G), 0)
end)

test("new, or back after a week: the past at once, and it stays on the next days", function()
  local R = regular(3)
  M.epoch = M.epoch + 7 * 86400; K.gank("Grimm Zorn", 5, 3, 2); eq(R.Tier(G), 0, "six days between")
  R = regular(3)
  M.epoch = M.epoch + 8 * 86400; K.gank("Grimm Zorn", 5, 3, 2); eq(R.Tier(G), 1, "seven days between")
  M.epoch = M.epoch + 86400; R.Listening(); eq(R.Tier(G), 1)
  R.Init(_G.DeathNoteDB, true); eq(R.Tier(G), 1)
end)

test("runs out with the deeds, over a logout, too", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 5, 3, 2); eq(R.Tier(G), 1)
  M.epoch = M.epoch + 13.5 * 86400; R.Init(_G.DeathNoteDB, true); eq(R.Tier(G), 0)
end)

test("saved data: kept small, broken parts go, a table without them takes the days of the deeds", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 12, 5, 9); eq(K.size(db().killers[G].seen), 3); eq(R.Tier(G), 2)
  db().killers[G].seen = nil; R.Init(_G.DeathNoteDB, true); eq(R.Tier(G), 2); eq(K.size(db().killers[G].seen), 3)
  db().killers[G].seen = { [1] = time(), x = 5, [R.DayOf(time())] = time(), [2] = "a" }
  db().listened = { x = true, [R.DayOf(time())] = true, [5] = true, [R.DayOf(time()) + 3] = true, [R.DayOf(time()) - 1] = 1 }
  R.Init(_G.DeathNoteDB, true)
  eq(K.size(db().killers[G].seen), 1); eq(R.Tier(G), 0); eq(K.size(db().listened), 1)
  db().listened = 7; R.Init(_G.DeathNoteDB, true); eq(type(db().listened), "table")
  for d = 1, 40 do M.epoch = M.epoch + 86400; R.Listening() end
  ok(K.size(db().listened) <= 2 * R.C.NEWCOMER_DAYS, "old days go")
end)

M.done("test_nachzug200_tage")
