-- Most Wanted, core: every check of Realm.Hear with its reason; the weight.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local M, test, eq, ok, no = K.M, K.test, K.eq, K.ok, K.no
local function refused(why, sender, over, meta)
  local h, w = K.hear(sender, over, meta)
  no(h, "heard although " .. why); eq(w, why)
end

test("a good statement is taken, watched has no name anywhere", function()
  local _, R = K.load()
  ok((K.hear("Anna Apfel")))
  eq(R.Tier("Grimm-Zorn"), 0); eq(R.Get("Grimm-Zorn"), nil); eq(#R.List(), 0)
  eq(R.Counters().ok, 1); eq(R.Stats().senders, 1); eq(R.Stats().last, time())
end)

test("sender: only a full name; the realm behind it is cut off", function()
  local _, R = K.load()
  refused("sender", "Anna"); refused("sender", "Anna-Forever"); refused("sender", ""); refused("sender", nil)
  refused("sender", M.Secret("s")); refused("sender", "Anna Apfel Birne"); refused("sender", ("A"):rep(300) .. " B")
  eq(R.SenderKey("Anna Apfel-Forever"), "Anna-Apfel")
  ok((K.hear("Anna Apfel-Forever"))); refused("known", "Anna Apfel")
end)

test("own echo, foreign statement as an own one", function()
  K.load()
  refused("echo", "Varorak Narenmar")
  refused("sender", "Anna Apfel", nil, { own = true })
end)

test("killer: full name, the key fits, never the sender himself", function()
  K.load()
  refused("name", "Aa Bb", { name = "Grimm" }); refused("name", "Aa Bb", { name = M.Secret("n") })
  refused("name", "Aa Bb", { name = "Grimm |cffZorn" }); refused("name", "Aa Bb", { name = "Gr1mm Zorn" })
  refused("key", "Ab Bb", { key = "Grimm-Zorm" }); refused("self", "Ac Bb", { name = "Ac Bb" })
  ok((K.hear("Ad Bb", { key = "Grimm-Zorn" })))
  ok((K.hear("Ae Bb", { name = "klein zorn" }))); eq(_G.DeathNoteDB.realm.killers["Klein-Zorn"].name, "Klein Zorn")
end)

test("time: not ahead, not older than 14 days", function()
  local _, R = K.load()
  refused("future", "Aa Bb", { t = time() + R.C.CLOCK_SLACK + 1 }); ok((K.hear("Aa Bb", { t = time() + R.C.CLOCK_SLACK })))
  refused("old", "Ab Bb", { t = time() - 14 * 86400 }); ok((K.hear("Ab Bb", { t = time() - 14 * 86400 + 60 })))
end)

test("one statement per victim, killer and day; the next day counts again; the letter repeats without effect", function()
  K.load(); K.toNoon()
  ok((K.hear("Aa Bb", { t = time() })))
  refused("day", "Aa Bb", { t = time() - 3600 }); refused("known", "Aa Bb", { t = time() })
  ok((K.hear("Aa Bb", { t = time() - 86400 }))); refused("known", "Aa Bb", { t = time() - 86400 })
end)

test("six killers per victim and day", function()
  K.load(); K.toNoon()
  for i = 1, 6 do ok((K.hear("Aa Bb", { name = "K" .. K.word(i) .. " Zorn" }))) end
  refused("killers", "Aa Bb", { name = "Siebter Zorn" })
  ok((K.hear("Aa Bb", { name = "Siebter Zorn", t = time() - 86400 })), "another day")
  ok((K.hear("Ab Bb", { name = "Siebter Zorn" })), "another victim")
end)

test("the counter of killers survives midnight and a reload", function()
  local _, R = K.load(); K.toNoon()
  local t = time() - 60
  for i = 1, 6 do ok((K.hear("Aa Bb", { name = "K" .. K.word(i) .. " Zorn", t = t }))) end
  M.Advance(3 * 86400)
  refused("killers", "Aa Bb", { name = "Siebter Zorn", t = t })
  R.Init(_G.DeathNoteDB, true)
  refused("killers", "Aa Bb", { name = "Siebter Zorn", t = t })
  ok((K.hear("Aa Bb", { name = "Siebter Zorn", t = t + 86400 })))
end)

test("level of the sender: named, never sinks, never rises too fast; else muted for the session", function()
  local _, R = K.load()
  refused("level", "Aa Bb", nil, { level = 0 }); ok((K.hear("Aa Bb", { vl = 20 }, { level = 20 })), "no level is no reason to mute")
  M.Advance(3600)
  ok((K.hear("Aa Bb", { vl = 20, name = "Zwei Zorn" }, { level = 29 })), "3 + 6 levels in an hour")
  refused("level", "Aa Bb", { vl = 20 }, { level = 28 }); refused("muted", "Aa Bb", { vl = 20 }, { level = 29 })
  ok((K.hear("Ab Bb", { vl = 20 }, { level = 20 })))
  refused("level", "Ab Bb", { vl = 20 }, { level = 24 }); eq(R.Muted("Ab Bb"), "level")
  refused("level", "Ac Bb", { vl = 41 }, { level = 40 }); refused("muted", "Ac Bb")
  R.Init(_G.DeathNoteDB, true); ok((K.hear("Ac Bb")), "only this session")
end)

test("mute from outside (the channel)", function()
  local _, R = K.load()
  R.Mute("Aa Bb-Forever", "flood"); refused("muted", "Aa Bb"); eq(R.Muted("Aa Bb"), "flood")
end)

test("weight: normal, grey, few kills, feud, crowd, battle, repeated; always within the bounds", function()
  local _, R = K.load()
  local function w(o, n) return R.Weight(K.deed(o), n) end
  eq(w({ vl = 60 }), 1); eq(w({ vl = 20 }), 1.5); eq(w({ vl = 55 }), 1.25); eq(w({ vl = 60, vk = 0 }), 1.25)
  eq(w({ level = 0 }), 1, "level unknown"); eq(w({ vl = 60, fe = 1 }), 0.5); eq(w({ vl = 60, cr = 1 }), 0.75)
  eq(w({ vl = 60, cr = 2 }), 0.25); eq(w({ vl = 60 }, 1), 0.5); eq(w({ vl = 60 }, 9), 0.25)
  for _, vl in ipairs({ 1, 30, 60, 100 }) do for vk = 0, 99, 33 do for fe = 0, 1 do for cr = 0, 2 do for n = 0, 5 do
    local x = w({ vl = vl, vk = vk, fe = fe, cr = cr }, n)
    ok(x >= R.C.W_MIN and x <= R.C.W_MAX)
  end end end end end
end)

test("secrets in every field: never an error, never kept", function()
  K.load()
  for f, v in pairs(K.deed()) do
    no((K.hear("S" .. K.word(#f + 1) .. " Bb", { [f] = M.Secret("x", type(v)) })) and f ~= "rp" and f ~= "class", f)
  end
  no((K.R.Hear("Aa Bb", M.SecretTable(), { level = 60 }))); no((K.R.Hear("Aa Bb", nil, nil)))
  K.hear("Ab Bb", nil, { level = M.Secret("l", "number"), now = M.Secret("n", "number"), own = M.Secret("o", "boolean") })
  no(M.ContainsSecret(_G.DeathNoteDB))
end)

M.done("test_kern200_hoeren")
