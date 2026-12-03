-- 1.9.0 final fix G2 and G8 (hunt ja01, ja02): in the three views of the Death Log (Deaths, Unsolved, Filed away) a
-- click and a right click act on the row that was clicked. Every kind of row: a death with an unclear killer, a death
-- by a suspect, a death by a killer, an open case, a suspect, a filed entry. A right click opens
-- either no menu or the menu of exactly that row (the row still shows it, the selection is it); a left click shows that
-- row's sheet: a death by a suspect its own death sheet (G8, every row, not only the first), an unclear death its case.
-- Names made up. Usage: luajit tests/ui/fix190_zeilen_ziel.lua <project>
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_ja.lua")
local W = J.world("deDE")
local ns, L = W.ns, W.L
local S, t = ns.Store, _G.time()
local GF, st = ns.UI.JK.GF, ns.UI.JK.state
-- the book: two killers, three suspects (rows shift between the views), an unclear death, a filed entry (a creature's
-- death too; the list shows players by default)
for i, p in ipairs({ { "Maxi", "Wunder" }, { "Bart", "Donner" } }) do
  S.AddManual(p[1], p[2])
  S.ApplyKill({ name = p[1], surname = p[2], class = "MAGE", level = 60, guid = "Player-93-" .. p[1] },
    { t = t - 600 * i, zone = "Z", source = "recap" }, true)
  S.RecordDeath({ t = t - 600 * i, zone = "Z", kind = "pvp", me = "Ich", counted = true, killerKey = p[1] .. "-" .. p[2], candidates = {} })
end
for i, n in ipairs({ "Arno", "Bert", "Cord" }) do
  S.ApplyKill({ name = n, surname = "Acht", class = "ROGUE", level = 60 }, { t = t - 100 * i, zone = "Z" }, false)
  S.RecordDeath({ t = t - 100 * i, zone = "Z", kind = "pvp", me = "Ich", counted = true, killerKey = n .. "-Acht", sure = false,
    candidates = {} })
end
S.RecordDeath({ t = t - 20, zone = "Z", kind = "pvp", me = "Ich", counted = true, candidates = { "Maxi-Wunder", "Bart-Donner" } })
-- a second unclear death between the suspects' deaths: its row in Deaths is not its row in Unsolved
S.RecordDeath({ t = t - 150, zone = "Z", kind = "pvp", me = "Ich", counted = true, candidates = { "Maxi-Wunder", "Bart-Donner" } })
S.RecordDeath({ t = t - 1000, zone = "Z", kind = "pve", me = "Ich", counted = false, spell = "Biss", candidates = {} })
S.DB().expired = { ["Konst-Abend"] = { name = "Konst", surname = "Abend", display = "Konst Abend", suspected = 2,
  status = "suspect", deaths = {}, expiredAt = t - 86400 } }
ns.Feud.Touched()
W.open()
local _, LP = ns.UI.Kit.Frames()
local function view(n)
  ns.UI.SetFilter("journal"); W.tick(); W.settle()
  if n > 1 then local b = LP.jviews.items[n]; b._scripts.OnClick(b, "LeftButton"); W.tick(); W.settle() end
end
local function menuItems()
  local out = {}
  for _, f in ipairs(W.BM.frames) do
    if f.fn and f.SetLabel and f._parent and f._parent._name == "DeathNoteMenu" and f:IsVisible() then out[#out + 1] = f end
  end
  return out
end
local function closeMenu() local m = menuItems()[1]; if m and m._parent then m._parent:Hide() end; W.tick() end
local function isCase(x) return type(x) == "table" and x.killerKey == nil and x.kind == "pvp" and x.t ~= nil and x.key == nil end
local function selected(x)   -- does the right page show x?
  if st.filter == "journal" then return st.deathRef == x end
  if st.filter == "open" then return st.osel == x or st.osel == x.key end
  return false
end
local names = { "Tode", "Zu klaeren", "Abgelegt" }
local kinds, menus = {}, 0
for v = 1, 3 do
  view(v)
  local n = #W.rows()
  J.check(names[v] .. ": Zeilen da", n >= 1, n)
  for i = 1, n do
    -- right click
    view(v)
    local row = W.rows()[i]
    local item, filter = row.item, st.filter
    local k = (filter == "journal" and (item.kind == "pve" and "pve" or GF.CaseOf(item) == true and "unklar"
      or GF.CaseOf(item) and "verdacht" or "taeter")) or (isCase(item) and "fall") or (v == 3 and "abgelegt") or "verdaechtiger"
    kinds[names[v] .. "/" .. k] = true
    W.click(row, "RightButton")
    local m = menuItems()
    if #m > 0 then
      menus = menus + 1
      J.check(("%s Zeile %d (%s): Menue gehoert der geklickten Zeile"):format(names[v], i, k),
        row.item == item and st.filter == filter and selected(item),
        ("Zeile zeigt %s, Filter %s, Auswahl %s"):format(tostring(row.item and (row.item.key or row.item.t)), tostring(st.filter), tostring(st.osel)))
      closeMenu()
    end
    -- left click
    view(v)
    row = W.rows()[i]
    item = row.item
    W.click(row, "LeftButton")
    J.check(("%s Zeile %d (%s): Klick zeigt das Blatt dieser Zeile"):format(names[v], i, k), selected(item),
      ("Filter %s, osel %s"):format(tostring(st.filter), tostring(st.osel)))
    if k == "verdacht" then
      J.check(("Tode Zeile %d: Tod durch Verdaechtigen bleibt in Tode (eigenes Todesblatt)"):format(i), st.filter == "journal", st.filter)
    end
    if k == "unklar" then
      J.check("Tode: unklarer Tod fuehrt zu seinem Fall unter Zu klaeren", st.filter == "open" and st.osel == item, st.filter)
    end
  end
end
for _, k in ipairs({ "Tode/unklar", "Tode/verdacht", "Tode/taeter", "Zu klaeren/fall", "Zu klaeren/verdaechtiger",
                     "Abgelegt/abgelegt" }) do
  J.check("Zeilenart geprueft: " .. k, kinds[k] == true)
end
J.check("in Zu klaeren und Abgelegt oeffnet der Rechtsklick Menues (der Test sieht sie)", menus >= 3, menus)
-- G8: the suspect's name on the death sheet leads to his case under Unsolved
view(1)
for _, r in ipairs(W.rows()) do if r.item.killerKey == "Bert-Acht" then W.click(r); break end end
local K
for _, f in ipairs(W.BM.frames) do if f.cands and f.killLabel and f:IsVisible() then K = f end end
J.check("Todesblatt des Verdachts-Todes zu sehen", K ~= nil and st.filter == "journal")
if K then W.click(K.killer) end
J.check("Klick auf den Verdaechtigen im Todesblatt fuehrt zu seinem Fall", st.filter == "open" and st.osel == "Bert-Acht", tostring(st.osel))
J.check("kein Fehler", W.errs() == 0, select(2, W.errs()))
J.done()
