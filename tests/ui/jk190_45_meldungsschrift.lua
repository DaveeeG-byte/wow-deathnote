-- Jagd Kopfgeld jk45: die Meldung "Kopfgeld kassiert" setzt die Summe in der Schreibmaschinenschrift in das Namensfeld
-- der Meldung (Extras.FIT_SUM, kind = "type"). Extras.FIT_NAME nennt keine Schrift, Look.FitText nimmt dann die
-- zuletzt gesetzte: jede Meldung danach (Rache, Tod, Erlegt, Zettel) zeigt ihren Namen bis zum Neuladen in der
-- Schreibmaschinenschrift statt in der Kopfschrift. Extras.PlainMode stellt Hoehe und Zeilen zurueck, die Schrift nicht.
-- Aufruf: luajit jk45_meldungsschrift.lua <projektpfad>      Exit 1 solange der Fehler besteht. Namen erfunden.
local DIR = assert(arg[1], "Projektpfad fehlt"):gsub("/+$", "")
local J = dofile(DIR .. "/tests/ui/_fx170.lua")
local check = J.check
local X = J.cu()
local W = X.world("deDE")
X.fake(W)
local ns, L = W.ns, W.L
local function banner() return W.frameWith(function(f) return f.kicker and f.stamp and f.line and f.name and f.inAnim end) end
local key = W.kill("Grimm", "Bart")
W.tick(1); W.settle()
-- eine gewoehnliche Meldung vorher: die Schrift des Namens merken
ns.Extras.SlipNow("Probe", "Kalt Herz", nil, "eine Zeile", "Kalt-Herz")
W.tick(0.3)
local B = banner()
local before = B and B.name.fontKind
check("Vorbedingung: der Name einer Meldung steht in der Kopfschrift", before == "head", before)
W.settle()
W.earn({ key = "Kalt-Herz", name = "Kalt Herz", owner = "Anna Wurst", char = "Ich Selbst", t = _G.time(), g = 50,
  via = "guild", state = "sent" })
W.tick(1.2)
B = banner()
check("Vorbedingung: Meldung Kopfgeld kassiert steht", B and B:IsShown() and B.payday == true)
W.settle()
ns.Store.AddRevenge(key)
W.tick(0.3)
B = banner()
check("Vorbedingung: danach steht die Rache-Meldung", B and B:IsShown() and not B.payday)
check("die Rache-Meldung nach einer kassierten zeigt den Namen wieder in der Kopfschrift", B and B.name.fontKind == before,
  B and B.name.fontKind)
check("ihre Hoehe ist wieder die gewoehnliche", B and math.abs(B:GetHeight() - 64) < 0.5, B and B:GetHeight())
J.done()
