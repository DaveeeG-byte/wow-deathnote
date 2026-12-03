-- ja01: package 3 lets a click on a death with an open case jump to its case in Death Log > Unsolved (SelectRow). The
-- row's right click runs SelectRow first and then UX.RowMenu(row) on the same row frame. After the jump that frame
-- shows another entry of the list Unsolved, and the filter is no longer "journal" (where the menu is refused): the
-- menu Confirm / Dismiss / Keep / Post a bounty opens for whoever happens to stand in that row now. In 1.8.0 a right
-- click in the Death Log did nothing.
-- usage: cd <project> && luajit ja01_rechtsklick_falscher.lua .   (exit 1 while the bug stands)
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_ja.lua")
local W = J.world("deDE")
local ns, L = W.ns, W.L
local S, t = ns.Store, _G.time()
for i, n in ipairs({ "Arno", "Bert", "Cord" }) do
  S.ApplyKill({ name = n, surname = "Acht", class = "ROGUE", level = 60 }, { t = t - 100 * i, zone = "Z" }, false)
  S.RecordDeath({ t = t - 100 * i, zone = "Z", kind = "pvp", me = "Ich", counted = true, killerKey = n .. "-Acht", sure = false,
    candidates = {} })
end
ns.Feud.Touched()
W.open()
local st = ns.UI.JK.state
ns.UI.SetFilter("journal"); W.tick(); W.settle()
-- the death by Cord (the oldest: last row of Deaths; in Unsolved the suspects stand the other way round)
local row
for _, r in ipairs(W.rows()) do if r.item.killerKey == "Cord-Acht" then row = r end end
J.check("Vorbedingung: Tod durch Cord in der Ansicht Tode", row ~= nil)
W.click(row, "RightButton")
-- the menu is the only place with "Keep" (ACT_KEEP)
local keep = W.find(L.ACT_KEEP)
local who = keep and row.item and row.item.key
J.check("Rechtsklick auf einen Tod oeffnet kein Menue eines anderen Eintrags",
  keep == nil or st.osel == who, ("gewaehlt %s, Menue fuer %s"):format(tostring(st.osel), tostring(who)))
-- and the consequence: "Dismiss" in that menu hits the other suspect
if keep then
  local menu = keep
  while menu and not (menu.text and menu._scripts and menu._scripts.OnClick) do menu = menu._parent end
  local dismiss
  for _, f in ipairs(W.BM.frames) do
    if f.IsVisible and f:IsVisible() and f._parent == (menu and menu._parent) and f.text and f.text._text == L.ACT_DISMISS then dismiss = f end
  end
  if dismiss then W.click(dismiss) end
  local a = S.Get("Arno-Acht")
  J.check("Verwerfen im Menue trifft nicht Arno, wenn Cords Tod angeklickt wurde", a ~= nil and a.status == "suspect",
    a and a.status or "Arno geloescht")
end
J.check("kein Fehler", W.errs() == 0, select(2, W.errs()))
J.done()
