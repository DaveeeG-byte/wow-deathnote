-- Jagd Kopfgeld jk46: der Knopf "Im Gildenchat ansagen" soll nur stehen, solange fuer diesen Kill noch nichts gesendet
-- wurde (K7). BU.PaydayNotice entscheidet das, wenn die Meldung in die Warteschlange geht, nicht wenn sie erscheint.
-- Wartet die Meldung hinter einer anderen (die Rache-Meldung desselben Kills steht rund sechs Sekunden) und geht die
-- automatische Zeile nach 4 s hinaus, erscheint die Meldung danach trotzdem mit dem Knopf. Extras.PaydaySaid raeumt
-- nur eine Meldung ab, die schon auf dem Schirm steht. Dasselbe gilt fuer eine verdraengte Meldung, die wiederkommt.
-- Aufruf: luajit jk46_knopfnachansage.lua <projektpfad>      Exit 1 solange der Fehler besteht. Namen erfunden.
local DIR = assert(arg[1], "Projektpfad fehlt"):gsub("/+$", "")
local J = dofile(DIR .. "/tests/ui/_fx170.lua")
local check = J.check
local X = J.cu()
local W = X.world("deDE")
X.fake(W)
local ns, L = W.ns, W.L
local Pd, BU = ns.Payday, ns.BountyUI
local function banner() return W.frameWith(function(f) return f.kicker and f.stamp and f.line and f.name and f.inAnim end) end
W.tick(1); W.settle()
-- eine Meldung steht schon (wie die Rache-Meldung desselben Kills)
ns.Extras.SlipNow("Probe", "Grimm Bart", nil, "steht zuerst", "Grimm-Bart")
W.tick(0.3)
local x = { key = "Kalt-Herz", name = "Kalt Herz", owner = "Anna Wurst", char = "Ich Selbst", t = _G.time(), g = 50,
  via = "guild", state = "sent" }
table.insert(ns.Claim.Earned(), 1, x)
check("Vorbedingung: noch nichts angesagt", not Pd.Said(x.key, x.t))
check("Meldung angenommen (wartet)", BU.PaydayNotice({ x }, 50, x) == true)
local B = banner()
check("Vorbedingung: die erste Meldung steht noch", B and B:IsShown() and not B.payday)
-- inzwischen geht die Zeile hinaus (automatisch nach 4 s oder ueber einen anderen Weg): als gesagt vermerkt
local d = Pd.DB()
table.insert(d.said, { key = x.key, t = x.t, at = _G.time(), how = "auto" })
ns:Fire("PAYDAY_SAID", { key = x.key, t = x.t }, "auto")
check("Vorbedingung: jetzt gilt der Kill als angesagt", Pd.Said(x.key, x.t) == true)
local shown = false
for i = 1, 400 do
  W.tick(0.1)
  if i % 20 == 0 then W.BM.FinishAnims() end
  B = banner()
  if B and B:IsShown() and B.payday then shown = true; break end
end
check("Vorbedingung: die Meldung Kopfgeld kassiert erscheint danach", shown)
check("sie zeigt den Knopf nicht mehr (der Kill ist schon angesagt)", not (B and B.dnSay and B.dnSay:IsShown()),
  "Knopf steht: " .. tostring(B and B.dnSay and B.dnSay.text and B.dnSay.text._text))
J.done()
