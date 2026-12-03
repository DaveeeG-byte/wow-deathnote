-- shared head of the wire proofs jn01.. (hunt after the merge, 1.9.0). Project path = arg[1]. All names are made up.
local root = arg[1] or "."
package.path = root .. "/tests/?.lua;" .. package.path
local K = require("_cl170")
local J = { K = K, H = K.H, M = K.M, G = K.G, KEY = K.KEY, ROOT = root }
-- a book of 1.8.0 shape with `sum` points on the path honour
function J.book(sum)
  return { version = 5, settings = { welcomed = true, firstRun = "done" }, enemies = {}, deaths = {},
    ledger = { v = 1, victims = {}, log = {}, acc = { r = 0, e = sum, j = 0, s = 0 }, mood = { r = 0, e = sum, j = 0, s = 0 },
      n = 50, counted = 50, tier = 1, path = "e" } }
end
function J.rows(c) local d = c.env.DeathNoteDB; return d and d.ranking and d.ranking.rows or {} end
function J.count(t) local n = 0; for _ in pairs(t) do n = n + 1 end; return n end
return J
