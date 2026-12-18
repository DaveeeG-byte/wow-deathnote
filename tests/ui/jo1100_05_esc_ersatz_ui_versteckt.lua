-- Hunt O, 1.10.0: the stand-in "DeathNoteSheetEsc" (child of UIParent) closes the open sheet in its OnHide. The
-- client runs OnHide for every shown child when a parent is hidden: hiding the whole interface (Alt+Z, a cinematic)
-- is then taken for an Esc, the sheet "Post a bounty" closes and the typed amount is gone when the interface comes
-- back. (The UI mock does not hand OnHide down to children; the test calls the script the way the client does.)
-- Expected: only a hide of the stand-in itself (the Esc: IsShown false) closes the sheet.
-- Names made up. Usage: luajit jo1100_05_esc_ersatz_ui_versteckt.lua <project>   (exit 1 while the fault stands)
local DIR = assert(arg and arg[1], "Aufruf: luajit <datei> <Projektpfad>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_cu170.lua")
local check = X.check
local W = X.world("deDE")
local ns, BM = W.ns, W.BM
local key = W.kill("Grimm", "Bart")
W.open()
ns.BountyUI.OpenPost(key); W.tick()
local _, _, RP = W.kit().Frames()
local gold = RP.bountyPost.gold
BM.Type(gold, "75")
local e = rawget(W.G, "DeathNoteSheetEsc")
check("Ersatzrahmen steht, solange das Blatt offen ist", e ~= nil and e:IsShown())
-- UIParent is hidden: the client fires OnHide on the shown child; the child itself stays "shown" (IsShown true)
if e and e._scripts.OnHide then e._scripts.OnHide(e) end
W.tick(0.1)
check("Oberflaeche versteckt (kein Esc): das Blatt bleibt offen", RP.bountyPost:IsShown() and ns.UI.Kit.state.panel == "bounty",
  "panel=" .. tostring(ns.UI.Kit.state.panel))
check("der getippte Betrag steht noch", RP.bountyPost:IsShown() and gold:GetText() == "75", gold:GetText())
X.done("jo1100_05_esc_ersatz_ui_versteckt")
