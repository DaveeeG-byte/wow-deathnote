-- Hunt O, 1.10.0: the wanted version hangs in the alarm's own line builder (Alert.lua, SetLine: Look.Wanted,
-- Look.WantedTitle, Look.WantedLine, WantedSecond) without a pcall at the seam. The project rule: a fault in new code
-- never breaks the alarm. Here the new part is made to fail (a fault injected into Look.Wanted, standing for any
-- mistake or odd datum in it): the alarm for a killer of the own book must still come up, in its 1.9.0 form.
-- Names made up. Usage: luajit jo1100_04_alarm_naht_steckbrief.lua <project>   (exit 1 while the fault stands)
local DIR = assert(arg and arg[1], "Aufruf: luajit <datei> <Projektpfad>"):gsub("/+$", "")
arg[0] = DIR .. "/tests/ui/jo.lua"
local X = dofile(DIR .. "/tests/ui/_an1100.lua")
local check = X.check
local function sight(W, name, surname)
  W.AM.AddEnemy("target", { name = name, surname = surname, guid = "Player-93-" .. name .. surname, level = 40, class = "ROGUE" })
  W.AM.FireEvent("PLAYER_TARGET_CHANGED")
  W.tick()
end
for _, part in ipairs({ "KONTROLLE", "Wanted", "WantedTitle", "WantedLine" }) do
  local W = X.world("deDE")
  local ns = W.ns
  local key = W.kill("Grimm", "Bart")
  W.bounty(key, "Anna", 50)
  W.tick(70); W.settle()
  -- control: the alarm comes
  sight(W, "Grimm", "Bart")
  local p = W.popup()
  check(part .. ": Kontrolle, der Alarm kommt", p ~= nil and p:IsShown())
  W.tick(400); W.settle()
  if p then p:Hide() end
  W.AM.units.target = nil
  W.AM.FireEvent("PLAYER_TARGET_CHANGED"); W.tick(400)
  -- the new part fails
  -- (the run KONTROLLE injects nothing: the second sighting after the same wait shows the alarm again)
  if part ~= "KONTROLLE" then ns.Look[part] = function() error("jo1100: Fehler im neuen Teil " .. part) end end
  local ok = pcall(sight, W, "Grimm", "Bart")
  p = W.popup()
  check(part .. " wirft: der Alarm fuer den Moerder aus dem eigenen Buch kommt trotzdem", p ~= nil and p:IsShown(),
    "sichtbar=" .. tostring(p and p:IsShown()) .. " aufruf_ok=" .. tostring(ok))
  check(part .. " wirft: mit seinem Namen", p ~= nil and p:IsShown() and tostring(p.name._text):find("Grimm", 1, true) ~= nil, p and p.name._text)
end
X.done("jo1100_04_alarm_naht_steckbrief")
