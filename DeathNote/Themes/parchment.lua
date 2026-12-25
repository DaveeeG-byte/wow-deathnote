-- DeathNote theme "parchment": The Old Parchment (1.8.0). An old book of parchment: worn dark warm leather, poster,
-- page and notice slip of aged parchment (ochre yellow-brown, faint foxing, a thin scorched seam), sepia ink, stamps of
-- run seal red ink, a wax seal instead of the thumbtack, yellowed tape.
-- Pure data. Every value left out comes from the base theme "notebook" (fonts but the band's, tones, tape, the height chart).
-- Words: those of the black book, but for the head of the board of the avengers (2.0.0, Locales\Themes\parchment.lua).
-- Fields: see the schema in Theme.lua. Contrast of every role: tests/ui/gesamtschau.lua and tests/test_theme_parchment.lua.
local _, ns = ...
if not (ns.Theme and ns.Theme.Register) then return end

ns.Theme.Register("parchment", {
  order = 4,
  nameKey = "THEME_PARCHMENT",
  -- Palette: sepia ink, faded brown lines, muted seal red on paper, warm gold on the leather
  color = {
    ink           = "#160c04",     -- sepia (1.8.0 band: darker for the warmer sheet: slip, palest text)
    accent        = "#8a2416",
    accentSmall   = "#681a0c",     -- muted seal red, 4.5:1 on poster and page (1.8.0 band: darker)
    accentOnCover = "#f2cf80",
    onCover       = "#f6ecd4",
    faded         = "#5e4a34",
    tabOff        = "#e2d2b2",
    hint          = "#d8c6a2",
    btnFill       = "#2a1c10f0",
    btnEdge       = "#9a7040",     -- also the edge of the menus
    btnEdgeHot    = "#f2cf80",
    menuFill      = "#24180ef7",
    rule          = "#8a6a44",     -- lines of the left page: faded brown
    frameEdge     = "#1a1008",
    fold          = "#1a1008d9",
    quipFill      = "#2a1c10d9",
    edgeIdle      = "#9a7040",
    edgeHot       = "#f2cf80",
    edgeNr1       = "#c43a22",
    mugTint       = "#e6d6b4",
    skullTint     = "#3a2614",
    skullFaint    = "#3a2614b3",
    coinTint      = "#a8803ce6",
    stampInk      = "#7c1c12",     -- seal red, 3:1 on the photo as on the poster
    stampDark     = "#3a0e08",     -- pardoned (the frame is grey 34 % under the same tint)
    stampDarker   = "#4e140c",     -- suspect (grey 46 %)
    stampCount    = "#681a0cf2",
    tipLabel      = "#f2cf80",
    tipListed     = "#c8704c",
    tabOn         = "#160c04",     -- 1.8.0 band: sepia on the parchment flap of the active tab
    tabOnAccent   = "#681a0c",     -- seal red number on the flap
    -- 2.0.0 face: the five meanings (Theme.MEANINGS): writing on paper, always with their sign; `rest` is ink
    meanOpen      = "#681a0c",
    meanDone      = "#26400f",
    meanGold      = "#4c3000",
    meanFresh     = "#1f3a50",
    meanRest      = "#160c04",
  },
  tex = {
    paper = "parchment_paper.tga", -- own pictures, not a tint of the white paper
    page  = "parchment_page.tga",
    slip  = "parchment_slip.tga",
    cover = "g_cover.tga",         -- grey kit cover, tinted to dark warm leather
    pin   = "parchment_seal.tga",
    silhouette = "parchment_face.tga",  -- 2.0.0 face: a cut-out profile
    board  = "parchment_board.tga",   -- 2.0.0 reach: a poster with a lawman's star
    strike = "parchment_strike.tga",  -- 2.0.0 reach: a cross of two quill strokes
  },
  -- tints (SetVertexColor multiplies): kit cover centre about 57 % grey; paper, page and slip keep their own colours
  tint = {
    board   = "#6a3d08",           -- 2.0.0 reach
    strike  = "#160c04",
    cover   = "#4e3a24",           -- dark warm leather: every class colour of the game as the alarm name keeps 3:1 (fixer F2)
    mugshot = "#fff2d4",           -- the height chart yellowed (light: the stamp ink on the photo keeps its contrast)
    tape    = "#ead8ac",           -- the tape yellowed
    stamp   = "#7c1c12",           -- seal red
  },
  -- ink on paper: the black book's opacities, only "off" (switched-off controls, 16 pt and up) a little stronger: with
  -- the sepia ink it gives 3.97:1 on the page (the black book's 0.5 would give 3.16:1, just over the line)
  tone = { off = 0.58 },
  stamp = {
    -- frames without text in every language (also German): the text is the black book's word
    blank = { nr1 = "parchment_stamp_nr1.tga", rache = "parchment_stamp_rache.tga", pardon = "parchment_stamp_pardon.tga",
              suspect = "parchment_stamp_suspect.tga", guild = "parchment_stamp_guild.tga", hunt = "parchment_stamp_hunt.tga" },
  },
  fallback = {
    paper       = "#d8c08aff",
    page        = "#d8c08aff",
    slip        = "#f0e2bcf5",
    cover       = "#2d2115ff",
    coverDark   = "#2d2115ff",
    mugshot     = "#b8a684ff",
    mugshotDark = "#5a4c38ff",
    pin         = "#7a1610ff",
    stamp       = "#7c1c1280",
    stampNotice = "#7c1c1280",
    -- 1.8.0 band: the mean of each band picture, shown while the client does not know the picture yet (an update
    -- without a restart): the open tab stays light under its dark text, every text of the band keeps its contrast
    tab         = "#583d25ff",
    tabOn       = "#d4bd8eff",
    rail        = "#543e27ff",
  },
  words = "parchment",
  -- no sound of its own: "feder" (quill) is the quiet sound of settled scores (Look.QUIET_SOUND), as the alarm it
  -- would make the two alike; the black book's alarm stays
  -- 1.8.0 band: tabs as leather flaps sewn to the band (the active one a flap of parchment), a stitched leather strip
  band = { tab = "parchment_tab.tga", tabOn = "parchment_tab_on.tga", rail = "parchment_rail.tga", mark = false },
  -- 1.8.0 band: own fonts for the band (Media\Fonts\, licence next to each file): the title in Metamorphous, the round
  -- capitals of old manuscripts; the tabs in Amarante, a readable sister of the same old hand. Only in the languages
  -- whose words they cover (tests/ui/band180_schrift.lua): the title "Revenge Book" in every language, the tabs in the
  -- Latin ones.
  -- chars: every character the file has (its cmap, checked by tests/ui/band180_schrift.lua); a text with any other
  -- character keeps the client's font (Theme.Face)
  face = {
    band = { file = "Fonts\\Metamorphous\\Metamorphous-Regular.ttf",
             langs = "deDE enUS frFR esES itIT ptBR ruRU koKR zhCN zhTW svSE nbNO daDK fiFI nlNL plPL csCZ huHU hrHR ukUA trTR",
             chars = "0021-007E 00A0-0148 014A-017E 0192 01FC-01FD 0218-0219 0237 02C6-02C7 02D8-02DD 0394 03A9 03BC " ..
               "03C0 1E02-1E03 1E0A-1E0B 1E1E-1E1F 1E40-1E41 1E56-1E57 1E60-1E61 1E6A-1E6B 1E80-1E85 1EF2-1EF3 " ..
               "2013-2014 2018-201A 201C-201E 2020-2022 2026 2030 2039-203A 2044 20AC 2122 2126 2202 2206 220F " ..
               "2211-2212 221A 221E 222B 2248 2260 2264-2265 25CA FB00-FB02" },
    tab  = { file = "Fonts\\Amarante\\Amarante-Regular.ttf",
             langs = "deDE enUS frFR esES itIT ptBR svSE nbNO daDK fiFI nlNL plPL csCZ huHU hrHR trTR",
             size = { [11] = 13 },   -- small letters: one step of Look.SIZE up
             chars = "0021-007E 00A0-0148 014A-017E 0192 01FC-01FD 0218-0219 0237 02C6-02C7 02D8-02DD 0394 03A9 03BC " ..
               "03C0 1E02-1E03 1E0A-1E0B 1E1E-1E1F 1E40-1E41 1E56-1E57 1E60-1E61 1E6A-1E6B 1E80-1E85 1EF2-1EF3 " ..
               "2013-2014 2018-201A 201C-201E 2020-2022 2026 2030 2039-203A 2044 20AC 2122 2126 2202 2206 220F " ..
               "2211-2212 221A 221E 222B 2248 2260 2264-2265 25CA FB00-FB02" },
  },
})
