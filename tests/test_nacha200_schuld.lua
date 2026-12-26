-- 2.0.0 after-hunt 42: which debt a sum pays (Debt.Next, one rule for the poster's and the shooter's book). As in 1.10.0,
-- the oldest one the gold covers, unless debts of guild and friends meet debts of the bounties in reach.
-- The proof against the real 1.10.0 is tests/jagd200/nach_a_42_gildenschuld_anders.lua.
local root = arg[0]:match("^(.*)/tests/[^/]*$") or "."
local red, green = 0, 0
local function check(what, ok, more) if ok then green = green + 1 else red = red + 1; print("ROT   " .. what .. "  -> " .. tostring(more)) end end
-- the piece of Debt.lua with the rule, alone
local h = assert(io.open(root .. "/DeathNote/Debt.lua")); local src = h:read("*a"); h:close()
local a = assert(src:find("function Debt.Mixed", 1, true))
local b = assert(src:find("\n-- a payment of `gold`", a, true))
local Debt = assert(loadstring("local Debt = {}\n" .. src:sub(a, b) .. "\nreturn Debt"))()
local function g(key, t, gold) return { key = key, t = t, g = gold } end
local function r(key, t, gold) return { key = key, t = t, g = gold, via = "realm" } end
-- everything `gold` pays, in order
local function pays(list, gold)
  local out, mixed = {}, Debt.Mixed(list)
  local c, i = Debt.Next(list, gold, mixed)
  while c do
    out[#out + 1] = c.key; table.remove(list, i); gold = gold - c.g
    c, i = Debt.Next(list, gold, mixed)
  end
  return table.concat(out, " ")
end
local function soll(what, list, gold, want) local got = pays(list, gold); check(what, got == want, got) end
soll("guild only: the older one, not the exact one", { g("a", 1, 30), g("b", 2, 50) }, 50, "a")
soll("guild only: 80g pay both, the oldest first", { g("a", 1, 30), g("b", 2, 50) }, 80, "a b")
soll("guild only: what is too dear is passed over", { g("a", 1, 90), g("b", 2, 50) }, 50, "b")
soll("guild only, the same second: the order of the list", { g("z", 1, 30), g("b", 1, 30) }, 30, "z")
soll("in reach only: the older one", { r("b", 2, 50), r("a", 1, 30) }, 50, "a")
soll("both: the exact one goes first", { g("a", 1, 30), r("b", 2, 50) }, 50, "b")
soll("both, none exact: guild before reach, though younger", { r("b", 1, 20), g("a", 2, 30) }, 60, "a b")
soll("both: the rule holds for the whole payment, also when only one kind is left", { g("x", 9, 10), r("a", 1, 20), r("b", 2, 50) }, 60, "x b")
check("mixed over two lists", Debt.Mixed({ g("a", 1, 1) }, { r("b", 1, 1) }) and not Debt.Mixed({ g("a", 1, 1) }, {}) and not Debt.Mixed({}))
print(("test_nacha200_schuld  %d ok, %d rot"):format(green, red))
os.exit(red == 0 and 0 or 1)
