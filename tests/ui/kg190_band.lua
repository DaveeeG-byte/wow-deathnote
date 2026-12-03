-- 1.9.0 bounty (K1): the band carries six tabs (Bounties fourth). Every tab with a three-digit number ("  999", the
-- open cases in red) in 4 covers x 21 languages: no tab text is cut (the fitted size counts, an ellipsis with tooltip
-- does not pass), no tab overlaps the next or reaches the "?", and the font is never smaller than the smallest size the
-- band could choose before (GF.FIT_TAB / GF.BAND_SIZES). Call from the project root: luajit tests/ui/kg190_band.lua .
-- 1.9.0 package 3 (rewritten): Unsolved is a view of the Death Log, the band carries five tabs (Bounties third), the red
-- number stands on the Death Log.
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile(DIR .. "/tests/ui/layout_kit.lua")(DIR, "kg190_band")
local LANGS = { "deDE", "enUS", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
  "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }
local UIF = { "Alert.lua", "UI.lua", "Extras.lua", "Humor.lua", "FeudUI.lua", "BountyUI.lua" }
local smallest = {}
for _, theme in ipairs({ "notebook", "harbor", "trade", "parchment" }) do
  for _, lang in ipairs(LANGS) do
    local ns = K.world(lang, { ui = UIF, before = function()
      _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = lang, ui = { theme = theme } },
        enemies = {}, deaths = {} }
    end })
    local BM, G = K.BM, K.G
    -- the rap sheet's tab too: one own kill
    ns.Store.AddManual("Grimm", "Bart")
    K.tick(30); K.settle()
    ns:Fire("TOGGLE_UI"); K.tick(); K.settle()
    local GF = ns.UI.JK.GF
    GF.TabText = function(t, on)
      if t.id == "record" then return t.label end
      local sep = GF.TabSep and GF.TabSep() or "  "
      if t.id == "journal" then return t.label .. sep .. (on and ns.Look.HEX.tabOnAccent or ns.Look.HEX.accentOnCover) .. "999|r" end
      return t.label .. sep .. "999"
    end
    local F = rawget(G, "DeathNoteFrame")
    if ns.UI.JK.state then ns.UI.JK.state.filter = "bounty" end
    -- the rap sheet's tab shows while the rap sheet is kept and there is a victim: force it shown for the worst case
    for _, tb in ipairs(F.tabs) do if tb.id == "record" then tb:Show() end end
    F.tabSig = nil
    ns.UI.JK.Refresh(); K.settle()
    for _, tb in ipairs(F.tabs) do if tb.id == "record" then tb:Show() end end
    F.tabSig = nil
    ns.UI.JK.Refresh(); K.settle()
    local id = ("%s %s"):format(theme, lang)
    local shown, worst, what, list = 0, -999, nil, {}
    for _, tb in ipairs(F.tabs) do
      if tb:IsShown() then
        shown = shown + 1
        list[#list + 1] = tb
        local over = (BM.Unbounded(tb.text) or 0) - (tb.text._wset and tb.text._w or tb._w or 0)
        if over > worst then worst, what = over, tb.text._text end
        local size = tb.text.fontSize or (tb.text._font and tb.text._font[2])
        if size then smallest[id] = math.min(smallest[id] or 99, size) end
      end
    end
    table.sort(list, function(a, b) return select(4, a:GetPoint(1)) < select(4, b:GetPoint(1)) end)
    local overlap, order = false, {}
    for i, tb in ipairs(list) do
      order[#order + 1] = tb.id
      local x = select(4, tb:GetPoint(1))
      local nx = list[i + 1] and select(4, list[i + 1]:GetPoint(1))
      if nx and x + tb:GetWidth() > nx then overlap = true end
      if i == #list and x + tb:GetWidth() > GF.TAB_X1 then overlap = true end
    end
    K.check(id .. ": five tabs (package 3: Unsolved is a view)", shown == 5, shown)
    K.check(id .. ": Bounties after the Death Log", order[2] == "journal" and order[3] == "bounty", table.concat(order, ","))
    K.check(id .. ": no overlap, not beyond the ?", not overlap)
    K.check(id .. ": every tab text with 999 fits its field", worst <= 0.5, ("%.1f px over: %s"):format(worst, tostring(what)))
    local min = math.min(GF.FIT_TAB.sizes[#GF.FIT_TAB.sizes], GF.BAND_SIZES[#GF.BAND_SIZES])
    K.check(id .. ": font not below the smallest size of 1.8.0 (" .. min .. ")", (smallest[id] or 99) >= min, smallest[id])
  end
end
K.done("five tabs with three-digit counts, 4 covers x 21 languages")
