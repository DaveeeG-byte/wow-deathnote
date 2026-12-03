-- jk10: Tooltip des Schalters, Gebrauchsanweisung (Absatz GILDENCHAT) und CHANGELOG sagen, der Knopf "Im Gildenchat
-- ansagen" auf der Meldung "geht immer" / "always works". Der Knopf lehnt aber ab: im Kampf, in Instanzen, in der
-- Abklingzeit von 10 s (BU.SAY_WHY nennt die Gruende, Payday.Say gibt sie zurueck).
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk.lua")
local check = J.check
for _, c in ipairs({ { "deDE", "geht immer" }, { "enUS", "always works" } }) do
  local W = J.world(c[1])
  local ns, L, BU = W.ns, W.L, W.ns.BountyUI
  local refuses = BU.SAY_WHY and BU.SAY_WHY.combat ~= nil and BU.SAY_WHY.instance ~= nil and BU.SAY_WHY.cooldown ~= nil
  local promise = L.OPT_BOUNTY_CHAT_TIP:find(c[2], 1, true) or L.MANUAL_BOUNTY_7:find(c[2], 1, true)
  check(c[1] .. ": kein Satz verspricht 'immer', solange der Knopf ablehnen kann", not (refuses and promise),
    L.MANUAL_BOUNTY_7)
end
J.done("jk10_geht_immer")
