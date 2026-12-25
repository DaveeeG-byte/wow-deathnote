-- luajit tests/sim200/main.lua <senders> <share of gankers> | worst   (one line; JIT=1: with luajit's compiler)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
if not os.getenv("JIT") then jit.off() end
local S = require("sim")
if arg[1] == "worst" then
  local r = S.worst()
  print(("fullest table: %d killers | start in %d pieces, the longest %.2f ms, first list %.1f ms, list again %.1f ms, making room %.2f ms | %.2f MB here, %.2f MB in Lua 5.1 (estimate), %.2f MB saved text")
    :format(r.killers, r.steps, r.init, r.first, r.again, r.evict, r.kb / 1024, r.bytes51 / 2 ^ 20, r.text / 2 ^ 20))
  return
end
local r = S.run({ senders = tonumber(arg[1]), share = tonumber(arg[2]), coverage = tonumber(arg[3]) or 0.1, normal = 0.5, ganker = 10,
  repeats = 3, check = true })
print(("%d senders, %d enemies, %d gankers | heard %d: %.4f ms each, longest %.2f ms, the tenth %.2f ms (%d over 1 ms), %d over 0.1 ms | list at most %.2f ms, start in %d pieces, longest %.2f ms, first list %.2f ms")
  :format(r.senders, r.enemies, r.gankers, r.heard, r.avg, r.top, (r.slow[10] or 0) * 1e3, #r.slow, r.over, r.list, r.steps, r.init, r.first))
print(("   %.2f MB here, %.2f MB in Lua 5.1 (estimate), %.2f MB saved text | store %d killers | wanted %d, most wanted %d, %d of them gankers; without caps %d | rows %d, %d gankers")
  :format(r.kb / 1024, r.bytes51 / 2 ^ 20, r.text / 2 ^ 20, r.killers, r.wanted, r.most, r.right, r.truthN, r.rows, r.rightTop))
local c = {}
for k, n in pairs(r.counters) do c[#c + 1] = k .. " " .. n end
table.sort(c); print("   " .. table.concat(c, ", "))
