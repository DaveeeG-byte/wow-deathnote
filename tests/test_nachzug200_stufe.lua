-- Most Wanted: the level of a sender is checked by one function with one memory, whatever kind of message he sends.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local T = require("_kopf200")
local E = require("_net200_ehre")
local M, test, eq, ok, no, KEY = T.M, T.test, T.eq, T.ok, T.no, T.KEY

local function deed(level) return { name = "Grimm Zorn", class = "ROGUE", level = 60, guild = "", t = time() - 60, map = 1, vl = level, vg = "", vk = 0,
  fe = 0, cr = 0 } end

test("Realm.LevelOK: named, possible, else muted; the statement knows the same memory", function()
  local W = T.welt(); local R = W.neu("Cora", "Klee", { plain = true }).R
  for _, x in ipairs({ 0, 101, 5.5, "20", M.Secret("l", "number") }) do no(R.LevelOK("Aa Bb", x)) end
  no(R.LevelOK("Aa Bb", nil)); eq(R.Muted("Aa Bb"), nil, "no level is no reason to mute")
  no(R.LevelOK("Aa", 20), "no full name"); no(R.LevelOK(M.Secret("s"), 20))
  ok(R.LevelOK("Aa Bb-Forever", 20)); ok(R.LevelOK("Aa Bb", 23)); ok(R.LevelOK("Aa Bb", 29, time() + 3600))
  no(R.LevelOK("Aa Bb", 28)); eq(R.Muted("Aa Bb"), "level"); no(R.LevelOK("Aa Bb", 29), "stays muted")
  ok(R.LevelOK("Ab Bb", 20)); local h, why = R.Hear("Ab Bb", deed(50), { level = 50 }); no(h); eq(why, "level")
end)

test("bounty: a poster whose level jumps is not heard, and no other message of his", function()
  local W = T.welt(); local c = W.neu("Cora", "Klee")
  T.falsch("Emil Rot", "B", { KEY, 50, time() }, 20); eq(#c.B.Rows(KEY), 1)
  T.falsch("Emil Rot", "B", { KEY, 90, time() }, 60)
  eq(T.gruende(c, "B.level"), 1); eq(c.R.Muted("Emil Rot"), "level"); eq(#c.B.Rows(KEY), 0, "a muted one is not shown")
  local h, why = c.R.Hear("Emil Rot", deed(60), { level = 60 }); no(h); eq(why, "muted")
  T.falsch("Frida Blau", "B", { KEY, 90, time() }, 0); eq(T.gruende(c, "B.level"), 2); eq(#c.B.Rows(KEY), 0)
end)

test("board: the same", function()
  local W = E.world(); local c = W.join("Cora", "Klee"); E.toNoon(c); W.wanted("Grimm Zorn"); M.Advance(7200)
  ok((E.A(c, "Anton Wurst", nil, { level = 20 })))
  local h, why = E.W(c, "Anton Wurst", "Berta Senf", nil, { level = 60 }); no(h); eq(why, "level"); eq(c.R.Muted("Anton Wurst"), "level")
end)

M.done("test_nachzug200_stufe")
