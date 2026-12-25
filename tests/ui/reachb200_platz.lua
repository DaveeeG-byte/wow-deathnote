-- 2.0.0 reach bounty: nothing lies over anything, nothing leaves its page, nothing is cut without its tooltip: every page of
-- the view, the poster and the sheet "Bounty on X" in all four covers and all 21 languages, with long names and amounts; the
-- buttons stand in the same places everywhere.
--   luajit tests/ui/reachb200_platz.lua . [language ...]
local B = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reachb200.lua")
local check = B.check
local langs = {}
for i = 2, #arg do langs[#langs + 1] = arg[i] end
if #langs == 0 then langs = B.LANGS end
local ME, LONG = "Maximilianus Wunderkammer", "Bartholomaeus Donnerschlag"
local anchors
for _, theme in ipairs(B.THEMES) do
  for _, lang in ipairs(langs) do
    local W = B.world(theme, lang, { me = ME, gold = 99999, plain = true })
    local ns, L, ui = W.ns, W.L, W.ui
    local T = theme .. " " .. lang .. " "
    local key = W.gank("Konstantinopolus Schwarzenberg", 20, 5, 3, { guild = "Die Schlaechter von Sturmwind" })
    W.gank("Kurz Um", 10, 5, 3); W.pass()
    local F
    local function clean(what) W.settle(); F = W.frame("DeathNoteFrame"); B.clean(W, T .. what, F) end
    W.view(); clean("empty")
    W.bounty(LONG, 30000, key); W.bounty("Anna Apfel", 40000, key); W.bounty("Cora Klee", 5, "Kurz-Um")
    clean("list and poster")
    W.press(L.REACHB_POST); clean("sheet, empty")
    W.type("99999"); W.type("9"); clean("sheet, at the limit")
    local real = W.B.CanPost
    for _, why in ipairs({ "off", "key", "me", "ours", "tier", "cap", "money", "debt" }) do
      W.B.CanPost = function() return false, why end
      ui.FillPost()
      if why ~= "off" or theme == "notebook" then clean("sheet, " .. why) end
    end
    W.B.CanPost = real; ui.FillPost()
    W.gold = nil; ui.FillPost(); ui.post.gold:SetText("99998"); ui.FillPost(); W.click(ui.post.go)
    clean("poster with my own")
    W.click(W.row("own")); clean("my own bounty")
    W.press(L.REACHB_RAISE); clean("sheet, raise"); W.click(ui.post.back)
    -- claims
    local t0 = W.B.OwnList()[1].t
    W.AM.epoch = W.AM.epoch + 300
    local wit = ns.RealmHonor.Witnesses
    ns.RealmHonor.Witnesses = function() return { { name = "Anna Apfel" }, { name = LONG }, { name = "Cora Klee" }, { name = "Dora Lang" }, { name = "Emil Rot" } } end
    W.hear({ W.msg(LONG, "C", { ME, key, t0 + 100, t0, 1434 }, ME), W.msg("Dora Lang", "C", { ME, key, t0 + 200, t0, 1434 }, ME) })
    W.settle()
    local claims = {}
    for _, c in ipairs(W.B.Claims()) do claims[c.by] = c end
    ui.OpenClaim(claims[LONG]); clean("claim, open")
    local s = {}
    local l0, b0 = W.rect(F)
    for _, f in ipairs({ ui.sheet.ways[1], ui.sheet.ways[3], ui.sheet.acts[1], ui.sheet.acts[2], ui.sheet.stamp }) do
      local l, b = W.rect(f); s[#s + 1] = ("%.0f/%.0f"):format(l - l0, b - b0)
    end
    s = table.concat(s, " ")
    anchors = anchors or s
    check(T .. "the buttons in the same places as everywhere", s == anchors, s .. " / " .. anchors)
    W.press(L.DEBT_PREPARE); clean("claim, to the mailbox")
    ns.RealmHonor.Witnesses = wit
    ui.OpenClaim(claims["Dora Lang"]); clean("claim, later")
    ui.OpenClaim(claims[LONG]); W.press(L.ACT_DECLINE); clean("claim, declined")
    W.press(L.ACT_REOPEN); W.press(L.ACT_PAID); clean("claim, reported")
    W.hear({ W.msg(LONG, "R", { ME, key, t0 + 100, t0, 99998, "h" }) }); clean("claim, paid")
    -- earned
    W.bounty(LONG, 30000, key)
    W.kill9("Konstantinopolus Schwarzenberg"); W.settle()
    for _, x in ipairs(W.B.Earned()) do
      if x.owner == LONG then
        for _, st in ipairs({ "sent", "open", "reported", "declined", "gone", "paid" }) do
          x.state, x.un = st, nil
          ui.OpenEarned(x); clean("earned, " .. st)
          if st == "reported" then W.press(L.REACHB_NOT); clean("earned, too early"); x.un = _G.time(); ns.UI.Refresh(); clean("earned, told") end
        end
      end
    end
    check(T .. "earned was shown", #W.B.Earned() >= 1)
    W.combat(false)
    -- the manual: "?" opens the chapter of this view; short, nothing open; the contents hold every chapter
    ns.RealmUI.Open("bounty"); W.settle()
    W.click(F.help); clean("manual, bounties for all")
    local Hp, ch = W.RP().help, nil
    local M = ns.UI.Manual(true)
    for _, c in ipairs(M.chapters) do if c.id == "reachb" then ch = c end end
    check(T .. "? opens its chapter", ch ~= nil and Hp:IsVisible() and Hp.head.full == ch.title, Hp.head.full)
    local all, words = "", 0
    for _, p in ipairs(ch.paras) do all = all .. " " .. p[1] .. " " .. p[2] end
    for _ in all:gmatch("%S+") do words = words + 1 end
    check(T .. "its words of the surface, short", all:find(L.REACHB_POST, 1, true) and all:find(L.REACH_V_BOUNTY, 1, true) and not all:find("[{}]") and words <= 150, words)
    ns.UI.ClosePanel()
    ns.FeudUI.ShowClaims(); W.tick(); clean("Bounties > Claims")
    check(T .. "no error", W.errors() == 0, select(2, W.errors()))
  end
end
B.done("reachb200 platz")
