-- 1.10.0 debts, fix O4: the core sentence of "Bounty due" and "Paid out" is never cut, in all 21 languages, in the
-- worst case (a 12-letter first name, a long target, five-digit gold): it gives way form by form (without the target,
-- smaller type, two lines). Names made up. Usage: luajit tests/ui/de1100_kernsatz.lua <project>
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_cu170.lua")
local check = X.check
local CODES = { "enUS", "deDE", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
  "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }
for _, code in ipairs(CODES) do
  local W = X.world(code)
  local ns, BM = W.ns, W.BM
  for _, f in ipairs({ "Debt.lua", "DebtUI.lua" }) do BM.Load(X.DIR .. "/DeathNote/" .. f, ns) end
  local DU = ns.DebtUI
  local me = ns.Util.PlayerFullName()
  local c = { state = "open", by = "Wunibaldwart Wackerwaldau", g = 99999, key = "Wilmwardwulf-Mummelwammer",
    name = "Wilmwardwulf Mummelwammer", t = time(), char = me }
  local x = { state = "paid", owner = "Wunibaldwart Wackerwaldau", g = 99999, key = "Wilmwardwulf-Mummelwammer",
    name = "Wilmwardwulf Mummelwammer", t = time(), char = me, how = "mail" }
  for _, spec in ipairs({ DU.DueSpec({ c }), DU.PaidOutSpec(x) }) do
    ns.Extras.ShowDebt(spec)
    local b = rawget(BM.G, "DeathNoteBanner")
    local t = b and b.line._text or ""
    check(code .. " " .. spec.kind .. ": Kernsatz nicht abgeschnitten", b and not b.line.cut and not t:find("\226\128\166", 1, true), t)
    b:Hide()
  end
  local n, e = W.errs()
  check(code .. ": keine Fehler", n == 0, e)
end
X.done("de1100_kernsatz")
