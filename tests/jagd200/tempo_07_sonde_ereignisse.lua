-- Hunt 200 tempo, find 7: with the realm part off (as shipped) and the window of /dn probe net never opened, the book
-- listens to three client events more than 1.10.0: CHAT_MSG_SYSTEM, CHAT_MSG_CHANNEL_NOTICE and
-- CHAT_MSG_CHANNEL_NOTICE_USER (NetProbe.lua registers them when the file loads, not when its window opens). Each call
-- ends at "not open", but every system line of the chat now runs through the book's event frame.
--   luajit tests/jagd200/tempo_07_sonde_ereignisse.lua     (needs the git tag v1.10.0; without it: skipped, exit 0)
local T = dofile((arg[0]:match("^(.*)/") or ".") .. "/_tempo.lua")
local GitBase = dofile(T.ROOT .. "/tests/git_base.lua")
local OLD, why = GitBase.Archive(T.ROOT, "v1.10.0", "Core.lua")
if not OLD then print("  (skipped: " .. tostring(why) .. ")"); os.exit(0) end
arg = { [0] = T.ROOT .. "/tests/ui/x.lua", T.ROOT }
local function events(dir)
  local J = dofile(T.ROOT .. "/tests/ui/_mv164.lua")
  local W = J.world("deDE", { dir = dir, db = { version = 5, settings = { welcomed = true, firstRun = "done", ui = { theme = "notebook" } }, enemies = {}, deaths = {} } })
  W.tick(1); W.tick(30)
  local ev = {}
  for _, f in ipairs(W.AM.frames) do for e in pairs(f.events) do ev[e] = true end end
  for _, f in ipairs(W.BM.frames) do for e in pairs(f._events or {}) do ev[e] = true end end
  local timers, updates = #W.AM.timers + #W.BM.timers, 0
  for _, f in ipairs(W.BM.frames) do if f._scripts and f._scripts.OnUpdate and f:IsVisible() then updates = updates + 1 end end
  -- what one system line of the chat costs the book
  local n = 0
  local probe = W.ns.NetProbe
  if probe then local f = probe.OnSystem; probe.OnSystem = function(...) n = n + 1; return f(...) end end
  local calls = 0
  for _, f in ipairs(W.AM.frames) do
    if f.events.CHAT_MSG_SYSTEM and f.scripts.OnEvent then calls = calls + 1 end
  end
  return ev, timers, updates, calls
end
local old, t0, u0, c0 = events(OLD)
local new, t1, u1, c1 = events(nil)
GitBase.Clean()
local more = {}
for e in pairs(new) do if not old[e] then more[#more + 1] = e end end
table.sort(more)
print(("  1.10.0: %d timers waiting, %d shown frames with OnUpdate, %d frames take CHAT_MSG_SYSTEM"):format(t0, u0, c0))
print(("  2.0.0 switched off: %d timers waiting, %d shown frames with OnUpdate, %d frames take CHAT_MSG_SYSTEM"):format(t1, u1, c1))
print("  events only 2.0.0 listens to: " .. (#more > 0 and table.concat(more, ", ") or "none"))
T.check("switched off: no timer and no OnUpdate more than 1.10.0", t1 <= t0 and u1 <= u0)
T.check("switched off: no client event more than 1.10.0", #more == 0, table.concat(more, ", "))
T.done()
