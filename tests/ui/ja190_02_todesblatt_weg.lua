-- ja02: package 3: a click on a death with an open case in Death Log > Deaths jumps to its case. For a death by a
-- suspect that is the suspect's poster: the sheet of the death itself (place with coordinates and its pin, the victim
-- character, the cause, "counted or not") can no longer be opened by a click. Only the first row of the list still
-- shows it, because the list selects its first row by itself: the same row shows the death's sheet when the view opens
-- and jumps away when it is clicked. In 1.8.0 every death opened its own sheet.
-- usage: cd <project> && luajit ja02_todesblatt_weg.lua .   (exit 1 while it stands)
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_ja.lua")
local W = J.world("deDE")
local ns, L = W.ns, W.L
local S, t = ns.Store, _G.time()
S.ApplyKill({ name = "Verd", surname = "Acht", class = "ROGUE", level = 60 }, { t = t - 400, zone = "Z" }, false)
local dNew = { t = t - 40, zone = "Tal", subzone = "Lager", x = 61, y = 53, kind = "pvp", me = "Ich", counted = true, killerKey = "Verd-Acht", sure = false, spell = "Hinterhalt", candidates = {} }
local dOld = { t = t - 400, zone = "Wald", subzone = "Turm", x = 12, y = 34, kind = "pvp", me = "Ich", counted = true, killerKey = "Verd-Acht", sure = false, spell = "Meucheln", candidates = {} }
S.RecordDeath(dOld); S.RecordDeath(dNew)
ns.Feud.Touched()
W.open()
local st = ns.UI.JK.state
ns.UI.SetFilter("journal"); W.tick(); W.settle()
local function sheet()   -- the death sheet on the right page, with its cause line
  for _, f in ipairs(W.BM.frames) do
    if f.cands and f.killLabel and f:IsVisible() then return f.info and f.info._text or "" end
  end
end
local first = sheet()
J.check("Vorbedingung: die erste Zeile zeigt von selbst das Blatt ihres Todes (Ursache Hinterhalt)", first ~= nil and first:find("Hinterhalt", 1, true) ~= nil, first)
local rows = W.rows()
J.check("Vorbedingung: zwei Tode in der Liste", #rows == 2, #rows)
W.click(rows[2])
local second = sheet()
J.check("Klick auf den zweiten Tod zeigt sein Blatt (Ort, Ursache Meucheln)", second ~= nil and second:find("Meucheln", 1, true) ~= nil,
  ("Filter %s, Blatt %s"):format(tostring(st.filter), tostring(second)))
ns.UI.SetFilter("journal"); W.tick(); W.settle()
W.click(W.rows()[1])
J.check("Klick auf die schon gezeigte erste Zeile bleibt bei ihrem Blatt", st.filter == "journal" and sheet() ~= nil, st.filter)
J.check("kein Fehler", W.errs() == 0, select(2, W.errs()))
J.done()
