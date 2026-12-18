-- Hunt O, 1.10.0: "/dn bounty <name>" without an amount opens the sheet since 1.10.0 (Core.lua slashBounty,
-- CHANGELOG). The help line HELP_BOUNTY (/dn help, 21 languages) and the README's command list still say that no gold
-- takes the bounty back. Expected: no language's help line and no README line promises the old behaviour.
-- Usage: luajit jo1100_02_hilfe_ohne_gold.lua <project>   (exit 1 while the fault stands)
local DIR = assert(arg and arg[1], "Aufruf: luajit <datei> <Projektpfad>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_cu170.lua")
local check = X.check
-- behaviour: the name alone opens the sheet and takes nothing back
do
  local W = X.world("enUS")
  local ns = W.ns
  local key = W.kill("Grimm", "Bart")
  ns.Guild.SetBounty(key, 40); W.tick()
  local slash = rawget(_G, "SlashCmdList") and (_G.SlashCmdList.DEATHNOTE or _G.SlashCmdList.DN)
  if not slash then for k, v in pairs(_G.SlashCmdList or {}) do if tostring(k):find("DEATH") or tostring(k):find("DN") then slash = v end end end
  assert(slash, "kein Slash-Befehl gefunden")
  slash("bounty Grimm Bart"); W.tick()
  local _, _, RP = W.kit().Frames()
  check("Verhalten: /dn bounty <Name> oeffnet das Blatt", RP.bountyPost ~= nil and RP.bountyPost:IsShown())
  check("Verhalten: und nimmt das eigene Kopfgeld nicht zurueck", ns.Guild.OwnBounty(key) == 40, ns.Guild.OwnBounty(key))
end
-- the words: English and German say it in so many words; every language carries the 1.9.0 text unchanged
local function sh(cmd) local p = io.popen(cmd); local s = p:read("*a"); p:close(); return s end
local en = sh(("grep -h '^L.HELP_BOUNTY' '%s/DeathNote/Locales/enUS.lua'"):format(DIR))
local de = sh(("grep -h '^L.HELP_BOUNTY' '%s/DeathNote/Locales/deDE.lua'"):format(DIR))
check("enUS HELP_BOUNTY sagt nicht mehr 'no gold: take it back'", not en:find("no gold: take it back", 1, true), en:sub(1, 110))
check("deDE HELP_BOUNTY sagt nicht mehr 'ohne Gold: zur\195\188cknehmen'", not de:find("ohne Gold: zur", 1, true), de:sub(1, 110))
local changed = sh(("cd '%s' && git diff v1.9.0..HEAD -- DeathNote/Locales | grep -c '^[+]L.HELP_BOUNTY'"):format(DIR))
check("die Hilfezeile wurde in den Sprachdateien nachgezogen", (tonumber(changed) or 0) >= 21, (changed:gsub("%s", "")) .. " von 21")
local h = assert(io.open(DIR .. "/README.md")); local readme = h:read("*a"); h:close()
check("README Befehlsliste: 'post your own bounty (no gold or 0: take it back' stimmt nicht mehr",
  not readme:find("post your own bounty %(no%s+gold or 0: take it back"))
X.done("jo1100_02_hilfe_ohne_gold")
