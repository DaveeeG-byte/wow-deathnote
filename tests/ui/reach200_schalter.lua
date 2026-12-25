-- 2.0.0 reach: the switch. As shipped (Realm.GATE off, no beta) nothing is there: no tab, no frame, no row in the House
-- Rules, no chapter, no client event; the book has exactly the frames it has without RealmUI.lua. Switched on while the
-- book stands, the tab comes; switched off, it goes.  luajit tests/ui/reach200_schalter.lua .
local Q = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reach200.lua")
local check = Q.check
local H = Q.H

local function tour(W)
  local ns = W.ns
  W.kill("Olaf", "Offen", 2)
  ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
  for _, f in ipairs({ "journal", "bounty", "guild", "record", "wanted" }) do ns.UI.SetFilter(f); W.tick(); W.settle() end
  ns.UI.OpenPanel("settings"); W.tick()
  ns.UI.Kit.state.spage = 3; ns.UI.FillSettings(); W.tick()
  ns.UI.OpenPanel("help"); W.tick(); W.settle()
  local texts = {}
  for _, f in ipairs(W.BM.frames) do if f._kind == "FontString" and f._text then texts[#texts + 1] = f._text end end
  table.sort(texts)
  return #W.BM.frames, table.concat(texts, "\n"), #ns.UI.Manual().chapters
end
for _, theme in ipairs(Q.THEMES) do
  local db = function() return { version = 5, settings = { welcomed = true, firstRun = "done", ui = { theme = theme } }, enemies = {}, deaths = {} } end
  local A = H.world(theme, "deDE", { db = db(), skip = { ["RealmUI.lua"] = true }, more = { "Realm.lua" } })
  local n1, t1, c1 = tour(A)
  local B = Q.world(theme, "deDE", { off = true })
  check(theme .. ": off as shipped", B.R.Available() == false and B.R.GATE == false)
  local n2, t2, c2 = tour(B)
  check(theme .. ": the same number of frames and textures as without RealmUI.lua", n1 == n2, n1 .. " / " .. n2)
  check(theme .. ": the same texts", t1 == t2)
  check(theme .. ": the manual keeps its chapters", c1 == c2 and c2 == 15, c2)
  check(theme .. ": no tab, no area, nothing opens it", B.tab("reach") == nil and B.ru.area == nil and B.ru.Open() == false)
  B.ns.UI.SetFilter("reach"); B.tick()
  check(theme .. ": the filter is refused", B.ns.UI.Kit.state.filter == "wanted" and B.ru.area == nil)
  local row = false
  for _, c in ipairs(B.RP().settings.checks) do if c.opt.path == "reach.join" then row = true end end
  check(theme .. ": no row in the House Rules", not row)
  check(theme .. ": no data written", _G.DeathNoteDB.realm == nil)
end

-- on while the book stands, then off again
local W = Q.world("harbor", "itIT", { off = true })      -- a band where six tabs need a smaller size than five
W.ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
local F = W.frame("DeathNoteFrame")
local before = {}
for _, t in ipairs(F.tabs) do before[t.id] = t:GetWidth() end
W.slash("realm beta on"); W.settle()
check("beta on: the tab comes at once", W.tab("reach") ~= nil and W.tab("reach"):IsVisible())
W.click(W.tab("reach")); W.settle()
check("beta on: its page is the question, nothing joined", W.ru.ask and W.ru.ask:IsVisible() and W.R.Joined() == nil)
Q.clean(W, "beta on: nothing over anything", F)
local cut
for _, t in ipairs(F.tabs) do if t:IsVisible() and (W.BM.Unbounded(t.text) or 0) > t.text._w + 0.5 then cut = t.text._text end end
check("beta on: no word of the band cut", cut == nil, cut)
check("beta on: the band's size is measured anew", F.bandSize == W.ns.UI.Kit.GF.BandSize() and W.tab("reach").text._fontSize < 13, W.tab("reach").text._fontSize)
W.slash("realm beta off"); W.settle()
check("beta off: the tab goes, the book is on Wanted", not W.tab("reach"):IsVisible() and W.ns.UI.Kit.state.filter == "wanted" and not W.ru.area:IsVisible())
local same = true
for _, t in ipairs(F.tabs) do if before[t.id] and t:IsVisible() and math.abs(t:GetWidth() - before[t.id]) > 0.5 then same = false end end
check("beta off: the band stands as before", same)
Q.done("reach200 schalter")
