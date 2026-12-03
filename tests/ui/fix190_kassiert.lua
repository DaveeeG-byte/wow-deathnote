-- 1.9.0 fixer (D8): Cashed answers the question one has there. The mark at the right of an own row is the state of its
-- claim in the words of the claims (unconfirmed, open, paid, declined, no bounty; several posters: the least settled
-- one), not "earned" for every row. The balance line says who paid whom: "You: 3 cashed, 140g · 1 paid out to you,
-- 50g" (before: "…, 1 paid"); without a payment the second part stays away. Names made up.
-- Usage: luajit tests/ui/fix190_kassiert.lua <project>
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_cu170.lua")
local check = X.check

for _, code in ipairs({ "deDE", "enUS", "ruRU" }) do
  local W = X.world(code)
  local ns, L = W.ns, W.L
  local BU = ns.BountyUI
  local t = _G.time()
  local me = ns.Util.PlayerFullName()
  local list = ns.Claim.Earned()
  local function earn(key, name, owner, g, h, state)
    table.insert(list, 1, { key = key, name = name, owner = owner, char = me, t = t - h * 3600, g = g, via = "guild",
      state = state, at = t - h * 3600 })
  end
  earn("Anna-Ast", "Anna Ast", "Berta Wurst", 50, 1, "paid")
  earn("Brin-Ast", "Brin Ast", "Berta Wurst", 30, 2, "open")
  earn("Cora-Ast", "Cora Ast", "Dora Wurst", 70, 3, "sent")
  earn("Dino-Ast", "Dino Ast", "Dora Wurst", 20, 4, "declined")
  -- one kill, two posters: one paid, one not answered yet: the least settled counts
  earn("Emil-Ast", "Emil Ast", "Berta Wurst", 10, 5, "paid")
  list[1].t = t - 5 * 3600
  earn("Emil-Ast", "Emil Ast", "Dora Wurst", 15, 5, "sent")
  list[1].t = t - 5 * 3600
  W.open(); W.tab("bounty"); BU.SetView("cashed"); W.settle()
  local marks = {}
  for _, r in ipairs(W.rows()) do marks[r.item.key] = r.mark._text end
  check(code .. ": bezahlt", marks["Anna-Ast"] == L.CLAIM_PAID, marks["Anna-Ast"])
  check(code .. ": offen", marks["Brin-Ast"] == L.CLAIM_OPEN, marks["Brin-Ast"])
  check(code .. ": unbestaetigt", marks["Cora-Ast"] == L.EARNED_SENT, marks["Cora-Ast"])
  check(code .. ": abgelehnt", marks["Dino-Ast"] == L.CLAIM_DECLINED, marks["Dino-Ast"])
  check(code .. ": zwei Auslober: das am wenigsten Erledigte", marks["Emil-Ast"] == L.EARNED_SENT, marks["Emil-Ast"])
  local _, LP = W.frames()
  local bal = LP.buBal._text or ""
  local Gold = ns.UI.Kit.GF.Gold
  -- paid to me: Anna 50 and Emil 10 (two claims)
  local want = ns.F(L.BU_BALANCE_PAID or "-", { paid = 2, gold = Gold(60) })
  check(code .. ": Bilanz sagt, was an dich ausgezahlt wurde, mit Gold", bal:find(want, 1, true) ~= nil, bal)
  check(code .. ": Bilanz ohne Platzhalter", not bal:find("{", 1, true), bal)
  -- nobody paid: no second part
  for _, x in ipairs(list) do if x.state == "paid" then x.state = "open" end end
  ns.UI.Refresh(); W.settle()
  bal = LP.buBal._text or ""
  check(code .. ": ohne Zahlung kein zweiter Teil", L.BU_BALANCE_PAID ~= nil and not bal:find(ns.F(L.BU_BALANCE_PAID, { paid = 0, gold = Gold(0) }), 1, true)
    and bal == ns.F(L.BU_BALANCE, { count = 4, gold = Gold(175) }), bal)
  local n, first = W.errs()
  check(code .. ": keine Fehler", n == 0, first)
end
X.done("fix190 Kassiert")
