-- 2.0.0 reach: nothing lies over anything, nothing leaves the book, nothing is cut without its tooltip: every page of the tab
-- in all four covers and all 21 languages, with long names, prices, the longest states; the anchors are the same everywhere.
--   luajit tests/ui/reach200_platz.lua . [language ...]
local Q = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reach200.lua")
local check = Q.check
local langs = {}
for i = 2, #arg do langs[#langs + 1] = arg[i] end
if #langs == 0 then langs = Q.LANGS end
local anchors
for _, theme in ipairs(Q.THEMES) do
  for _, lang in ipairs(langs) do
    local W = Q.world(theme, lang, {})
    local ns, ru, L = W.ns, W.ru, W.L
    local T = theme .. " " .. lang .. " "
    W.open()
    local F, A = W.frame("DeathNoteFrame"), ru.area
    Q.clean(W, T .. "question", F)
    W.click(ru.ask.no); W.settle(); Q.clean(W, T .. "guild and friends only", F)
    W.click(ru.ask.yes); W.settle(); Q.clean(W, T .. "empty", F)
    local enabled = W.R.Enabled      -- the side of the character is not known yet: its sentence, large on the right too
    W.R.Enabled = function() return false end
    ns:Fire("REALM_STATE", "off"); W.tick(1); W.settle(); Q.clean(W, T .. "side unknown", F)
    check(T .. "side unknown: the sentence is not cut", A.say._text == L.REACH_ST_NOSIDE and not A.say:IsTruncated() and not W.RP().empty.big:IsTruncated())
    W.R.Enabled = enabled
    ns:Fire("REALM_STATE", "live"); W.tick(1); W.settle()
    W.gank("Maximilianus Wunderkammer", 20, 5, 3, { guild = "Die Schlaechter von Sturmwind" })
    W.gank("Bartholomaeus Donnerschlag", 10, 5, 3, { vl = 60, map = 7 })
    W.wanted(8)
    ns.RealmBounty.Total = function(key) return key:find("^M") and 99999 or key:find("^B") and 50 or 0, 2 end
    ns.RealmBounty.Has = function() return true end
    for _, id in ipairs({ "bounty", "avengers" }) do ru.RegisterView(id, { build = function() end, count = function() return 12 end }) end
    W.pass()
    for _, st in ipairs({ "waiting", "live", "alone", "blocked", "full", "moved" }) do
      ns.RealmNet = { State = function() return st end }
      ns:Fire("REALM_STATE", st); W.tick(1); W.settle()
      if st == "live" or lang == langs[1] or theme == "notebook" then Q.clean(W, T .. st, F) end
    end
    ns.Store.AddManual("Bartholomaeus", "Donnerschlag"); W.kill("Bartholomaeus", "Donnerschlag", 3); ns.Store.AddRevenge("Bartholomaeus-Donnerschlag", true)
    W.pass()
    for _, r in ipairs(W.rows()) do if r.item.key == "Bartholomaeus-Donnerschlag" then W.click(r) end end
    W.settle(); Q.clean(W, T .. "poster from the book", F)
    local under
    for _, r in ipairs(W.rows()) do
      local px = W.rect(r.photo)
      for _, k in ipairs({ "name", "sub", "price", "right" }) do
        local _, _, x = W.rect(r[k])
        if r[k]:IsVisible() and x and x > px + 0.5 then under = k .. " " .. r.name._text end
      end
    end
    check(T .. "nothing of a row under its photo", under == nil, under)
    W.click(W.rows()[4]); W.settle(); Q.clean(W, T .. "poster of a wanted player", F)
    W.click(A.what); check(T .. "filter menu", #W.menu() == 4); W.pick(L.REACH_F_ME); W.click(A.band); W.pick("30-49")
    Q.clean(W, T .. "filtered", F)
    W.click(W.RP().empty.step); W.settle()
    W.click(A.rules); W.settle(); Q.clean(W, T .. "rules", F)
    -- stopping with a bounty, a debt and earnings open: the question in the button, the page afterwards
    local B = ns.RealmBounty
    local own, claims, earned = B.OwnList, B.Claims, B.Earned
    B.OwnList = function() return { { key = "x", char = "y", g = 99999, t = 0, left = 9 } } end
    B.Claims = function() return { { state = "open", g = 99999, t = 0, by = "Anna Berg", key = "x" } } end
    B.Earned = function() return { { state = "open", g = 99999, t = 0, owner = "Anna Berg", key = "x" } } end
    W.click(ru.rules.leave); W.settle(); Q.clean(W, T .. "really stop", F)
    check(T .. "really stop: three sentences, nothing cut", #ru.LeaveLines() == 3 and not ru.rules.leave.text:IsTruncated() and not ru.rules.leave.text.cut)
    W.click(ru.rules.leave); W.settle(); Q.clean(W, T .. "stopped with something open", F)
    B.OwnList, B.Claims, B.Earned = own, claims, earned
    W.click(ru.ask.yes); W.settle()
    -- the hidden: the word at the foot, everybody hidden
    ru.SetWhat("all", 1); W.settle()
    for i = 1, #ru.items do if ru.items[i].key then W.R.Hide(ru.items[i].key, true) end end
    ru.SetWhat("all", 1); W.settle(); Q.clean(W, T .. "everybody hidden", F)
    check(T .. "everybody hidden: head, step, word", W.RP().empty.big._text == L.EMPTY_REACH_HID_HEAD and A.hidden:IsVisible())
    ru.SetWhat("hidden", 1); W.settle(); Q.clean(W, T .. "the hidden", F)
    check(T .. "the word on the poster is whole", W.P().enemy.reachHide:IsVisible() and not W.P().enemy.reachHide.text:IsTruncated())
    for i = 1, #ru.items do if ru.items[i].key then W.R.Hide(ru.items[i].key, false) end end
    ru.SetWhat("all", 1); W.settle(); W.click(A.rules); W.settle()
    -- the last rule can be read (the page rolls when it must)
    local pg = ru.rules.page
    check(T .. "rules: all of them reachable", pg.used <= pg.viewH + pg.range + (pg.pin or 0) + 0.5)
    ns.UI.OpenPanel("settings"); ns.UI.Kit.state.spage = 3; ns.UI.FillSettings(); W.tick(); W.settle()
    Q.clean(W, T .. "House Rules", F)
    -- the same places in every cover (Notizbuch gives the measure per language of the fixed ones)
    ns.UI.ClosePanel(); W.settle()
    local s = {}
    for _, f in ipairs({ A.say, A.list, A.rules, A.sees }) do
      local l, b, r, t = W.rect(f); local L0, B0 = W.rect(F)
      s[#s + 1] = ("%.0f/%.0f"):format(l - L0, t - B0)
    end
    s = table.concat(s, " ")
    anchors = anchors or s
    check(T .. "the same places as everywhere", s == anchors, s .. " / " .. anchors)
  end
end
Q.done("reach200 platz")
