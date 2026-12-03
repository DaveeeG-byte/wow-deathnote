-- jk06: Gebrauchsanweisung, Kapitel Kopfgeld, Absatz AUSLOBEN: "{post_new}: ein Name und 1 bis 99999 Gold; 0 nimmt es
-- zurueck." Das Blatt "Kopfgeld ausloben" lehnt 0 ab ("Ganzes Gold von 1 bis 99999."), auch auf ein eigenes Kopfgeld.
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk.lua")
local check = J.check
for _, code in ipairs({ "deDE", "enUS" }) do
  local W = J.world(code)
  local ns, L, BU = W.ns, W.L, W.ns.BountyUI
  ns.Store.AddManual("Grimm Bart")
  check(code .. ": Vorbedingung eigenes Kopfgeld", ns.Guild.SetBounty("Grimm-Bart", 40) == true)
  W.open(); W.tab("bounty"); W.settle()
  local _, _, RP = W.frames()
  BU.OpenPost("Grimm-Bart"); W.tick()
  local R = RP.bountyPost
  R.gold:SetText("0"); W.tick()
  local ok = BU.DoPost()
  local says = L.MANUAL_BOUNTY_2:find("0 nimmt es zur", 1, true) or L.MANUAL_BOUNTY_2:find("0 takes it back", 1, true)
  check(code .. ": Anleitung und Blatt sagen dasselbe ueber 0 Gold",
    (ok == true and ns.Bounty.Own("Grimm-Bart") == nil) or not says, tostring(ok) .. " / " .. tostring(R.msg._text))
end
J.done("jk06_null_gold")
