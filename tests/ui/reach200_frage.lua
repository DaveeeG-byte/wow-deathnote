-- 2.0.0 reach: the first question. A page in the tab, nothing pops up; without a yes no SetJoin(true), no channel; both
-- answers; the way back (button in the tab, switch in the House Rules); the way of a new player in three clicks.
local Q = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reach200.lua")
local check = Q.check
for _, theme in ipairs(Q.THEMES) do
  local T = theme .. ": "
  local W = Q.world(theme, "deDE", {})
  local ns, R, ru, L = W.ns, W.R, W.ru, W.L
  local joins = {}
  local set = R.SetJoin
  R.SetJoin = function(v) joins[#joins + 1] = v; return set(v) end
  ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
  check(T .. "opening the book asks nothing", #joins == 0 and not (ru.ask and ru.ask:IsVisible()))
  W.click(W.tab("reach")); W.settle()
  local S = ru.ask
  check(T .. "the question stands on the page", S:IsVisible() and S.yes:IsVisible() and S.no:IsVisible() and S.head._text == L.REACH_ASK)
  check(T .. "looking at it joins nothing", #joins == 0 and R.Joined() == nil and not R.Enabled())
  local said = {}
  for _, fs in ipairs(S.parts) do said[fs._text] = true end
  check(T .. "what is sent, what never, and that it cannot be taken back",
    said[L.REACH_SENT_1] and said[L.REACH_SENT_2] and said[L.REACH_NEVER] and said[ns.F(L.REACH_HONEST, { days = R.C.WINDOW_DAYS })])
  check(T .. "no list, no views, no filter before the answer", not ru.area.list:IsVisible() and not ru.area.what:IsVisible() and not ru.area.views[1]:IsVisible())
  -- no
  W.click(S.no); W.settle()
  check(T .. "guild and friends only: SetJoin(false) once, never true", #joins == 1 and joins[1] == false and R.Joined() == false)
  check(T .. "the page says so and offers only the way in", S:IsVisible() and S.now._text == L.REACH_OUT and S.now:IsVisible() and S.yes:IsVisible() and not S.no:IsVisible())
  -- yes: tab (1), join (2), row (3)
  W.click(S.yes); W.settle()
  check(T .. "join in: SetJoin(true), the list is there", joins[2] == true and R.Enabled() and ru.area.list:IsVisible() and not S:IsVisible())
  W.wanted(3); W.pass()
  W.click(W.rows()[2]); W.settle()
  check(T .. "third click: his poster", W.P().enemy:IsVisible() and W.P().enemy.current.key == W.rows()[2].item.key)
  -- out again in the tab
  W.leave()
  check(T .. "the button in the tab leaves", joins[3] == false and S:IsVisible() and not ru.area.list:IsVisible())
  -- the switch in the House Rules says the same
  ns.UI.OpenPanel("settings"); ns.UI.Kit.state.spage = 3; ns.UI.FillSettings(); W.tick(); W.settle()
  local cb
  for _, c in ipairs(W.RP().settings.checks) do if c.opt.path == "reach.join" then cb = c end end
  check(T .. "House Rules: the switch is there and off", cb ~= nil and cb:IsVisible() and not cb:GetChecked())
  cb:SetChecked(true); W.click(cb); W.settle()
  check(T .. "House Rules: on", joins[4] == true and R.Enabled() and cb:GetChecked() and cb.cross:IsShown())
  cb:SetChecked(false); W.click(cb); W.settle()
  check(T .. "House Rules: off", joins[5] == false and not R.Enabled() and not cb:GetChecked())
  check(T .. "it is no stored setting of its own", (_G.DeathNoteDB.settings.reach or nil) == nil)
end
-- the switch in the House Rules before the first answer: it does not join, it leads to the question (hunt feature 10)
do
  local W = Q.world("notebook", "deDE", {})
  local ns = W.ns
  ns:Fire("TOGGLE_UI"); W.tick()
  ns.UI.OpenPanel("settings"); ns.UI.Kit.state.spage = 3; ns.UI.FillSettings(); W.tick(); W.settle()
  local cb
  for _, c in ipairs(W.RP().settings.checks) do if c.opt.path == "reach.join" then cb = c end end
  cb:SetChecked(true); W.click(cb); W.settle()
  check("first time in the House Rules: not joined, the question lies open", W.R.Joined() == nil and W.ru.ask and W.ru.ask:IsVisible()
    and not W.RP().settings:IsVisible() and ns.UI.Kit.state.filter == "reach")
  local said = {}
  for _, fs in ipairs(W.ru.ask.parts) do said[fs._text or ""] = true end
  check("the question names what a bounty sends, too", said[W.L.REACH_SENT_3])
  W.click(W.ru.ask.yes); W.settle()
  check("the answer there joins", W.R.Joined() == true)
end
Q.done("reach200 frage")
