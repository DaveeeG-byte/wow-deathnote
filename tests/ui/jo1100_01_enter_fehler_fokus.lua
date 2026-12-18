-- Hunt O, 1.10.0: Enter in the sheet "Post a bounty" with an input the sheet refuses (an empty gold field without an
-- own bounty, a name of the own guild, ...) takes the keyboard focus away BEFORE the check runs. The red line shows,
-- the sheet stays open, but the keys go to the game again: the player who types the corrected amount fires his key
-- bindings. Expected: after a refused Enter the field still holds the focus (only a posted bounty gives it up).
-- Names made up. Usage: luajit jo1100_01_enter_fehler_fokus.lua <project>   (exit 1 while the fault stands)
local DIR = assert(arg and arg[1], "Aufruf: luajit <datei> <Projektpfad>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_cu170.lua")
local check = X.check
for _, code in ipairs({ "deDE", "enUS" }) do
  local W = X.world(code)
  local ns, BM = W.ns, W.BM
  local key = W.kill("Grimm", "Bart")
  W.open()
  local _, _, RP = W.kit().Frames()
  -- (1) gold field: Enter on the empty field (no own bounty): refused with the red line
  ns.BountyUI.OpenPost(key); W.tick()
  local gold = BM.focus
  check(code .. " Blatt offen, Fokus im Gold", gold ~= nil and gold:HasFocus())
  gold._scripts.OnEnterPressed(gold); W.tick()
  local R = RP.bountyPost
  check(code .. " leeres Gold + Enter: abgelehnt, Blatt bleibt, rote Zeile", R:IsShown() and (R.msg._text or "") ~= "", R.msg._text)
  check(code .. " leeres Gold + Enter: das Feld haelt den Fokus weiter (Tasten gehen nicht ans Spiel)",
    gold:HasFocus() and BM.BindingsBlocked(), "fokus=" .. tostring(gold:HasFocus()))
  check(code .. " danach tippen kommt im Feld an", BM.Type(gold, "50") == true and gold:GetText() == "50", gold:GetText())
  -- (2) name field: Enter with a name and no gold
  ns.BountyUI.OpenPost(); W.tick()
  local name = BM.focus
  if name then
    BM.Type(name, "Neuer Kerl")
    name._scripts.OnEnterPressed(name); W.tick()
    check(code .. " Name + Enter ohne Gold: abgelehnt, ein Feld haelt den Fokus", R:IsShown() and BM.BindingsBlocked(),
      "blatt=" .. tostring(R:IsShown()) .. " fokus=" .. tostring(BM.focus ~= nil))
  end
end
X.done("jo1100_01_enter_fehler_fokus")
