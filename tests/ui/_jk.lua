-- Jagd Kopfgeld 1.9.0: gemeinsame Hilfe der Belegtests jk01..jk19. Benutzt die UI-Welt des Projekts (tests/ui/_cu170.lua).
-- J.world(code, { ohne = true }) baut den Zwischenstand "neuer Code, alte Dateiliste": Payday.lua und BountyUI.lua
-- fehlen (neue Dateien laedt der Client erst nach dem Neustart). Namen erfunden.
local J = {}
local DIR = assert(arg and arg[1], "Aufruf: luajit <datei> <Projektpfad>"):gsub("/+$", "")
J.DIR = DIR
local X = dofile(DIR .. "/tests/ui/_cu170.lua")
J.X = X
local rot, ok = 0, 0
function J.check(name, cond, info)
  if cond then ok = ok + 1 else rot = rot + 1; io.write("ROT ", name, info ~= nil and ("  -> " .. tostring(info)) or "", "\n") end
end
function J.done(title)
  io.write(("%s: %d ok, %d rot\n"):format(title, ok, rot))
  os.exit(rot == 0 and 0 or 1)
end
function J.world(code, opts)
  opts = opts or {}
  if not opts.ohne then return X.world(code, opts) end
  local req, open = require, io.open
  _G.require = function(name)
    local m = req(name)
    if name == "mock_wow" and type(m) == "table" and type(m.FILES) == "table" then
      for i = #m.FILES, 1, -1 do if m.FILES[i] == "Payday.lua" then table.remove(m.FILES, i) end end
    end
    return m
  end
  io.open = function(p, ...)
    if type(p) == "string" and p:find("BountyUI.lua", 1, true) then return nil end
    return open(p, ...)
  end
  local W = X.world(code, opts)
  _G.require, io.open = req, open
  return W
end
return J
