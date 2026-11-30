-- 1.8.0 second fix round: copy of the after-hunt's proof dev/berichte/180/jagd-tests/n3_waechter.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (cover180_*) with the project root as argument; works in a copy under a temporary folder.
-- Nachjagd 1.8.0, Funde N-2 und N-3: der neue Kontrastwächter (tests/ui/gesamtschau.lua, „schlechteste Zelle“).
-- (a) Er lässt den äußeren Ring des 32er-Rasters aus (3,1 % je Kante), das Buch schreibt aber dort hinein (Fußzeilen der
--     Seite bis 98,0 % der Höhe, Rangzahlen ab 1,1 % der Breite). Probe: nur dieser Ring von Seite und Plakat des
--     Pergaments wird dunkelbraun (#6a4a2a), der Wächter muss rot werden.
-- (b) Ein Eintrag der Altbestand-Liste KNOWN, der inzwischen die normale Schwelle hält, wird nicht gemeldet (die
--     Ausnahme bleibt als niedrigere Schwelle stehen). Probe: harbor bekommt einen kräftigeren Hinweis-Ton (0,9), der
--     Wert „harbor paper hint tone“ liegt dann über 4,5; der Wächter muss die verwaiste Ausnahme nennen.
-- Arbeitet in einer Kopie des Projekts unter einem temporären Ordner, das Projekt selbst wird nur gelesen.
-- Aufruf: luajit n3_waechter.lua <projektpfad>. Exit 1, solange der Wächter in einer der beiden Proben grün und still bleibt.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_j180")
local ROOT = J.ROOT
local function sh(cmd) local p = io.popen(cmd .. " 2>&1; echo \"rc=$?\""); local s = p:read("*a"); p:close(); return s, tonumber(s:match("rc=(%d+)%s*$")) end
local function copy()
  local dir = os.tmpname(); os.remove(dir)
  local _, rc = sh(("mkdir -p '%s' && cp -r '%s/DeathNote' '%s/tests' '%s'/*.md '%s/'"):format(dir, ROOT, ROOT, ROOT, dir))
  assert(rc == 0, "Kopie fehlgeschlagen")
  return dir
end
local function guard(dir)
  local out, rc = sh(("cd '%s' && luajit tests/ui/gesamtschau.lua DeathNote"):format(dir))
  local red = {}
  for l in out:gmatch("[^\n]+") do if l:find("^ROT") then red[#red + 1] = l end end
  return rc, red, out
end
-- (a)
do
  local dir = copy()
  for _, f in ipairs({ "parchment_page.tga", "parchment_paper.tga" }) do
    local p = dir .. "/DeathNote/Media/" .. f
    local s = J.read(p)
    local w, h = s:byte(13) + s:byte(14) * 256, s:byte(15) + s:byte(16) * 256
    local off = 18 + s:byte(1)
    local rw, rh = math.floor(w / 32), math.floor(h / 32)
    local px = string.char(0x2a, 0x4a, 0x6a, 0xff)
    local parts = { s:sub(1, off) }
    for y = 0, h - 1 do
      local row = s:sub(off + y * w * 4 + 1, off + (y + 1) * w * 4)
      if y < rh or y >= h - rh then parts[#parts + 1] = px:rep(w)
      else parts[#parts + 1] = px:rep(rw) .. row:sub(rw * 4 + 1, (w - rw) * 4) .. px:rep(rw) end
    end
    parts[#parts + 1] = s:sub(off + w * h * 4 + 1)
    local fh = assert(io.open(p, "wb")); fh:write(table.concat(parts)); fh:close()
  end
  local rc, red = guard(dir)
  J.check(rc ~= 0, ("(a) äußerer Ring von Seite und Plakat dunkelbraun: Wächter rc=%d, %d rote Zeilen (erwartet: rot)"):format(rc or -1, #red))
  sh(("rm -rf '%s'"):format(dir))
end
-- (b)
do
  local dir = copy()
  local p = dir .. "/DeathNote/Themes/harbor.lua"
  local s = J.read(p)
  local n
  s, n = s:gsub('ns%.Theme%.Register%("harbor", {', 'ns.Theme.Register("harbor", {\n  tone = { hint = 0.9 },', 1)
  assert(n == 1, "harbor.lua: Stelle nicht gefunden")
  assert(not s:find("\n  tone = {[^\n]*\n.*\n  tone = {"), "harbor.lua hat schon ein tone-Feld")
  local fh = assert(io.open(p, "wb")); fh:write(s); fh:close()
  local rc, red, out = guard(dir)
  local named = out:find("harbor paper hint", 1, true) ~= nil or out:find("%[harbor%] paper hint") ~= nil
  J.check(rc ~= 0 or named, ("(b) harbor paper hint tone hält jetzt 4,5: Wächter rc=%d, nennt den Eintrag: %s (erwartet: Meldung der verwaisten Ausnahme)"):format(rc or -1, tostring(named)))
  sh(("rm -rf '%s'"):format(dir))
end
J.done("n3_waechter")
