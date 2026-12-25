-- 2.0.0 reach: the place where the views Bounties and Avengers hang themselves in (RealmUI.RegisterView): honest page until
-- then, build once, show and hide in turn, the number beside the word, the empty page, an error costs only that view.
local Q = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reach200.lua")
local check = Q.check
local W = Q.world("trade", "deDE", { join = true })
local ns, ru, L = W.ns, W.ru, W.L
W.wanted(2); W.open(); W.pass()
local A = ru.area
local function word(id) for _, b in ipairs(A.views) do if b.view == id then return b end end end
ru.specs, ru.hosts = {}, {}      -- (as before the two views came)
check("three words, the first is on", A.views[1]:IsVisible() and A.views[2]:IsVisible() and A.views[3]:IsVisible() and A.views[1].mark:IsShown() and not A.views[2].mark:IsShown())
W.click(word("bounty")); W.settle()
local X = W.RP().empty
check("nobody hung in yet: an honest page", X:IsVisible() and X.big._text == L.EMPTY_REACH_SOON_HEAD and not A.list:IsVisible() and not A.what:IsVisible() and A.sees:IsVisible())
local log, n, empty = {}, 7, false
local left, right
check("only the two views", ru.RegisterView("wanted", { build = function() end }) == false and ru.RegisterView("bounty", {}) == false)
check("hang in", ru.RegisterView("bounty", {
  build = function(l, r) left, right = l, r; log[#log + 1] = "build"
    l.t = ns.Look.Text(l, "body", 11, ns.Look.INK); l.t:SetPoint("TOPLEFT"); l.t:SetText("links")
    r.t = ns.Look.Text(r, "body", 11, ns.Look.INK); r.t:SetPoint("TOPLEFT"); r.t:SetText("rechts") end,
  show = function(l, r) log[#log + 1] = (l == left and r == right) and "show" or "?"; if empty then return "empty" end end,
  hide = function() log[#log + 1] = "hide" end, count = function() return n end, empty = "bucashed" }))
W.tick(); W.settle()
check("built once, shown, visible on both sides", log[1] == "build" and log[2] == "show" and left.t:IsVisible() and right.t:IsVisible() and not X:IsVisible(), table.concat(log, " "))
check("measures of the area", left:GetWidth() == 380 and left:GetHeight() == 412 and right:GetWidth() == 352 and right:GetHeight() == 452, left:GetWidth() .. "x" .. left:GetHeight() .. " " .. right:GetWidth() .. "x" .. right:GetHeight())
check("the number beside the word", word("bounty").text._text:find("7", 1, true) ~= nil and word("bounty").mark:IsShown())
local l, b, r, t = W.rect(left)
local vl, vb = W.rect(word("bounty"))
local sl, sb, sr, st = W.rect(A.sees)
check("the area lies between the words and the foot line", t <= vb + 0.5 and b >= st - 0.5, ("%s %s / %s %s"):format(t, vb, b, st))
W.click(word("wanted")); W.settle()
check("left: hide once, both sides gone", log[#log] == "hide" and not left:IsVisible() and not right:IsVisible() and A.list:IsVisible())
W.click(word("bounty")); W.settle()
local builds = 0
for _, x in ipairs(log) do if x == "build" then builds = builds + 1 end end
check("again: not built again", builds == 1 and left:IsVisible())
empty = true; ns.UI.Refresh(); W.settle()
check("empty: the empty page of the view", X:IsVisible() and X.big._text == L.EMPTY_BUCASHED_HEAD and not right:IsVisible() and left:IsVisible(), X.big._text)
empty = false
W.click(A.rules); W.settle()
check("the rules lie over it", ru.rules:IsVisible() and not right:IsVisible())
W.click(word("bounty")); W.settle()
check("a click on the word closes the rules", not ru.rules:IsVisible() and right:IsVisible())
ns.UI.SetFilter("wanted"); W.tick(); W.settle()
check("another tab: hide, nothing left over", log[#log] == "hide" and not left:IsVisible() and not right:IsVisible())
check("RealmUI.Open(view)", ru.Open("bounty") and left:IsVisible() and ns.UI.Kit.state.filter == "reach")
local first = ru.items[#ru.items]
check("RealmUI.Open(wanted, key): his poster", ru.Open("wanted", ns.Util.KeyFor("Waaac", "Gesucht")) and W.P().enemy.current.key == ns.Util.KeyFor("Waaac", "Gesucht"))
-- an error in a view
local errs = 0
ns.ReportError = function() errs = errs + 1 end
ru.RegisterView("avengers", { build = function() error("kaputt") end, show = function() error("kaputt") end, count = function() error("kaputt") end })
W.click(word("avengers")); W.settle()
check("an error costs only this view", errs > 0 and A:IsVisible() and A.sees:IsVisible())
W.click(word("wanted")); W.settle()
W.gank("Neu Dazu", 5, 3, 2); W.pass()
check("the rest goes on", #W.rows() == 3 and W.P().enemy:IsVisible())
Q.done("reach200 ansichten")
