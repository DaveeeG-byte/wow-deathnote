-- 1.8.0 second fix round: copy of the after-hunt's proof dev/berichte/180/jagd-tests/n4_form.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (cover180_*) with the project root as argument; works in a copy under a temporary folder.
-- Nachjagd 1.8.0, Fund N-4: GF.ManualText (UI.lua) nimmt einen nicht geladenen Einband nur dann aus dem Satz, wenn die
-- Aufzählung in MANUAL_RULES_4 genau „Trenner + {theme_n}“ ist (", ", "、", ","; Anführungen „“ „” «»). Mit „und“, mit
-- anderen Anführungszeichen (“ ”) bleibt der Name stehen: die Anleitung nennt dann einen Einband, den es im
-- Zwischenstand nicht gibt. Heute stimmen alle 21 Sätze; bewacht ist die Form aber nur in 6 Sprachen
-- (tests/ui/cover180_news.lua), und TRANSLATING.md nennt die Regel nicht.
-- Probe in einer Kopie: frFR „… {theme_3} et {theme_4}.“ Rot, solange dabei kein Test der Anleitung rot wird.
-- Aufruf: luajit n4_form.lua <projektpfad>
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_j180")
local ROOT = J.ROOT
local function sh(cmd) local p = io.popen(cmd .. " 2>&1; echo \"rc=$?\""); local s = p:read("*a"); p:close(); return s, tonumber(s:match("rc=(%d+)%s*$")) end
local dir = os.tmpname(); os.remove(dir)
local _, rc = sh(("mkdir -p '%s' && cp -r '%s/DeathNote' '%s/tests' '%s'/*.md '%s/'"):format(dir, ROOT, ROOT, ROOT, dir))
assert(rc == 0, "Kopie fehlgeschlagen")
local p = dir .. "/DeathNote/Locales/frFR.lua"
local s = J.read(p)
local n
s, n = s:gsub("{theme_3}, {theme_4}%. Elles", "{theme_3} et {theme_4}. Elles", 1)
assert(n == 1, "frFR MANUAL_RULES_4: Stelle nicht gefunden")
local fh = assert(io.open(p, "wb")); fh:write(s); fh:close()
local reds = 0
for _, t in ipairs({ "cover180_news", "cover180_anleitung", "ma171_platzhalter", "ma171_wahrheit" }) do
  local out, r = sh(("cd '%s' && luajit tests/ui/%s.lua ."):format(dir, t))
  io.write(("  %-20s rc=%s\n"):format(t, tostring(r)))
  if r ~= 0 then reds = reds + 1 end
end
sh(("rm -rf '%s'"):format(dir))
J.check(reds > 0, "frFR mit „et“ vor {theme_4}: ein Test der Anleitung wird rot (rote Tests: " .. reds .. ")")
J.check((J.read(ROOT .. "/TRANSLATING.md") or ""):find("ManualText", 1, true) ~= nil
  or (J.read(ROOT .. "/TRANSLATING.md") or ""):lower():find("left out", 1, true) ~= nil, "TRANSLATING.md nennt die Regel für die Aufzählung der Einbände")
J.done("n4_form")
