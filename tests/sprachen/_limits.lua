-- DeathNote: highest lengths for texts in fixed fields. NOT in the TOC (only tests read it).
-- max = characters (code points, UTF-8 aware); for zhCN/zhTW/koKR cells (a wide sign counts 2).
-- Color codes do not count, {placeholder} counts 3, a plural {count|a|b} its longest form.
-- Measured on the field: width in px / (font size * average glyph width). Factors at the wide end of
-- the real fonts (1.2.2, calibrated on a client screenshot): Nimrod 0.60 em, Friz Quadrata 0.56 em,
-- capitals (stamps, labels) 0.70 em, Morpheus 0.56 em, Arial Narrow 0.45 em, CJK 1.07 em.
-- The numbers below were derived with narrower factors (Friz 0.55, Morpheus 0.5, Nimrod missing); since
-- 1.2.2 the fields do not rely on them: they shrink (Look.FitText), wrap or show the whole text in a tooltip,
-- and tests/ui/layout_guard.lua measures the real fields in all 21 languages. German must fit.
-- grow = true: the field grows with the text (1.2.0: tabs, word tabs); max is then the most the
-- book's row of tabs can take without crowding the "?" and the gear button.
-- enUS.lua carries the same number as "[max N]" in the comment of the key (checked by the test).
local LIMITS = {
  -- cover tabs (1.2.0: width from the text, 84..150 px, Friz 11, plus "  123" from the code)
  TAB_WANTED   = { max = 16, field = "cover tab, grows 84..150 px, Friz 11, plus count", grow = true },
  TAB_UNSOLVED = { max = 16, field = "cover tab, grows 84..150 px, Friz 11, plus count", grow = true },
  TAB_DEATHLOG = { max = 16, field = "cover tab, grows 84..150 px, Friz 11, plus count", grow = true },
  TAB_GUILD    = { max = 16, field = "cover tab, grows 84..150 px, Friz 11, plus count", grow = true },
  -- page heads: page 380 px minus 2x30 margin, Morpheus 26 pt
  HEAD_RULES = { max = 24, field = "page head, 320 px, Morpheus 26" },
  HEAD_HELP  = { max = 24, field = "page head, 320 px, Morpheus 26" },
  -- word tabs of the House Rules (1.2.0: width from the text, Friz 11)
  SHEET_BOOK  = { max = 14, field = "word tab, grows from 70 px, Friz 11", grow = true },
  SHEET_ALERT = { max = 14, field = "word tab, grows from 70 px, Friz 11", grow = true },
  -- stamps: 140x70 px on the poster, text on the empty stamp frame, two lines
  STAMP_NR1      = { max = 24, field = "stamp 140x70 px, text area 104 px, two lines, 16/13/11/9 pt as needed" },
  STAMP_REVENGE  = { max = 16, field = "stamp 140x70 px, two lines" },
  STAMP_PARDONED = { max = 16, field = "stamp 140x70 px, two lines" },
  STAMP_SUSPECT  = { max = 16, field = "stamp 140x70 px, two lines" },
  -- alarm popup title: 384 px popup, text from x=86 to -10 = 288 px, Skurri 16 (rank 1) / 13 pt, no wrap
  ALERT_SIGHTED_NR1     = { max = 30, field = "popup title, 288 px, Skurri 16 (13, 11 when longer), no wrap" },
  ALERT_SIGHTED         = { max = 30, field = "popup title, 288 px, Skurri 13 (11 when longer), no wrap" },
  ALERT_SIGHTED_SUSPECT = { max = 30, field = "popup title, 288 px, Skurri 13 (11 when longer), no wrap" },
  ALERT_TITLE_GUILD     = { max = 30, field = "popup title, 288 px, Skurri 13 (11 when longer), no wrap" },
  ALERT_TITLE_FRIENDS   = { max = 30, field = "popup title, 288 px, Skurri 13 (11 when longer), no wrap" },
  ALERT_TITLE_HUNT      = { max = 30, field = "popup title, 288 px, Skurri 13 (11 when longer), no wrap" },
  -- popup hint: from x=86 to -76 = 222 px, Friz 10, no wrap
  ALERT_HINT_CLOSE  = { max = 44, field = "popup hint, from x=86 to the left of \"+n more\" (up to 278 px), Friz 10, no wrap" },
  ALERT_HINT_COMBAT = { max = 44, field = "popup hint, from x=86 to the left of \"+n more\" (up to 278 px), Friz 10, no wrap" },
  ALERT_HINT_TARGET = { max = 44, field = "popup hint, from x=86 to the left of \"+n more\" (up to 278 px), Friz 10, no wrap" },
  ALERT_MORE        = { max = 14, field = "popup corner, 66 px, Friz 10" },
  -- relative time in list sub lines and the status column
  TIME_MINUTES = { max = 14, field = "time in sub lines and columns" },
  TIME_HOURS   = { max = 14, field = "time in sub lines and columns" },
  TIME_DAYS    = { max = 16, field = "time in sub lines and columns" },
  -- short sharing status (status line of the fourth tab, House Rules)
  HEALTH_SHORT_NOGUILD = { max = 18, field = "short status, status line" },
  HEALTH_SHORT_OFF     = { max = 18, field = "short status, status line" },
  HEALTH_SHORT_BLOCKED = { max = 18, field = "short status, status line" },
  HEALTH_SHORT_FAILING = { max = 18, field = "short status, status line" },
  HEALTH_SHORT_HOLD    = { max = 18, field = "short status, status line" },
  HEALTH_SHORT_ASKED   = { max = 18, field = "short status, status line" },
  HEALTH_SHORT_FAIL    = { max = 18, field = "short status, status line" },
  -- sound and channel names in the stepper of the sheet Alert (value field)
  SOUND_NONE        = { max = 16, field = "stepper value, sheet Alert" },
  SOUND_RAIDWARNING = { max = 16, field = "stepper value, sheet Alert, 132 px, Morpheus 16/13/11" },
  SOUND_BELL        = { max = 16, field = "stepper value, sheet Alert" },
  SOUND_GONG        = { max = 16, field = "stepper value, sheet Alert" },
  SOUND_HEARTBEAT   = { max = 16, field = "stepper value, sheet Alert" },
  SOUND_FEATHER     = { max = 16, field = "stepper value, sheet Alert" },
  SOUND_SIREN       = { max = 16, field = "stepper value, sheet Alert" },
  CHANNEL_MASTER    = { max = 16, field = "stepper value, sheet Alert" },
  CHANNEL_SFX       = { max = 16, field = "stepper value, sheet Alert" },
  CHANNEL_DIALOG    = { max = 16, field = "stepper value, sheet Alert" },
  -- head of the screen message (Friz 11, letters spaced by the code, 480 px strip)
  BANNER_NEW     = { max = 24, field = "message head, spaced, 480 px, Friz 11" },
  BANNER_AGAIN   = { max = 24, field = "message head, spaced, 480 px, Friz 11" },
  BANNER_SUSPECT = { max = 24, field = "message head, spaced, 480 px, Friz 11" },
  BANNER_UNCLEAR = { max = 24, field = "message head, spaced, 480 px, Friz 11" },
  BANNER_REVENGE = { max = 24, field = "message head, spaced, 480 px, Friz 11" },
  BANNER_GUILD   = { max = 24, field = "message head, spaced, 480 px, Friz 11" },
  BANNER_FRIENDS = { max = 24, field = "message head, spaced, 480 px, Friz 11" },
  BANNER_HUNT    = { max = 24, field = "message head, spaced, 480 px, Friz 11" },

  -- short sharing status from Sync.lua / Friends.lua (same field as HEALTH_SHORT_*)
  SYNC_SHORT_NOBODY = { max = 18, field = "short status, status line" },
  SYNC_SHORT_PREFIX = { max = 18, field = "short status, status line" },
  SYNC_SHORT_BLOCKED = { max = 22, field = "short status, status line" },
  SYNC_SHORT_FAILING = { max = 18, field = "short status, status line" },
  SYNC_HOLD_SHORT_INSTANCE = { max = 18, field = "short status, status line" },
  SYNC_HOLD_SHORT_COMBAT   = { max = 18, field = "short status, status line" },
  SYNC_HOLD_SHORT_LOCKDOWN = { max = 18, field = "short status, status line" },
  FRIENDS_SHORT_BLOCKED = { max = 22, field = "short status, status line" },
  FRIENDS_SHORT_FAILING = { max = 18, field = "short status, status line" },
  FRIENDS_SHORT_NONE_ONLINE = { max = 18, field = "short status, status line" },

  -- >>> BOOK (UI.lua)
  -- Sorting (word button top right of the list, and the sort menu)
  SORT_RANK = { max = 14, field = "sort word, up to 104 px, Friz 11" },
  SORT_RECENT = { max = 14, field = "sort word, up to 104 px, Friz 11" },
  SORT_NAME = { max = 14, field = "sort word, up to 104 px, Friz 11" },
  SORT_SEEN = { max = 14, field = "sort word, up to 104 px, Friz 11" },
  -- How it works (help page, "?" button): label left (spaced capitals), paragraph right
  -- Questions before something is destroyed (game dialog)
  CONFIRM_DELETE_OK = { max = 14, field = "dialog button, ~120 px, game font" },
  CONFIRM_GUILD_CLEAR_OK = { max = 14, field = "dialog button, ~120 px, game font" },
  CONFIRM_CANCEL = { max = 14, field = "dialog button, ~120 px, game font" },
  -- Poster: bounty (number with GOLD/SILVER) and number format
  BOUNTY_GOLD = { max = 14, field = "bounty, 200 px, Morpheus 26" },
  BOUNTY_SILVER = { max = 14, field = "bounty, 200 px, Morpheus 26" },
  -- Actions on a poster and in the right-click menu (black buttons, 104 px / menu 148 px)
  ACT_CONFIRM = { max = 19, field = "poster button 104 px / menu 148 px, Friz 10, no wrap" },
  ACT_DISMISS = { max = 19, field = "poster button 104 px / menu 148 px, Friz 10, no wrap" },
  ACT_HUNT_AGAIN = { max = 19, field = "poster button 104 px / menu 148 px, Friz 10, no wrap" },
  ACT_REVENGE = { max = 19, field = "poster button 104 px / menu 148 px, Friz 10, no wrap" },
  ACT_PARDON = { max = 19, field = "poster button 104 px / menu 148 px, Friz 10, no wrap" },
  ACT_STRIKE = { max = 19, field = "poster word right of the buttons, 64..120 px, Morpheus 13/11; menu 148..252 px, Friz 10/9" },
  ACT_OPEN_OWN = { max = 19, field = "poster button 104 px / menu 148 px, Friz 10, no wrap" },
  ACT_ADOPT = { max = 19, field = "poster button 104 px / menu 148 px, Friz 10, no wrap" },
  ACT_CALLOFF = { max = 19, field = "poster button 104 px / menu 148 px, Friz 10, no wrap" },
  ACT_RELEASE = { max = 19, field = "poster button 104 px / menu 148 px, Friz 10, no wrap" },
  -- Rows of the list (left page): sub line under the name and the mark at the right
  MARK_REVENGE = { max = 16, field = "row mark, right, 70..120 px, Friz 10" },
  MARK_CANDIDATES = { max = 16, field = "row mark, right, 70..120 px, Friz 10" },
  MARK_SUSPECT = { max = 16, field = "row mark, right, 70..120 px, Friz 10" },
  MARK_NOT_COUNTED = { max = 16, field = "row mark, right, 70..120 px, Friz 10" },
  MARK_IN_BOOK = { max = 16, field = "row mark, right, 70..120 px, Friz 10" },
  MEMBER_KILLERS = { max = 14, field = "member head counter, ~100 px, Friz 10" },
  MEMBER_DEATHS = { max = 12, field = "member head counter, ~100 px, Friz 10" },
  MEMBER_LISTED = { max = 14, field = "member head counter, ~100 px, Friz 10" },
  MARK_YOU = { max = 16, field = "row mark, right, 70..120 px, Friz 10" },
  MARK_FRIEND = { max = 16, field = "row mark, right, 70..120 px, Friz 10" },
  MARK_BOTH = { max = 20, field = "row mark, right, 70..140 px, Friz 10" },
  MARK_TAKEN_DOWN = { max = 18, field = "row mark, right, 70..120 px, Friz 10" },
  -- Wanted poster (right page): labels in letter-spaced capitals, fact lines, bounty
  POSTER_DOA = { max = 24, field = "poster line, 304 px, Friz 11, letter-spaced" },
  -- 1.3.0: theme words with a fixed field (a theme's word takes the limit of the base key)
  POSTER_HEAD = { max = 7, field = "poster head, 304 px, Morpheus 46" },
  BOOK_TITLE = { max = 12, field = "book title on the cover, Skurri 26, left of the tabs (1.5.0: Revenge Book)" },
  POSTER_DEEDS = { max = 14, field = "poster label, Friz 10, letter-spaced (a sign is ~11 px)" },
  POSTER_NOTE = { max = 8, field = "poster label before a field, Friz 10, letter-spaced" },
  POSTER_BOUNTY = { max = 12, field = "poster label, ~140 px, Friz 10, letter-spaced" },
  ROLE_ASSIST = { max = 14, field = "deed tag, right column, Morpheus 13" },
  ROLE_SUSPECT = { max = 14, field = "deed tag, right column, Morpheus 13" },
  -- Guild book poster
  POSTER_GUILDBOOK = { max = 24, field = "poster line, 304 px, Friz 11, letter-spaced" },
  POSTER_REMARK = { max = 12, field = "poster label, ~140 px, Friz 10, letter-spaced" },
  POSTER_BY_HAND = { max = 22, field = "bounty place, ~220 px, Morpheus 19" },
  POSTER_VICTIMS = { max = 12, field = "poster label before a field, Friz 10, letter-spaced; the field after it shrinks" },
  POSTER_LISTED = { max = 14, field = "poster label, Friz 10, letter-spaced (a sign is ~11 px)" },
  -- Hit List poster
  POSTER_HUNTLIST = { max = 24, field = "poster line, 304 px, Friz 11, letter-spaced" },
  POSTER_TAKEN_DOWN = { max = 12, field = "poster label, ~140 px, Friz 10, letter-spaced" },
  POSTER_NOT_YET = { max = 18, field = "bounty place, ~200 px, Morpheus 19" },
  POSTER_CALLS = { max = 14, field = "poster label, Friz 10, letter-spaced (a sign is ~11 px)" },
  POSTER_LAST = { max = 13, field = "poster label before a field, Friz 10, letter-spaced; the field after it shrinks" },
  -- Death file (Death Log and Unsolved, right page)
  CASE_HEAD = { max = 20, field = "file head, 200 px, Morpheus 26" },
  CASE_ASSISTS = { max = 24, field = "file label, 304 px, Friz 10, letter-spaced" },
  CASE_PICK = { max = 24, field = "file label, 304 px, Friz 10, letter-spaced" },
  CASE_KILLER = { max = 24, field = "file label, 304 px, Friz 10, letter-spaced" },
  CASE_KILLER_SUSPECT = { max = 24, field = "file label, 304 px, Friz 10, letter-spaced" },
  CASE_KILLER_UNCLEAR = { max = 24, field = "file label, 304 px, Friz 10, letter-spaced" },
  CASE_HOW = { max = 24, field = "file label, 304 px, Friz 10, letter-spaced" },
  -- House Rules, check boxes (label 280 px, Friz 11, one line)
  OPT_TOOLTIP = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_MINIMAP = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_ALERT = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_FLASH = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_SUSPECTS = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_DEATHMSG = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_G_SHARE = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_G_SHAREMANUAL = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_G_RECEIVE = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_G_ALERT = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_G_ALERTLISTED = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_G_ANNOUNCE = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_G_SIGHTINGS = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_F_SHARE = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_F_FRIENDS = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_F_ALERT = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_F_ALERTHUNT = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_F_ANNOUNCE = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_F_SIGHTINGS = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  -- House Rules: sheets, steppers, sections, buttons, hints
  SHEET_GUILD = { max = 14, field = "word tab, grows from 70 px, Friz 11", grow = true },
  SET_BOOK_SIZE = { max = 34, field = "stepper label, 192 px, Friz 11" },
  SET_LANGUAGE = { max = 16, field = "stepper label, 112 px, Friz 11" },
  SET_LANG_AUTO = { max = 16, field = "stepper value, 150 px, Friz 11" },
  SET_LANG_RELOAD_HINT = { max = 28, field = "hint, 170 px, Nimrod 11, one line" },
  SET_LANG_RELOAD = { max = 22, field = "button 132 px, Friz 10" },
  SET_SEC_SHARE = { max = 24, field = "section label, Friz 10, letter-spaced" },
  IO_EXPORT = { max = 17, field = "button 104 px, Friz 10" },
  IO_IMPORT = { max = 17, field = "button 104 px, Friz 10" },
  SET_SEC_SOUND = { max = 24, field = "section label, Friz 10, letter-spaced" },
  SET_SOUND = { max = 22, field = "stepper label, 128 px, Friz 11" },
  SET_VOLUME = { max = 22, field = "stepper label, 128 px, Friz 11" },
  SET_CHANNEL = { max = 12, field = "label, Friz 11, left of the channel words" },
  SET_SEC_THRESHOLD = { max = 24, field = "section label, Friz 10, letter-spaced" },
  SET_COOLDOWN = { max = 34, field = "stepper label, 192 px, Friz 11" },
  SET_MINKILLS = { max = 34, field = "stepper label, 192 px, Friz 11" },
  SET_ALERT_SIZE = { max = 34, field = "stepper label, 192 px, Friz 11" },
  SET_TEST_ALERT = { max = 17, field = "button 104 px, Friz 10" },
  SET_G_MINKILLS = { max = 34, field = "stepper label, 192 px, Friz 11" },
  SET_F_MINKILLS = { max = 34, field = "stepper label, 192 px, Friz 11" },
  SET_SEC_STATUS = { max = 24, field = "section label, Friz 10, letter-spaced" },
  SET_SEC_SHARING = { max = 24, field = "section label, Friz 10, letter-spaced" },
  SET_SEC_WARN = { max = 24, field = "section label, Friz 10, letter-spaced" },
  SET_MORE = { max = 12, field = "word tab, grows from 50 px, Friz 11, bottom right of the sheet", grow = true },
  SET_PAGE1 = { max = 12, field = "word tab, grows from 50 px, Friz 11, bottom right of the sheet", grow = true },
  SET_GUILD_CLEAR = { max = 26, field = "button 132 px, Friz 10 (9 when longer)" },
  BTN_BACK = { max = 17, field = "button 104 px, Friz 10" },
  -- Sync button and guild tooltip (left page, bottom)
  SYNC_BUTTON = { max = 14, field = "button 84 px, Friz 10" },
  SYNC_AGAIN_IN = { max = 16, field = "button 84 px, Friz 10" },
  -- Back up / import page
  IO_GO = { max = 17, field = "button 104 px, Friz 10" },
  IO_SMALL = { max = 17, field = "button 104 px, Friz 10" },
  IO_ALL = { max = 17, field = "button 104 px, Friz 10" },
  -- Sheet Put on the hit list (right page)
  REL_HEAD = { max = 24, field = "page head, 320 px, Morpheus 26" },
  REL_FOR = { max = 6, field = "label before the choices, Friz 10, letter-spaced; the choices move right" },
  REL_REASON = { max = 8, field = "poster label before a field, Friz 10, letter-spaced" },
  REL_GO = { max = 17, field = "button 104 px, Friz 10" },
  -- House Rules: values and hints filled at runtime
  SET_SECONDS = { max = 7, field = "stepper value, 56 px, Morpheus 16" },
  -- Cover tabs and the left page head (search, views, source, sort)
  TAB_GUILD_FRIENDS = { max = 18, field = "cover tab, grows 132..150 px, Friz 11, plus count", grow = true },
  VIEW_HUNT = { max = 13, field = "view word, together max 252 px, Friz 11", grow = true },
  VIEW_BY_KILLER = { max = 13, field = "view word, together max 252 px, Friz 11", grow = true },
  VIEW_BY_MATE = { max = 13, field = "view word, together max 252 px, Friz 11", grow = true },
  SRC_ALL = { max = 12, field = "source word, max 80 px, Friz 11", grow = true },
  SRC_GUILD = { max = 12, field = "source word, max 80 px, Friz 11", grow = true },
  SRC_FRIENDS = { max = 12, field = "source word, max 80 px, Friz 11", grow = true },
  SORT_HIDE_PARDONED = { max = 24, field = "menu button 148 px, Friz 10" },
  SORT_SHOW_PARDONED = { max = 24, field = "menu button 148 px, Friz 10" },
  SEARCH_ADD = { max = 26, field = "search field, 200 px, Morpheus 16" },
  SEARCH_SHORT = { max = 10, field = "search field, 60..80 px, Morpheus 16" },
  SEARCH_KILLER = { max = 15, field = "search field, 120 px, Morpheus 16" },
  SEARCH_JOURNAL = { max = 26, field = "search field, 200 px, Morpheus 16" },
  -- Stamps without burnt-in text (all languages but German; German keeps the pictures)
  STAMP_GUILD_NR1 = { max = 25, field = "stamp 140x70 px, text area 104 px, two lines, 16/13/11/9 pt as needed" },
  STAMP_HUNT = { max = 20, field = "stamp 140x70 px, text area 104 px, two lines" },
  -- Identity, hit list, alarm level, expiry (1.2.0)
  FRIENDS_SHORT_IMPOSTOR = { max = 22, field = "short status, status line" },
  ALERT_LEVEL = { max = 12, field = "popup, start of the text line, Friz 11 (1.2.2)" },
  ALERT_LEVEL_LAST = { max = 20, field = "popup, start of the text line, Friz 11 (1.2.2)" },
  ALERT_LEVEL_UNKNOWN = { max = 12, field = "popup, start of the text line, Friz 11 (1.2.2)" },
  BANNER_NEW_HUNTS = { max = 24, field = "message, big line, Morpheus 24, 480 px" },
  OPT_F_ANNOUNCEHUNT = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  SET_HUNT_EXPIRE = { max = 30, field = "stepper label, 190 px, Friz 11, one line" },
  SET_EXPIRE_NEVER = { max = 8, field = "stepper value, 72 px, Morpheus 16" },
  SET_EXPIRE_DAYS = { max = 10, field = "stepper value, 84 px, Morpheus 16" },
  SET_FRIENDS_CLEAR = { max = 26, field = "button 132 px, Friz 10 (9 when longer)" },
  CONFIRM_CALLOFF_ALL_OK = { max = 14, field = "dialog button, ~120 px, game font" },
  ACT_CALLOFF_ALL = { max = 24, field = "menu button 148 px, Friz 10" },
  ACT_HUNT_HIDE = { max = 19, field = "poster word / menu 148 px, Friz 10 / Morpheus 13" },
  ACT_HUNT_SHOW = { max = 19, field = "poster word / menu 148 px, Friz 10 / Morpheus 13" },
  -- Friends listed without surname: which full name is behind the entry (1.2.0)
  FRIENDS_SHORT_CONFLICT = { max = 22, field = "short status, status line" },
  MEMBER_CONFLICT = { max = 40, field = "row sub line By guildmate, 300 px, Friz 10" },
  ACT_TIE_MINE = { max = 24, field = "menu button 148 px, Friz 10" },
  ACT_TIE_LOOSE = { max = 14, field = "menu button 148 px / dialog button ~120 px" },
  -- Bounty, revenge taken back (1.2.1)
  ACT_BOUNTY = { max = 24, field = "menu button 148 px, Friz 10" },
  ACT_UNDO = { max = 19, field = "poster button 104 px, Friz 10, no wrap (same place as ACT_REVENGE)" },
  ACT_REVENGE_TAKE = { max = 24, field = "menu button 148 px, Friz 10" },
  -- <<< BOOK
  -- Repute (1.3.0, Ranks.lua): the rank line where no rank name exists, and the path words. The field comes with the
  -- rap sheet's page (repute concept 9: the line under the rank bar, about 300 px); the words also stand alone
  -- (share lines, tooltips). Until that page exists the limits are the concept's: a word as short as a stamp.
  REPUTE_LINE = { max = 32, field = "rank line under the rank bar, ~300 px (rap sheet page, not built yet)" },
  PATH_R = { max = 16, field = "path word: in REPUTE_LINE and alone (rap sheet page, not built yet)" },
  PATH_E = { max = 16, field = "path word: in REPUTE_LINE and alone (rap sheet page, not built yet)" },
  PATH_J = { max = 16, field = "path word: in REPUTE_LINE and alone (rap sheet page, not built yet)" },
  PATH_S = { max = 16, field = "path word: in REPUTE_LINE and alone (rap sheet page, not built yet)" },
  PATH_NONE = { max = 16, field = "path word: in REPUTE_LINE and alone (rap sheet page, not built yet)" },
  -- Alarm (1.3.0, Alert.lua): the head of the victim alarm stands where the other popup titles stand; the victim line
  -- shares the popup line with the level in front (286 px, two lines, 11 pt, down to 9 pt before anything is cut)
  ALERT_TITLE_VICTIM = { max = 30, field = "popup title, 288 px, Skurri 13 (11 when longer), no wrap" },
  ALERT_LINE_VICTIM = { max = 56, field = "popup line after the level, 286 px, two lines, Friz 11 (10, 9 when longer)" },
  -- 1.3.0 first start (Start.lua) and the cover row of the House Rules
  SET_THEME = { max = 16, field = "stepper label, 112 px, Friz 11; head in the first-start window, 540 px" },
  START_HINT = { max = 60, field = "first-start foot, about 416 px, Nimrod 11, two lines" },
  START_GO = { max = 16, field = "button, grows from 112 px, Friz 11/10" },
  START_CLOSE_TIP = { max = 32, field = "tooltip of the cross" },
  -- Rap sheet in the book (1.3.0, UI.lua): fields measured in the built pages (see the field)
  TAB_RECORD = { max = 16, field = "tab 5 (appears with your first own kill): your own killing blows on players and your repute" },
  STAMP_QUITT = { max = 16, field = "stamp on the poster: the score is even (you killed them as often as they killed you)" },
  STAMP_OVERPAID = { max = 16, field = "stamp on the poster: you killed them more often than they killed you" },
  STAMP_NR1_DOWN = { max = 24, field = "stamp on the notice when you pay back your rank 1 enemy; two lines of 12 characters at most" },
  STATE_OPEN = { max = 16, field = "state of the score: they killed you more often (or nothing settled yet)" },
  STATE_EVEN = { max = 16, field = "state of the score: both sides equal" },
  STATE_AHEAD = { max = 16, field = "state of the score: you lead" },
  STATE_VICTIM = { max = 24, field = "victim sheet: a victim of yours who never killed you" },
  RECORD_HEAD = { max = 20, field = "head of the index card with your rank (big handwriting, 26 pt)" },
  RECORD_LOG_HEAD = { max = 20, field = "head of the list of your latest kills" },
  RECORD_NEEDLE_LOW = { max = 12, field = "left end of the needle scale" },
  RECORD_NEEDLE_HIGH = { max = 12, field = "right end of the needle scale" },
  RECORD_AWARDS = { max = 14, field = "small label over the row of awards (letter-spaced)" },
  RECORD_MORE = { max = 19, field = "word at the bottom right of your file: opens the list of your latest kills" },
  RECORD_BACK = { max = 19, field = "word at the bottom right of a victim or the kill list: back to your file" },
  RECORD_CLEAR = { max = 26, field = "button on the House Rules' sheet Rap Sheet, 132 to 200 px, Friz 10 (asks first)" },
  CONFIRM_RECORD_CLEAR_OK = { max = 14, field = "dialog button" },
  ACT_VICTIM_STRIKE = { max = 26, field = "button on the victim sheet (asks first)" },
  VICTIM_KILLS_LABEL = { max = 14, field = "small label over the kill lines of a victim (letter-spaced)" },
  VICTIM_DEEDS_LABEL = { max = 14, field = "small label over the deeds of a victim (letter-spaced)" },
  KILL_TAG_REVENGE = { max = 14, field = "tag at the right of a kill line: they had killed you more often" },
  KILL_TAG_KICK = { max = 14, field = "tag at the right of a kill line: the same player again within 10 minutes (no points)" },
  KILL_TAG_GROUP = { max = 14, field = "tag at the right of a kill line: killed in a group (half honour and hunt)" },
  BAND_GRAU = { max = 12, field = "level colour of a victim as the game shows it: far below you" },
  BAND_GRUEN = { max = 12, field = "level colour: below you" },
  BAND_GELB = { max = 12, field = "level colour: about your level" },
  BAND_ORANGE = { max = 12, field = "level colour: above you" },
  BAND_ROT = { max = 12, field = "level colour: far above you" },
  BAND_SCHAEDEL = { max = 12, field = "level colour: skull, unknown level far above you" },
  BAND_UNBEKANNT = { max = 12, field = "level colour not known (killed without seeing the level)" },
  SORT_STATE = { max = 14, field = "sort of the rap sheet: open scores first" },
  SORT_COUNT = { max = 14, field = "sort of the rap sheet: most killed first" },
  SORT_POINTS = { max = 14, field = "sort of the rap sheet: most points first" },
  BANNER_RANK = { max = 24, field = "head of the notice when your rank rises" },
  BANNER_AWARD = { max = 24, field = "head of the notice for an award" },
  OPT_LEDGER = { max = 44, field = "check box: book your own kills (off: nothing is booked, tab and score disappear, the data stays)" },
  OPT_LEDGER_CHAT = { max = 44, field = "check box" },
  OPT_VICTIMS = { max = 44, field = "check box (off by default)" },
  SET_SETTLED = { max = 34, field = "stepper label: alarm for killers you are even with or lead" },
  SET_SETTLED_ALWAYS = { max = 10, field = "stepper value: alarm as for everyone" },
  SET_SETTLED_QUIET = { max = 10, field = "stepper value: the popup with the soft sound, no edge pulse" },
  SET_SETTLED_OFF = { max = 10, field = "stepper value: no alarm" },
  SHEET_RECORD = { max = 16, field = "word tab of the House Rules (four sheets: 50 to 112 px, all four within 320 px, Friz 11, 10 when narrower)", grow = true },
  -- 1.4.0 grudge
  ROLE_ATTACK = { max = 14, field = "right of a deed line on the poster (like ROLE_ASSIST)" },
  STAMP_GRUDGE = { max = 16, field = "stamp 140x70 px, two lines" },
  SET_SEC_GRUDGE = { max = 24, field = "section label" },
  OPT_GRUDGE = { max = 44, field = "check box on the House Rules" },
  OPT_GRUDGE_BG = { max = 44, field = "check box on the House Rules" },
  SET_GRUDGE_SECONDS = { max = 34, field = "stepper label (value: \"20 s\")" },
  SET_GRUDGE_TEST = { max = 17, field = "button 104 px" },
  SET_GRUDGE_RESET = { max = 24, field = "button 132 to 180 px (grows with the word)" },
  -- 1.5.0 grip
  SET_GRUDGE_SIZE = { max = 34, field = "stepper label (value: a size word, 96 px)" },
  SIZE_SMALL = { max = 10, field = "stepper value, 96 px, hand 16/13/11 pt" },
  SIZE_MEDIUM = { max = 10, field = "stepper value, 96 px, hand 16/13/11 pt" },
  SIZE_LARGE = { max = 10, field = "stepper value, 96 px, hand 16/13/11 pt" },
  SET_SEC_PLATE = { max = 24, field = "section label" },
  SET_PLATE = { max = 34, field = "stepper label (value: off or a size word, 96 px)" },
  GRIP_HUNT_WHY = { max = 40, field = "hit list reason (shared, at most 60 characters)" },
  -- 1.5.0 scene
  SET_SEC_MAP = { max = 24, field = "section label, House Rules sheet Book" },
  OPT_SCENE = { max = 44, field = "check box label, 280 px, Friz 11, one line (also the map's switch, 190 px, tooltip)" },
  OPT_SCENE_OPEN = { max = 32, field = "map switch row, 190 px, Nimrod 11, tooltip when cut" },
  SCENE_DAYS_ALL = { max = 10, field = "value in SCENE_DAYS_LINE" },
  SCENE_DAYS_LINE = { max = 32, field = "map switch row, 190 px, Nimrod 11, tooltip when cut" },
  SCENE_KIND_OWN = { max = 32, field = "map switch row, 190 px, Nimrod 11, tooltip when cut" },
  OPT_G_SENDPLACE = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  CHRON_OPEN = { max = 14, field = "word right of DEEDS on the poster, 112 px, hand 13, tooltip when cut" },
  SHARE_GUEST_WEEK = { max = 24, field = "head of the week card (1.5.0 fixer)" },
  SCENE_LEG_DEATH = { max = 32, field = "legend line in the map switch's tooltip (1.5.0 fixer)" },
  SCENE_LEG_KILL = { max = 32, field = "legend line in the map switch's tooltip (1.5.0 fixer)" },
  SCENE_LEG_BUNDLE = { max = 32, field = "legend line in the map switch's tooltip (1.5.0 fixer)" },
  CHRON_HEAD = { max = 20, field = "head of the chronicle card (big handwriting, 26 pt)" },
  CHRON_BACK = { max = 19, field = "word at the bottom right of the chronicle: back to the poster" },
  -- 1.6.0 call
  CALL_BUTTON = { max = 8, field = "button on the grudge notice, 54 px, Friz 10 (shrinks to 9, tooltip when cut)" },
  SCENE_LEG_CALL = { max = 32, field = "legend line in the map switch's tooltip (1.6.0 call)" },
  SCENE_LEG_SIGHT = { max = 32, field = "legend line in the map switch's tooltip (1.6.0 call)" },
  OPT_G_LAYERSIGHT = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  -- 1.6.0 deaths
  FATE_VIEW_PLAYERS = { max = 12, field = "view word of the death log, top right, Friz 11, shrinks, tooltip when cut", grow = true },
  FATE_VIEW_ALL = { max = 12, field = "view word of the death log, top right, Friz 11, shrinks, tooltip when cut", grow = true },
  FATE_VIEW_CAUSES = { max = 12, field = "view word of the death log, top right, Friz 11, shrinks, tooltip when cut", grow = true },
  FATE_HEAD = { max = 24, field = "page head of a cause's file, 304 px, Morpheus 26/22/19" },
  FATE_STAMP = { max = 18, field = "stamp 140x70 px, text area 104 px, two lines, 16/13/11/9 pt as needed" },
  FATE_ART_CREATURE = { max = 14, field = "row mark (Nimrod 10) and letter-spaced label above the name" },
  FATE_ART_PET = { max = 14, field = "row mark (Nimrod 10) and letter-spaced label above the name" },
  FATE_ART_ENV = { max = 14, field = "row mark (Nimrod 10) and letter-spaced label above the name" },
  FATE_AWARDS = { max = 14, field = "letter-spaced label over the awards for dying, rap sheet" },
  -- 1.9.0 overview
  REPUTE_NOTCHES = { max = 16, field = "after the rank line of the rap sheet (one line, 304 px, Nimrod 11/10)" },
  BANNER_NOTCH = { max = 24, field = "head of the notice for a new notch" },
  STAMP_PROMOTED = { max = 16, field = "stamp on the notice, text area 96 px, two lines" },
  STAMP_NOTCH = { max = 16, field = "stamp on the notice, text area 96 px, two lines" },
  RECORD_RANKS = { max = 14, field = "small label over the row of ranks (letter-spaced)" },
  VIEW_CHRONICLE = { max = 13, field = "view word, together max 252 px, Friz 11", grow = true },
  VIEW_RANKING = { max = 13, field = "view word at the top of the Rap Sheet, 40..110 px, Friz 11, 10 when cut", grow = true },
  VIEW_VICTIMS = { max = 13, field = "view word at the top of the Rap Sheet, 40..110 px, Friz 11, 10 when cut", grow = true },
  OPT_SHARE_RANK = { max = 44, field = "check box" },
  VIEW_SEEN = { max = 13, field = "view word at the bottom left of Wanted, grows 30..110 px, Friz 11", grow = true },
  VIEW_DEATHS = { max = 13, field = "1.9.0: view word at the top right of the Death Log, grows 30..110 px, Friz 11", grow = true },
  ACT_SEEN_ADD = { max = 19, field = "button on the sheet of a sighting, 150 px, Friz 10" },
  SEEN_CLEAR = { max = 16, field = "word under the list Seen, 110 px, Friz 11/10, tooltip when cut" },
  -- 1.6.4 move: the placing mode
  SET_MOVE = { max = 24, field = "button 132 to 180 px (grows with the word), Friz 10, House Rules sheet Alert" },
  MOVE_HEAD = { max = 24, field = "letter-spaced head of the placing bar, 320 px, Friz 10/9" },
  MOVE_DRAG = { max = 24, field = "hint on each sample: alarm hint (up to 278 px), grudge notice line (180 px, Friz 10/9)" },
  MOVE_RESET = { max = 24, field = "button 132 to 180 px on the placing bar, Friz 10" },
  MOVE_DONE = { max = 17, field = "button 96 to 140 px on the placing bar, Friz 10" },
  MOVE_NAME_NOTICE = { max = 24, field = "letter-spaced head of the notice's sample, 300 px, Friz 10/9" },
  MOVE_NAME_GRUDGE = { max = 24, field = "letter-spaced head of the grudge notice's sample, 194 px, Friz 10/9" },
  -- 1.7.0 claim
  POSTER_BOOK_VALUE  = { max = 12, field = "poster label, ~140 px, Friz 10, letter-spaced (as POSTER_BOUNTY)" },
  ALERT_TITLE_BOUNTY = { max = 30, field = "popup title, 288 px, Skurri 13 (11 when longer), no wrap" },
  BANNER_EARNED      = { max = 24, field = "message head, spaced, 480 px, Friz 11" },
  -- 1.9.0 bounty
  TAB_BOUNTY = { max = 16, field = "cover tab, Friz 11 (10 with six tabs), plus count", grow = true },
  VIEW_POSTED = { max = 14, field = "word switch at the top right of the tab Bounties, Friz 11, shares 168 px with two more" },
  VIEW_CASHED = { max = 14, field = "word switch at the top right of the tab Bounties, Friz 11, shares 168 px with two more" },
  ACT_POST_BOUNTY = { max = 24, field = "button 150 px, Friz 10 (9 when longer, tooltip when cut); head of its sheet" },
  ACT_TO_OWN_BOOK = { max = 30, field = "button 308 px, Friz 10" },
  ACT_TO_OWN_BOOK_ALL = { max = 30, field = "poster button, Friz 10, grows with the row (GF.POSTER_LABELS)" },
  BU_CHANGE = { max = 24, field = "button 150 px, Friz 10" },
  BU_TAKEBACK = { max = 24, field = "button 150 px, Friz 10" },
  BU_MARK_MINE = { max = 10, field = "small word at the right of a row, Friz 10" },
  BU_MARK_EARNED = { max = 10, field = "small word at the right of a row, Friz 10" },
  BU_MARK_OWED = { max = 10, field = "small word at the right of a row, Friz 10" },
  BU_MARK_WITH = { max = 10, field = "small word at the right of a row, Friz 10" },
  BU_BALANCE = { max = 50, field = "line 300 px at the bottom left, Friz 11 (10 when longer)" },
  BU_BALANCE_PAID = { max = 30, field = "second part of the balance line after ' · ' (fixer D8)" },
  BU_POST_GO = { max = 14, field = "button 104 px, Friz 10" },
  STAMP_PAYDAY = { max = 20, field = "stamp on the notice, text area 96 px, two lines" },
  BANNER_PAYDAY_KICKER = { max = 24, field = "message head, spaced, 300 px, Friz 10" },
  ACT_PAYDAY_SAY = { max = 26, field = "button 150 px on the notice, Friz 10 (9 when longer)" },
  BANNER_WITH = { max = 24, field = "message head, spaced, 300 px, Friz 10" },
  OPT_BOUNTY_CHAT = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  MANUAL_BOUNTY_5_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_BOUNTY_6_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_BOUNTY_7_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  -- 1.7.1 manual
  MANUAL_TOC = { max = 17, field = "button 104 px in the manual's foot, Friz 10 (9 when longer, tooltip when cut)" },
  MANUAL_NEXT = { max = 17, field = "button 104 px in the manual's foot, Friz 10 (9 when longer, tooltip when cut)" },
  MANUAL_INTRO_HEAD = { max = 16, field = "keyword of the manual's way in, one line over 320 px, Friz 10 (9 when longer), letter-spaced, ellipsis when cut" },
  MANUAL_START_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_START_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_START_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_START_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_START_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_WANTED_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_WANTED_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_WANTED_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_WANTED_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_WANTED_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_WANTED_5_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_UNSOLVED_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_UNSOLVED_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_UNSOLVED_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_UNSOLVED_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_UNSOLVED_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_ALARM_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_ALARM_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_ALARM_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_ALARM_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_ALARM_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_ALARM_5_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_GRUDGE_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_GRUDGE_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_GRUDGE_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_GRUDGE_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_GRUDGE_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_LOG_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_LOG_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_LOG_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_LOG_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_LOG_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_MAP_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_MAP_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_MAP_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_MAP_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_MAP_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_GUILD_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_GUILD_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_GUILD_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_GUILD_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_GUILD_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_HUNT_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_HUNT_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_HUNT_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_HUNT_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_BOUNTY_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_BOUNTY_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_BOUNTY_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_BOUNTY_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_BOUNTY_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_RECORD_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_RECORD_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_RECORD_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_RECORD_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_RECORD_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_RECORD_5_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_POST_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_POST_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_POST_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_POST_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_POST_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_RULES_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_RULES_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_RULES_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_RULES_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_RULES_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_LIMITS_TITLE = { max = 24, field = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)" },
  MANUAL_LIMITS_1_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_LIMITS_2_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_LIMITS_3_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_LIMITS_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  -- 1.7.1 fixer: keywords of the paragraphs added after the hunt
  MANUAL_START_5_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_WANTED_6_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_ALARM_6_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_GRUDGE_5_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_MAP_5_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_HUNT_4_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_POST_5_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_RULES_5_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  MANUAL_LIMITS_5_HEAD = { max = 14, field = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word" },
  -- 1.10.0 debts
  STAMP_DUE = { max = 20, field = "stamp on the notice, text area 96 px, two lines" },
  STAMP_PAIDOUT = { max = 20, field = "stamp on the notice, text area 96 px, two lines" },
  DEBT_DUE_KICKER = { max = 24, field = "message head, spaced, 300 px, Friz 10" },
  DEBT_PAIDOUT_KICKER = { max = 24, field = "message head, spaced, 300 px, Friz 10" },
  DEBT_SETTLED_KICKER = { max = 24, field = "message head, spaced, 300 px, Friz 10" },
  DEBT_SHOW = { max = 20, field = "button 150 px on the notice, Friz 10 (9 when longer)" },
  DEBT_PREPARE = { max = 20, field = "button 150 px on a sheet, Friz 10 (9 when longer)" },
  DEBT_MAIL_HEAD = { max = 24, field = "head of the bar at the mailbox, 156 px, Friz 10 (9 when longer)" },
  OPT_DEBT_NOTICE = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  OPT_DEBT_REMIND = { max = 44, field = "check box label, 280 px, Friz 11, one line" },
  -- 1.10.0 input
  POSTER_WORD_POST_SHORT = { max = 8, field = "underlined word left of the keyword when a stamp moved the value to the left: about 33 px, hand 9" },
  POSTER_WORD_CHANGE_SHORT = { max = 8, field = "underlined word left of the keyword when a stamp moved the value to the left: about 33 px, hand 9" },
  POSTER_WORD_POST = { max = 14, field = "underlined word, hand 13/11/10, left of the keyword over the value, at most 110 px (less when shifted by a stamp), tooltip when cut" },
  POSTER_WORD_CHANGE = { max = 14, field = "underlined word, hand 13/11/10, left of the keyword over the value, at most 110 px (less when shifted by a stamp), tooltip when cut" },
  POSTER_BOUNTY_CHANGE = { max = 24, field = "tooltip of the word POSTER_WORD_CHANGE on the poster" },
  BU_POST_HEAD_ON = { max = 40, field = "page head, 320 px, Morpheus 26/22/19/16" },
  BU_POST_GO_GOLD = { max = 22, field = "button 124 px, Friz 10 (9 when longer, tooltip when cut)" },
  BU_POST_CHANGE_GOLD = { max = 22, field = "button 124 px, Friz 10 (9 when longer, tooltip when cut)" },
}
-- 1.7.1 fixer (Seite B11): the fields of the manual as UI.lua builds them (GF.HELP_INTRO_HEAD, GF.HELP_ROW,
-- GF.FIT_NAME26, GF.FitKeyword). Set here in one place, so keys added later get them too. Since 1.7.1 fixer 2 the
-- lines above and the comments in enUS.lua carry the same texts (before, they still named the old fields: the way in
-- 100 px in two lines, rows in hand 15/13/12, keywords broken anywhere). The limits (max) stay as they are.
local FIELD = {
  intro = "keyword of the manual's way in, one line over 320 px, Friz 10 (9 when longer), letter-spaced, ellipsis when cut",
  title = "manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents"
    .. " (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)",
  head = "keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a"
    .. " gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word",
}
for k, v in pairs(LIMITS) do
  if k == "MANUAL_INTRO_HEAD" then v.field = FIELD.intro
  elseif k:match("^MANUAL_[%u_]+_TITLE$") then v.field = FIELD.title
  elseif k:match("^MANUAL_[%u_]+_%d+_HEAD$") then v.field = FIELD.head end
end
-- 1.10.0 announce: the wanted version of the alarm (its head as the other titles) and the notice board
LIMITS.AN_ALERT_TITLE_BOUNTY = { max = 30, field = "popup title, 288 px, Skurri 13 (11 when longer), no wrap" }
LIMITS.AN_ALERT_TITLE_HUNT = { max = 30, field = "popup title, 288 px, Skurri 13 (11 when longer), no wrap" }
LIMITS.AN_KICKER_BOUNTY = { max = 24, field = "kicker of the notice, letter-spaced, 300 px, Friz 10 (9 when longer)" }
LIMITS.AN_KICKER_HUNT = { max = 24, field = "kicker of the notice, letter-spaced, 300 px, Friz 10 (9 when longer)" }
LIMITS.AN_ACT_BID = { max = 14, field = "small ink button on the notice, 110 px, Friz 10 (9 when longer)" }
LIMITS.AN_OPT_BOARD = { max = 44, field = "check box label on the House Rules, 300 px, Friz 11" }
LIMITS.MANUAL_SIGNS_TITLE = { max = 24, field = FIELD.title }
LIMITS.MANUAL_SIGNS_1_HEAD = { max = 14, field = FIELD.head }
LIMITS.MANUAL_SIGNS_2_HEAD = { max = 14, field = FIELD.head }
-- 2.0.0 face: the standing as a statement, the step on an empty page
LIMITS.STAND_OPEN_N = { max = 22, field = "mark at the right of a row before the score, Friz 10, the sub line gives way" }
LIMITS.STAND_AHEAD_N = { max = 22, field = "mark at the right of a row before the score, Friz 10, the sub line gives way" }
LIMITS.EMPTY_STEP_ADD = { max = 24, field = "ink button on an empty page, 160 to 300 px, Friz 10" }
-- 2.0.0 reach: the tab "in reach" (RealmUI.lua)
LIMITS.TAB_REACH = { max = 16, field = "cover tab, Friz 11 (down to 9 in the band of six), no count" }
LIMITS.REACH_V_WANTED = { max = 14, field = "view word at the top right of the tab, Friz 11 (10, 9), shares about 260 px with two more" }
LIMITS.REACH_V_BOUNTY = { max = 14, field = "view word at the top right of the tab, Friz 11 (10, 9), shares about 260 px with two more" }
LIMITS.REACH_V_AVENGERS = { max = 14, field = "view word at the top right of the tab, Friz 11 (10, 9), shares about 260 px with two more" }
LIMITS.REACH_RULES = { max = 14, field = "ink button at the top left, 64 to 110 px, Friz 10" }
LIMITS.REACH_ASK = { max = 24, field = "head of a sheet, 304 px, Morpheus 26" }
LIMITS.REACH_JOIN = { max = 20, field = "ink button, 148 px, Friz 10" }
LIMITS.REACH_STAY = { max = 28, field = "ink button, 148 px, Friz 10 (9 when longer)" }
LIMITS.REACH_L_SENT = { max = 30, field = "label, 296 px, letter-spaced, Friz 10" }
LIMITS.REACH_L_NEVER = { max = 30, field = "label, 296 px, letter-spaced, Friz 10" }
LIMITS.REACH_LEAVE = { max = 24, field = "ink button at the foot of the page Rules, 148 px, Friz 10 (9 when longer)" }
LIMITS.REACH_LEAVE_SURE = { max = 24, field = "ink button at the foot of the page Rules, 148 px, Friz 10 (9 when longer)" }
LIMITS.REACH_SEES = { max = 40, field = "label in the foot line, about 160 px, Friz 10 (9 when longer), tooltip" }
LIMITS.REACH_F_ZONE = { max = 24, field = "word and menu entry of the filter, 156 px, Friz 11" }
LIMITS.REACH_F_ME = { max = 24, field = "word and menu entry of the filter, 156 px, Friz 11" }
LIMITS.REACH_F_BOUNTY = { max = 24, field = "word and menu entry of the filter, 156 px, Friz 11" }
LIMITS.REACH_F_HIDDEN = { max = 24, field = "word and menu entry of the filter, 156 px, Friz 11" }
LIMITS.REACH_SHOW_HIDDEN = { max = 24, field = "ink button on the empty page" }
LIMITS.REACH_HIDE = { max = 14, field = "word on the poster of the tab, 64 to 120 px, Morpheus 13 (11), and menu entry" }
LIMITS.REACH_UNHIDE = { max = 14, field = "word on the poster of the tab, 64 to 120 px, Morpheus 13 (11), and menu entry" }
LIMITS.REACH_LEVELS = { max = 20, field = "word and menu entry of the levels, 116 px, Friz 11" }
LIMITS.REACH_LEVELS_ALL = { max = 20, field = "word and menu entry of the levels, 116 px, Friz 11" }
LIMITS.REACH_MOST = { max = 20, field = "head row, poster line, Friz 11" }
LIMITS.STAMP_MOST = { max = 20, field = "stamp 140x70 px, two lines" }
LIMITS.REACH_ZONES = { max = 14, field = "label on the poster, letter-spaced" }
LIMITS.OPT_REACH = { max = 44, field = "check box label on the House Rules, 300 px, Friz 11" }
LIMITS.MANUAL_REACH_TITLE = { max = 24, field = FIELD.title }
LIMITS.MANUAL_REACH_1_HEAD = { max = 14, field = FIELD.head }
LIMITS.MANUAL_REACH_2_HEAD = { max = 14, field = FIELD.head }
LIMITS.MANUAL_REACH_3_HEAD = { max = 14, field = FIELD.head }
LIMITS.MANUAL_REACH_4_HEAD = { max = 14, field = FIELD.head }
-- 2.0.0 reach avengers: the board of the avengers (RealmHonorUI.lua)
LIMITS.AV_BOARD = { max = 20, field = "head of the board, 270 px, Morpheus 22 (19, 16), a word of the covers" }
LIMITS.AV_WEEK = { max = 14, field = "view word under the head, Friz 11 (10, 9)" }
LIMITS.AV_ALL = { max = 14, field = "view word under the head, Friz 11 (10, 9)" }
LIMITS.AV_L_CATCHES = { max = 20, field = "label, 296 px, letter-spaced, Friz 10" }
LIMITS.AV_B_FIRST = { max = 24, field = "badge, 130 px, Friz 10 (9 when longer), tooltip" }
LIMITS.AV_B_MOST = { max = 24, field = "badge, 130 px, Friz 10 (9 when longer), tooltip" }
LIMITS.AV_B_PAID = { max = 24, field = "badge, 130 px, Friz 10 (9 when longer), tooltip" }
LIMITS.AV_B_THREE = { max = 24, field = "badge, 130 px, Friz 10 (9 when longer), tooltip" }
LIMITS.AV_B_COUNT = { max = 24, field = "badge, 130 px, Friz 10 (9 when longer), tooltip" }
LIMITS.AV_THANK = { max = 14, field = "ink button at a catch, 76 px, Friz 10 (9 when longer)" }
LIMITS.AV_THANKED = { max = 18, field = "word in the place of the button, 100 px, Friz 10 (9 when longer)" }
LIMITS.STAMP_CATCH = { max = 20, field = "stamp on the notice, text area 96 px, two lines" }
LIMITS.MANUAL_REACH_5_HEAD = { max = 14, field = FIELD.head }
-- >>> 2.0.0 reach bounty
LIMITS.REACHB_POST = { max = 20, field = "second button on the poster of a Most Wanted, about 100 px, Friz 10 (9): the words of ACT_POST_BOUNTY; opens the sheet for a bounty everybody in reach sees" }
LIMITS.REACHB_MINE = { max = 24, field = "head row in the list over the own bounties, and button that leads there" }
LIMITS.REACHB_LATER = { max = 16, field = "mark of a claim: somebody else was first" }
LIMITS.REACHB_REPORTED = { max = 26, field = "mark: the poster says he paid, the avenger has not confirmed it" }
LIMITS.REACHB_HOW = { max = 30, field = "label over the three buttons, capitals, letter-spaced, Friz 10" }
LIMITS.REACHB_TELL = { max = 18, field = "ink button, 96 px, Friz 10 (9): opens the chat line to him, sends nothing" }
LIMITS.REACHB_INVITE = { max = 18, field = "ink button, 96 px, Friz 10 (9): invites him to the group" }
LIMITS.REACHB_GOT = { max = 24, field = "ink button, 148 px, Friz 10 (9): the avenger confirms the gold" }
LIMITS.REACHB_NOT = { max = 24, field = "ink button, 148 px, Friz 10 (9): the avenger says no gold came" }
LIMITS.REACHB_OWN_HEAD = { max = 20, field = "head of the sheet of an own bounty, 180 px, Morpheus 26 (16)" }
LIMITS.REACHB_RAISE = { max = 24, field = "ink button there, 148 px, Friz 10 (9)" }
LIMITS.STAMP_PAID = { max = 16, field = "stamp 140x70 px, two lines: the payment is confirmed" }
LIMITS.STAMP_DECLINED = { max = 16, field = "stamp 140x70 px, two lines: the poster declined the claim" }
LIMITS.REACHB_OPEN = { max = 24, field = "ink button, 150 px, Friz 10 (9), on a debt in Bounties > Claims: opens its sheet in the tab \"in reach\"" }
LIMITS.MANUAL_REACHB_TITLE = { max = 24, field = FIELD.title }
LIMITS.MANUAL_REACHB_1_HEAD = { max = 14, field = FIELD.head }
LIMITS.MANUAL_REACHB_2_HEAD = { max = 14, field = FIELD.head }
-- <<< 2.0.0 reach bounty
-- 2.0.0 text: the chapter "Who is wanted", two more paragraphs of the bounties for all
LIMITS.MANUAL_REACHR_TITLE = { max = 24, field = FIELD.title }
LIMITS.MANUAL_REACHR_1_HEAD = { max = 14, field = FIELD.head }
LIMITS.MANUAL_REACHR_2_HEAD = { max = 14, field = FIELD.head }
LIMITS.MANUAL_REACHR_3_HEAD = { max = 14, field = FIELD.head }
LIMITS.MANUAL_REACHR_4_HEAD = { max = 14, field = FIELD.head }
LIMITS.MANUAL_REACHR_5_HEAD = { max = 14, field = FIELD.head }
LIMITS.MANUAL_REACHB_3_HEAD = { max = 14, field = FIELD.head }
LIMITS.MANUAL_REACHB_4_HEAD = { max = 14, field = FIELD.head }
return LIMITS
