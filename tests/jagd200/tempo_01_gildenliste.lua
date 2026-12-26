-- Hunt 200 tempo, find 1: every statement of the channel asks the guild roster (Realm.lua guildOf -> Guild.IsGuildmate ->
-- rosterNow, Sync.lua). The roster is read anew when it is older than 30 seconds, so with the channel running the whole
-- roster (up to 1000 x GetGuildRosterInfo, a table per member) is read every 30 seconds, in combat as well. 1.10.0 read it
-- only on a message of the guild or a question of the player.   luajit tests/jagd200/tempo_01_gildenliste.lua
local T = dofile((arg[0]:match("^(.*)/") or ".") .. "/_tempo.lua")
jit.off()
local N = require("_kanal200")
local M = N.M
local function run(on)
  local _, _, a = N.world(1, { off = not on, wait = 60 })
  local rows = 0
  a.env.GetNumGuildMembers = function() return 1000 end
  a.env.GetGuildRosterInfo = function(i)
    rows = rows + 1
    return "M" .. T.word(i) .. " Mitglied-Forever", "Rang", 1, 60, "Krieger", "Zone", "", "", true, 0, "WARRIOR", 0, 0, false, false, 5,
      "Player-93-" .. ("%08X"):format(i)
  end
  a.combat = true
  local worst, kb = 0, 0
  for i = 1, 120 do            -- ten minutes of a fight, one statement every 5 seconds
    M.Advance(5)
    local text = ("1D60H\tT%s Feind\t\tr\t60\tNacht\t%d\t1434\t40\tMetzger\t9\t000"):format(T.word(i), a.env.time() - 60)
    collectgarbage(); collectgarbage("stop")
    local m0, c = collectgarbage("count"), os.clock()
    N.raw(a, text, "V" .. T.word(i) .. " Opfer-Forever")
    worst = math.max(worst, (os.clock() - c) * 1e3); kb = math.max(kb, collectgarbage("count") - m0)
    collectgarbage("restart")
  end
  return rows, worst, kb, on and N.count(a, "deed.ok") or 0
end
local rows, worst, kb, heard = run(true)
local rows0 = run(false)
print(("  realm part on: 120 statements in 10 minutes of combat -> %d x GetGuildRosterInfo (%d whole reads), longest statement %.2f ms, %.0f KB of garbage in it")
  :format(rows, rows / 1000, worst, kb))
print(("  realm part off: %d x GetGuildRosterInfo"):format(rows0))
T.check("the statements were heard", heard == 120, heard)
T.check("switched off nothing reads the roster", rows0 == 0, rows0)
T.check("in combat the channel never makes the client read the whole guild roster", rows == 0, rows .. " calls")
T.check("the roster is read at most once in ten minutes of statements", rows <= 1000, rows .. " calls")
T.done()
