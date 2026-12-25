-- 2.0.0 reach: the view Wanted. 0, 1, 50 and 80 players (at most Realm.C.MAX_ROWS), Most Wanted set apart by head, skull and
-- band, the sentence why, the price, every filter and level band, the poster with and without an entry in the book, hiding
-- and the way back, the list is read only when something changed.  luajit tests/ui/reach200_liste.lua .
local Q = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reach200.lua")
local check = Q.check
local H = Q.H

for _, theme in ipairs(Q.THEMES) do
  local T = theme .. ": "
  local W = Q.world(theme, "deDE", { join = true })
  local ns, R, ru, L, F = W.ns, W.R, W.ru, W.L, W.ns.F
  ns.RealmNet = { State = function() return "live" end }      -- (connected: only then the empty page may say "quiet")
  W.open()
  local A, X = ru.area, W.RP().empty
  -- 0
  check(T .. "nobody: the empty page with the silhouette and a next step", X:IsVisible() and X.big._text == L.EMPTY_REACH_HEAD and X.pic:IsVisible()
    and X.step:IsVisible() and #W.rows() == 0 and not A.scroll:IsVisible())
  W.click(X.step); W.settle()
  check(T .. "the step opens the rules", ru.rules:IsVisible() and not X:IsVisible())
  W.click(ru.rules.back); W.settle()
  check(T .. "back to the empty page", X:IsVisible() and not ru.rules:IsVisible())
  -- 1
  W.gank("Grimm Zorn", 5, 3, 2); W.pass()
  local r = W.rows()[1]
  check(T .. "one wanted player: one row, no head", #W.rows() == 1 and r.item.key == "Grimm-Zorn" and #A.heads == 0)
  check(T .. "row: place, name, level", r.rank._text == "1." and r.name._text == "Grimm Zorn" and r.right._text == F(L.POSTER_LEVEL, { level = 60 }) and r.right:IsVisible())
  check(T .. "row: the sentence why", r.sub._text == F(L.REALM_WHY_LOW, { victims = 5, guilds = 3, days = 2 }), r.sub._text)
  check(T .. "row: photo and class bar, no class picture besides", r.photo:IsVisible() and r.face.stage == "class" and r.classBar:IsVisible() and not r.icon:IsVisible())
  check(T .. "row: no price, no skull", not r.price:IsVisible() and not r.skull:IsVisible() and not r.band:IsVisible())
  check(T .. "selected by itself, underlined", ru.sel == "Grimm-Zorn" and r.under:IsVisible())
  -- Most Wanted
  W.gank("Rabe Schwarz", 10, 5, 3, { level = 45, class = "MAGE", vl = 45, map = 7 }); W.pass()
  local rows = W.rows()
  check(T .. "Most Wanted stands first", rows[1].item.key == "Rabe-Schwarz" and rows[1].skull:IsVisible() and rows[1].band:IsVisible() and not rows[2].skull:IsVisible() and not rows[2].band:IsVisible())
  check(T .. "two heads, the first with skull and word", A.heads[1]:IsVisible() and A.heads[1].text._text == L.REACH_MOST and A.heads[1].skull:IsVisible()
    and A.heads[2]:IsVisible() and A.heads[2].text._text == L.REACH_V_WANTED and not A.heads[2].skull:IsVisible())
  check(T .. "the other sentence", rows[1].sub._text == F(L.REALM_WHY, { victims = 10, guilds = 5, days = 3 }), rows[1].sub._text)
  W.gank("Zwanzig Leute", 20, 5, 3, { level = 58 }); W.pass()
  check(T .. "at the cap of the core: 20+", W.rows()[1].item.key == "Zwanzig-Leute" and W.rows()[1].sub._text:find("20+", 1, true), W.rows()[1].sub._text)

  -- the poster without an entry in the book: from the realm's data alone
  W.click(W.rows()[2]); W.settle()
  local E = W.P().enemy
  local function shown(fs) return fs:IsVisible() and (fs._text or "") or "" end
  check(T .. "poster: name, level, class, guild", E:IsVisible() and E.name._text == "Rabe Schwarz" and E.info[1]._text:find("45", 1, true) and E.info[2]._text == F(L.POSTER_GUILD, { guild = "Nacht" }))
  check(T .. "poster: why, and the place", E.doa._text == F(L.REALM_WHY, { victims = 10, guilds = 5, days = 3 }) and E.tally._text:find(L.REACH_MOST, 1, true) and E.tally._text:find("2", 1, true))
  check(T .. "poster: the zones of the deeds, in words", E.lines[1].text._text == "Zone 7" and E.lines[2].text._text == "" and E.lines[1].place == nil)
  check(T .. "poster: stamp Most Wanted", E.stampOther:IsVisible() and E.stampOther.label._text == L.STAMP_MOST and not E.stampNr1:IsVisible())
  check(T .. "poster: no note, no chronicle, no striking out, nothing to post on", not E.note:IsVisible() and not E.chron:IsVisible() and not E.strike:IsVisible()
    and not E.postBounty:IsVisible() and not E.share:IsVisible())
  check(T .. "poster: into my book", E.buttons[1]:IsVisible() and E.buttons[1].text._text == L.ACT_TO_OWN_BOOK
    and E.buttons[2]:IsVisible() and E.buttons[2].text._text == L.REACHB_POST)      -- (2.0.0 reach bounty: beside it the bounty for all)
  W.click(E.buttons[1]); W.settle()
  check(T .. "in the book now: the same tab, the book's own poster", ns.UI.Kit.state.filter == "reach" and ns.Store.Get("Rabe-Schwarz") ~= nil
    and E.note:IsVisible() and E.chron:IsVisible() and E.buttons[1].text._text == L.ACT_REVENGE, E.buttons[1].text._text)
  check(T .. "own poster: still why, stamp, hide; no striking out from here", E.doa._text == F(L.REALM_WHY, { victims = 10, guilds = 5, days = 3 })
    and E.stampOther.label._text == L.STAMP_MOST and E.reachHide:IsVisible() and not E.strike:IsVisible())
  ns.UI.ShowEnemy("Rabe-Schwarz"); W.tick(); W.settle()
  check(T .. "in Wanted the poster is the old one again", E.strike:IsVisible() and not E.reachHide:IsVisible() and not E.stampOther:IsVisible()
    and E.doa._text == ns.UI.Kit.Spaced(L.POSTER_DOA) and not A:IsVisible(), E.doa._text)
  W.open()

  -- prices
  ns.RealmBounty.Total = function(key) return key == "Grimm-Zorn" and 250 or 0, 1 end
  ns.RealmBounty.Has = function(key) return key == "Grimm-Zorn" end
  ns:Fire("REALM_BOUNTY_CHANGED", "Grimm-Zorn"); W.pass()
  local g
  for _, x in ipairs(W.rows()) do if x.item.key == "Grimm-Zorn" then g = x end end
  check(T .. "price with the coin", g.price:IsVisible() and g.price._text == F(L.MONEY_GOLD, { count = 250 }) and g.sign:IsVisible())
  check(T .. "price beside the photo, not under it", H.over(W, g.price, g.photo) == false and H.over(W, g.price, g.sub) == false)
  W.click(g); W.settle()
  check(T .. "price large on the poster", E.bounty._text == F(L.BOUNTY_GOLD, { count = 250 }) and E.bountyCoin:IsVisible(), E.bounty._text)

  -- filters
  local function keys() local t = {}; for _, x in ipairs(ru.items) do if x.key then t[#t + 1] = x.key end end; table.sort(t); return table.concat(t, " ") end
  local function filter(btn, word) W.click(btn); return W.pick(word) end
  check(T .. "filter: all", keys() == "Grimm-Zorn Rabe-Schwarz Zwanzig-Leute", keys())
  check(T .. "filter: bounty", filter(A.what, L.REACH_F_BOUNTY) and keys() == "Grimm-Zorn" and A.what.text._text == L.REACH_F_BOUNTY, keys())
  check(T .. "filter: my zone", filter(A.what, L.REACH_F_ZONE) and keys() == "Grimm-Zorn Zwanzig-Leute", keys())
  local map = W.G.C_Map.GetBestMapForUnit
  W.G.C_Map.GetBestMapForUnit = function() return 7 end
  W.AM.FireEvent("ZONE_CHANGED_NEW_AREA"); W.pass()
  check(T .. "filter: my zone follows me", keys() == "Rabe-Schwarz", keys())
  W.G.C_Map.GetBestMapForUnit = function() return nil end
  W.AM.FireEvent("ZONE_CHANGED_NEW_AREA"); W.pass()
  check(T .. "filter: no zone known: nobody, and the way to all", keys() == "" and X:IsVisible() and X.big._text == L.EMPTY_FILTERED_HEAD and X.step:IsVisible())
  W.G.C_Map.GetBestMapForUnit = map
  W.click(X.step); W.settle()
  check(T .. "show all", ru.what == "all" and keys() == "Grimm-Zorn Rabe-Schwarz Zwanzig-Leute")
  check(T .. "filter: killed me, nobody", filter(A.what, L.REACH_F_ME) and keys() == "", keys())
  W.kill("Grimm", "Zorn", 1); ns:Fire("REALM_LIST_CHANGED"); W.pass()
  check(T .. "filter: killed me", keys() == "Grimm-Zorn", keys())
  check(T .. "levels", filter(A.what, L.FILTER_ALL) and filter(A.band, "30-49") and keys() == "Rabe-Schwarz", keys())
  check(T .. "levels 50+", filter(A.band, "50+") and keys() == "Grimm-Zorn Zwanzig-Leute", keys())
  check(T .. "levels 1-29", filter(A.band, "1-29") and keys() == "")
  ns.UI.SetFilter("wanted"); W.tick(); W.open()
  check(T .. "the filter stays for the session", ru.band == 2 and keys() == "")
  check(T .. "all levels", filter(A.band, L.REACH_LEVELS_ALL) and keys() == "Grimm-Zorn Rabe-Schwarz Zwanzig-Leute")
  check(T .. "nothing typed: no input field in the tab", (function() for _, f in ipairs(W.BM.frames) do
    if f._kind == "EditBox" then local o = f; while o do if o == A then return false end o = o._parent end end end return true end)())

  -- hiding and the way back
  for _, x in ipairs(W.rows()) do if x.item.key == "Zwanzig-Leute" then W.click(x) end end
  W.settle()
  check(T .. "hide: the word on the poster", E.reachHide:IsVisible() and E.reachHide.text._text == L.REACH_HIDE)
  W.click(E.reachHide); W.settle()
  check(T .. "hidden: gone from the list, the next one selected", R.Hidden("Zwanzig-Leute") and keys() == "Grimm-Zorn Rabe-Schwarz" and E.current.key == "Rabe-Schwarz", keys())
  check(T .. "the filter offers the hidden with their number", filter(A.what, L.REACH_F_HIDDEN .. " (1)") and keys() == "Zwanzig-Leute", keys())
  check(T .. "the word leads back", E.reachHide.text._text == L.REACH_UNHIDE)
  W.click(E.reachHide); W.settle()
  check(T .. "back: everybody, the filter on all again", not R.Hidden("Zwanzig-Leute") and ru.what == "all" and keys() == "Grimm-Zorn Rabe-Schwarz Zwanzig-Leute", keys())
  W.click(A.what)
  local offered = false
  for _, b in ipairs(W.menu()) do if b.text._text:find(L.REACH_F_HIDDEN, 1, true) then offered = true end end
  check(T .. "nobody hidden: the filter does not offer it", not offered)
  ns.UI.Kit.HideMenu()
  -- right click
  W.click(W.rows()[1], "RightButton")
  check(T .. "right click: menu", #W.menu() == 2)
  check(T .. "menu: hide for me", W.pick(L.REACH_HIDE) and R.Hidden("Zwanzig-Leute"))
  R.Hide("Zwanzig-Leute", false); W.pass()
end

-- many players
local W = Q.world("notebook", "deDE", { join = true })
local ru, ns = W.ru, W.ns
W.wanted(50); W.open()
local A = ru.area
check("50: all there", ru.n == 50 and #ru.items == 50, ru.n)
check("50: seven rows and a bar", #W.rows() == 7 and A.scroll:IsVisible())
W.most(30); W.pass()
check("80: the tab carries no number", W.tab("reach").text._text == W.L.TAB_REACH, W.tab("reach").text._text)
check("80: at most C.MAX_ROWS", ru.n == W.R.C.MAX_ROWS, ru.n)
check("80: the 30 Most Wanted first, under their head", ru.items[1].head == "most" and ru.items[32].head == "wanted")
for _ = 1, 60 do A.list._scripts.OnMouseWheel(A.list, -1) end
local last = W.rows()
check("the wheel reaches the last row", last[#last].item == ru.items[#ru.items] and ru.offset == ru.MaxOffset())
for _ = 1, 60 do A.list._scripts.OnMouseWheel(A.list, 1) end
check("and the first", ru.offset == 0 and A.heads[1]:IsVisible() and A.heads[1].text._text == W.L.REACH_MOST)
A.scroll._scripts.OnValueChanged(A.scroll, 5)
check("the bar moves the list", ru.offset == 5 and W.rows()[1].item == ru.items[6])

-- the list is read only when something changed, and only while the tab is open
W.tick(3); W.settle()      -- (the alarm asks once after a change whether there are bounties: Alert.Watch)
local reads, list = 0, W.R.List
W.R.List = function(f) reads = reads + 1; return list(f) end
ns.UI.Refresh(); ns.UI.Refresh(); W.settle()
check("a refresh of the book reads nothing", reads == 0, reads)
ns:Fire("REALM_LIST_CHANGED"); ns:Fire("REALM_LIST_CHANGED"); W.pass()
check("two changes at once: read once", reads == 1, reads)
ns.UI.SetFilter("wanted"); W.pass(); reads = 0
ns:Fire("REALM_LIST_CHANGED"); W.pass()
check("tab closed: nothing is read", reads == 0, reads)
W.open()
check("opened again: read once", reads == 1, reads)
W.frame("DeathNoteFrame"):Hide(); reads = 0
ns:Fire("REALM_LIST_CHANGED"); W.pass()
check("book closed: nothing is read", reads == 0, reads)
W.ns:Fire("TOGGLE_UI"); W.pass()
check("and once when it opens", reads == 1, reads)
-- in a fight the last list stays
W.combat(true)
W.gank("Neu Imkampf", 10, 5, 3); ns:Fire("ENEMY_UPDATED", "x", "seen"); W.pass()
check("in combat the list stands still", reads == 1 and W.R.Get("Neu-Imkampf") ~= nil, reads)
W.combat(false); W.pass()
check("after the fight it follows", reads == 2, reads)
Q.done("reach200 liste")
