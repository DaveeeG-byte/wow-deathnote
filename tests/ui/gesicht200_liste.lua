-- 2.0.0 face: signs and colours of the rows, the standing as a statement at its limits (0:0, 1:3, 3:3, 4:3), the bounty as
-- a price with a coin, the class colour in its three places, the next step on an empty page. All four covers; the places
-- (nothing overlaps, nothing outside the row) also in the languages with the longest words.
-- Usage: luajit tests/ui/gesicht200_liste.lua <project>
local H = dofile((arg[0]:match("^(.*)/") or ".") .. "/_gesicht200.lua")
local check, J = H.check, H.J

local function mean(Look, fs, sign, kind)
  local c, path = Look.Meaning(kind)
  return H.same(fs._tc, c) and sign:IsVisible() and sign._tex == path and H.same(sign._vc, c)
end
-- the pieces of a row apart from each other and inside the row
local function apart(W, r, what)
  local bad = {}
  local P = { name = r.name, sub = r.sub, mark = r.mark, sign = r.sign, price = r.price, icon = r.icon, bar = r.classBar, edge = r.classEdge, coin = r.coin }
  local shown = {}
  for k, f in pairs(P) do if f:IsVisible() and (f._kind ~= "FontString" or (f._text or "") ~= "") then shown[#shown + 1] = k end end
  table.sort(shown)
  for i = 1, #shown do
    if not H.inside(W, P[shown[i]], r) then
      local l, b, rr, t = W.rect(P[shown[i]])
      local L, B, R, T = W.rect(r)
      if l and (l < L - 0.5 or rr > R + 0.5) then bad[#bad + 1] = shown[i] .. " outside" end
    end
    for j = i + 1, #shown do
      if H.over(W, P[shown[i]], P[shown[j]]) then bad[#bad + 1] = shown[i] .. "/" .. shown[j] end
    end
  end
  check(what, #bad == 0, table.concat(bad, ", "))
end

for _, case in ipairs({ { "notebook", "deDE" }, { "harbor", "deDE" }, { "trade", "deDE" }, { "parchment", "deDE" },
                        { "notebook", "enUS" }, { "trade", "ruRU" }, { "harbor", "plPL" }, { "parchment", "frFR" }, { "trade", "ukUA" },
                        { "notebook", "huHU" }, { "harbor", "koKR" } }) do
  local theme, code = case[1], case[2]
  local T = theme .. " " .. code .. ": "
  local W = H.world(theme, code)
  local ns, Look, G, L, F = W.ns, W.ns.Look, W.G, W.ns.L, W.ns.F
  local tip
  G.GameTooltip.SetText = function(_, t, r, g, b) tip = { t, r, g, b } end
  G.GameTooltip.AddLine = function(_, t) tip[#tip + 1] = t end

  -- the statement at its limits
  local function word(m, h, st) local w, k = Look.StandWord(m, h, st); return w, k end
  local w, k = word(0, 0); check(T .. "0:0 says nothing", w == nil and k == nil, w)
  w, k = word(1, 3); check(T .. "1:3 two still open", w == F(L.STAND_OPEN_N, { count = 2 }) and w:find("2", 1, true) and k == "open", w)
  w, k = word(0, 1); check(T .. "0:1 one still open", w == F(L.STAND_OPEN_N, { count = 1 }) and k == "open", w)
  w, k = word(3, 3); check(T .. "3:3 settled", w == L.STATE_EVEN and k == "done", w)
  w, k = word(4, 3); check(T .. "4:3 one ahead", w == F(L.STAND_AHEAD_N, { count = 1 }) and w:find("1", 1, true) and k == "done", w)
  w, k = word(1, 3, "pardoned"); check(T .. "pardoned rests", w == L.TIP_PARDONED and k == "rest", w)
  check(T .. "nothing known: nil", Look.StandWord(nil, 3) == nil)

  local open = W.kill("Olafinius", "Offenbarungseid", 3); ns.Store.AddRevenge(open, true)
  local plain = W.kill("Paul", "Pur", 2, { class = "MAGE" })
  local even = W.kill("Erna", "Eben", 3); for _ = 1, 3 do ns.Store.AddRevenge(even, true) end
  local ahead = W.kill("Udo", "Ueber", 3); for _ = 1, 4 do ns.Store.AddRevenge(ahead, true) end
  local out = W.kill("Paula", "Pardon", 2); ns.Store.AddRevenge(out, true); ns.Store.SetStatus(out, "pardoned")
  local hand = ns.Store.AddManual("Hanno", "Hand")
  ns:Fire("TOGGLE_UI"); W.tick(); ns.UI.SetFilter("wanted"); W.tick(); W.settle()
  local function row(key, text, kind, what)
    local r = W.rowOf(key)
    check(T .. "row " .. what, r and (r.mark._text or "") == text and (kind == nil and not r.sign:IsVisible() or kind and mean(Look, r.mark, r.sign, kind)), r and r.mark._text)
    if r then apart(W, r, T .. "row " .. what .. ": nothing overlaps") end
    return r
  end
  local r = row(open, F(L.STAND_OPEN_N, { count = 2 }) .. " · 1 : 3", "open", "1:3")
  row(plain, F(L.STAND_OPEN_N, { count = 2 }) .. " · 0 : 2", "open", "0:2 before my first kill")
  row(even, L.STATE_EVEN .. " · 3 : 3", "done", "3:3")
  row(ahead, F(L.STAND_AHEAD_N, { count = 1 }) .. " · 4 : 3", "done", "4:3")
  row(out, "1 : 2", "rest", "pardoned")
  row(hand, "", nil, "0:0 by hand")

  -- class colour: the bar, the tooltip; never on the paper
  check(T .. "class bar in the class colour", r and r.classBar:IsVisible() and H.same(r.classBar._color, { Look.ClassRGB("ROGUE") }))
  check(T .. "name on the paper in ink or red", r and (H.same(r.name._tc, Look.INK) or H.same(r.name._tc, Look.RED)))
  if r then r._scripts.OnEnter(r) end
  check(T .. "tooltip: name in the class colour", tip and tip[1] == Look.Name(ns.Store.Get(open)) and H.same({ tip[2], tip[3], tip[4] }, { Look.ClassRGB("ROGUE") }), tip and tip[1])
  check(T .. "tooltip: what the numbers mean", tip and tip[#tip] == F(L.STAND_TIP, { mine = 1, his = 3 }), tip and tip[#tip])
  local rh = W.rowOf(hand)
  check(T .. "no class: no bar", rh and not rh.classBar:IsVisible() and not rh.classEdge:IsVisible())
  if rh then rh._scripts.OnEnter(rh) end

  -- a posted bounty: coin on the poster beside the sum, the book's value without it
  local E = W.poster(open)
  check(T .. "book value: no coin", not E.bountyCoin:IsVisible())
  local posted = ns.Bounty.Set(open, 50)
  W.tick(1); W.poster(plain); E = W.poster(open)
  check(T .. "posted bounty on the poster: sum in gold with the coin", E.bountyLabel._text ~= nil and mean(Look, E.bounty, E.bountyCoin, "gold"), tostring(posted) .. " " .. tostring(E.bounty._text))
  local cl, _, cr = W.rect(E.bountyCoin)
  local half = (W.BM.Unbounded(E.bounty) or 0) / 2
  local bl, _, br = W.rect(E.bounty)
  check(T .. "coin left of the sum, on the poster", cl and cr <= (bl + br) / 2 - half + 0.5 and cl >= select(1, W.rect(E)) + 14)
  ns.UI.SetFilter("bounty"); W.tick(); W.settle()
  r = W.rowOf(open)
  check(T .. "tab Bounties: the price at the right with the coin", r and r.price:IsVisible() and r.price._text == F(L.MONEY_GOLD, { count = "50" }) and mean(Look, r.price, r.sign, "gold")
    and (r.mark._text or "") == "", r and r.price._text)
  check(T .. "tab Bounties: the sum not twice", r and not (r.sub._text or ""):find("50", 1, true), r and r.sub._text)
  if r then apart(W, r, T .. "price row: nothing overlaps") end
  local S = select(4, ns.UI.Kit.Frames()).bounty
  check(T .. "sheet of the target: coin beside the sum", S and S.coin:IsVisible() and S.sum:IsVisible() and H.same(S.sum._tc, Look.COLOR.meanGold))
  -- the same row frame in another tab: the price is gone, the sign small again
  ns.UI.SetFilter("wanted"); W.tick(); W.settle()
  r = W.rowOf(open)
  check(T .. "back in Wanted: mark and small sign", r and not r.price:IsVisible() and r.sign:GetWidth() == 10 and mean(Look, r.mark, r.sign, "open"))
  -- a client without the pictures: the words stand alone
  W.BM.missingMedia["sign_open.tga"] = true
  ns.UI.Refresh(); W.tick(1); W.settle()
  r = W.rowOf(open)
  check(T .. "sign missing: the word stays, no empty sign", r and not r.sign:IsVisible() and (r.mark._text or ""):find("1 : 3", 1, true) ~= nil)
  W.BM.missingMedia["sign_open.tga"] = nil
  local n, first = W.errors()
  check(T .. "no errors", n == 0, first)
end

-- empty pages: a picture of the cover and the next step
for _, theme in ipairs(H.THEMES) do
  local T = theme .. " empty: "
  local W = H.world(theme)
  local ns, L = W.ns, W.ns.L
  ns:Fire("TOGGLE_UI"); W.tick(); ns.UI.SetFilter("wanted"); W.tick(); W.settle()
  local _, LP, RP, P = ns.UI.Kit.Frames()
  local X = RP.empty
  check(T .. "Wanted: silhouette in a frame", X:IsVisible() and X.pic:IsVisible() and X.pic._tex == ns.Look.MEDIA .. theme .. "_face.tga" and X.frame:IsVisible())
  check(T .. "Wanted: enter a name", X.step:IsVisible() and X.step.text._text == L.EMPTY_STEP_ADD, X.step.text._text)
  check(T .. "button below the words, inside the page", H.over(W, X.step, X.tiny) == false and H.inside(W, X.step, RP) and H.over(W, X.step, X.small) == false)
  check(T .. "frame above the headline", H.over(W, X.frame, X.big) == false)
  W.click(X.step)
  check(T .. "click: the search field has the keyboard", W.BM.focus == LP.search)
  LP.search:SetText("Nina Neu"); LP.search._scripts.OnTextChanged(LP.search, true); W.tick(1); W.settle()
  check(T .. "no match: the same button enters the name", X.step:IsVisible() and X.step.text._text == L.EMPTY_STEP_ADD)
  W.click(X.step); W.tick(1); W.settle()
  check(T .. "the name is in the book", ns.Store.Find("Nina Neu") ~= nil and not X:IsVisible())
  ns.UI.SetFilter("journal"); W.tick(); W.settle()
  check(T .. "Death Log: nothing to do, no button", X:IsVisible() and not X.step:IsVisible())
  ns.UI.SetFilter("bounty"); W.tick(); W.settle()
  check(T .. "Bounties: post a bounty", X.step:IsVisible() and X.step.text._text == L.ACT_POST_BOUNTY, X.step.text._text)
  W.click(X.step); W.tick(1)
  check(T .. "click opens its sheet", RP.bountyPost ~= nil and RP.bountyPost:IsVisible())
  local n, first = W.errors()
  check(T .. "no errors", n == 0, first)
end
J.done("gesicht200 liste")
