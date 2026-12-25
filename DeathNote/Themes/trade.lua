-- DeathNote theme "trade": The Workshop. The customer file of a trade business: hardboard clipboard, yellow carbon
-- paper, index card, ballpoint blue, stamp-pad red box stamps, a clipboard clamp instead of the thumbtack.
-- Pure data. Every value left out comes from the base theme "notebook" (tape, height chart, tones).
-- Fields: see the schema in Theme.lua. Words: Locales\Themes\trade.lua.
local _, ns = ...
if not (ns.Theme and ns.Theme.Register) then return end

ns.Theme.Register("trade", {
  order = 3,
  nameKey = "THEME_TRADE",
  -- Palette: ballpoint blue ink, stamp-pad red, warm brown board, amber on the cover
  color = {
    ink           = "#0e1628",     -- ballpoint blue, dark enough for the class ink on the notice slip
    accent        = "#a81c1c",
    accentSmall   = "#8a1414",
    accentOnCover = "#ffcf70",
    onCover       = "#f3ead6",
    tabOff        = "#d8cbb4",
    hint          = "#bfae92",
    btnFill       = "#1c1610f0",
    btnEdge       = "#8a6a48",     -- also the edge of the menus
    btnEdgeHot    = "#ffcf70",
    menuFill      = "#17110cf7",
    rule          = "#3a5a9a",     -- blue form lines
    frameEdge     = "#0e0a06",
    fold          = "#0e0a06d9",
    quipFill      = "#1a130dd9",
    edgeIdle      = "#8a6a48",
    edgeHot       = "#ffcf70",
    edgeNr1       = "#d83a2a",
    skullTint     = "#2a3038",
    skullFaint    = "#0e1628b3",
    coinTint      = "#9a7a3ae6",
    stampInk      = "#a81c1c",
    stampDark     = "#390a0a",     -- pardoned (the frame is grey 34 % under the same tint)
    stampDarker   = "#4d0d0d",     -- suspect (grey 46 %)
    stampCount    = "#8a1414f2",
    tipLabel      = "#ffcf70",
    tipListed     = "#c86048",
    tabOn         = "#0e1628",     -- 1.8.0 band: ballpoint blue on the light card of the active tab
    tabOnAccent   = "#8a1414",     -- stamp-pad red number on the card
    -- 2.0.0 face: the five meanings (Theme.MEANINGS): writing on paper, always with their sign; `rest` is ink
    meanOpen      = "#731010",
    meanDone      = "#184124",
    meanGold      = "#4c3400",
    meanFresh     = "#183672",
    meanRest      = "#0e1628",
  },
  tex = {
    cover = "g_cover.tga",         -- grey kit cover, tinted to hardboard brown
    pin   = "trade_clamp.tga",
    silhouette = "trade_face.tga",  -- 2.0.0 face: the head printed on a form
    board  = "trade_board.tga",   -- 2.0.0 reach: a certificate in a clip
    strike = "trade_strike.tga",  -- 2.0.0 reach: a ballpoint pen, there and back
  },
  tint = {
    board   = "#1c3c78",           -- 2.0.0 reach
    strike  = "#1c3c78",
    cover = "#775b3f",             -- mean #443424
    page  = "#f6f0c0",             -- mean #d0c38d, yellow carbon paper
    paper = "#f8f3e6",             -- mean #c2b594, index card
    stamp = "#a81c1c",
    slip  = "#fffadc",             -- the notice slip: light carbon yellow (the page tint is too dark for class ink)
  },
  stamp = {
    -- frames without text in every language (also German): the text comes from the theme's words
    blank = { nr1 = "trade_stamp_nr1.tga", rache = "trade_stamp_rache.tga", pardon = "trade_stamp_pardon.tga",
              suspect = "trade_stamp_suspect.tga", guild = "trade_stamp_guild.tga", hunt = "trade_stamp_hunt.tga" },
  },
  fallback = {
    cover       = "#443424ff",
    coverDark   = "#443424ff",
    pin         = "#8d9499ff",
    stamp       = "#a81c1c80",
    stampNotice = "#a81c1c80",
    -- 1.8.0 band: the mean of each band picture, shown while the client does not know the picture yet (an update
    -- without a restart): the open tab stays light under its dark text, every text of the band keeps its contrast
    tab         = "#37414cff",
    tabOn       = "#e7dfc7ff",
    rail        = "#e2c9b1ff",
  },
  -- headings in Nimrod (form print); names stay in the hand of the black book: Friz Quadrata for names (concept)
  -- also widens the hand-written input fields (release reason without a tooltip: a finding of the layout hunt)
  font = { head = "type" },
  sound = { alert = "glocke" },    -- shop door bell
  words = "trade",
  -- 1.8.0 band: tabs as index tabs of a card file (blue-grey pressboard, the active one a light card), the top edge of
  -- the cards under the band with its red line
  -- (the round corners are above the text: no inset)
  band = { tab = "trade_tab.tga", tabOn = "trade_tab_on.tga", rail = "trade_rail.tga", mark = false, inset = 0 },
  -- 1.8.0 band: own font for the band (Media\Fonts\, licence next to the file): Special Elite, a worn typewriter, for
  -- the title and the tabs. Only in the languages whose words it covers (tests/ui/band180_schrift.lua).
  -- chars: every character the file has (its cmap, checked by tests/ui/band180_schrift.lua); a text with any other
  -- character keeps the client's font (Theme.Face)
  face = {
    band = { file = "Fonts\\SpecialElite\\SpecialElite-Regular.ttf",
             langs = "deDE enUS frFR esES itIT ptBR svSE nbNO daDK fiFI nlNL plPL csCZ huHU hrHR trTR",
             chars = "0021-007E 00A0-017E 01FC-01FF 0237 02C6-02C7 02D8-02DD 0312 0315 0326 03BC 1E80-1E85 1EF2-1EF3 " ..
               "2013-2014 2018-201A 201C-201E 2020-2022 2026 2030 2039-203A 2044 20AC 2122 2202 220F 2212 2248 " ..
               "2260 FB01-FB02" },
    tab  = { file = "Fonts\\SpecialElite\\SpecialElite-Regular.ttf",
             langs = "deDE enUS frFR esES itIT ptBR svSE nbNO daDK fiFI nlNL plPL csCZ huHU hrHR trTR",
             chars = "0021-007E 00A0-017E 01FC-01FF 0237 02C6-02C7 02D8-02DD 0312 0315 0326 03BC 1E80-1E85 1EF2-1EF3 " ..
               "2013-2014 2018-201A 201C-201E 2020-2022 2026 2030 2039-203A 2044 20AC 2122 2202 220F 2212 2248 " ..
               "2260 FB01-FB02" },
  },
})
