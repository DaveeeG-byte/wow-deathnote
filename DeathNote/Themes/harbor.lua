-- DeathNote theme "harbor": the Privateer's Ledger. A privateer's log book: sailcloth cover in deep sea blue,
-- brass, sea chart paper, oxblood stamps with cut corners, a dagger in the poster, brass nails instead of tape.
-- Pure data. Every value left out comes from the base theme "notebook" (fonts but the band's, tones, shared textures).
-- Fields: see the schema in Theme.lua. Words: Locales\Themes\harbor.lua.
local _, ns = ...
if not (ns.Theme and ns.Theme.Register) then return end

ns.Theme.Register("harbor", {
  order = 2,
  nameKey = "THEME_HARBOR",
  -- Palette: night blue ink, oxblood as the accent on paper, brass on the cover
  color = {
    ink           = "#101a24",
    accent        = "#8e1420",
    accentSmall   = "#7c0f1a",
    accentOnCover = "#e3bd62",     -- brass
    onCover       = "#efe6cf",
    tabOff        = "#aab4ba",
    hint          = "#9aa6ac",
    btnFill       = "#0e1a22f0",
    btnEdge       = "#8a6a2c",     -- also the edge of the menus
    btnEdgeHot    = "#e3bd62",
    menuFill      = "#0b151cf7",
    rule          = "#33566a",     -- lines of the left page: sea chart blue
    frameEdge     = "#05090c",
    fold          = "#05090cd9",
    quipFill      = "#0b141ad9",
    edgeIdle      = "#8a6a2c",
    edgeHot       = "#e3bd62",
    edgeNr1       = "#c0242c",
    mugTint       = "#d9d6c4",
    skullTint     = "#22303a",
    skullFaint    = "#1a2630b3",
    coinTint      = "#b08a3ce6",
    stampInk      = "#8a1818",
    stampDark     = "#2e0808",     -- pardoned (the frame is grey 34 % under the same tint)
    stampDarker   = "#3f0b0b",     -- suspect (grey 46 %)
    stampCount    = "#7c0f1af2",
    tipLabel      = "#e3bd62",
    tipListed     = "#c06050",
    tabOn         = "#1a1206",     -- 1.8.0 band: engraved dark on the polished brass of the active tab
    tabOnAccent   = "#540810",     -- oxblood number on the brass
    -- 2.0.0 face: the five meanings (Theme.MEANINGS): writing on paper, always with their sign; `rest` is ink
    meanOpen      = "#6f0d17",
    meanDone      = "#103d34",
    meanGold      = "#493200",
    meanFresh     = "#153856",
    meanRest      = "#101a24",
  },
  tex = {
    cover   = "g_cover.tga",       -- grey kit cover, tinted to sailcloth blue
    mugshot = "g_cover.tga",       -- the same cloth, sand coloured: a sail behind the photo
    pin     = "harbor_dagger.tga",
    tape    = "harbor_nail.tga",   -- brass nails (tinted) where the black book has tape
    silhouette = "harbor_face.tga",  -- 2.0.0 face: a head under a tricorn
    board  = "harbor_board.tga",   -- 2.0.0 reach: two crossed cutlasses
    strike = "harbor_strike.tga",  -- 2.0.0 reach: the cut of a sabre
  },
  -- tints (SetVertexColor multiplies): kit cover centre about 57 % grey, paper and page as in the black book
  tint = {
    board   = "#5f4310",           -- 2.0.0 reach
    strike  = "#8e1420",
    cover   = "#253d4a",           -- mean #15232a
    mugshot = "#f6eccf",
    page    = "#eef2e4",           -- mean #cac4a8
    paper   = "#eef0dc",           -- mean #bab28d
    tape    = "#e3bd62",           -- brass
    stamp   = "#8a1818",           -- oxblood
    slip    = "#fcfcf4",           -- the notice slip lighter than the poster (class ink of the name keeps 4.5:1)
  },
  stamp = {
    -- frames without text in every language (also German): the text comes from the theme's words
    blank = { nr1 = "harbor_stamp_nr1.tga", rache = "harbor_stamp_rache.tga", pardon = "harbor_stamp_pardon.tga",
              suspect = "harbor_stamp_suspect.tga", guild = "harbor_stamp_guild.tga", hunt = "harbor_stamp_hunt.tga" },
  },
  fallback = {
    cover       = "#15232aff",
    coverDark   = "#15232aff",
    mugshot     = "#8a8475ff",
    mugshotDark = "#4a4a44ff",
    pin         = "#8a6824ff",
    tape        = "#b08a3cff",
    stamp       = "#8a181880",
    stampNotice = "#8a181880",
    -- 1.8.0 band: the mean of each band picture, shown while the client does not know the picture yet (an update
    -- without a restart): the open tab stays light under its dark text, every text of the band keeps its contrast
    tab         = "#222927ff",
    tabOn       = "#b6964eff",
    rail        = "#9e8041ff",
  },
  sound = { alert = "glocke" },    -- ship's bell
  words = "harbor",
  -- 1.8.0 band: tabs as riveted plates (dark sea-blue enamel in brass, the active one polished brass), a brass rail
  band = { tab = "harbor_tab.tga", tabOn = "harbor_tab_on.tga", rail = "harbor_rail.tga", mark = false, inset = 2 },
  -- 1.8.0 band: own fonts for the band (Media\Fonts\, licence next to each file): the title in Pirata One, a black
  -- letter of old sea charts; the tabs in Mate SC, small capitals of an old printing type. Only in the languages whose
  -- words they cover (tests/ui/band180_schrift.lua), else the client fonts as before.
  -- chars: every character the file has (its cmap, checked by tests/ui/band180_schrift.lua); a text with any other
  -- character keeps the client's font (Theme.Face)
  face = {
    band = { file = "Fonts\\PirataOne\\PirataOne-Regular.ttf",
             langs = "deDE enUS frFR esES itIT ptBR svSE nbNO daDK fiFI nlNL plPL csCZ huHU hrHR trTR",
             chars = "0021-007E 00A0-00BB 00BD 00BF-017E 0192 01EA-01EB 01FC-01FF 0218-021B 0237 0259 02BC 02C6-02C7 " ..
               "02D8-02DD 03BC 1E44-1E45 1E80-1E85 1EBC-1EBD 1EF2-1EF3 1EF8-1EF9 2013-2014 2018-201A 201C-201E " ..
               "2020-2022 2026 2030 2039-203A 2044 20AC 2122 2153-2154 2212 2215 2219 FB00-FB03" },
    tab  = { file = "Fonts\\MateSC\\MateSC-Regular.ttf",
             langs = "deDE enUS frFR esES itIT ptBR svSE nbNO daDK fiFI nlNL plPL csCZ huHU hrHR trTR",
             size = { [11] = 13 },   -- small letters: one step of Look.SIZE up
             chars = "0021-007E 00A0-00AC 00AE-017E 0192 01FA-01FF 0218-021B 0237 02C6-02C7 02D8-02DD 0300-0304 " ..
               "0306-0308 030A-030C 0312 0326-0328 0394 03A9 03BC 03C0 1E80-1E85 1EF2-1EF3 2013-2014 2018-201A " ..
               "201C-201E 2020-2022 2026 2030 2039-203A 2044 2070 2074-2079 207D-207E 2080-2089 208D-208E " ..
               "20A3-20A4 20AC 2113 2122 2126 212E 2153-2154 215B-215E 2202 2206 220F 2211-2212 221A 221E 222B " ..
               "2248 2260 2264-2265 25CA F8FF FB01-FB02 FE56-FE57" },
  },
})
