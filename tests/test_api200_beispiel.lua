-- 1.11.0 api: the example addon tests/api_example/RevengeBookExample really loads through its TOC next to the book, hears
-- an AVENGED, catches up after a login and thanks nobody twice; without Revenge Book it stays quiet. Names made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local D = require("_api200")
local H, M, KEY = D.H, D.M, D.KEY
local soll = H.erwartet
local DIR = H.DIR .. "/tests/api_example/RevengeBookExample/"

-- loads the example's files in the client's globals like the game (TOC order), returns its chat lines
local function beispiel(c, db)
  local out = {}
  c.env.RevengeBookExampleDB = db
  c.env.print = function(s) out[#out + 1] = s end
  local n = 0
  for line in io.lines(DIR .. "RevengeBookExample.toc") do
    line = line:gsub("%s+$", "")
    if line ~= "" and line:sub(1, 1) ~= "#" then
      local chunk = assert(loadfile(DIR .. line))
      setfenv(chunk, c.env)
      chunk("RevengeBookExample", {})
      n = n + 1
    end
  end
  soll("TOC nennt Dateien", n > 0, n)
  return out
end

H.lauf("(1) geladen, hoert ein Ereignis, holt nach, nichts doppelt", function()
  local W = D.welt()
  local a = W.client("Anton", "Wurst", D.G)
  local b = W.client("Berta", "Senf", D.G)
  local out = beispiel(b)
  a.login(); b.login()
  H.tod(b, "Taeter", "Lamm"); H.tod(b, "Rabe", "Schwarz"); W.run(90)
  D.K.toetet(a); W.run(20)
  soll("eine Zeile", #out == 1 and out[1] == "Anton Wurst avenged you: Taeter Lamm is down.", out[1])
  local db = H.tiefe_kopie(b.env.RevengeBookExampleDB)
  -- a session without the example, in it a second kill
  b = H.relog(W, b); b.login(); W.run(200)
  D.raecht(W, b, D.KEY2, "Anton Wurst")
  b = H.relog(W, b)
  out = beispiel(b, db); b.login(); W.run(5)
  soll("nach dem Anmelden nur das Verpasste", #out == 1 and out[1]:find("Rabe Schwarz", 1, true) ~= nil, #out)
end)

H.lauf("(2) das Beispiel laedt vor dem Buch: PLAYER_LOGIN erreicht es zuerst", function()
  local W = D.welt()
  local b = W.client("Berta", "Senf", D.G); b.login()
  H.tod(b, "Taeter", "Lamm")
  D.raecht(W, b, KEY, "Anton Wurst")
  b = H.relog(W, b)
  local out = beispiel(b)
  table.insert(b.frames, 1, table.remove(b.frames))
  b.login()
  soll("trotzdem nachgeholt", #out == 1, #out)
end)

H.lauf("(3) ohne Revenge Book still", function()
  local W = D.welt()
  local b = W.client("Berta", "Senf", D.G)
  b.env.RevengeBookAPI = nil
  local out = beispiel(b)
  b.login()
  soll("keine Zeile, kein Fehler", #out == 0 and #M.errors == 0, M.errors[1])
end)
H.fertig()
