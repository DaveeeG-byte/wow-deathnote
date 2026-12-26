-- DeathNote: English (enUS, also enGB). The source for every translation and the fallback for every
-- key a language does not have yet.
--
-- For translators: copy the keys, never rename them. Each line says where the text shows and what
-- the placeholders mean. [max N] = the text must fit a fixed field (characters; zhCN/zhTW/koKR count
-- in cells, a CJK sign = 2). The limits themselves live in tests/sprachen/_limits.lua (not shipped);
-- the test checks both agree.
-- Placeholders: {name} etc. stay as they are, order is free. Plural: {count|form1|form2...} with
-- exactly as many forms as your language's rule (file head of your language). Check: see
-- TRANSLATING.md.
-- Words that never change: Revenge Book (the name, 1.5.0), WANTED, the /dn commands. Class, race and zone names come from
-- the game. Tone: dry, a little grim, a notebook full of enemies; speak to the player informally.
--
-- TOC-Notes: World PvP revenge book: remembers who killed you and warns you when they are near.

local _, ns = ...
local Locale = ns and ns.Locale
if not (Locale and Locale.Wants("enUS")) then return end

Locale.Register("enUS", function(L)

-- Tabs on the black cover ------------------------------------------------------------------------
-- (the number of entries is added by the code: "Wanted  3"; the tab grows with the text)
L.TAB_WANTED   = "Wanted"        -- [max 16] tab 1: everyone who killed you, ranked
L.TAB_UNSOLVED = "Unsolved"  -- [max 16] 1.9.0: no tab any more: the view of the Death Log with the open cases (deaths where the killer is not clear yet, suspects); the word of that view
L.TAB_DEATHLOG = "Death Log"     -- [max 16] tab 3: your deaths by players (not monsters), newest first
L.TAB_GUILD    = "Guild"         -- [max 16] tab 4 when only the guild is shared: the shared guild book

-- Page heads (big handwriting on the right page) ---------------------------------------------------
L.HEAD_RULES = "House Rules"     -- [max 24] the settings page (gear button)
L.HEAD_HELP  = "How it works"    -- [max 24] the help page ("?" button)

-- Sheets of the House Rules (small word tabs under the head) --------------------------------------
L.SHEET_BOOK  = "Book"           -- [max 14] sheet with the book's own settings
L.SHEET_ALERT = "Alert"          -- [max 14] sheet with the alarm settings (sound, flash)

-- Stamps on the wanted poster (capitals, short; WANTED itself is never translated) ----------------
L.STAMP_NR1      = "PUBLIC ENEMY No. 1"  -- [max 24] on the poster of rank 1
L.STAMP_REVENGE  = "REVENGE TAKEN"       -- [max 16] you killed that player back
L.STAMP_PARDONED = "PARDONED"            -- [max 16] the player was pardoned (no more alarm)
L.STAMP_SUSPECT  = "SUSPECT"             -- [max 16] involvement not proven (heuristic only)

-- Alarm popup (top of the screen, angular font, capitals) -----------------------------------------
L.ALERT_SIGHTED_NR1     = "PUBLIC ENEMY No. 1 SIGHTED"  -- [max 30] title when rank 1 is near
L.ALERT_SIGHTED         = "PUBLIC ENEMY SIGHTED"        -- [max 30] title for every other wanted player
L.ALERT_SIGHTED_SUSPECT = "SUSPECT SIGHTED"             -- [max 30] title for a suspect (not proven)
L.ALERT_TITLE_GUILD     = "GUILD ENEMY SIGHTED"         -- [max 30] title: killer from the guild book
L.ALERT_TITLE_FRIENDS   = "FRIENDS' KILLER SIGHTED"  -- [max 30] title: a killer from the friends' book (killed one of your friends)
L.ALERT_TITLE_HUNT      = "HIT LIST TARGET"             -- [max 30] title: target of the hit list
-- the line under the name; {times} = "3×" (see TIMES), {assists} = "1×"
L.ALERT_LINE_SUSPECT        = "is under suspicion"
L.ALERT_LINE_KILLED         = "killed you {times}"
L.ALERT_LINE_KILLED_ASSISTED = "killed you {times}, assisted {assists}"  -- "assisted" = took part in killing YOU without the killing blow (not: helped you); {times}/{assists} = how often
L.ALERT_LINE_ASSISTED       = "assisted in your death {times}"
L.ALERT_LINE_MANUAL         = "is in the book by hand"
L.ALERT_LINE_LAST    = "{text}, last {time}"       -- {text} = the line so far, {time} = "2 days ago"
L.ALERT_LINE_IN      = "{text} in {zone}"          -- {zone} = zone or subzone name from the game
L.ALERT_LINE_REVENGE = "{text}. Revenge: {times}"  -- you killed them back {times}
L.ALERT_HINT_CLOSE  = "Right-click: close"                          -- [max 44] hint at the bottom, no name to target
L.ALERT_HINT_COMBAT = "Targeting only after combat"                 -- [max 44] hint while in combat
L.ALERT_HINT_TARGET = "Click: target  ·  Right-click: close"        -- [max 44] hint, normal case
L.ALERT_MORE = "+{count} more"           -- [max 14] bottom right: more alarms waiting; {count} = number
L.SAMPLE_ZONE = "Stranglethorn Vale"     -- test alarm (/dn test) without a real entry: the zone shown

-- Shared lines in the alarm, the guild book and the hit list --------------------------------------
L.GUILD_LINE_IN_GUILD   = "is in the guild book"
L.GUILD_LINE_IN_FRIENDS = "is in the friends' book"
L.GUILD_LINE_LISTED_BY  = "is in the book of {names}"          -- {names} = "Anna, Bert and 2 more"
L.GUILD_LINE_KILLED_GUILD   = "killed guildmates {kills}×"     -- {kills} = number or "at least 20"
L.GUILD_LINE_KILLED_FRIENDS = "killed friends {kills}×"
L.GUILD_LINE_KILLED_BOTH    = "killed guildmates and friends {kills}×"
L.GUILD_LINE_LAST = "{text}, last {name}"                      -- {name} = first name of the last victim
L.HUNT_LINE_BY       = "put on the hit list by {names}"  -- {names} = "Anna, Bert and 2 more"; often a single name
L.HUNT_LINE_RELEASED = "on the hit list"
L.HUNT_LINE_REASON   = "{text}: {reason}"                      -- {reason} = free text of the player, never translated

-- Small building blocks ---------------------------------------------------------------------------
L.TIMES = "{count}×"                               -- "3×": how often (kills, revenge)
L.TALLY_SUSPECT  = "under suspicion"               -- entry summary in lists
L.TALLY_MANUAL   = "added by hand"
L.TALLY_NONE     = "no deed yet"
L.TALLY_KILLED   = "killed you {times}"            -- {times} = "3×"
L.TALLY_ASSISTED = "assisted {times}"  -- "assisted" = took part in killing YOU without the killing blow (not: helped you); {times}/{assists} = how often
L.PLACE_UNKNOWN  = "unknown place"
L.GKILLS_CAP     = "at least {count}"              -- guild kills are capped: "at least 20"
L.NAMELIST_MORE  = "{names} and {count} more"      -- {names} = "Anna, Bert", {count} = the rest

-- Time and money (one place for all time forms) ---------------------------------------------------
-- TIME_FMT_* are os.date formats: %d day, %m month, %Y year (4), %y year (2), %H hour, %M minute.
L.TIME_FMT_WHEN      = "%m/%d %H:%M"      -- point in time, this year ("11/11 01:01")
L.TIME_FMT_WHEN_YEAR = "%m/%d/%Y %H:%M"   -- point in time, another year
L.TIME_FMT_DAY       = "%m/%d"            -- a day, from 7 days ago on (lists)
L.TIME_FMT_DAY_YEAR  = "%m/%d/%y"         -- a day of another year
L.TIME_NEVER   = "never"
L.TIME_JUST    = "just now"  -- a moment ago (under 60 s), not "exactly now"
L.TIME_MINUTES = "{count} min ago"        -- [max 14] {count} = minutes (1-59)
L.TIME_HOURS   = "{count} h ago"          -- [max 14] {count} = hours (1-23)
L.TIME_DAYS    = "{count} {count|day|days} ago"  -- [max 16] {count} = days (1-6)
L.MONEY_GOLD   = "{count}g"               -- bounty in gold
L.MONEY_SILVER = "{count}s"
L.MONEY_COPPER = "{count}c"

-- Guild and friends status (House Rules, /dn guild, /dn friends) ----------------------------------
L.GUILD_HEARD    = "Heard from {count} {count|guildmate|guildmates} with Revenge Book." -- guild status; {count} = members
L.HEALTH_NOGUILD = "You are in no guild, nothing is shared."
L.HEALTH_OFF     = "Sharing is switched off."
L.HEALTH_SHORT_NOGUILD = "No guild"       -- [max 18] short status in the status line
L.HEALTH_SHORT_OFF     = "Sharing off"    -- [max 18]
L.HEALTH_SHORT_BLOCKED = "Blocked"        -- [max 18]
L.HEALTH_SHORT_FAILING = "Refused"        -- [max 18]
L.HEALTH_SHORT_HOLD    = "Waiting"        -- [max 18]
L.HEALTH_SHORT_ASKED   = "Asked"  -- [max 18] short status and button text: a sync was asked for (hello sent), answers may follow
L.HEALTH_SHORT_FAIL    = "Not working"    -- [max 18]

-- Alarm sounds and sound channels (House Rules, sheet Alert) --------------------------------------
L.SOUND_NONE        = "No sound"          -- [max 16]
L.SOUND_RAIDWARNING = "Raid warning"      -- [max 16]
L.SOUND_BELL        = "Bell"              -- [max 16]
L.SOUND_GONG        = "Gong"              -- [max 16]
L.SOUND_HEARTBEAT   = "Heartbeat"         -- [max 16]
L.SOUND_FEATHER     = "Quill"             -- [max 16] soft scratch of a quill
L.SOUND_SIREN       = "Siren"             -- [max 16]
L.CHANNEL_MASTER    = "Master"            -- [max 16] the game's sound channels
L.CHANNEL_SFX       = "Effects"           -- [max 16]
L.CHANNEL_DIALOG    = "Dialog"            -- [max 16]

-- Chat lines after /dn commands -------------------------------------------------------------------
L.CHAT_ADDED     = "{name} is in the book now."            -- /dn add; {name} = "First Last" of the player
L.CHAT_REMOVED   = "{name} is struck from the book."       -- /dn del; {name} = "First Last" of the player
L.CHAT_SYNC_WAIT = "Just synced. Try again in {seconds} s." -- /dn sync too soon; {seconds} = whole seconds left

-- Empty book (first tab, nothing in it yet) -------------------------------------------------------
L.EMPTY_WANTED_HEAD = "No names yet."         -- big line in the middle of the empty page
L.EMPTY_WANTED_SUB  = "Go outside for once."  -- small line under it, dry joke

-- Slash command help (/dn help), one line each, in the active language ------------------------
-- The command words stay English in every language except German (which keeps its own words);
-- two spaces separate the command from the explanation.
L.HELP_TOGGLE   = "/dn  open/close the book"
L.HELP_ADD      = "/dn add <Name [Surname]>  write a killer into the book by hand"
L.HELP_DEL      = "/dn del <Name [Surname]>  strike a killer from the book"
L.HELP_QUIET    = "/dn quiet  alarm off/on"
L.HELP_TEST     = "/dn test  show a test alarm"
L.HELP_GUILD    = "/dn guild  guild book: status and which guildmates have Revenge Book"
L.HELP_FRIENDS  = "/dn friends  friends' book: status and which friends have Revenge Book"
L.HELP_SYNC     = "/dn sync  sync guild book and friends' book now"
L.HELP_HUNT     = "/dn hunt <Name [Surname]>  put on the hit list (no name: show the hit list)"
L.HELP_CALLOFF  = "/dn calloff <Name [Surname]>  call off your own hunt"
L.HELP_LANG     = "/dn lang <code>  language of the book (enUS, deDE, frFR ...), after /reload"
L.HELP_THEME = "/dn theme <name>  cover of the book, after /reload"  -- 1.3.0: /dn theme, the cover (theme) of the book; the ids stay English
L.HELP_PROBE    = "/dn probe  troubleshooting: what the game tells the book"
L.HELP_PROBE_COMBATLOG = "/dn probe combatlog  troubleshooting, also test the combat log"
L.HELP_DEBUG    = "/dn debug  troubleshooting: log every death in detail (on/off)"
L.HELP_HELP     = "/dn help  this help"
L.HELP_SILENT_ZONES = "In dungeons, battlegrounds and arenas the book keeps quiet by itself."

-- Chat lines (all start with the red "Revenge Book: ") -----------------------------------------------
L.WORD_ON  = "on"  -- state word in chat lines: "Sharing on"; it may end a sentence, so no abbreviation with a dot
L.WORD_OFF = "off"  -- state word, see WORD_ON (may end a sentence: no abbreviation with a dot)
L.CHAT_WHO_ADD  = "Who? /dn add <Name>"            -- /dn add without a name
L.CHAT_WHO_DEL  = "Who? /dn del <Name>"
L.CHAT_WHO_CALLOFF = "Who? /dn calloff <Name>"
L.CHAT_BAD_NAME = "Invalid name."
L.CHAT_NOT_IN_BOOK = "Not in the book: {name}"     -- {name} = what the player typed
L.CHAT_ALARM_ON  = "Alarm on."                     -- /dn quiet
L.CHAT_ALARM_OFF = "Alarm off."
L.CHAT_DEBUG = "Troubleshooting log {state}."      -- /dn debug; {state} = WORD_ON / WORD_OFF
L.CHAT_UNKNOWN_CMD = "Unknown command. Help: /dn help"
L.CHAT_GUILD_NOT_LOADED = "The guild book is not loaded."
L.CHAT_NO_GUILD = "You are in no guild (or the game does not know it yet)."
L.CHAT_GUILD_STATE = "Guild {guild}: sharing {share}, receiving {receive}."   -- {guild} = guild name; {share}/{receive} = on/off
L.CHAT_GUILD_BOOK = "Guild book: {enemies} killers ({listed} only added by hand), {deeds} {deeds|deed|deeds}; guildmates are involved with {foreign} of them. Share hand entries: {manual}."  -- /dn guild; {foreign} = killers in whose entry another char than yours takes part (as victim or as the one who added them); {manual} = WORD_ON / WORD_OFF
L.CHAT_STATE_OK   = "Status: {text}"               -- {text} = a sentence about sharing (HEALTH_* or SYNC_HEALTH_*)
L.CHAT_STATE_WARN = "Heads up: {text}"
L.CHAT_NO_MATES   = "No guildmate with Revenge Book heard yet."
L.CHAT_HAVE_DN      = "Have Revenge Book: {names}"                 -- {names} = "Anna 1.2.0, Bert 1.1.0"
L.CHAT_HAVE_DN_MORE = "Have Revenge Book: {names} and {count} more"
L.CHAT_SYNC_ASKED = "Sync requested. Answers come in the next few seconds."
L.CHAT_SYNC_FAIL  = "Sync does not work: {reason}"            -- {reason} = a sentence from the status
L.CHAT_SYNC_FAIL_DEFAULT = "no guild or sharing is off."
L.CHAT_FRIENDS_NOT_LOADED = "The friends' book is not loaded."
L.CHAT_FRIENDS_STATE = "Friends: sharing {share}, {online} of {total} online."
L.CHAT_FRIENDS_BOOK  = "Friends' book: {enemies} killers ({listed} only added by hand), {deeds} {deeds|deed|deeds}."
L.CHAT_NO_FRIENDS    = "No friend with Revenge Book heard yet."
L.CHAT_HUNT_NOT_LOADED = "The hit list is not loaded."
L.CHAT_HUNT_UNKNOWN = "Unknown: {name}. Use the surname too, as the name shows in the game."
L.CHAT_HUNT_CAP     = "Can't put on the hit list: at most {own} of your own calls and {targets} targets per list."
L.CHAT_HUNT_NOWHERE = "Can't put on the hit list right now: no guild, and sharing with friends is off."
L.CHAT_HUNT_BOTH    = "{name} is on the hit list, for guild and friends."
L.CHAT_HUNT_GUILD   = "{name} is on the hit list, for the guild."
L.CHAT_HUNT_FRIENDS = "{name} is on the hit list, for your friends."
L.CHAT_CALLED_OFF   = "Hunt on {name} called off."
L.CHAT_NO_OWN_CALL  = "You have no call of your own on {name}."
-- /dn lang; {lang} = language in its own name plus code, e.g. "Deutsch (deDE)"
L.CHAT_LANG_CURRENT = "Language now: {lang}. Change: /dn lang <code>"
L.CHAT_LANG_LIST    = "Codes: {codes}"
L.CHAT_LANG_BAD     = "Unknown language: {code}"
L.CHAT_LANG_SET     = "Language: {lang}."
L.CHAT_LANG_RELOAD  = "Language: {lang}. Takes effect after /reload."
L.CHAT_THEME_CURRENT = "Cover now: {theme}. Change: /dn theme <name>"  -- 1.3.0: /dn theme; {theme} = name of the cover and its id, e.g. "The Black Book (notebook)"
L.CHAT_THEME_LIST = "Covers: {themes}"  -- 1.3.0: /dn theme; {themes} = "The Black Book (notebook), ..."
L.CHAT_THEME_BAD = "Unknown cover: {name}"  -- 1.3.0: /dn theme with an unknown id; {name} = what the player typed
L.CHAT_THEME_SET = "Cover: {theme}."  -- 1.3.0: /dn theme <id>, already active
L.CHAT_THEME_RELOAD = "Cover: {theme}. Takes effect after /reload."  -- 1.3.0: /dn theme <id>, active after /reload (as CHAT_LANG_RELOAD)
L.THEME_NOTEBOOK = "The Black Book"  -- 1.3.0: name of the first cover (theme "notebook", the black book as it always was)
L.THEME_HARBOR = "Privateer's Ledger"  -- 1.3.0: name of the cover "harbor" (a privateer's log book: sea blue, brass, oxblood)
L.THEME_TRADE = "The Workshop"  -- 1.3.0: name of the cover "trade" (the customer file of a trade business: clipboard, carbon paper)

-- First contact: three chat lines, once per account, 5 s after the first login --------------------
L.WELCOME = "The book is ready. Whoever kills you in the open world is in it afterwards. Open it with /dn or the minimap button."
L.WELCOME_PLATES = "Enemy nameplates are off. Without them the alarm only sees your target."
L.WELCOME_SHARE = "Guild and friends who have Revenge Book read along. Notes and suspicions stay with you."  -- chat, first start; "read along" = they see what the book shares

-- Unit tooltip (one line under the player's tooltip) ---------------------------------------------
-- The labels stand in red before the line, with their colon: "IN THE BOOK: killed you 2× · rank 1"
L.TIP_IN_BOOK   = "IN THE BOOK:"       -- label: the player is in your own book
L.TIP_HUNT      = "HIT LIST:"          -- label: the player is on the hit list (then HUNT_LINE_BY)
L.TIP_GUILDBOOK = "GUILD BOOK:"        -- label: the player is in the guild book (then GUILD_LINE_KILLED_GUILD)
L.TIP_PARDONED  = "pardoned"
L.TIP_RANK      = "rank {rank}"        -- {rank} = 1, 2, 3 ...
L.TIP_REVENGE   = "revenge {times}"    -- {times} = "2×"
L.TIP_LISTED_BY = "in the book of {names}"   -- {names} = "Anna, Bert and 2 more"
L.TIP_NOTE      = "Note: {note}"       -- {note} = your own note, free text

-- Screen message after a death, revenge, a guild or friend death (black strip in the middle) -------
-- BANNER_* heads are written in capitals; the code spaces the letters ("N E W   E N T R Y"),
-- except in Chinese and Korean.
L.BANNER_TIP          = "Click: open · Right-click: dismiss"   -- tooltip over a clickable message
L.BANNER_NEW          = "NEW ENTRY"            -- [max 24] first death by this killer
L.BANNER_NEW_LINE     = "is in the book now"   -- under the killer's name
L.BANNER_AGAIN        = "AGAIN"                -- [max 24] the killer got you again
L.BANNER_AGAIN_LINE   = "killed you again, {count} times now"   -- {count} = all kills by them (2 or more)
L.BANNER_SUSPECT      = "SUSPECT"              -- [max 24] not proven who it was
L.BANNER_SUSPECT_LINE = "is under suspicion, sort it out in the book"
L.BANNER_UNCLEAR      = "KILLER UNCLEAR"       -- [max 24] several candidates
L.BANNER_CANDIDATES   = "{count} {count|candidate|candidates}"  -- big line instead of a name
L.BANNER_UNCLEAR_LINE = "Click: pick the killer (Death Log, Unsolved)"  -- line of the notice after a death with several candidates; the click opens the case: (tab TAB_DEATHLOG, view TAB_UNSOLVED), both words exactly as your language file has them
L.BANNER_REVENGE      = "PAYBACK"              -- [max 24] you killed one of your killers
L.BANNER_REVENGE_LINE = "Revenge taken ({count}×)"   -- {count} = revenge count
L.BANNER_GUILD        = "GUILD"                -- [max 24] a guildmate died (name of the guildmate below)
L.BANNER_FRIENDS      = "FRIENDS"              -- [max 24] a friend died
L.BANNER_KILLED_BY    = "was killed by {name}" -- {name} = killer; the zone follows after " · "
L.BANNER_HUNT         = "HIT LIST"             -- [max 24] a hit list target was taken down
L.BANNER_BAGGED       = "taken down by {name}, {time}"   -- {name} = first name of the hunter, {time} = "2 min ago"

-- Sharing status of guild and friends (status line of the fourth tab, House Rules, /dn guild) ------
-- Sentences at most ~60 characters, no technical words; SHORT = short form in the status line.
L.SYNC_GUILD_OFF   = "Sharing is switched off (House Rules, sheet Guild)."
L.SYNC_FRIENDS_OFF = "Sharing with friends is off."
L.SYNC_NOBODY      = "No guild and no friends to share with."
L.SYNC_SHORT_NOBODY = "Nothing shared"            -- [max 18]
L.SYNC_PREFIX      = "The game allows no receiving. Logging in again helps."
L.SYNC_SHORT_PREFIX = "Can't receive"             -- [max 18]
L.SYNC_BLOCKED     = "The realm blocks sending. Pass it on with Back up book."
L.SYNC_SHORT_BLOCKED = "Realm blocks sending"     -- [max 22]
L.SYNC_FAILING     = "Sending fails right now, trying again."
L.SYNC_SHORT_FAILING = "Sending stalls"           -- [max 18]
L.SYNC_HOLD        = "Sending waits {wait}."      -- {wait} = one of SYNC_HOLD_*
L.SYNC_HOLD_INSTANCE = "until you leave the instance"
L.SYNC_HOLD_COMBAT   = "until you are out of combat"
L.SYNC_HOLD_LOCKDOWN = "until the chat is free again"
L.SYNC_HOLD_AGAIN    = "until it works again"
L.SYNC_HOLD_SHORT_INSTANCE = "Waiting: instance"  -- [max 18]
L.SYNC_HOLD_SHORT_COMBAT   = "Waiting: combat"    -- [max 18]
L.SYNC_HOLD_SHORT_LOCKDOWN = "Waiting: chat"      -- [max 18]
L.SYNC_QUIET       = "Sent, but no guildmate with Revenge Book heard yet."
L.SYNC_READY       = "Ready. No guildmate with Revenge Book heard yet."
L.SYNC_RUNNING     = "Running: {count} {count|guildmate|guildmates} with Revenge Book."
L.SYNC_RUNNING_ALL = "Running: {count} with Revenge Book in guild and friends."
L.FRIENDS_OFF      = "Sharing with friends is off (House Rules, sheet Guild)."
L.FRIENDS_BLOCKED  = "The realm blocks whispers. Friends get nothing."
L.FRIENDS_SHORT_BLOCKED = "Realm blocks whispers" -- [max 22]
L.FRIENDS_FAILING  = "Whispers fail right now, trying again."
L.FRIENDS_SHORT_FAILING = "Whispers stall"        -- [max 18]
L.FRIENDS_NONE_LISTED = "No friends on the friend list."
L.FRIENDS_NONE_ONLINE = "No friend online right now."
L.FRIENDS_SHORT_NONE_ONLINE = "No friend online"  -- [max 18]
L.FRIENDS_QUIET    = "Asked, but no friend with Revenge Book heard yet."
L.FRIENDS_READY    = "Ready. No friend with Revenge Book heard yet."
L.FRIENDS_HOLD     = "Sending to friends waits until it works again."
L.FRIENDS_RUNNING  = "Running: {count} {count|friend|friends} with Revenge Book."
-- A killer copied from the guild book into your own book gets this note (your note from then on)
L.NOTE_FROM_GUILD  = "Copied from the guild book (killed guildmates {kills}×)."

-- Import book (House Rules, Import book): messages under the text field ---------------------------
-- The export itself is language neutral ("DEATHNOTE:1", codes); a German export reads in English.
L.IMPORT_NO_DB      = "Database not loaded."
L.IMPORT_NO_TEXT    = "No text."
L.IMPORT_NO_HEADER  = "The first line is missing (it starts with {header}). Please copy the whole text."  -- {header} = "DEATHNOTE:1", never translated
L.IMPORT_NOT_EXPORT = "Not a Revenge Book export (header line missing or wrong version)."
L.IMPORT_TOO_LONG   = "Too many lines (at most {count})."
L.IMPORT_BAD_KEY    = "Line {line}: invalid key."           -- {line} = line number
L.IMPORT_BAD_TIME   = "Line {line}: invalid time."
L.IMPORT_BROKEN     = "Line {line} is incomplete or broken (text cut off?). Nothing imported."

-- /dn probe (troubleshooting output; the values themselves stay technical) ------------------------
L.WORD_YES = "yes"
L.WORD_NO  = "no"
L.PROBE_HEAD = "Probe: {apis}/{apisAll} interfaces present, {events}/{eventsAll} events registerable."
L.PROBE_MISSING = "Missing: {list}"                       -- {list} = API names
L.PROBE_NOT_REGISTERABLE = "Not registerable: {list}"     -- {list} = event names
L.PROBE_SOURCES = "Recap now: {recap} · Meter: {meter} · Combat log: {clog}"
L.PROBE_READABLE = "readable"
L.PROBE_DEAD = "dead"  -- /dn probe: the combat log gives nothing (that source is dead), not a person
L.PROBE_PLATES = "Enemy nameplates: {plates} · Open world: {open}"
L.PROBE_PLATES_OFF = "OFF (only target and mouseover spot hostile players)"
L.PROBE_TARGET = "Target: name={name} GUID={guid} class={class} hostile={enemy} targets me={me}"
L.PROBE_GUILD = "Guild: prefix {prefix} · sending {send} · last return value {result} · sent {sent}, received {received}, dropped {dropped}"
L.PROBE_REGISTERED = "registered"
L.PROBE_NOT_REGISTERED = "NOT registered ({result})"
L.PROBE_POSSIBLE = "possible"
L.PROBE_ABSENT = "missing"
L.PROBE_WAITS = " · waits: {why}"                         -- {why} = technical code
L.PROBE_LISTED = "Hand entries (M): sent {sent}, received {received}, dropped {dropped} · struck (X): sent {usent}, received {ureceived}, dropped {udropped}"
L.PROBE_GUILDBOOK = "Guild book: {text}"
L.PROBE_SAVED = "Saved in DeathNoteDB.probe (in the file after /reload)."

-- >>> BOOK (UI.lua) -------------------------------------------------------------------------------
-- Sorting (word button top right of the list, and the sort menu) ----------------------------------
L.SORT_RANK = "Most wanted"  -- [max 14] sort by rank (worst first)
L.SORT_RECENT = "Newest"  -- [max 14] sort by the newest deed
L.SORT_NAME = "Name"  -- [max 14] sort by name
L.SORT_SEEN = "Last seen"  -- [max 14] sort by last sighting; not the word of the view VIEW_SEEN on the same page (1.9.0)
-- Empty pages (right page when there is nothing to show: big line, small line, tiny hint) ---------
L.EMPTY_WANTED_HINT = "Whoever kills you in the open world ends up here. All by itself."  -- tab Wanted, empty: third line explains what the book does
L.EMPTY_OPEN_HEAD = "Nothing unsolved."  -- Death Log, view Unsolved, empty: big line
L.EMPTY_JOURNAL_HEAD = "Never died yet."  -- tab Death Log, empty
L.EMPTY_JOURNAL_SUB = "Respect. Or a lie."  -- under it, dry joke
L.EMPTY_NOGUILD_HEAD = "No guild."  -- fourth tab, you are in no guild
L.EMPTY_NOGUILD_SUB = "Dying alone works too."  -- under it, dry joke
L.EMPTY_GUILDOFF_HEAD = "The guild book is closed."  -- fourth tab, sharing with the guild is off
L.EMPTY_GUILDOFF_SUB = "Sharing is off. The House Rules know where."  -- under it
L.EMPTY_GUILDNIL_HEAD = "No word from the guild yet."  -- fourth tab, no guildmate with Revenge Book heard yet
L.EMPTY_GUILDNIL_SUB = "Your book is shared as soon as a guildmate has Revenge Book."  -- under it; "is shared" = sent to them (not: goes away)
L.EMPTY_GUILDQUIET_HEAD = "Nothing in the guild book yet."  -- fourth tab, guildmates heard, nothing shared yet
L.EMPTY_GUILDQUIET_SUB = "Your guildmates have had peace so far."  -- under it
L.EMPTY_FRIENDSOFF_HEAD = "The friends' book is closed."  -- fourth tab, source Friends, sharing with friends is off
L.EMPTY_FRIENDSOFF_SUB = "Sharing with friends is off. The House Rules know where."  -- under it
L.EMPTY_FRIENDSNIL_HEAD = "No friend with Revenge Book heard yet."  -- fourth tab, source Friends, nobody heard
L.EMPTY_FRIENDSNIL_SUB = "Your book is shared as soon as a friend has Revenge Book."  -- under it; "is shared" = sent to them (not: goes away)
L.EMPTY_FRIENDSQUIET_HEAD = "Nothing from your friends yet."  -- fourth tab, source Friends, nothing shared yet
L.EMPTY_FRIENDSQUIET_SUB = "Your friends have had peace so far."  -- under it
L.EMPTY_NOBODY_HEAD = "No guild, no friends."  -- fourth tab, neither a guild nor sharing with friends
L.EMPTY_NOBODY_SUB = "Dying alone works too."  -- under it, dry joke
L.EMPTY_NOBODY_HINT = "Once guildmates or friends from your friend list have Revenge Book, this page shows what happens to them."  -- third line
L.EMPTY_SHAREDNIL_HEAD = "No one with Revenge Book heard yet."  -- fourth tab, source All, nobody heard
L.EMPTY_SHAREDNIL_SUB = "Your book is shared as soon as guildmates or friends have Revenge Book."  -- under it; "is shared" = sent to them (not: goes away)
L.EMPTY_SHAREDQUIET_HEAD = "Nothing here yet."  -- fourth tab, source All, nothing shared yet
L.EMPTY_SHAREDQUIET_SUB = "Guild and friends have had peace so far."  -- under it
L.EMPTY_HUNT_HEAD = "The hit list is empty."  -- view Hit List, empty
L.EMPTY_HUNT_SUB = "On the poster: Put on hit list."  -- under it; names the button on the poster (ACT_RELEASE), same words
L.EMPTY_HUNT_HINT = "Or in chat: /dn hunt Name Surname. Everyone in your guild and your friends see it."  -- third line; keep the command /dn hunt as it is
L.EMPTY_SEARCH_HEAD = "No match."  -- search found nothing
L.EMPTY_SEARCH_SUB = "Enter adds the name to the book."  -- under it (tab Wanted: Enter adds by hand)
L.EMPTY_SEARCHRO_HEAD = "No match."  -- search found nothing (tabs where Enter adds nothing)
L.EMPTY_SEARCHRO_SUB = "Sometimes a different spelling helps."  -- under it
-- How it works (help page, "?" button): label left (spaced capitals), paragraph right -------------
-- Questions before something is destroyed (game dialog) -------------------------------------------
L.CONFIRM_DELETE = "Really strike {name} from the book?\nAll deeds and the note will be lost."  -- dialog; {name} = the player; \n = line break
L.CONFIRM_DELETE_OK = "Strike"  -- [max 14] dialog button
L.CONFIRM_GUILD_CLEAR = "Empty the guild book on this computer?\nIts hit list goes too, your own calls stay.\nYour own book stays as it is."  -- dialog; \n = line break
L.CONFIRM_GUILD_CLEAR_OK = "Empty"  -- [max 14] dialog button
L.CONFIRM_CANCEL = "Cancel"  -- [max 14] dialog button; also in the dialog CONFIRM_CALLOFF_ALL, so it must differ from "call off"
-- Poster: bounty (number with GOLD/SILVER) and number format --------------------------------------
L.BOUNTY_GOLD = "{count} GOLD"  -- [max 14] bounty on the poster, big; {count} = gold pieces with thousands separator
L.BOUNTY_SILVER = "{count} SILVER"  -- [max 14] bounty under 1 gold; {count} = silver pieces
L.THOUSANDS_SEP = ","  -- thousands separator in the bounty (2.875 / 2,875); a single sign, a space is fine too
-- Actions on a poster and in the right-click menu (black buttons, 104 px / menu 148 px) -----------
L.ACT_CONFIRM = "Confirm"  -- [max 19] button: suspect: make it a sure killer
L.ACT_DISMISS = "Dismiss"  -- [max 19] button: suspect: drop the suspicion
L.ACT_HUNT_AGAIN = "Hunt again"  -- [max 19] button: pardoned: back to Wanted
L.ACT_REVENGE = "Note revenge"  -- [max 19] button: count one revenge (you killed them)
L.ACT_PARDON = "Pardon"  -- [max 19] button: pardon: no more alarm
L.ACT_STRIKE = "Strike"  -- [max 19] button: strike from the book (asks first)
L.ACT_OPEN_OWN = "Open in book"  -- [max 19] button: guild entry that is in your own book too
L.ACT_ADOPT = "Copy to my book"  -- [max 19] button: copy a guild entry into your own book
L.ACT_CALLOFF = "Call off the hunt"  -- [max 19] button: take back your own hit list call
L.ACT_RELEASE = "Put on hit list"  -- [max 19] button: put on the hit list (opens the sheet REL_HEAD with target and reason); the same action as REL_HEAD, REL_GO and /dn hunt, use one wording for all
-- Rows of the list (left page): sub line under the name and the mark at the right -----------------
L.ROW_SEEN = "seen {time}"  -- sub line; {time} = "2 days ago"
L.ROW_NOT_SEEN = "not sighted yet"  -- sub line
L.ROW_PARDONED = "pardoned"  -- sub line of a pardoned player
L.ROW_SUSPECT = "Suspect"  -- sub line of a suspect
L.MARK_REVENGE = "REVENGE {times}"  -- [max 16] mark at the right; {times} = "2×"
L.ROW_KILLER_UNCLEAR = "Killer unclear"  -- name line of a death without a clear killer
L.MARK_CANDIDATES = "{count} {count|CANDIDATE|CANDIDATES}"  -- [max 16] mark at the right; {count} = number of candidates
L.MARK_SUSPECT = "SUSPECT"  -- [max 16] mark at the right: killer only suspected
L.ROW_NO_PLAYER = "No player"  -- Death Log name line: died to a monster or the world
L.ROW_UNCLEAR = "Unclear how"  -- Death Log name line: no idea what happened
L.MARK_NOT_COUNTED = "DOESN'T COUNT"  -- [max 16] mark at the right: death not counted (duel, instance)
L.ROW_LISTED_BY = "added by {names}"  -- guild book row; {names} = "Anna, Bert and 2 more"; often a single name
L.ROW_GKILLED = "killed {kills}×"  -- guild book row; {kills} = number or "at least 20"
L.ROW_VICTIMS = "{count} {count|victim|victims}"  -- guild book row; {count} = how many different victims
L.ROW_LAST = "last {text}"  -- sub line; {text} is either the first name of the last victim or a time ("2 days ago"): choose a word that fits both
L.MARK_IN_BOOK = "IN BOOK"  -- [max 16] mark at the right: also in your own book
L.MEMBER_KILLERS = "{count} {count|killer|killers}"  -- [max 14] By guildmate, head row, right: number of killers
L.MEMBER_DEATHS = "{count} {count|death|deaths}"  -- [max 12] By guildmate, head row, right: number of deaths
L.MEMBER_LISTED = "{count} by hand"  -- [max 14] By guildmate, head row, right: entries added by hand
L.MEMBER_ME = "what the others see of you"  -- By guildmate: your own head row
L.MEMBER_NOTHING = "nothing shared yet"  -- By guildmate: head row of someone without entries
L.MEMBER_LAST_DIED = "last died {time}"  -- By guildmate: {time} = "2 days ago"
L.MARK_YOU = "you"  -- [max 16] mark at the right of your own head row (lower case)
L.MARK_FRIEND = "FRIEND"  -- [max 16] mark at the right: a friend from the friend list
L.MARK_BOTH = "GUILDMATE, FRIEND"  -- [max 20] mark at the right: both at once
L.MARK_TAKEN_DOWN = "TAKEN DOWN {times}"  -- [max 18] Hit List row, right: killed by one of you; {times} = "2×"
-- Wanted poster (right page): labels in letter-spaced capitals, fact lines, bounty ----------------
L.POSTER_DOA = "DEAD OR ALIVE"  -- [max 24] line under WANTED (POSTER_HEAD) on the poster; may stay English like WANTED
L.BOOK_TITLE = "Revenge Book"  -- [max 12] 1.3.0: title on the cover of the book (1.5.0: the name Revenge Book, English in every language); a theme may set its own (theme word)
L.POSTER_HEAD = "WANTED"  -- [max 7] 1.3.0: head of the poster, in no language translated; a theme may set its own (theme word)
L.POSTER_DEEDS = "DEEDS"  -- [max 14] label above the deeds list
L.POSTER_NOTE = "NOTE"  -- [max 8] label left of the note field (the field takes the rest of the line)
L.POSTER_BOUNTY = "BOUNTY"  -- [max 12] label above the bounty
L.ROLE_ASSIST = "assisted"  -- [max 14] right of a deed line: took part in killing you, no killing blow (not: helped you)
L.ROLE_SUSPECT = "suspect"  -- [max 14] right of a deed line: only suspected
L.POSTER_LEVEL = "Level {level}"  -- fact line on the poster, before the class: "Level 36 · Mage"
L.POSTER_GUILD = "Guild: {guild}"  -- fact line; {guild} = the player's guild name
L.POSTER_LAST_SEEN = "Last seen {time}"  -- fact line; {time} = "2 days ago"
L.POSTER_NOT_SEEN = "Not sighted yet"  -- fact line
L.POSTER_ONLY_SUSPECT = "Only suspected, no proven deed."  -- deeds list, empty, suspect
L.POSTER_NO_DEEDS = "No deeds noted."  -- deeds list, empty
L.TIP_LISTED_AT = "Added {time}"  -- tooltip of an entry by hand; {time} = date and time
-- Tooltips of deeds and cases ---------------------------------------------------------------------
L.TIP_CAUSE = "Cause of death: {spell}"  -- deed tooltip; {spell} = spell name from the game
L.TIP_VICTIM = "Victim: {name}"  -- deed tooltip and death file; {name} = character
L.TIP_VICTIM_LEVEL = "Victim: {name} (level {level})"  -- as above with the level
L.TIP_KILLER_LEVEL = "Killer's level: {level}"  -- deed tooltip
L.TIP_ASSISTS = "Assisted: {names}"  -- deed tooltip; who else took part in killing you (not: who helped you); {names} = list of names
L.TIP_ROLE_ASSIST = "Assisted, did not land the killing blow."  -- deed tooltip: took part in killing you, but not the killing blow (not: helped you)
L.TIP_ROLE_SUSPECT = "Only suspected, not proven."  -- deed tooltip
L.MORE_LINE = "… and {count} more"  -- last line of a cut list (deeds, candidates, assists, also members); {count} = how many more; use a neutral word where your language counts with measure words
-- Guild book poster -------------------------------------------------------------------------------
L.POSTER_GUILDBOOK = "GUILD BOOK"  -- [max 24] line under WANTED on a guild book poster
L.POSTER_IN_BOOK_OF = "In the book of: {names}"  -- fact line; {names} = "Anna, Bert and 2 more"
L.POSTER_SEEN = "Seen {time}"  -- fact line; {time} = "2 h ago"
L.POSTER_SEEN_BY = "Seen {time} by {name}"  -- fact line; {name} = first name of who saw them
L.TIP_IN_BOOK_OF = "In the book of"  -- tooltip head over the full list of names
L.POSTER_REMARK = "REMARK"  -- [max 12] label above the bounty place, entry by hand
L.POSTER_BY_HAND = "ADDED BY HAND"  -- [max 22] in the bounty place, Morpheus 19
L.POSTER_VICTIMS = "VICTIMS"  -- [max 12] label above the victim count; also the label before the victim names
L.POSTER_LISTED = "ADDED"  -- [max 14] label above the list of who added the entry by hand
L.POSTER_LISTED_EMPTY = "Added by hand."  -- list empty
L.POSTER_NO_DEEDS_SENT = "No deeds passed on."  -- guild poster, no deeds came along
L.POSTER_NONE_KNOWN = "none known"  -- victims field, entry by hand
L.POSTER_NO_NAMES = "no names passed on"  -- victims field
L.TIP_VICTIMS = "Victims"  -- tooltip head over all victims
-- Hit List poster ---------------------------------------------------------------------------------
L.TIP_RELEASED_AT = "Called {time}"  -- tooltip of one hit list call; {time} = date and time
L.HUNT_REASON = "Reason: {reason}"  -- {reason} = free text of the player, never translated
L.POSTER_HUNTLIST = "HIT LIST"  -- [max 24] line under WANTED on a hit list poster
L.POSTER_RELEASED_N = "put on the hit list {times}"  -- line under the name; {times} = "3×"
L.POSTER_RELEASED_BY = "Called by {names}"  -- fact line; {names} = "Anna, Bert and 1 more"; often a single name
L.POSTER_TAKEN_DOWN = "TAKEN DOWN"  -- [max 12] label above the kill count of a hit list target
L.POSTER_NOT_YET = "NOT YET"  -- [max 18] in the bounty place: nobody took them down yet
L.POSTER_CALLS = "CALLED"  -- [max 14] label above the list of calls (who, when, reason)
L.POSTER_NOBODY_LEFT = "Nobody anymore."  -- list of calls, empty
L.POSTER_LAST = "LAST"  -- [max 13] label before the last kill line
L.POSTER_TAKEN_BY = "taken down by {name}, {time}"  -- {name} = first name, {time} = "2 days ago"
L.POSTER_TAKEN_NOBODY = "not taken down by anyone yet"  -- line after LAST
-- Death file (Death Log and Unsolved, right page) -------------------------------------------------
L.CASE_HEAD = "Death"  -- [max 20] big head of a death file
L.CASE_ASSISTS = "ASSISTED"  -- [max 24] label above the players who took part in killing you without the killing blow (not: helpers)
L.CASE_PICK = "SETTLE THE KILLER"  -- [max 24] label above the candidate buttons
L.CASE_NOT_COUNTED = "Doesn't count (instance, battleground or duel)"  -- fact line
L.CASE_KILLER = "KILLER"  -- [max 24] label above the killer's name
L.CASE_KILLER_SUSPECT = "KILLER (SUSPECT)"  -- [max 24] label above the killer's name, only suspected
L.CASE_CLICK_NAME = "Click the name to open their poster."  -- note under the killer
L.CASE_GONE = "No longer in the book."  -- note under the killer: entry was struck
L.CASE_KILLER_UNCLEAR = "KILLER UNCLEAR"  -- [max 24] label
L.CASE_SEVERAL = "Several could have done it. Whose name goes in the book?"  -- note
L.CASE_NOBODY = "Nobody could have done it."  -- note
L.CASE_HOW = "WHAT HAPPENED"  -- [max 24] label
L.CASE_PVE = "A monster or the world itself. No case for the book."  -- note
L.CASE_UNCLEAR = "Unclear"  -- big line where the killer would be
L.CASE_DARK = "Forensics are groping in the dark."  -- note, dry joke
L.TIP_MORE_CANDIDATES = "More candidates"  -- tooltip head
L.CASE_SOURCE_SUSPECT = "Suspect: had you targeted shortly before you died."  -- bottom line of the file
-- House Rules, check boxes (label 280 px, Friz 11, one line) --------------------------------------
L.OPT_TOOLTIP = "Tooltip line on killers"  -- [max 44] check box on the House Rules: an extra line in the game tooltip when you hover a killer
L.OPT_MINIMAP = "Show minimap button"  -- [max 44] check box on the House Rules
L.OPT_ALERT = "Alarm when a killer shows up"  -- [max 44] check box on the House Rules
L.OPT_FLASH = "Flash the screen edge red"  -- [max 44] check box on the House Rules
L.OPT_SUSPECTS = "Report suspects too"  -- [max 44] check box on the House Rules
L.OPT_DEATHMSG = "Message after a PvP death"  -- [max 44] check box on the House Rules
L.OPT_G_SHARE = "Share my deaths"  -- [max 44] check box on the House Rules
L.OPT_G_SHAREMANUAL = "Share entries added by hand"  -- [max 44] check box on the House Rules
L.OPT_G_RECEIVE = "Receive the guild book"  -- [max 44] check box on the House Rules
L.OPT_G_ALERT = "Warn about killers from the guild book"  -- [max 44] check box on the House Rules
L.OPT_G_ALERTLISTED = "Also warn about entries added by hand"  -- [max 44] check box on the House Rules
L.OPT_G_ANNOUNCE = "Report when a guildmate gets killed"  -- [max 44] check box on the House Rules
L.OPT_G_SIGHTINGS = "Share sightings"  -- [max 44] check box on the House Rules
L.OPT_F_SHARE = "Share with the guild"  -- [max 44] check box on the House Rules
L.OPT_F_FRIENDS = "Share with friends"  -- [max 44] check box on the House Rules
L.OPT_F_ALERT = "Warn about killers in the shared books"  -- [max 44] check box on the House Rules: alarm for killers from the guild book and the friends' book
L.OPT_F_ALERTHUNT = "Warn about hit list targets"  -- [max 44] check box on the House Rules
L.OPT_F_ANNOUNCE = "Report when guildmates or friends die"  -- [max 44] check box on the House Rules
L.OPT_F_SIGHTINGS = "Share sightings with guild and friends"  -- [max 44] check box on the House Rules
-- House Rules: sheets, steppers, sections, buttons, hints -----------------------------------------
L.SHEET_GUILD = "Guild"  -- [max 14] word tab: sheet with the guild and friends settings
L.SET_BOOK_SIZE = "Book size"  -- [max 34] stepper label (value: "100 %")
L.SET_LANGUAGE = "Language"  -- [max 16] stepper label; the values are the languages in their own names
L.SET_LANG_AUTO = "Automatic"  -- [max 16] first value of the language stepper and /dn lang auto: no own choice, the game's language (English when DeathNote lacks it)
L.SET_LANG_RELOAD_HINT = "Takes effect after a reload."  -- [max 28] hint under the language when a change waits for /reload
L.SET_LANG_RELOAD = "Reload now"  -- [max 22] button next to it (reloads the interface)
L.SET_SEC_SHARE = "PASS ON"  -- [max 24] section label
L.IO_EXPORT = "Back up book"  -- [max 17] button and page head
L.IO_IMPORT = "Import book"  -- [max 17] button and page head
L.SET_HINT_BOOK = "Back up gives you the book as text: to keep, or to pass on to people outside the guild. Import merges and overwrites nothing."  -- hint at the bottom of the sheet Book, wraps
L.SET_SEC_SOUND = "SOUND"  -- [max 24] section label
L.SET_SOUND = "Sound"  -- [max 22] stepper label (value: sound name)
L.SET_VOLUME = "Volume"  -- [max 22] stepper label (value: five bars)
L.SET_CHANNEL = "Channel"  -- [max 12] label before the three sound channel words
L.SET_SEC_THRESHOLD = "THRESHOLD"  -- [max 24] section label
L.SET_COOLDOWN = "Cooldown per killer"  -- [max 34] stepper label (value: "90 s")
L.SET_MINKILLS = "Alarm at this many deaths by them"  -- [max 34] stepper label (value: a number); from that many deaths on
L.SET_ALERT_SIZE = "Alarm size"  -- [max 34] stepper label (value: "100 %")
L.SET_TEST_ALERT = "Test alarm"  -- [max 17] button
L.SET_G_MINKILLS = "Guild warning at this many deaths"  -- [max 34] stepper label (value: a number); from that many deaths on
L.SET_F_MINKILLS = "Warning at this many deaths"  -- [max 34] stepper label with friends (value: a number); from that many deaths on
L.SET_SEC_STATUS = "STATUS"  -- [max 24] section label
L.SET_SEC_SHARING = "SHARING"  -- [max 24] section label, House Rules sheet Guild: the sharing switches (with guild, with friends, sightings)
L.SET_SEC_WARN = "ALERTS"  -- [max 24] section label, House Rules sheet Guild: the alarm switches
L.SET_MORE = "Page 2 »"  -- [max 12] word tab at the foot of the House Rules sheet Guild: shows the remaining, rarely needed settings
L.SET_GUILD_CLEAR = "Empty guild book"  -- [max 26] button
L.BTN_BACK = "Back"  -- [max 17] button at the bottom of the side pages
-- Sync button and guild tooltip (left page, bottom) -----------------------------------------------
L.SYNC_BUTTON = "Sync"  -- [max 14] button bottom left: ask guild and friends for their books now
L.SYNC_AGAIN_IN = "again in {seconds} s"  -- [max 16] same button after a too early click; {seconds} = seconds left
L.TIP_FRIENDS = "Friends"  -- tooltip head over the friends with Revenge Book
L.TIP_GUILD_NAME = "Guild {guild}"  -- tooltip head; {guild} = guild name
L.TIP_MATES_WITH = "Guildmates with Revenge Book:"  -- tooltip, above the list of guildmates
L.TIP_NO_MATE = "No guildmate with Revenge Book heard yet."  -- tooltip
L.TIP_FRIENDS_WITH = "Friends with Revenge Book:"  -- tooltip, above the list of friends
L.TIP_SHARED = "Shared: your confirmed deaths, entries added by hand and your hit list calls."  -- tooltip, wraps; "confirmed deaths" = deaths with a known killer; "call" = a target put on the hit list (noun)
L.TIP_NOT_SHARED = "Not shared: notes, suspicions, pardoned players, imported entries."  -- tooltip, wraps
-- Back up / import page ---------------------------------------------------------------------------
L.IO_GO = "Import"  -- [max 17] button on the import page
L.IO_DONE = "Imported: {new} new, {merged} merged."  -- result line; {new}, {merged} = numbers of entries
L.IO_FAILED = "That didn't work."  -- result line when the import failed without a reason
L.IO_SMALL = "Small only"  -- [max 17] button: show the small version (names and counts)
L.IO_ALL = "Show all"  -- [max 17] button: show the whole book with deeds
L.IO_MSG_FULL = "Whole book with deeds ({size})."  -- {size} = "42 KB"
L.IO_MSG_SHORT = "Only names and counts ({size}). With deeds: {full}."  -- {size}, {full} = "42 KB"
L.IO_MSG_BIG = "Big book ({size}): selecting and copying take a moment."  -- {size} = "120 KB"
L.IO_HELP_EXPORT = "The text is selected: Ctrl+C copies it. Keep it or pass it on to friends."  -- help line under the head; name the copy keys of your keyboard
L.IO_HELP_IMPORT = "Paste a backed up text with Ctrl+V, then Import. Nothing is overwritten."  -- help line under the head
-- Sheet Put on the hit list (right page) ----------------------------------------------------------
L.REL_HINT_ALL = "Everyone in your guild and your friends with Revenge Book see the reason."  -- hint under the reason field
L.REL_HINT_GUILD = "Everyone in your guild with Revenge Book sees the reason."  -- hint under the reason field
L.REL_HINT_FRIENDS = "Your friends with Revenge Book see the reason."  -- hint under the reason field
L.REL_HEAD = "Put on the hit list"  -- [max 24] page head of the sheet the button ACT_RELEASE opens; same wording as ACT_RELEASE
L.REL_FOR = "FOR"  -- [max 6] label before the three choices: for whom (who sees the call), not the target
L.REL_REASON = "REASON"  -- [max 8] label before the reason field (the field takes the rest)
L.REL_HINT2 = "Your note stays with you. Only you can call off your own call."  -- second hint
L.REL_GO = "Put on hit list"  -- [max 17] button on that sheet: put the target on the hit list (same action and wording as ACT_RELEASE)
L.REL_NONE = "No guild, and sharing with friends is off."  -- message when nobody could see the call
L.REL_CAP = "At most {own} calls of your own and {max} targets per list."  -- {own} = 10, {max} = 100
L.REL_FAILED = "Can't put them on the hit list right now."  -- message
-- House Rules: values and hints filled at runtime -------------------------------------------------
L.SET_SECONDS = "{seconds} s"  -- [max 7] stepper value: seconds
L.SET_HINT_SILENT = "No sound: the alarm only shows itself."  -- hint at the bottom of the sheet Alert
L.SET_HINT_BUILTIN = "This sound's volume follows the channel in the game options."  -- hint
L.SET_HINT_LEVELS = "Five levels from soft to loud. The channel slider in the game options applies on top."  -- hint
-- Cover tabs and the left page head (search, views, source, sort) ---------------------------------
L.TAB_GUILD_FRIENDS = "Guild & Friends"  -- [max 18] tab 4 when friends are shared too; also the first choice on the sheet Put on the hit list
L.TIP_HELP_BUTTON = "How the book works"  -- tooltip of the "?" button
L.VIEW_HUNT = "Hit List"  -- [max 13] word toggle at the top of the fourth tab (first view)
L.VIEW_BY_KILLER = "Killers"  -- [max 13] word toggle: list by killer
L.VIEW_BY_MATE = "Guildmates"  -- [max 13] word toggle: list by guildmate (and friend)
L.SRC_ALL = "All"  -- [max 12] word toggle bottom left of the fourth tab: guild and friends
L.SRC_GUILD = "Guild"  -- [max 12] word toggle: only the guild; also a choice on the sheet Put on the hit list
L.SRC_FRIENDS = "Friends"  -- [max 12] word toggle: only friends; also a choice on the sheet Put on the hit list
L.SORT_HIDE_PARDONED = "Hide pardoned"  -- [max 24] sort menu entry
L.SORT_SHOW_PARDONED = "Show pardoned"  -- [max 24] sort menu entry
L.SEARCH_ADD = "Search or add …"  -- [max 26] placeholder in the search field, tab Wanted (Enter adds)
L.SEARCH_SHORT = "Search …"  -- [max 10] placeholder in a narrow search field
L.SEARCH_KILLER = "Find killer …"  -- [max 15] placeholder, fourth tab without views
L.SEARCH_JOURNAL = "Killer or place …"  -- [max 26] placeholder, Death Log
L.TIP_COLLAPSE_ALL = "Collapse all"  -- tooltip of the double triangle (By guildmate)
L.TIP_EXPAND_ALL = "Expand all"  -- tooltip of the double triangle (By guildmate)
L.STATUS_NO_PLATES = "Enemy nameplates are off: the alarm only sees target and mouse."  -- status line at the bottom of the left page, up to two lines
-- Minimap button (tooltip and chat line) ----------------------------------------------------------
L.MM_WANTED = "{count} wanted"  -- minimap tooltip; {count} = number of wanted players
L.MM_UNSOLVED = "{count} unsolved"  -- minimap tooltip; {count} = open cases and suspects
L.MM_ALERT_OFF = "Alarm is off (middle-click)"  -- minimap tooltip, red
L.MM_CLICK = "Click: book · Right-click: House Rules"  -- minimap tooltip
L.MM_MIDDLE = "Middle-click: alarm on/off"  -- minimap tooltip
L.MM_DRAG = "Drag: move along the minimap edge"  -- minimap tooltip
L.MM_CHAT_ALERT_ON = "Alarm on."  -- chat line after a middle-click on the minimap button
L.MM_CHAT_ALERT_OFF = "Alarm off."  -- chat line after a middle-click on the minimap button
-- Stamps without burnt-in text (all languages but German; German keeps the pictures) --------------
L.STAMP_GUILD_NR1 = "GUILD ENEMY No. 1"  -- [max 25] stamp on the guild book poster of rank 1
L.STAMP_HUNT = "OPEN SEASON"  -- [max 20] stamp on a hit list target's poster
-- Identity, hit list, alarm level, expiry (1.2.0) -----------------------------------------------
L.FRIENDS_IMPOSTOR = "{name} posed as your friend {friend}: refused."  -- friends status line (one line on the House Rules, full in the tooltip); {name} = the stranger's full name, {friend} = the friend's name on your list
L.FRIENDS_SHORT_IMPOSTOR = "Stranger refused"  -- [max 22] short status: a second full name with a friend's first name was refused
L.ALERT_LEVEL = "Level {level}"  -- [max 12] alarm popup, at the front of the text line under the name: level seen just now; {level} = number
L.ALERT_LEVEL_LAST = "last level {level}"  -- [max 20] alarm popup, at the front of the text line under the name: no live level, the one stored last; {level} = number
L.ALERT_LEVEL_UNKNOWN = "Level ??"  -- [max 12] alarm popup, at the front of the text line under the name: the game shows a skull (far above you)
L.ALERT_LINE_HUNT = "{text} · on the hit list ({names})"  -- alarm popup for your own wanted player who is also on the hit list; {text} = the line so far, {names} = who put him on it
L.BANNER_NEW_HUNTS = "{count} new {count|target|targets}"  -- [max 24] message: several targets put on the hit list by others at once; {count} = number
L.BANNER_NEW_HUNTS_LINE = "new on the hit list"  -- message, line under BANNER_NEW_HUNTS
L.OPT_F_ANNOUNCEHUNT = "Report hit list news: new, taken down"  -- [max 44] check box on the House Rules: message when others put a target on the hit list or one is taken down
L.SET_HUNT_EXPIRE = "Calls last"  -- [max 30] House Rules, sheet Guild: how long calls (own and received) stay on the hit list; read together with its value: "Calls last: forever" / "Calls last: 30 days"
L.SET_EXPIRE_NEVER = "forever"  -- [max 8] value of SET_HUNT_EXPIRE: calls never expire (default)
L.SET_EXPIRE_DAYS = "{count} {count|day|days}"  -- [max 10] value of SET_HUNT_EXPIRE; {count} = 30, 90 or 180
L.SET_FRIENDS_CLEAR = "Empty friends' book"  -- [max 26] button next to SET_GUILD_CLEAR
L.CONFIRM_FRIENDS_CLEAR = "Empty the friends' book on this computer?\nIts hit list goes too, your own calls stay."  -- dialog; \n = line break
L.CONFIRM_CALLOFF_ALL = "Call off all your calls on the hit list?\nGuild and friends hear it bit by bit."  -- dialog; \n = line break
L.CONFIRM_CALLOFF_ALL_OK = "Call off all"  -- [max 14] dialog button
L.ACT_CALLOFF_ALL = "Call off all mine"  -- [max 24] menu of the hit list (sort button): take back all your own calls
L.ACT_HUNT_HIDE = "Hide for me"  -- [max 19] poster word and row menu on the hit list: no alarm for this target, pale at the end of the list, nothing is sent
L.ACT_HUNT_SHOW = "Show again"  -- [max 19] undoes ACT_HUNT_HIDE
L.HUNT_ROW_HIDDEN = "hidden for you"  -- hit list row, second line, first: the target is hidden for you
L.HUNT_ROW_CALLS = "{count} {count|call|calls}: {names}"  -- hit list row, second line, and its tooltip; "call" = one player's putting a target on the hit list (noun, not a phone call); {count} = number of calls, {names} = "Anna, Bert and 1 more", often a single name
L.POSTER_ON_HUNTLIST = "On the hit list ({names})"  -- fact line on your own poster when the player is pardoned, a suspect or rank 1 and on the hit list; {names} = who put him on it
L.REL_SELF = "You can't put yourself on the hit list."  -- message on the sheet and in the chat
L.REL_MATE = "That is one of yours (guild or friends with Revenge Book)."  -- message on the sheet and in the chat: guildmates and friends with Revenge Book can't be put on the hit list
-- Friends listed without surname: which full name is behind the entry (1.2.0) ------------------------
L.FRIENDS_CONFLICT = "Who is your friend {friend}: {a} or {b}? Please choose."  -- friends status line (one line on the House Rules, full in the tooltip); two players with the first name of a friend on your list (listed without surname) claim to be him; {friend} = the name on your list, {a} and {b} = the two full names
L.FRIENDS_SHORT_CONFLICT = "Friend unclear"  -- [max 22] short status for FRIENDS_CONFLICT
L.CHAT_FRIENDS_CONFLICT = "Two players claim to be your friend {friend}: {a} and {b}. Until you choose, the book takes nothing from either. Guild & Friends, view By guildmate: right-click the name."  -- chat, once per case; {friend} = the name on your friend list, {a} and {b} = the two full names
L.MEMBER_CONFLICT = "Right-click: is this your friend?"  -- [max 40] By guildmate: second line of a name in FRIENDS_CONFLICT
L.ACT_TIE_MINE = "My friend: {name}"  -- [max 24] row menu By guildmate: this full name is my friend; {name} = full name
L.ACT_TIE_LOOSE = "Unlink name"  -- [max 14] row menu By guildmate and dialog button: the friend list entry forgets this full name, the next message under the first name links anew
L.CONFIRM_TIE_LOOSE = "Unlink {name} from your friend list?\nWhat this name brought into the friends' book is deleted; the next message under this first name links anew."  -- dialog; {name} = full name; \n = line break
L.CHAT_FRIENDS_TIES = "Linked full names (* = first contact, not proven yet): {list}"  -- chat, /dn friends; {list} = "Berta = Berta Senf, Carla = Carla Klee*"
-- Bounty, revenge taken back, avenged for you (1.2.1) ---------------------------------------------
L.HELP_BOUNTY = "/dn bounty <Name [Surname]> <gold>  post your own bounty (0: take it back; no gold: open the sheet)"  -- help line (/dn help; 1.10.0: no gold opens the sheet, 0 takes it back); bounty = an amount of gold the player promises for the killer's death
L.CHAT_WHO_BOUNTY = "On whom? /dn bounty <Name> <gold>"  -- chat: /dn bounty without a name
L.CHAT_BOUNTY_SET = "{name}: you posted a bounty of {gold} gold. Guild and friends with Revenge Book see it."  -- chat: own bounty set; {name} = the target, {gold} = whole gold pieces (number)
L.CHAT_BOUNTY_OFF = "{name}: your bounty is taken back."  -- chat: own bounty taken back; {name} = the target
L.CHAT_BOUNTY_NONE = "You have no bounty of your own on {name}."  -- chat: nothing to take back; {name} = what the player typed or the target
L.CHAT_BOUNTY_BAD = "Bounty: a whole number of gold, 1 to 99999 (0 takes it back)."  -- chat: the amount is no whole number in range
L.CHAT_BOUNTY_CAP = "No bounty: at most {count} of your own."  -- chat: too many own bounties; {count} = the limit (20)
L.CHAT_BOUNTY_OURS = "No bounty on yourself or your own people (guild or friends with Revenge Book)."  -- chat: no bounty on an own char, guildmates or friends with Revenge Book (like REL_MATE)
L.ACT_BOUNTY = "Post a bounty"  -- [max 24] row menu and right-click on the poster: type in your own bounty
L.ACT_UNDO = "Undo"  -- [max 19] poster button for a few seconds after ACT_REVENGE: takes exactly that revenge back
L.ACT_REVENGE_TAKE = "Take back one revenge"  -- [max 24] row menu: take back one revenge you noted by hand (the book's own stay)
L.POSTER_BOUNTY_MINE = "{gold}, posted by you"  -- fact line on the poster; {gold} = "500g" (MONEY_GOLD); the only bounty is yours
L.POSTER_BOUNTY_BY = "{gold}, posted by {name}"  -- fact line on the poster; {gold} = "500g", {name} = first name of whoever posted it
L.POSTER_BOUNTY_MANY = "Bounty {gold}: {names}"  -- fact line on the poster, several bounties; {gold} = the sum, {names} = NAMES_PLUS: "Anna +2" (all with their amounts in the tooltip)
L.POSTER_AVENGED = "Avenged by {names}"  -- fact line on the poster: guildmates or friends killed this killer for others; {names} = "Anna 2×" or NAMES_PLUS "Anna +2" (all with their counts in the tooltip)
L.ROW_AVENGED = "avenged {times}"  -- guild/friends book row, second line: how often guildmates or friends killed him for others; {times} = "3×"
L.BOUNTY_TIP_HEAD = "Your own bounty, in gold"  -- tooltip title at the input field on the poster
L.BOUNTY_TIP_RULES = "A whole number, 1 to 99999. Empty or 0: back to the book's value. Enter sets, Esc cancels."  -- tooltip at the input field: the rules (Enter, Esc are key names)
L.BOUNTY_TIP_PROMISE = "Guild and friends with Revenge Book see it. A promise only: you settle it among yourselves."  -- tooltip at the input field: who sees it, the addon pays nothing
L.BOUNTY_TIP_CLICK = "Click: post your own bounty"  -- tooltip on the bounty of the poster (last line)
L.CHAT_AVENGED = "{name} took down {killer} for you."  -- chat with the short revenge sound: a guildmate or friend killed a killer of yours; {name} = his first name, {killer} = the killer
L.NAMES_PLUS = "{name} +{count}"  -- fact line on the poster: the first name and how many more (all of them are in the tooltip); {name} = first name (maybe with "2×"), {count} = how many more. Keep it this short
L.CHAT_BOUNTY_SET_ALONE = "{name}: you posted a bounty of {gold} gold."  -- chat: own bounty set while nobody can see it (no guild, no friends with Revenge Book); first sentence of CHAT_BOUNTY_SET
L.CHAT_BOUNTY_UNKNOWN = "{name} is in none of your books. A bounty goes only on a name from a book, as the game shows it: first name and surname."  -- chat: /dn bounty on a name that is in no book (typo); {name} = what the player typed
L.CHAT_BOUNTY_LIST = "Your bounties ({count} of {max}): {list}"  -- chat: /dn bounty without anything: the own bounties of this char; {count} = how many, {max} = the limit (20), {list} = "Grimm Bart 500g, Fies Ling 50g"
L.CHAT_BOUNTY_LIST_NONE = "You have posted no bounty."  -- chat: /dn bounty without anything and no own bounty (the next line shows how to post one)
-- <<< BOOK
-- >>> REPUTE (Ranks.lua, Ledger.lua, 1.3.0) --------------------------------------------------------------------
L.REPUTE_LINE = "Rank {tier} · Path: {path}"  -- [max 32] the rank where no rank name exists (languages without names in Ranks.lua); {tier} = 1..10, {path} = PATH_* below
L.PATH_R = "Infamy"  -- [max 16] path word: kills of greys and greens (the ruthless path)
L.PATH_E = "Honour"  -- [max 16] path word: kills of players of about the same level (the honourable path)
L.PATH_J = "Hunt"  -- [max 16] path word: kills of higher levels, hit list targets, bounties (the bounty hunter's path)
L.PATH_S = "Protection"  -- [max 16] path word: kills of players who killed guildmates or friends (the protector's path)
L.PATH_NONE = "unwritten"  -- [max 16] path word: below tier 3 and fewer than 10 counted kills, no path yet
-- <<< REPUTE
-- >>> ALARM (Alert.lua, 1.3.0: rap sheet standing in the alarm line, victim alarm) ----------------------------------
L.ALERT_TITLE_VICTIM = "HOLDS A GRUDGE?"  -- [max 30] title of the victim alarm: someone you killed (and who has a reason for revenge) is near; a question, not a warning
L.ALERT_LINE_VICTIM = "score {score} · killed by you, last {time}"  -- [max 56] line of the victim alarm; {score} = "3 : 0" (you : him), {time} = "2 days ago" (your last kill on him)
L.ALERT_LINE_STANDING = "{text} · score {score}"  -- alarm line of a wanted player you have killed back, still open; {text} = the line so far, {score} = "1 : 2" (you : him). Replaces ALERT_LINE_REVENGE while the rap sheet is kept
L.ALERT_LINE_STANDING_EVEN = "{text} · score {score}, settled"  -- like ALERT_LINE_STANDING, the score is level ("2 : 2"): the debt is settled
L.ALERT_LINE_STANDING_AHEAD = "{text} · score {score}, overpaid"  -- like ALERT_LINE_STANDING, you lead ("3 : 2"): you have taken more than he took
-- <<< ALARM
-- >>> START (Start.lua, House Rules row, 1.3.0) -----------------------------------------------------------------
L.SET_THEME = "Cover"  -- [max 16] the cover (theme) of the book: stepper label in the House Rules, sheet Book, under "Language"; also the head over the covers in the first-start window
L.START_HINT = "You can change both later in the House Rules."  -- [max 60] first-start window, foot line left of the button; "both" = language and cover; may wrap to two lines
L.START_GO = "Go"  -- [max 16] first-start window, the one button: take language and cover and open the book
L.START_CLOSE_TIP = "Leave it as it is"  -- [max 32] tooltip of the cross of the first-start window: closing keeps the game's language and the default cover
L.CHAT_THEME_NEWS = "New: the book comes in other covers. House Rules, sheet Book, or /dn theme."  -- chat, once after the update for players who had the book before (they get no window)
L.HELP_START = "/dn start  the first-start window again (language and cover)"  -- /dn help line
-- <<< START
-- >>> RECORD (UI.lua, Extras.lua: the rap sheet in the book, 1.3.0) ---------------------------------------------------
L.TAB_RECORD = "Rap Sheet"  -- [max 16] tab 5 (there from the start while the rap sheet is kept, switch OPT_LEDGER): your own killing blows on players and your repute
L.STAMP_QUITT = "SETTLED"  -- [max 16] stamp on the poster: the score is settled (you killed them as often as they killed you)
L.STAMP_OVERPAID = "OVERPAID"  -- [max 16] stamp on the poster: you killed them more often than they killed you
L.STAMP_NR1_DOWN = "PUBLIC ENEMY DOWN"  -- [max 24] stamp on the notice when you pay back your rank 1 enemy (dry remarks, German and English); two lines of 12 characters at most
L.STATE_OPEN = "open"  -- [max 16] state of the score: they killed you more often (or nothing settled yet)
L.STATE_EVEN = "settled"  -- [max 16] state of the score: both sides equal
L.STATE_AHEAD = "overpaid"  -- [max 16] state of the score: you lead
L.STATE_VICTIM = "not in the book"  -- [max 24] victim sheet: a victim of yours who never killed you
L.STAND_LINE = "Score {score}"  -- poster, tooltip, notice; {score} = '1 : 2' (you : them, the same notation as the alarm)
L.STAND_TIP = "you {mine}, them {his}"  -- tooltip that explains the score
L.TIP_IN_RECORD = "RAP SHEET:"  -- game tooltip label over a player you killed (not in the book)
L.TIP_RECORD_LINE = "killed by you {times}, last {time}"  -- game tooltip; {times} = '3×', {time} = '2 days ago'
L.RECORD_HEAD = "Your File"  -- [max 20] head of the index card with your rank (big handwriting, 26 pt)
L.RECORD_LOG_HEAD = "Latest Kills"  -- [max 20] head of the list of your latest kills
L.RECORD_NEXT = "{points} {points|point|points} to {rank}"  -- under the rank bar; {points} = number, {rank} = name or line of the next rank
L.RECORD_TOP = "Top rank reached."  -- under the rank bar at rank 10
L.RECORD_BAR_TIP = "{total} of {goal} points"  -- tooltip of the rank bar
L.RECORD_NEEDLE_LOW = "ruthless"  -- [max 12] left end of the needle scale
L.RECORD_NEEDLE_HIGH = "honourable"  -- [max 12] right end of the needle scale
L.RECORD_NEEDLE_TIP = "The needle: honour and protection against infamy. Hunt does not move it."  -- tooltip of the needle
L.RECORD_KILLS = "Kills: {kills} · Victims: {victims}"  -- number line on your file
L.RECORD_BEST = "Best: {list}"  -- line on your file; {list} = the parts below joined with ' · '
L.RECORD_BEST_GAP = "+{count} levels"  -- best mark: the biggest level gap of a kill
L.RECORD_BEST_STREAK = "streak {count}"  -- best mark: kills in a row without dying
L.RECORD_BEST_QUICK = "fastest payback {time}"  -- best mark; {time} = DUR_* below
L.DUR_SECONDS = "{count} s"  -- a duration in seconds
L.DUR_MINUTES = "{count} min"  -- a duration in minutes
L.DUR_HOURS = "{count} h"  -- a duration in hours
L.RECORD_AWARDS = "AWARDS"  -- [max 14] small label over the row of awards (letter-spaced)
L.RECORD_AWARD_AT = "awarded {time}"  -- award tooltip; {time} = date
L.RECORD_AWARD_OPEN = "not awarded yet"  -- award tooltip
L.RECORD_MORE = "Show more"  -- [max 19] word at the bottom right of your file: opens the list of your latest kills
L.RECORD_BACK = "Back to file"  -- [max 19] word at the bottom right of a victim or the kill list: back to your file
L.RECORD_CLEAR = "Clear rap sheet"  -- [max 26] button on the House Rules' sheet Rap Sheet (asks first)
L.CONFIRM_RECORD_CLEAR = "Clear the rap sheet?\nAll victims and the list of latest kills go. Rank, points and awards stay."  -- dialog; \n = line break
L.CONFIRM_RECORD_CLEAR_OK = "Clear"  -- [max 14] dialog button
L.CONFIRM_VICTIM_STRIKE = "Strike {name} from the rap sheet?\nThe points you earned stay."  -- dialog; {name} = the victim
L.ACT_VICTIM_STRIKE = "Strike from rap sheet"  -- [max 26] button on the victim sheet (asks first)
L.VICTIM_KILLED = "killed by you {times}"  -- victim sheet; {times} = '3×'
L.VICTIM_POINTS = "Points earned: {points}"  -- victim sheet
L.VICTIM_SCENE = "Scene: {zone}, {time}"  -- victim sheet: where and when you last killed them; {zone} from the game, {time} = '2 hrs ago'
L.VICTIM_KILLS_LABEL = "YOUR KILLS"  -- [max 14] small label over the kill lines of a victim (letter-spaced)
L.KILL_TAG_REVENGE = "payback"  -- [max 14] tag at the right of a kill line: they had killed you more often
L.KILL_TAG_KICK = "while down"  -- [max 14] tag at the right of a kill line: the same player again within 10 minutes (no points)
L.KILL_TAG_GROUP = "group"  -- [max 14] tag at the right of a kill line: killed in a group (half honour and hunt)
L.KILL_WITH_GROUP = "With your group."  -- 1.3.1: added to the chat line after a kill your group member's killing blow made (you took part), and a line in the kill's tooltip
L.BAND_GRAU = "grey"  -- [max 12] level colour of a victim as the game shows it: far below you
L.BAND_GRUEN = "green"  -- [max 12] level colour: below you
L.BAND_GELB = "yellow"  -- [max 12] level colour: about your level
L.BAND_ORANGE = "orange"  -- [max 12] level colour: above you
L.BAND_ROT = "red"  -- [max 12] level colour: far above you
L.BAND_SCHAEDEL = "skull"  -- [max 12] level colour: skull, unknown level far above you
L.BAND_UNBEKANNT = "unknown"  -- [max 12] level colour not known (killed without seeing the level)
L.RECORD_POINTS = "+{points} {path}"  -- points of one kill; {path} = PATH_* word
L.RECORD_NO_POINTS = "no points"  -- a kill that earned nothing
L.RECORD_BANDS = "By level colour"  -- tooltip head over the kills per level colour
L.TIP_PATH_R = "Infamy: kills of greys and greens."  -- tooltip of the accounts line
L.TIP_PATH_E = "Honour: kills of players about your level, payback."  -- tooltip of the accounts line
L.TIP_PATH_J = "Hunt: kills of higher levels, hit list targets, bounties."  -- tooltip of the accounts line
L.TIP_PATH_S = "Protection: kills of players who killed guildmates or friends."  -- tooltip of the accounts line
L.SORT_STATE = "Score"  -- [max 14] sort of the rap sheet: open scores first
L.SORT_COUNT = "Kills"  -- [max 14] sort of the rap sheet: most killed first
L.SORT_POINTS = "Points"  -- [max 14] sort of the rap sheet: most points first
L.CHAT_OWN_KILL = "Rap sheet: {name}, {level} ({band}). {points}."  -- chat after your own killing blow; {level} = 'Level 34', {band} = BAND_*, {points} = '+3 Honour' or RECORD_NO_POINTS
L.CHAT_KILL_WITH_GROUP = "{line} {group}"  -- 1.3.1: the chat line of a group kill; {line} = CHAT_OWN_KILL, {group} = KILL_WITH_GROUP. Write the gap your script puts after a full stop (none after a full-width one)
L.CHAT_PATH = "New path: {path}. Rank: {rank}."  -- chat when your path changes; {rank} = name or line of the rank
L.BANNER_RANK = "NEW RANK"  -- [max 24] head of the notice when your rank rises
L.BANNER_AWARD = "AWARD"  -- [max 24] head of the notice for an award
L.OPT_LEDGER = "Keep a rap sheet"  -- [max 44] check box: book your own kills (off: nothing is booked, tab and score disappear, the data stays)
L.OPT_LEDGER_CHAT = "Report own kills in the chat"  -- [max 44] check box
L.OPT_VICTIMS = "Warn when a victim of yours shows up"  -- [max 44] check box (off by default)
L.SET_SETTLED = "Alarm when the score is settled"  -- [max 34] stepper label: alarm for killers you are even with or lead
L.SET_SETTLED_ALWAYS = "as usual"  -- [max 10] stepper value: alarm as for everyone
L.SET_SETTLED_QUIET = "quiet"  -- [max 10] stepper value: the popup with the soft sound, no edge pulse
L.SET_SETTLED_OFF = "never"  -- [max 10] stepper value: no alarm
L.POSTER_LAST_SEEN_IN = "Last seen: {zone}, {time}"  -- fact line; {zone} = zone from the game, {time} = '2 hrs ago' (shorter POSTER_LAST_SEEN when it does not fit)
L.SHEET_RECORD = "Rap Sheet"  -- [max 16] fourth sheet of the House Rules: the rap sheet's switches
L.EMPTY_RECORD_HEAD = "Nobody yet."  -- 1.3.1: rap sheet tab, no victim yet: big line on the left page
L.EMPTY_RECORD_SUB = "Your kill on a player of the other faction ends up here."  -- 1.3.1: under it; what puts a name here
-- <<< RECORD
-- 1.4.0 grudge
L.GRUDGE_HEAD = "ATTACKED"  -- head of the grudge notice on the right edge (after an attack; capitals, letter-spaced, 194 px, 10/9 pt)
L.GRUDGE_IN_BOOK = "in the book"  -- grudge notice, right end of a row (68 px, 10/9 pt): your death put this attacker into the book already
L.GRUDGE_ADDED = "entered"  -- grudge notice, right end of a row (68 px): ticked, now in the book
L.GRUDGE_SKIPPED = "skipped"  -- grudge notice, right end of a row (68 px): crossed out or let go, not entered
L.GRUDGE_TIP = "Tick: into the book (grudge). Cross, or let it run out: not entered. The mouse over it holds the time; dragging moves it, right-click closes it."  -- tooltip over the grudge notice: what tick and cross do, how to move and close it
L.GRUDGE_TIP_YES = "Into the book: the alarm warns you about them."  -- tooltip of the tick button
L.GRUDGE_TIP_NO = "Do not enter."  -- tooltip of the cross button
L.GRUDGE_TIP_KB = "Killing blow"  -- row tooltip: this one landed the killing blow on you
L.GRUDGE_TIP_SEEN = "Had you targeted while you were hit"  -- row tooltip: how he was found (had you as target while you took hits)
L.GRUDGE_TIP_RECAP = "In your death recap"  -- row tooltip: how he was found (the game's death recap names him)
L.GRUDGE_TIP_METER = "In the damage meter after the fight"  -- row tooltip: how he was found (the game's damage meter names him)
L.ROLE_ATTACK = "attacked"  -- [max 14] right of a deed line on the poster: attacked you without killing you, entered by you
L.TIP_ROLE_ATTACK = "Attacked you, entered by you (grudge)."  -- deed tooltip of an attack
L.TALLY_ATTACKED = "attacked {times}"  -- core line of an entry: how often he attacked you (entered by you); {times} = '3×'
L.STAMP_GRUDGE = "GRUDGE"  -- [max 16] stamp on the poster of an entry with attacks only (grudge); two lines possible
L.SET_SEC_GRUDGE = "GRUDGE"  -- [max 24] section label on the House Rules, sheet Rap Sheet (4th): the grudge notice
L.OPT_GRUDGE = "Ask after an attack (grudge)"  -- [max 44] check box: the small notice after an attack (open world)
L.OPT_GRUDGE_BG = "Also in battlegrounds and arenas"  -- [max 44] check box: the notice in battlegrounds and arenas too (off by default)
L.SET_GRUDGE_SECONDS = "Notice stays for"  -- [max 34] stepper label (value: '20 s'): how long the notice stays after the fight
L.SET_GRUDGE_TEST = "Test notice"  -- [max 17] button: shows a test notice with made-up names
L.SET_GRUDGE_RESET = "Reset position"  -- [max 24] button (132 to 180 px): the notice goes back to its default place
L.CHAT_GRUDGE_ON = "Grudge on: after an attack a small notice asks whether the attacker goes into the book."  -- chat line after /dn grudge
L.CHAT_GRUDGE_OFF = "Grudge off: no notice after attacks."  -- chat line after /dn grudge
L.CHAT_GRUDGE_TEST = "Test notice with made-up names: tick and cross enter nothing."  -- chat line after /dn grudge test
L.HELP_GRUDGE = "/dn grudge  notice after attacks on/off (/dn grudge test: test notice)"  -- line of /dn help

-- >>> OVERVIEW (UI.lua, Store.lua, Core.lua: copying, sorting, filter, section heads) ---------------------------
-- 1.4.0 overview
L.SORT_KILLS = "Kills on me"  -- sort menu: how often he killed you
L.SORT_LEVEL = "Level"  -- sort menu
L.SORT_CLASS = "Class"  -- sort menu
L.SORT_ONLY_NEW = "Only what I lack"  -- guild sort menu: show only killers not yet in your own book
L.SORT_ALL_ROWS = "Show all"  -- guild sort menu: show all again
L.FILTER_WORD = "Filter"  -- word left of the sorting in Wanted (opens the filter menu)
L.FILTER_TIP = "Show only:"  -- tooltip of the filter word, the active filter follows
L.FILTER_ALL = "Everyone"  -- filter menu: no filter
L.FILTER_KILL = "Killed me"  -- filter menu: killed you at least once
L.FILTER_ASSIST = "Assisted"  -- filter menu: took part in a death of yours
L.FILTER_ATTACK = "Grudge"  -- filter menu: noted when he attacked you (Grudge)
L.FILTER_MANUAL = "Added by hand"  -- filter menu: added by hand
L.FILTER_ADOPTED = "Copied"  -- filter menu: copied from guild, friends or a text
L.FILTER_CLASS = "Class …"  -- filter menu: opens the list of classes
L.FILTER_BACK = "‹ Back"  -- class menu: back to the filter menu
L.FILTER_HINT = "{shown} of {total} · show all"  -- foot of the list while a filter or search narrows it; a click shows all
L.SECTION_SETTLED = "Settled"  -- head row in Wanted before the settled ones
L.SECTION_SETTLED_SUB = "you are even or ahead"  -- under it
L.SECTION_PARDONED = "Pardoned"  -- head row in Wanted before the pardoned
L.SECTION_PARDONED_SUB = "no alarm, they do not count"  -- under it
L.ACT_TAKE = "Copy to my book"  -- poster button: into your own book
L.ACT_TAKE_ALL = "Copy all"  -- poster button: opens the preview of copying all
L.ACT_TAKE_ALL_OF = "Copy all from {name}"  -- menu on a guildmate's or friend's head row
L.ROW_TAKE = "into my book"  -- small word at the right of a guild or friends' row not yet in your book: the words of the button ACT_TO_OWN_BOOK (1.9.0), in lower case
L.TIP_ROW_TAKE = "Copy to your own book (where it came from is noted)."  -- its tooltip
L.TAKE_HEAD = "Copy all"  -- page head of the copy sheet
L.TAKE_FROM_MATE = "From {name}"  -- under it: whose list
L.TAKE_FROM_GUILD = "From the guild book"  -- under it
L.TAKE_FROM_FRIENDS = "From the friends' book"  -- under it
L.TAKE_FROM_ALL = "From guild and friends"  -- under it
L.TAKE_COUNT = "New: {new} · already in your book: {have}"  -- the numbers of the preview
L.TAKE_NEW_LABEL = "New"  -- letter-spaced label above the new names
L.TAKE_MORE = "and {count} more"  -- after the names shown
L.TAKE_HINT = "They go into your book marked as copied, with their origin. Their deaths do not count as yours, and nothing of it is passed on."  -- what copying means
L.TAKE_HINT_FRIENDS = "Friends send only their sure deaths (the last 30) and names added by hand, and only while you are both online. A whole book: Back up book at your friend's, Import book at yours."  -- what comes from friends at all
L.TAKE_NONE = "Everything is in your book already."  -- nothing new
L.TAKE_DONE = "Copied: {count}."  -- result
L.TAKE_UNDONE = "Undone: {count} struck again."  -- after Undo
L.TAKE_ONE_DONE = "Copied: {name}."  -- foot line after one row
L.BTN_DONE = "Done"  -- button after copying
L.IO_OWNER = "Whose book"  -- import: letter-spaced label before the choice
L.IO_MINE = "mine"  -- choice: your own backup
L.IO_THEIRS = "{name}'s"  -- choice: the friend's book (his first name)
L.IO_THEIRS_ANON = "someone else's"  -- choice without a name
L.IO_PREVIEW = "In the text: {total} · new: {new} · already in your book: {have}"  -- preview of your own text
L.IO_PREVIEW_FRIEND = "Wanted there and new to you: {new} · already in your book: {have}"  -- preview of a friend's text
L.IO_HINT_MINE = "Like a backup: everything is merged, its deaths count as yours."  -- what reading your own text does
L.IO_HINT_FRIEND = "Only new names, marked as copied; your friend's deaths do not count as yours."  -- what reading a friend's text does
L.IO_GO_NOW = "Import now"  -- button after the preview
L.IO_TAKEN = "Copied: {new}. Already in your book: {have}."  -- result of a friend's text
L.NOTE_ADOPTED_GUILD = "Copied from the guild book, from {name} (killed guildmates {kills}×)."  -- poster note of an entry copied from the guild
L.NOTE_ADOPTED_FRIEND = "Copied from {name} (killed friends {kills}×)."  -- ... from a friend
L.NOTE_ADOPTED_TEXT = "Read in from {name}'s book (killed there {kills}×)."  -- ... read in from a friend's text
L.NOTE_ADOPTED_TEXT_ANON = "Read in from someone else's book (killed there {kills}×)."  -- ... without a name
L.TALLY_ADOPTED = "copied from {name}"  -- row line of a taken-over entry
L.TALLY_ADOPTED_ANON = "copied"  -- the same without a name
L.POSTER_FRIENDSBOOK = "FRIENDS' BOOK"  -- line under WANTED on a friends' book poster
L.EMPTY_FILTERED_HEAD = "No match."  -- right page: the filter hides every entry
L.EMPTY_FILTERED_SUB = "The filter hides everyone. At the bottom: show all."  -- under it
L.EMPTY_ALLTAKEN_HEAD = "All of it is in your book."  -- right page: 'only what I lack' and nothing is left
L.EMPTY_ALLTAKEN_SUB = "Nothing left to copy. At the bottom: show all."  -- under it
-- <<< OVERVIEW
-- 1.4.0 fixer
L.TAKE_UNDONE_KEPT = "Undone: {count} struck again. {kept} stay: they got your own entries since."  -- after Undo when some entries got your own data since (a kill, a death, an attack, a note, a pardon): those stay
L.FILTER_HIDDEN = "{count} {count|match|matches} hidden by the filter · show all"  -- foot of Wanted while the search finds entries the filter hides; a click drops the filter (the search stays)
L.EMPTY_HIDDEN_HEAD = "Hidden by the filter."  -- right page: the search finds only entries the filter hides (Enter adds nothing then)
L.EMPTY_HIDDEN_SUB = "Enter or the line at the bottom shows them."  -- under it
L.EMPTY_SEARCHHAS_HEAD = "In your book already."  -- right page: the search finds a name of your book that is not on this page (pardoned while hidden, a suspect)
L.EMPTY_SEARCHHAS_SUB = "Just not on this page. Enter opens it."  -- under it
L.FILTER_TWO = "{count} filters"  -- filter word when role and class are both on and the two words do not fit (the tooltip names both)
L.GRUDGE_TIP_OFF = "Turn it off: /dn grudge or {rules}, sheet {sheet}."  -- last line of the grudge notice's tooltip: how to turn it off; {rules} {sheet} = names of the House Rules and the sheet in the active cover
-- 1.5.0 grip
L.GRUDGE_TIP_PROBABLE = "Not sure: little points at him. Tick only if you saw him."  -- row tooltip of the grudge notice: why the row is pale and carries a "?" (one sign only, or a creature attacked you too); second sentence: tick only if you saw him yourself
L.GRUDGE_TIP_MOB = "A creature was attacking you at the same time"  -- row tooltip: a hostile creature had you targeted (or was fighting you) at the same moment, so the hit may have been its
L.GRUDGE_TIP_CAST = "Cast a spell while you were hit"  -- row tooltip: he cast a spell within two seconds of a hit on you
L.GRUDGE_TIP_JOIN = "Went into combat with your hit"  -- row tooltip: he went from out of combat into combat right at a hit on you
L.GRUDGE_TIP_REPEAT = "Had you targeted at several hits"  -- row tooltip: he had you targeted at two or more hits, seconds apart
L.SET_GRUDGE_SIZE = "Notice size"  -- [max 34] stepper label under GRUDGE (value: SIZE_SMALL, SIZE_MEDIUM, SIZE_LARGE): size of the grudge notice
L.SIZE_SMALL = "small"  -- [max 10] stepper value: small
L.SIZE_MEDIUM = "medium"  -- [max 10] stepper value: medium (the default)
L.SIZE_LARGE = "large"  -- [max 10] stepper value: large
L.SET_SEC_PLATE = "NAMEPLATES"  -- [max 24] section label on the House Rules, sheet Rap Sheet: the mark on nameplates
L.SET_PLATE = "Mark over names in the book"  -- [max 34] stepper label (value: WORD_OFF or a size word): the small mark over the nameplate of somebody in your book
L.BIND_TOGGLE = "Open or close the book"  -- the game's key bindings window, under the addon's title: open or close the book
L.BIND_ADD = "Target into the book"  -- key binding: write the current target into the book (as /dn add)
L.BIND_HUNT = "Target on the hit list"  -- key binding: put the current target on the hit list (as /dn hunt), with the standard reason GRIP_HUNT_WHY
L.BIND_ALARM = "Alarm off / on"  -- key binding: alarm off and on again (as /dn quiet)
L.GRIP_NO_TARGET = "No target: target an enemy player first."  -- chat and screen line after a key binding without a target
L.GRIP_NOT_ENEMY = "Your target is no enemy player."  -- ... when the target is a creature, a friendly player, a group member or yourself
L.GRIP_ALREADY = "{name} is in the book already."  -- after the key binding 'Target into the book' when he is in the book already (class, level, guild follow in brackets)
L.GRIP_HUNT_WHY = "Marked in a fight"  -- [max 40] the standard reason of a hit list call made by key in a fight; shared with guild and friends as the reason
L.GRIP_HUNT_CHANGE = "Reason: \"{why}\". To change it: \"{action}\" in the book."  -- after the key binding 'Target on the hit list'; {why} = GRIP_HUNT_WHY, {action} = ACT_RELEASE (the button on the poster)
-- 1.5.0 share
L.ACT_SHARE = "Post"  -- word at the top right of the poster and entry of the row menu: opens the window that posts this enemy in the chat (a public notice, like a poster on a board; not the same word as SCENE_SHOW 'show on the map')
L.SHARE_HEAD = "Show in the chat"  -- head of that window
L.SHARE_TAB_LINE = "Poster"  -- word tab: the poster as one chat line
L.SHARE_TAB_WEEK = "My week"  -- word tab: the week as one chat line (most wanted, payback, open debts)
L.SHARE_TAB_DISCORD = "Discord"  -- word tab: a block to copy for Discord
L.SHARE_PREVIEW = "This line goes out"  -- small letter-spaced label above the preview of the line
L.SHARE_CH_GUILD = "Guild"  -- button: send the line to the guild chat
L.SHARE_CH_PARTY = "Party"  -- button: ... to the party
L.SHARE_CH_RAID = "Raid"  -- button: ... to the raid
L.SHARE_CH_INSTANCE = "Instance"  -- button: ... to the instance group
L.SHARE_CH_SAY = "Say"  -- button: ... say (players nearby)
L.SHARE_SENT = "Posted in {channel}."  -- status after sending; {channel} = the button's word; same verb as ACT_SHARE
L.SHARE_WAIT = "One line every 10 seconds. Again in {seconds} s."  -- status: at most one line every 10 s; {seconds} = how long still
L.SHARE_LOCKED = "The chat is locked here right now."  -- status: the game locks the chat (boss fight, arena, battleground)
L.SHARE_COMBAT = "Not in combat. Click again after the fight."  -- status: nothing is sent in combat
L.SHARE_FAILED = "The game did not send the line."  -- status: sending failed
L.SHARE_HINT = "Plain text for everybody; with the addon the name is a link."  -- status before sending: what readers see
L.SHARE_DISCORD_HINT = "Marked: Ctrl+C copies it. Notes never go along."  -- under the Discord block
L.SHARE_CLOSE = "Close"  -- word: close the window
L.SHARE_KILLED_ME = "killed me {times}"  -- part of the chat line (sender's language); {times} = '3x'
L.SHARE_BOUNTY = "{gold} bounty"  -- part of the chat line; {gold} = '131g'
L.SHARE_SEEN = "last seen {zone}"  -- part of the chat line; {zone} = zone from the game
L.SHARE_DEED_AT = "last deed {place}"  -- part of the chat line; {place} = zone, subzone of his last kill on you
L.SHARE_REVENGE_NOW = "now {score}"  -- part of the payback line; {score} = '3 : 5' (you : them)
L.SHARE_KIND_PARDONED = "PARDONED"  -- first part of the line of a pardoned enemy, in capitals like WANTED
L.SHARE_WEEK_HEAD = "MY WEEK"  -- first part of the week line, in capitals
L.SHARE_WEEK_TOP = "most wanted, killed me {times}"  -- week line, after the name of the most wanted; {times} = '3x' this week
L.SHARE_WEEK_NONE = "nobody killed me"  -- week line when nobody killed you this week
L.SHARE_WEEK_REVENGE = "payback taken: {count}"  -- week line: own kills on your killers this week
L.SHARE_WEEK_DEBTS = "open debts: {count}"  -- week line: enemies who still lead the score
L.SHARE_DC_LAST = "Last deed: {place}, {time}"  -- Discord block; {place} = zone, subzone, {time} = date and time
L.SHARE_GUEST_BY = "posted by {name}"  -- guest poster (a line whose name is in none of your books): who posted it; {name} = first name; same verb as ACT_SHARE
L.SHARE_GUEST_SAYS = "The line says"  -- small letter-spaced label above the parts of the line on the guest poster
L.SHARE_GUEST_HINT = "Only what the line says. Not in any of your books."  -- guest poster, above the buttons
L.SET_SEC_SHOW = "POST"  -- section head on the House Rules sheet Guild, capitals like the others; same verb as ACT_SHARE
L.OPT_SHARE_REVENGE = "Button \"Post\" on the payback notice"  -- switch (off by default): a small button with the word of ACT_SHARE on the payback notice
-- 1.5.0 scene
L.SET_SEC_MAP = "MAP"  -- [max 24] section label on the House Rules, sheet Book: the crime scenes on the world map
L.OPT_SCENE = "Crime scenes on the world map"  -- [max 44] check box (House Rules, sheet Book, and the map's own switch): pins of the book on the world map
L.OPT_SCENE_OPEN = "Only open debts"  -- [max 32] the map's switch: only scenes of enemies who still lead against you
L.SCENE_DAYS_ALL = "all"  -- [max 10] the period in the map's switch: every scene, however old
L.SCENE_DAYS_LINE = "Period: {days}"  -- [max 32] the map's switch: the period; a click steps 7 days, 30 days, all; {days} = "30 days" or SCENE_DAYS_ALL
L.SCENE_KIND_OWN = "My deaths and kills"  -- [max 32] the map's switch: your own deaths and kills
L.OPT_G_SENDPLACE = "Send the spot of my death"  -- [max 44] check box (House Rules, sheet Guild, group SHARE): the exact spot of your death goes to guild and friends with it
L.SCENE_MAP_TIP = "Crime scenes of your book"  -- tooltip head of the small button at the world map's corner
L.SCENE_MAP_CLICK = "Click: filter the crime scenes"  -- tooltip line of that button: what a click does
L.SCENE_SOMEONE = "someone"  -- name for a killer nobody knows (map tooltip)
L.SCENE_TIP_DEATH = "Here {killer} killed you"  -- map pin tooltip, your death; {killer} = full name in class colour
L.SCENE_TIP_DEATH_UNCLEAR = "Here you were killed; the killer is unclear"  -- map pin tooltip, your death without a known killer
L.SCENE_TIP_KILL = "Here you took {name} down"  -- map pin tooltip, your kill; {name} = full name in class colour
L.SCENE_TIP_MATE = "Here {victim} was killed by {killer}"  -- map pin tooltip, a guildmate's or friend's death; {victim} = their name, {killer} = full name in class colour
L.SCENE_REVENGE = "Revenge taken"  -- map pin tooltip: this kill was revenge
L.SCENE_SRC_GUILD = "Guildmate"  -- map pin tooltip: the dead one is in your guild
L.SCENE_SRC_FRIEND = "Friend"  -- map pin tooltip: the dead one is your friend
L.SCENE_FRESH = "{ago}: still close, go and help"  -- map pin tooltip of a death younger than 10 minutes; {ago} = "3 min ago"
L.SCENE_BUNDLE = "Crime scenes here: {count}"  -- map pin tooltip head when several scenes lie on one spot; {count} = how many
L.SCENE_TIP_CLICK = "Click: open the book there"  -- last line of a map pin tooltip
L.SCENE_SHOW = "Click: show on the map"  -- tooltip line over a place in the book (deed line, death file, chronicle): the click opens the world map there
L.SCENE_NO_SPOT = "Exact spot unknown: this is the zone."  -- hint on the map after a click in the book when the entry has no coordinates
L.SCENE_NO_MAP = "No map known for this place."  -- chat line after a click in the book when the place has no map
L.SCENE_COMBAT = "In combat the map stays shut. Click again afterwards."  -- chat line after a click in the book during combat
L.CHRON_OPEN = "Chronicle"  -- [max 14] word right of DEEDS on the poster: opens the chronicle of the feud
L.CHRON_HEAD = "Chronicle"  -- [max 20] head of the chronicle card (big handwriting, 26 pt)
L.CHRON_BACK = "Back to poster"  -- [max 19] word at the bottom right of the chronicle: back to the poster
L.CHRON_EMPTY = "Nothing written yet."  -- chronicle without any event
L.CHRON_AT = "{date}, {place}:"  -- chronicle: in front of each sentence; {date} = day (11/10), {place} = subzone or zone
L.CHRON_AT_DAY = "{date}:"  -- chronicle: the same without a known place
L.CHRON_FIRST = "First encounter: {date}, {place}."  -- chronicle, first line; {date} = day, {place} = place
L.CHRON_FIRST_DAY = "First encounter: {date}."  -- chronicle, first line without a place
L.CHRON_KILL_SPELL = "{name} gets you with {spell}."  -- chronicle sentence: he killed you; {name} = his first name, {spell} = spell name from the game
L.CHRON_KILL = "{name} kills you."  -- chronicle sentence: he killed you (no spell known)
L.CHRON_KILL_AGAIN = "{name} strikes again. Of course."  -- chronicle sentence: he killed you, second wording (never the same sentence twice in a row)
L.CHRON_ASSIST = "{name} helps kill you."  -- chronicle sentence: he took part in killing you (not the killing blow)
L.CHRON_ASSIST_AGAIN = "{name} is in on it again."  -- chronicle sentence: the same, second wording
L.CHRON_SUSPECT = "Suspicion: {name} had you targeted when you died."  -- chronicle sentence: a suspicion only (he had you targeted)
L.CHRON_SUSPECT_AGAIN = "Suspicion on {name} again."  -- chronicle sentence: the same, second wording
L.CHRON_ATTACK = "Attack: {name} goes for you, you get away."  -- chronicle sentence: he attacked you and you survived (Grudge)
L.CHRON_ATTACK_AGAIN = "{name} attacks you again. You live."  -- chronicle sentence: the same, second wording
L.CHRON_MINE_FIRST = "You get {name} for the first time."  -- chronicle sentence: your first kill on him
L.CHRON_MINE = "You take {name} down."  -- chronicle sentence: you killed him
L.CHRON_MINE_AGAIN = "{name} falls to you again."  -- chronicle sentence: the same, second wording
L.CHRON_HAND = "You note revenge on {name}."  -- chronicle sentence: revenge noted by hand
L.CHRON_HAND_AGAIN = "Revenge on {name} noted once more."  -- chronicle sentence: the same, second wording
L.CHRON_LISTED = "You write {name} into the book by hand."  -- chronicle sentence: entered by hand
L.CHRON_COPIED = "Copied from {from}."  -- chronicle sentence: copied from someone's book; {from} = that character
L.CHRON_COPIED_ANON = "Copied from someone else's book."  -- chronicle sentence: copied, nobody named
L.CHRON_BOUNTY = "{by} puts {gold} on {name}."  -- chronicle sentence: a bounty; {by} = first name of the poster, {gold} = "500 g"
L.CHRON_BOUNTY_MINE = "You put {gold} on {name}."  -- chronicle sentence: your own bounty
L.CHRON_EVEN = "Even now: {score}."  -- chronicle line: turning point, the score is even; {score} = '2 : 2' (you : them)
L.CHRON_AHEAD = "Overpaid now: {score}."  -- chronicle line: turning point, you lead; {score} = '3 : 2'
L.CHRON_AVENGED = "{names} took {name} down for the others."  -- chronicle line: guildmates or friends killed him for the others; {names} = first names (one or several: no verb that counts them)
L.CHRON_PARDONED = "You pardoned {name}."  -- chronicle line: you pardoned him
L.CHRON_END = "Now: {score} · {state}"  -- chronicle, last line; {score} = '1 : 2', {state} = STATE_OPEN / STATE_EVEN / STATE_AHEAD
L.CHRON_END_NONE = "So far: {name} killed you {times}."  -- chronicle, last line while the rap sheet is off; {name} = his first name, {times} = '3×'
-- 1.5.0 name
L.HELP_ALIASES = "/rb, /revengebook  the same as /dn"  -- /dn help line: the two new commands of 1.5.0
L.CHAT_NEWS_150 = "DeathNote is now Revenge Book. Your book and /dn stay. New in 1.5.0: Post (top right of a poster) puts it in the chat; a click on a place in the book shows the crime scene on the world map; Chronicle next to DEEDS; keys under Esc > Options > Key Bindings; a mark on your killers' nameplates (House Rules, Rap Sheet)."  -- chat, once per account after the update to 1.5.0 for players who had the book before: the new name, what stays, what is new and where it is (Post at the top right of the poster, a place in the book shows the map, the chronicle next to DEEDS, the key bindings menu, the nameplate mark on the House Rules sheet Rap Sheet); the old name DeathNote and Revenge Book stay in English; words as the book shows them
-- 1.5.0 fix
L.SCENE_TIP_SUSPECT = "Here you died; suspicion: {name}"  -- map pin tooltip, your death without a sure killing blow (the book holds a suspicion); {name} = full name in class colour; never say he killed you
L.CHRON_EARLIER = "Earlier deeds are no longer in the book."  -- chronicle, second line of a long feud whose oldest deeds the book no longer keeps (it keeps 30 per enemy); the last line still gives the full standing
L.GRUDGE_TIP_PET = "His pet attacked you too"  -- grudge notice, row tooltip: a unit he controls (hunter pet, demon, elemental) had you targeted at the same hit
L.SHARE_GUEST_WEEK = "{name}'s week"  -- [max 24] head of the card a click on a received week line opens (no wanted poster); {name} = the sender's first name
L.SCENE_TIP_PICK = "Click: pick a crime scene"  -- last line of a map pin's tooltip when the pin holds several crime scenes: a click opens a list of them
L.SCENE_LEG_DEATH = "your death"  -- [max 32] legend in the tooltip of the map's switch: the red pin = a place where you died
L.SCENE_LEG_KILL = "your kill"  -- [max 32] legend in the tooltip of the map's switch: the black pin with blades = a player of your book you killed there
L.SCENE_LEG_BUNDLE = "several crime scenes"  -- [max 32] legend in the tooltip of the map's switch: the number badge on a pin = several crime scenes close together
L.SET_HINT_FRIENDS_POST = "Sharing and alerts go only to guild and friends with Revenge Book. A post is for everyone in the chat."  -- hint at the bottom of the sheet Guild with friends: sharing and alerts go only to addon users; a post (ACT_SHARE) is read by everyone in the chat
L.SET_HINT_GUILD_POST = "Sharing and alerts go only to your own guild. What comes from there stays apart from your book until you take it over yourself. A post is for everyone in the chat."  -- hint at the bottom of the sheet Guild without friends, wraps; same rule as SET_HINT_FRIENDS_POST
L.PLATE_TIP_WANTED = "Red pin with the score 'you : them': wanted"  -- nameplate stepper tooltip (House Rules, Rap Sheet): the red thumbtack with the standing 'you : them' (your kills on him : his on you) = wanted
L.PLATE_TIP_GRUDGE = "Grey pin: only attacked you"  -- same tooltip: the grey thumbtack = he only attacked you (grudge, no kill)
L.PLATE_TIP_HUNT = "Crosshair: on the hit list"  -- same tooltip: the crosshair stamp = on the hit list
L.CHRON_OPEN_TIP = "Click: the feud told as a story"  -- tooltip of the word CHRON_OPEN on the poster (head: CHRON_HEAD): what its click opens
L.GRIP_KEYS_WHERE = "Keys: Esc > Options > Key Bindings > {title}"  -- last line of the nameplate stepper tooltip: where the key bindings are set; the client's own menu words ({title} = the addon's title); languages without a client of their own keep the English menu words
L.GRIP_KEY_HINT = "Tip: a key does this with your target. Set it: Esc > Options > Key Bindings > {title}."  -- chat, once per account after a typed '/dn add <name>' while no key is set for BIND_ADD: such a key exists and where to set it
L.GRIP_KEY_HAVE = "Tip: your key {key} does this with your target."  -- chat, once per account after a typed '/dn add <name>' when a key is set for BIND_ADD; {key} = that key as the game writes it
-- 1.6.0 guildlog
L.GLOG_HEAD = "Guild chronicle"  -- head of the chronicle's left page and of the ribbon's tooltip: what happened to the guild
L.GLOG_SUB = "{guild} · {count} {count|event|events}"  -- under the head: the guild's name and how many events the page holds
L.GLOG_SUB_NOGUILD = "Friends · {count} {count|event|events}"  -- the same without a guild (only the friends' book)
L.GLOG_EMPTY = "Nothing has happened yet. Deaths, revenge, bounties and calls of the guild show up here."  -- empty chronicle
L.GLOG_FOOT_MORE = "{from} to {to} of {count} · mouse wheel turns the page"  -- foot of the chronicle while it holds more lines than fit
L.GLOG_TIP_POSTER = "Click: open the poster"  -- tooltip of a chronicle line: its click opens the killer's poster
L.GLOG_RIBBON_TIP = "Click: what happened to the guild, who has the book, the week"  -- tooltip of the red ribbon on the book's fold
L.GLOG_RIBBON_CLOSE = "Click: back to the book"  -- the same while the chronicle is open
L.GLOG_NEW = "{count} new since you last looked"  -- tooltip line of the ribbon: events of others since the chronicle was last open
L.GLOG_BACK = "Back to the book"  -- word at the bottom right of the right page: closes the chronicle
L.GLOG_VIEW_HOLDERS = "Who has the book"  -- word tab of the right page: guildmates heard with Revenge Book
L.GLOG_VIEW_AVENGERS = "Avengers"  -- word tab: avengers of the week
L.GLOG_VIEW_CARD = "Week card"  -- word tab: the week's card of the guild
L.GLOG_TODAY = "TODAY"  -- day head in the chronicle (red, letter-spaced)
L.GLOG_YESTERDAY = "YESTERDAY"  -- day head in the chronicle
L.GLOG_LINE = "{text}, {time}"  -- a chronicle line: the sentence and how long ago ({time} = "3 min ago")
L.GLOG_LINE_PLACE = "{text}, {place}, {time}"  -- the same with the zone
L.GLOG_EV_DEATH = "{victim} was killed by {name}"  -- {victim} = a guildmate's first name, {name} = the killer
L.GLOG_EV_DEATH_ME = "You were killed by {name}"
L.GLOG_EV_AVENGED = "{by} took {name} down and avenged {victims}"  -- {by} = guildmate, {victims} = whom the killer had killed
L.GLOG_EV_AVENGED_ME = "You took {name} down and avenged {victims}"
L.GLOG_EV_TOOK = "{by} took {name} down"  -- a killer of the guild taken down (whom he killed is not in this book)
L.GLOG_EV_TOOK_ME = "You took {name} down"
L.GLOG_EV_BAG = "{by} took {name} off the hit list"  -- a target of the hit list killed
L.GLOG_EV_BAG_ME = "You took {name} off the hit list"
L.GLOG_EV_BOUNTY = "Bounty from {by} on {name}: {gold}"  -- {gold} = "50g"
L.GLOG_EV_BOUNTY_ME = "Your bounty on {name}: {gold}"
L.GLOG_EV_RELEASE = "{by} put {name} on the hit list"
L.GLOG_EV_RELEASE_ME = "You put {name} on the hit list"
L.GLOG_EV_OTHER = "{by}: {name}"  -- an event without words of its own (another part of the addon)
L.GLOG_VICTIMS_MORE = "{name} and {count} {count|other|others}"  -- several avenged: the newest and how many more
L.GLOG_VICTIM_YOU = "you"  -- an avenged victim that is the player ("Bertram took Grimm down and avenged you")
L.GLOG_HAVE = "{count} in the guild {count|has|have} the book"  -- head of "Who has the book" without the guild roster
L.GLOG_HAVE_ONLINE = "{count} of {total} online {count|has|have} the book"  -- head with the roster: online guildmates with the book of all online
L.GLOG_ME = "{name} (you)"  -- the own row
L.GLOG_ME_RANK = "{name} (you, {rank})"  -- the own row among the avengers, with the own rank of the rap sheet
L.GLOG_NOW = "now"  -- last heard: the own char
L.GLOG_ONLINE = "online now"  -- tooltip of a row
L.GLOG_HEARD = "last heard {time}"  -- tooltip of a row ({time} = "3 h ago")
L.GLOG_VERSION_OLD = "{version} · older"  -- a guildmate with an older version of the addon
L.GLOG_VERSION_UNKNOWN = "version ?"  -- no version heard yet
L.GLOG_HOLDERS_HINT = "Only those who sent something with Revenge Book are listed. Nobody is listed for not having it."  -- under the list
L.GLOG_RECOMMEND = "Recommend to the guild"  -- button: one line into the guild chat
L.GLOG_RECOMMEND_LINE = "I keep a Revenge Book: whoever kills one of us is written in, and the guild sees it. Free on CurseForge: Revenge Book."  -- the line the button sends to the guild chat (plain text, no link, no brackets)
L.GLOG_REC_WAIT = "Again in {minutes} min"  -- the button while it waits (once per 30 minutes)
L.GLOG_REC_SENT = "Sent to the guild chat."
L.GLOG_NO_GUILD_CHAT = "The guild chat is not available right now."
L.GLOG_AV_HEAD = "AVENGERS OF THE WEEK"  -- head (ink, letter-spaced): who took the most killers of the guild down in 7 days
L.GLOG_AV_EMPTY = "Nobody has taken a killer of the guild down this week."
L.GLOG_WANTED_HEAD = "MOST WANTED OF THE WEEK"  -- head: who killed the most guildmates in 7 days
L.GLOG_WANTED_N = "{count} {count|death|deaths}"  -- right of a most wanted on the avengers' page: how many deaths of guildmates he caused this week (deaths, not people: one guildmate killed three times is 3)
L.GLOG_WANTED_EMPTY = "No guildmate died this week."
L.GLOG_CARD_GUILD = "{guild}"  -- head of the week card: the guild's name (add a word only if your language needs one)
L.GLOG_CARD_NOGUILD = "Our guild"  -- the head without a guild name
L.GLOG_CARD_WEEK = "Week of {from} to {to}"  -- {from}, {to} = dates
L.GLOG_CARD_DEATHS = "{count} {count|death|deaths}"  -- big number on the card
L.GLOG_CARD_AVENGED = "{count} avenged"  -- big number on the card: killers taken down
L.GLOG_CARD_WANTED = "Most wanted {name} ({count})"  -- chat line and Discord block
L.GLOG_CARD_WANTED_NONE = "No most wanted"
L.GLOG_CARD_AVENGER = "Avenger of the week {name} ({count})"  -- chat line and Discord block
L.GLOG_CARD_AVENGER_NONE = "No avenger yet"
L.GLOG_CARD_WANTED_HEAD = "MOST WANTED"  -- label on the card
L.GLOG_CARD_AVENGER_HEAD = "AVENGER OF THE WEEK"  -- label on the card
L.GLOG_CARD_NAME_N = "{name} ({count})"  -- under a label of the card
L.GLOG_CARD_NONE = "nobody yet"  -- under a label when nobody is there
L.GLOG_LINE_WANTED = "most wanted ({count})"  -- segment of the chat line: the most wanted stands in the bracket before it
L.GLOG_DISCORD = "Copy for Discord"  -- button under the card: marks a block to copy
-- 1.6.0 call
L.BIND_HELP = "Call for help (guild, group, friends)"  -- key binding (1.6.0 call): send a help call with your position to guild, group and friends who use the addon
L.CALL_SENT = "Call for help sent to {list}."  -- chat and screen line after a help call went out; {list} = CALL_TO_GUILD, CALL_TO_GROUP, CALL_TO_FRIENDS joined by commas
L.CALL_TO_GUILD = "guild"  -- part of CALL_SENT: the guild got the call
L.CALL_TO_GROUP = "group"  -- part of CALL_SENT: the party or raid got the call
L.CALL_TO_FRIENDS = "friends ({count})"  -- part of CALL_SENT: {count} friends with the addon got the call
L.CALL_WAIT = "Next call for help in {seconds} s."  -- help call refused: one call per 30 seconds; {seconds} = seconds left
L.CALL_NO_LOCKDOWN = "No call for help: the chat is locked right now."  -- help call refused: the client blocks addon messages right now (chat lockdown)
L.CALL_NO_INSTANCE = "No call for help in dungeons, raids and battlegrounds."  -- help call refused: only in the open world
L.CALL_NO_PLACE = "No call for help: your position cannot be read here."  -- help call refused: the client gives no map position here
L.CALL_NO_ONE = "No call for help: no guild, group or friend with Revenge Book to reach."  -- help call refused: nobody to send it to (no guild, no group, no friend online with the addon)
L.CALL_FAILED = "Call for help not sent (code {code})."  -- help call: the client refused every way; {code} = technical result code
L.CALL_GCHAT_LINK = "Call in guild chat"  -- clickable word after CALL_SENT in the chat: posts a visible line in guild chat
L.CALL_GCHAT = "Help needed: {zone} ({x}, {y})"  -- the visible guild chat line (plain words, read by players without the addon); {zone} = zone name, {x} {y} = map coordinates in percent
L.CALL_GCHAT_BY = "Help needed: {zone} ({x}, {y}), attacker {name}"  -- as CALL_GCHAT with the attacker; {name} = his name
L.CALL_GCHAT_NO = "Not sent to guild chat: {reason}"  -- chat: the guild chat line was not sent; {reason} = why (combat, lockdown, wait)
L.CALL_IN = "{name} calls for help: {zone}"  -- a help call came in (chat line and the notice at the top of the screen); {name} = who calls, {zone} = zone name and CALL_SAME_ZONE or CALL_OTHER_ZONE in brackets
L.CALL_IN_BY = "{name} calls for help: {zone}, attacker {attacker}"  -- as CALL_IN with the attacker; {attacker} = his name
L.CALL_SAME_ZONE = "same zone"  -- in brackets after the zone of a help call: you are in the same zone
L.CALL_OTHER_ZONE = "other zone"  -- in brackets after the zone of a help call: you are elsewhere
L.CALL_SOMEWHERE = "unknown place"  -- zone name when the map ID has no name in this client
L.CALL_MAP = "Map"  -- clickable word in the chat after a help call or sighting: opens the world map there
L.CALL_TIP = "Click: open the map there · Right-click: close"  -- tooltip and last line of the help call notice: what the clicks do
L.CALL_BUTTON = "Call"  -- [max 8] small button on the grudge notice (after an attack): sends a help call; one short word
L.CALL_BUTTON_TIP = "Sends your position to guild, group and friends with Revenge Book."  -- tooltip of CALL_BUTTON (head: BIND_HELP)
L.SIGHT_LINE = "{name} seen by {by}: {zone}, {ago}."  -- quiet chat line: a guildmate or friend saw one of your killers; {name} = the killer, {by} = who saw him, {zone} = zone, {ago} = '3 min ago'
L.SIGHT_LINE_LAYER = "{name} seen by {by}: {zone}, {ago}, other layer."  -- as SIGHT_LINE when he is on another layer (shard) of the zone than you
L.SIGHT_OTHER_LAYER = "Other layer than yours"  -- map pin tooltip of a sighting: it was on another layer (shard) than yours
L.SCENE_TIP_CALL = "{caller} called for help here"  -- map pin tooltip head of a help call; {caller} = who called
L.SCENE_TIP_SIGHT = "{name} seen here by {by}"  -- map pin tooltip head of a sighting; {name} = the killer in class colour, {by} = who saw him
L.SCENE_TIP_ATTACKER = "Attacker: {name}"  -- map pin tooltip line of a help call: the attacker; {name} = his name
L.SCENE_LEG_CALL = "call for help"  -- [max 32] legend in the tooltip of the map's switch: the red pulsing pin = a help call
L.SCENE_LEG_SIGHT = "sighting"  -- [max 32] legend in the tooltip of the map's switch: the amber pin = a sighting of a killer by a guildmate or friend
L.OPT_G_LAYERSIGHT = "Sightings of my killers to guild & friends"  -- [max 44] check box (House Rules, sheet Guild, group SHARE): sightings of my killers go to guild and friends with place and layer, and theirs come in
-- 1.6.0 deaths
L.FATE_VIEW_PLAYERS = "Players"  -- [max 12] Death Log, view word at the top right: only deaths by players (as before)
L.FATE_VIEW_ALL = "All"  -- [max 12] Death Log, view word: all deaths (players, creatures, the world) mixed by time; the default
L.FATE_VIEW_CAUSES = "Causes"  -- [max 12] Death Log, view word: the ranking of the creatures and the world that killed you
L.FATE_HEAD = "What else kills you"  -- [max 24] head of the right page in the view Causes (big handwriting)
L.FATE_CREATURE = "Unknown creature"  -- a creature whose name the game did not give
L.FATE_PET = "Pet without owner"  -- a pet (hunter pet, demon) whose owner is unknown, when the game gave no name
L.FATE_UNKNOWN = "Unknown"  -- a cause nobody can tell
L.FATE_ENV_FALL = "Falling"  -- cause of death: falling (environmental damage)
L.FATE_ENV_DROWN = "Drowning"  -- cause of death: drowning
L.FATE_ENV_FIRE = "Fire"  -- cause of death: fire on the ground
L.FATE_ENV_LAVA = "Lava"  -- cause of death: lava
L.FATE_ENV_FATIGUE = "Fatigue"  -- cause of death: fatigue (swimming too far out into deep water)
L.FATE_ENV_SLIME = "Slime"  -- cause of death: slime
L.FATE_ENV_OTHER = "The world"  -- cause of death: something of the world the game does not name
L.FATE_ART_CREATURE = "Creature"  -- [max 14] kind of cause (row mark, label above the name): a creature
L.FATE_ART_PET = "Pet"  -- [max 14] kind of cause: a pet without a known owner
L.FATE_ART_ENV = "Environment"  -- [max 14] kind of cause: the world (falling, drowning, fire ...)
L.FATE_SPELL = "last: {spell}"  -- row of the view Causes, after the place: the last spell; {spell} = spell name from the game
L.FATE_KILLED = "Killed you {times}"  -- file of a cause: how often it killed you; {times} = '3x'
L.FATE_NPC = "NPC ID {id}"  -- file of a creature: its NPC id; {id} = a number
L.FATE_NOTE = "No player. No alarm, nothing is shared."  -- file of a death by a creature or the world, under the name: what the book does with it
L.FATE_NOTE_FOE = "Creatures and the world, ranked. No alarm, no hunt."  -- file of a cause in the view Causes, under the name
L.FATE_NOTE_PET = "Killing blow by a pet whose owner is unknown: {name}."  -- file of an unclear death: a pet without a known owner dealt the killing blow; {name} = the pet's name
L.FATE_STAMP = "NEMESIS"  -- [max 18] stamp on the cause that killed you most often (from 3 deaths on), capitals
L.FATE_AWARDS = "FOR DYING"  -- [max 14] small label over the row of awards for dying on the rap sheet (letter-spaced, capitals)
L.FATE_AW_FALL = "Gravity Check"  -- award name: died from a fall
L.FATE_AW_FALL_COND = "Died from a fall."  -- award condition
L.FATE_AW_DROWN = "Deep End"  -- award name: drowned
L.FATE_AW_DROWN_COND = "Drowned."  -- award condition
L.FATE_AW_FIRE = "Well Done"  -- award name: burned (fire or lava)
L.FATE_AW_FIRE_COND = "Burned to death by fire or lava."  -- award condition
L.FATE_AW_FATIGUE = "Too Far Out"  -- award name: fatigue in deep water
L.FATE_AW_FATIGUE_COND = "Swam out too far and died of fatigue."  -- award condition
L.FATE_AW_BEAST3 = "Favourite Snack"  -- award name: the same creature killed you 3 times
L.FATE_AW_BEAST3_COND = "Killed three times by the same creature."  -- award condition
L.FATE_AW_BEAST10 = "On the Menu"  -- award name: the same creature killed you 10 times
L.FATE_AW_BEAST10_COND = "Killed ten times by the same creature."  -- award condition
L.FATE_AW_STREAK = "Bad Streak"  -- award name: three deaths in ten minutes
L.FATE_AW_STREAK_COND = "Three deaths by creatures or the world within ten minutes."  -- award condition
L.FATE_AW_ZOO = "Field Guide"  -- award name: killed by ten different creatures
L.FATE_AW_ZOO_COND = "Killed by ten different creatures."  -- award condition
L.OPT_FATES = "Also record deaths by creatures and the world"  -- check box in the foot of the file of a death by a creature or the world (Death Log): also record deaths by creatures and the world (default on; off = nothing new, what is there stays)
L.SHARE_WEEK_OTHERS = "other deaths: {count}"  -- week line: deaths by creatures and the world this week
L.SHARE_WEEK_BEAST = "deadliest creature: {name} {times}"  -- week line: the creature that killed you most this week; {name} = its name, {times} = '3x'
-- 1.6.0 feud
L.FEUD_EXPIRED_CHAT = "{count} old suspicions filed away (Death Log, Filed away)."  -- chat, once after login: entries with only suspicions or only attacks and no news for 30 play days were filed away; {count} = how many; where to find them (tab Death Log = TAB_DEATHLOG, view Filed away = VIEW_FILED)
L.VIEW_PLAYERS = "Players"  -- word switch at the bottom left of Wanted: the list of players (as before)
L.VIEW_GUILDS = "Guilds"  -- word switch at the bottom left of Wanted: the page 'Which guilds kill you'
L.VIEW_OPEN = "Cases"  -- word switch at the bottom left of Death Log > Unsolved while the claims are there (without BountyUI.lua, until the game restarts after the update): open cases and suspects
L.VIEW_CLAIMS = "Claims"  -- word switch: claims on your own bounties (tab Bounties; until the game restarts after the update at the bottom left of Death Log > Unsolved); a number may follow
L.VIEW_FILED = "Filed away"  -- 1.9.0: view word at the top right of the Death Log: old suspicions filed away (a number may follow)
L.FEUD_MEMBERS = "{count} in book"  -- guild row, right, and tooltip: how many of this guild are in your book; {count} = number
L.FEUD_KILLED_YOU = "killed you {times}"  -- guild row sub line: how often players of this guild killed you; {times} = '3×'
L.FEUD_DECLARE = "Declare feud"  -- small word on a guild row and button: declare a feud on this guild (quiet alarm when its members show up)
L.FEUD_END = "End feud"  -- small word on a guild row and button: end the feud with this guild
L.FEUD_TIP_ON = "Feud: one of them in sight sounds a quiet alarm, once in 5 minutes."  -- tooltip of a guild row with a feud: what the feud does
L.FEUD_TIP_CLICK = "Click: show or hide its members"  -- tooltip of a guild row: what a click does
L.FEUD_ALARM = "Guild {guild}: feud. {name} in sight."  -- chat line with the quiet alarm: a member of a feud guild who is not in your book is in sight; {guild} = guild name, {name} = player name
L.FEUD_CAP = "No more feuds: at most {count}."  -- chat: no more feuds possible; {count} = the limit (50)
L.EMPTY_FGUILDS_HEAD = "No guild known yet."  -- right page, guild page of Wanted with no guild known
L.EMPTY_FGUILDS_SUB = "The book notes the guild of every killer it sees."  -- under it
L.EMPTY_FCLAIMS_HEAD = "No claims."  -- right page, Unsolved > Claims without any claim
L.EMPTY_FCLAIMS_SUB = "When guild or friends take down a target of your bounty, the claim stands here."  -- under it: what a claim is
L.EMPTY_FFILED_HEAD = "Nothing filed."  -- right page, Unsolved > Filed without any entry
L.EMPTY_FFILED_SUB = "Suspicions and attacks with no news for 30 play days are filed here."  -- under it: what is filed
L.CLAIM_LINE = "{name} got your target {target}: {gold} gold owed"  -- notice, chat and claim page: a guildmate or friend killed a target of your own bounty; {name} = his first name, {target} = the target, {gold} = whole gold (number); the addon pays nothing
L.CLAIM_BY = "by {name}"  -- claim row, sub line: who claims it; {name} = first name
L.CLAIM_OPEN = "open"  -- mark of a claim: not settled yet
L.CLAIM_PAID = "paid"  -- mark of a claim: you paid it (by trade, yourself)
L.CLAIM_DECLINED = "declined"  -- mark of a claim: you declined it
L.ACT_PAID = "Mark as paid"  -- button on a claim: you paid it yourself (by trade or mail) and tick it off; the book pays nothing
L.ACT_DECLINE = "Decline"  -- button on a claim: decline it
L.ACT_REOPEN = "Open again"  -- button on a settled claim: open again
L.BANNER_CLAIM = "Bounty due"  -- kicker of the notice (letter-spaced): a bounty of yours was earned and is due
L.FILED_SINCE = "filed {time}"  -- row of a filed entry, sub line; {time} = '3 days ago'
L.FILED_TINY = "Filed on {time} after 30 play days without news. Take it back and it stays."  -- page of a filed entry: why it is there and what taking it back does; {time} = date
L.ACT_RESTORE = "Take back"  -- word and button: take a filed entry back into the book
L.ACT_KEEP = "Keep"  -- row menu and poster menu: never file this entry away
L.ACT_UNKEEP = "Keep no longer"  -- row menu and poster menu: may be filed away again
L.OPT_BOOK_EXPIRE = "File away old suspicions"  -- check box, House Rules, sheet Book: suspicions and attacks without news for 30 play days go to Unsolved > Filed
L.SET_SEC_ORDER = "ORDER"  -- section label on the House Rules, sheet Book (capitals like the other sections)
L.OPTIONS_LINE = "Remembers who killed you and warns you when they come near. All settings are in the book's House Rules."  -- the addon's page in the game's options (Esc > Options > AddOns): one line
L.OPTIONS_OPEN = "Open House Rules"  -- button on that page: opens the book on the House Rules
-- 1.6.0 wiring
L.GLOG_EV_CALL = "{by} called for help: {zone}"  -- guild chronicle line: a guildmate or friend called for help; {by} = who called, {zone} = the zone (a link to the map in the margin)
L.GLOG_EV_CALL_BY = "{by} called for help: {zone}, attacker {name}"  -- as GLOG_EV_CALL with the attacker the caller named; {name} = the attacker
L.GLOG_EV_SIGHT = "{by} saw {name}: {zone}"  -- guild chronicle line: a guildmate or friend saw one of the killers; {by} = who saw him, {name} = the killer, {zone} = the zone
L.GLOG_EV_SIGHT_N = "{name} seen {count}×, last by {by}: {zone}"  -- sightings of the same killer within 10 minutes are one line: {count} = how often, {by} = who saw him last
L.CHAT_NEWS_160 = "New in 1.6.0: the {log} tab keeps every death now, also by creatures and the world. The guild chronicle is behind the red ribbon in the {guild} tab; a call for help brings guild and friends to you (set a key: Esc > Options > Key Bindings > Revenge Book). Sightings of your killers now go to guild and friends (turn off: {rules}, {sheet}: {switch})."  -- chat, once per account after the update to 1.6.0 for players who had the book before: every death in the Death Log, the guild chronicle behind the red ribbon, the call for help (key bindings menu, the client's own words), sightings of your killers go to guild and friends now and where the switch is; {log}, {guild} = tab words, {rules} = House Rules, {sheet} = the sheet Guild, {switch} = the check box
-- 1.6.0 fixer
L.FATE_NOTE_ENV = "Killing blow by the world: {name}."  -- file of an unclear death: a player hurt you, the world dealt the killing blow (a fall after a knockback, lava, drowning); {name} = the cause word (Falling, Lava ...)
L.OPT_G_LAYERSIGHT_TIP = "When you see a player who killed you, a guildmate or a friend in the last 30 days, is on the hit list or carries a bounty, his name, your place with its layer and the time go to guild and friends with Revenge Book. Their sightings come to you. Nothing else goes out."  -- tooltip of the check box OPT_G_LAYERSIGHT: exactly what goes out, when and to whom; 30 days = Call.lua SIGHT_DAYS
L.EMPTY_WANTED_FATES = "Deaths by creatures and the world are in the {log}."  -- tab Wanted, empty, once the Death Log holds deaths by creatures or the world: where they are; {log} = the tab's name
L.EMPTY_JPLAYERS_HEAD = "No death by a player yet."  -- Death Log, view Players, empty while other deaths (creatures, the world) are there: big line
L.EMPTY_JPLAYERS_SUB = "So far creatures and the world see to that (view {all})."  -- under it, dry joke; {all} = the view word All (FATE_VIEW_ALL), where the other deaths are
-- 1.6.0 design
L.CALL_SLIP_HEAD = "Call for help"  -- kicker of the help call's slip (letter-spaced, red, like the bounty notice's kicker): a guildmate or friend calls for help
L.CALL_SLIP_BY = "{zone} · attacker {attacker}"  -- third line of the help call's slip (under the caller's name): the place and the attacker; {zone} = 'Ashenvale (same zone)', {attacker} = his name
L.GLOG_LINE_AT = "{text}, {place}"  -- guild chronicle line with the zone, without the time (the time stands apart at the right edge); {text} = the sentence, {place} = the zone
L.FATE_LIST_HEAD = "Deaths by this cause"  -- section label on the file of a creature or the world (letter-spaced, like DEEDS on the poster): the list of your deaths by this same cause follows; the count stands on the right
L.FATE_FIRST_LAST = "First {first}, last {last}"  -- under that list: the first and the latest death by this cause; {first}, {last} = date and time
L.GLOG_OLD_N = "Older version: {count}"  -- guild chronicle, who has the book: one quiet line under the list, how many have an older version of the addon (the rows say it in faint ink); {count} = a number
L.SHEET_CLAIM = "Claim"  -- head of the sheet on the right page for one claim on your bounty (tab Bounties, view Claims; before the restart after the update: Death Log > Unsolved)
L.CLAIM_HEAD = "{gold} to {name}"  -- big line of a claim's sheet: what you owe to whom; {gold} = '250g' (the book's money word), {name} = the hunter's first name
L.CLAIM_FOR = "for {target}"  -- under it: for which of your targets; {target} = the target's name
L.CLAIM_NOTE = "The book pays nothing itself: by trade or mail."  -- small line on an open claim's sheet: the book moves no money
L.FEUD_SHEET_HEAD = "Guild"  -- head of the sheet on the right page for an enemy guild (tab Wanted, view Guilds), big like CASE_HEAD
L.FATE_LAST = "last {time}"  -- date at the top right of a cause's file: the latest death by it; {time} = date and time
-- 1.6.1 deeds
L.VICTIM_DEEDS_LABEL = "THEIR DEEDS"  -- [max 14] small label on the sheet of one of your victims (rap sheet), over the list of what HE did: whom he killed and when (you, your other characters, guildmates, friends); letter-spaced, below the label VICTIM_KILLS_LABEL
L.VICTIM_DEED_TIP = "Their last victim: {name}, {time}"  -- tooltip line of a victim's row in the rap sheet: his newest killing blow; {name} = first name of the one he killed, {time} = date and time
-- 1.6.3 keep
L.OPT_BOOK_EXPIRE_TIP = "Suspicions and attacks with no news for 30 play days move to Death Log, \"Filed away\". Right-click an entry and choose \"Keep\": it is never filed away."  -- tooltip of the check box OPT_BOOK_EXPIRE (House Rules, sheet Book): what is filed away and where it goes (tab Death Log = TAB_DEATHLOG, view VIEW_FILED), and how to hold an entry back: the menu word ACT_KEEP; quote the words exactly as your language file has them
-- 1.6.4 move
L.HELP_MOVE = "/dn move  move the alarm and the notices (/dn move reset: default places)"  -- /dn help line after HELP_TEST: the placing mode; "/dn move reset" puts every place back
L.SET_MOVE = "Move alarm"  -- [max 24] button on the House Rules, sheet Alert, next to SET_TEST_ALERT (132 to 180 px): starts the placing mode, the book closes
L.MOVE_HEAD = "Move mode"  -- [max 24] letter-spaced head of the bar above the action bars while the placing mode runs (320 px, 10/9 pt)
L.MOVE_HOW = "Drag the alarm and the notices with the left mouse button. Right-click, Esc or /dn move: done."  -- line of that bar (up to two lines, 320 px, 11/10 pt): how to move and how to finish; name the left mouse button, right-click, Esc and the command
L.MOVE_DRAG = "Drag to move"  -- [max 24] on each sample of the placing mode (alarm hint, notice line, help call slip, grudge notice): what to do with it
L.MOVE_RESET = "Reset positions"  -- [max 24] button on that bar (132 to 180 px): every place back to its default
L.MOVE_DONE = "Done"  -- [max 17] button on that bar (96 to 140 px): ends the placing mode
L.MOVE_COMBAT = "Not in combat: the alarm and the notices can be moved after the fight."  -- chat: /dn move (or the button) in combat; nothing else happens
L.MOVE_RESET_DONE = "The alarm and the notices are back in their default places."  -- chat after Reset positions or /dn move reset
L.CHAT_TEST_MOVE = "To move the alarm: /dn move (or {rules} > {sheet} > {button})."  -- chat after /dn test: how to move the alarm; {rules} = House Rules, {sheet} = the sheet Alert, {button} = SET_MOVE
L.CHAT_NEWS_164 = "New in 1.6.4: /dn move shows the alarm and the notices, drag them where you want them (also {rules} > {sheet} > {button})."  -- chat, once per account after the update to 1.6.4 for players who had the book before; {rules}, {sheet}, {button} as in CHAT_TEST_MOVE
L.MOVE_ENDED = "Move mode ended. /dn move starts it again."  -- chat when something ended the placing mode by itself (a new alarm, a notice, a help call, a grudge notice, combat, death, a loading screen): only that it ended and how to start it again, no list of causes
L.MOVE_NAME_NOTICE = "Notice"  -- [max 24] name on the sample of the notice in the placing mode (its letter-spaced red head, 300 px, 10/9 pt): the notice after a death, a revenge, a guild death; the alarm's sample is named SHEET_ALERT, the help call's CALL_SLIP_HEAD
L.MOVE_NAME_GRUDGE = "Grudge notice"  -- [max 24] name on the sample of the grudge notice in the placing mode (its letter-spaced head, 194 px, 10/9 pt): the small notice on the right after an attack; take the word of SET_SEC_GRUDGE
-- 1.7.0 claim
L.POSTER_BOOK_VALUE = "BOOK VALUE"  -- [max 12] label above the book's own value on the poster (letter-spaced, like POSTER_BOUNTY): the value the book works out by itself, NOT a bounty anybody posted; take the words your BOUNTY_TIP_RULES uses for "the book's value"
L.BOOK_VALUE_TIP = "What the book works out by itself, not a posted bounty: nobody can claim it."  -- tooltip under POSTER_BOOK_VALUE on the poster: one sentence, what it is and that nobody can claim it
L.SORT_BOOK_VALUE = "Book value"  -- sort menu: sorts by the book's own value (the word of POSTER_BOOK_VALUE in normal case)
L.ALERT_BOUNTY_BY = "{gold} bounty from {name}"  -- alarm line: a bounty somebody else posted on the one in sight; {gold} = '50g', {name} = first name of the biggest poster, with several 'Anna +1'
L.ALERT_LINE_BOUNTY = "{text} · {bounty}"  -- alarm line: the line as before ({text}) and ALERT_BOUNTY_BY ({bounty}) at its end
L.ALERT_TITLE_BOUNTY = "BOUNTY ON HIM"  -- [max 30] alarm title: a player you know only from somebody else's bounty (not in any book, not on the hit list)
L.BANNER_EARNED = "Bounty earned"  -- [max 24] kicker of the notice (letter-spaced): your killing blow earned a bounty a guildmate or friend posted
L.EARNED_SLIP_LINE = "{gold} from {name}"  -- line of that notice under the target's name; {gold} = '50g', {name} = first name of the poster ('Anna +1' with several)
L.CHAT_EARNED = "Bounty earned: {gold} from {name} for {target}. You find it under {where}."  -- chat after your killing blow on a target with a bounty of somebody else; {where} = 'Bounties > Claims' (TAB_BOUNTY > VIEW_CLAIMS; before the restart after the update 'Death Log > Unsolved > Claims')
L.CHAT_EARNED_PAID = "{name} marked your bounty for {target} as paid ({gold})."  -- chat: the poster ticked your claim off as paid; {name} = his first name, {target} = the target, {gold} = '50g'
L.CHAT_EARNED_DECLINED = "{name} declined your claim to the bounty for {target}."  -- chat: the poster declined your claim
L.CHAT_EARNED_GONE = "{name} has no bounty for {target} (any more): taken back, expired, earned by someone else first, or killed before it was posted."  -- chat: the poster has no such bounty (taken back, expired, somebody else's claim came first, or the kill came before the bounty)
L.CHAT_CLAIM_SETTLED = "Bounty on {target} settled: {gold} to {name}, your bounty is taken back."  -- chat for the poster after 'Mark as paid': the claim is settled and his own bounty taken back; {name} = first name of the one who earned it
L.CHAT_CLAIM_SETTLED_KEPT = "Bounty on {target} marked as paid: {gold} to {name}."  -- chat for the poster after 'Mark as paid' when there was no bounty left to take back
L.SECTION_OWE = "You owe"  -- head row in Unsolved > Claims over the claims on your bounties (what you owe), letter-spaced
L.SECTION_OWE_SUB = "bounties of yours that others earned"  -- under it
L.SECTION_EARNED = "Owed to you"  -- head row in Unsolved > Claims over the bounties you earned (what others owe you), letter-spaced
L.SECTION_EARNED_SUB = "bounties of others that you earned"  -- under it
L.EARNED_SENT = "unconfirmed"  -- mark of a bounty you earned: the poster has not answered yet (not online since, or an older version)
L.EARNED_GONE = "no bounty"  -- mark of a bounty you earned: the poster has no such bounty
L.SHEET_EARNED = "Earned"  -- head of the sheet on the right page for a bounty you earned
L.EARNED_HEAD = "{gold} from {name}"  -- big line on that sheet: how much from whom; {gold} = '50g', {name} = first name of the poster
L.EARNED_KILLED_BY = "Killing blow: {name}"  -- line on that sheet: your char that took the target down; {name} = his first name
L.EARNED_NOTE_SENT = "Unconfirmed: {name} has not confirmed yet (not online, on another character, or an older version of the book). The claim goes out by itself as soon as your book on {char} hears {name} online."  -- small text on that sheet, state unconfirmed; {name} = the poster
L.EARNED_NOTE_OPEN = "{name} has your claim. The book pays nothing itself: ask {name}, by trade or mail."  -- small text on that sheet, state open: the book moves no money
L.EARNED_NOTE_PAID = "{name} marked it as paid."  -- small text on that sheet, state paid
L.EARNED_NOTE_DECLINED = "{name} declined it. Asking is always allowed."  -- small text on that sheet, state declined
L.EARNED_NOTE_GONE = "{name} has no bounty for it: taken back, expired, earned by someone else first, or killed before it was posted."  -- small text on that sheet, no bounty
L.ACT_EARNED_REMOVE = "Remove from list"  -- button on that sheet: take the entry out of your list (once it is settled, or unconfirmed for more than a day)
L.CLAIM_PAID_TAKES = "\"{button}\" also takes your bounty on him back."  -- small line on an open claim's sheet (your bounty): {button} = ACT_PAID; marking it paid takes your bounty back
L.CHAT_NEWS_170 = "New in 1.7.0: kill a target with a bounty a guildmate or friend posted and you see \"Bounty earned\"; both of you find it under {where}. On the poster the book's own value is now called {value}: a bounty is only what somebody posts."  -- chat, once per account after the update to 1.7.0; {where} = 'Unsolved > Claims', {value} = POSTER_BOOK_VALUE
L.CLAIM_RIVAL_PAID = "This bounty is marked paid to {name}."  -- sheet of a claim on your bounty, and chat: this bounty is already marked paid to another; {name} = his first name
L.CLAIM_RIVAL_OPEN = "This bounty is held by the claim of {name}."  -- the same when another claim holds the bounty open (a book that was under 1.6.4 meanwhile); {name} = first name
L.CLAIM_RIVALS = "More open claims on this bounty: {count}. \"{button}\" declines them."  -- sheet of an open claim: more open claims on the same bounty; {count} = how many (a number, no plural forms), {button} = ACT_PAID
L.CHAT_CLAIM_UNCHANGED = "Not changed: another claim holds this bounty."  -- chat: a claim could not be changed (another claim holds the bounty)
L.CHAT_EARNED_REOPENED = "{name} opened your claim to the bounty for {target} again ({gold}): the last word on it no longer holds."  -- chat for the shooter: the poster opened his claim again after paid, declined or no bounty; the last line about it no longer holds; {name}, {target}, {gold} as in CHAT_EARNED_PAID
L.CLAIM_PAID_TAKES_LATER = "\"{button}\" takes your bounty on him back; guild and friends drop it as soon as {char} is online."  -- small line on an open claim's sheet when the bounty belongs to another of your characters: {button} = ACT_PAID, {char} = that character's full name; guild and friends drop it at his next login
L.CHAT_CLAIM_SETTLED_LATER = "Bounty on {target} settled: {gold} to {name}. Your bounty is taken back here; guild and friends drop it as soon as {char} is online."  -- chat after 'Mark as paid' for a bounty of another of your characters; {char} = that character's full name, the rest as CHAT_CLAIM_SETTLED
L.EMPTY_FPICK_HEAD = "Nothing picked."  -- right page, Unsolved > Claims after the last entry owed to you was removed: nothing picked
L.EMPTY_FPICK_SUB = "Pick a claim on the left."  -- under it: pick an entry on the left
-- 1.7.1 manual: the manual in chapters (UI.lua UX.MANUAL). {placeholders} are words of the surface (UI.lua
-- UX.MANUAL_WORDS): keep each one exactly once where your sentence needs it, never type the word itself. A paragraph has at
-- most three short sentences. Commands like /dn quiet: write them as your HELP_* lines do.
L.MANUAL_TOC = "Contents"  -- [max 17] button 104 px in the manual's foot, Friz 10 (9 when longer, tooltip when cut)
L.MANUAL_NEXT = "Next"  -- [max 17] button 104 px in the manual's foot, Friz 10 (9 when longer, tooltip when cut)
L.MANUAL_INTRO_HEAD = "START HERE"  -- [max 16] keyword of the manual's way in, one line over 320 px, Friz 10 (9 when longer), letter-spaced, ellipsis when cut
L.MANUAL_INTRO = "There is nothing to set up. A player who kills you in the open world goes into the book by himself, and when he shows up again, the alarm speaks up. Pick a chapter below; in the other tabs and in the {rules}, \"?\" opens the chapter that belongs there."  -- the manual's way in (at most 60 words), above the contents
L.MANUAL_START_TITLE = "First steps"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_START_1_HEAD = "OPEN"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_START_1 = "/dn, the minimap button or a key of your own opens the book. Right-click the minimap button: {rules}; middle-click: alarm off and on; dragging moves it."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_START_2_HEAD = "AFTER A DEATH"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_START_2 = "After a death by a player a notice shows up. A click opens the book there, a right click sends it away."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_START_3_HEAD = "TABS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_START_3 = "{wanted} holds your killers, {log} every death (open cases under {unsolved}), {tab_bounty} the bounties, {guild} what befalls guildmates and friends. {record} lists your own kills while you keep a rap sheet."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_START_4_HEAD = "ROWS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_START_4 = "A click on a killer shows his poster on the right, a right click opens his menu, a shift-click puts his name into the chat."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_START_5_HEAD = "NOTICES"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_START_5 = "Notices also come by themselves: a guildmate's or friend's death, hit list news, {banner_rank}, {banner_award}, and {banner_claim} when someone earned your bounty; after each own kill, a chat line. Switches: {rules}, {sheet_guild}, {more}, {sheet_record}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_WANTED_TITLE = "{wanted} and the poster"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_WANTED_1_HEAD = "LIST"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_WANTED_1 = "Your killers, the worst first; at the end {settled_sec} and {pardoned_sec}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_WANTED_2_HEAD = "POSTER"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_WANTED_2 = "Each deed with time and place, marked {role_assist}, {role_suspect} or {role_attack} if no kill. A stamp such as {stamp_nr1} shows his state; your note goes after {note}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_WANTED_3_HEAD = "SEARCH"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_WANTED_3 = "The search field finds names; Enter adds a new one. {filter} and the word beside it filter and sort."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_WANTED_4_HEAD = "MENU"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_WANTED_4 = "Right-click row or poster: {revenge} ({undo} for a few seconds), {pardon}, {strike}, {release}, {post_bounty}, {show}; pardoned: {hunt_again}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_WANTED_5_HEAD = "MORE"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_WANTED_5 = "{chronicle} next to {deeds} tells the feud as a story. Once a guild is known, {guilds} at the top right lists your killers' guilds; {feud} makes their members ring quietly. {seen} lists whom you saw lately, with place and time."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_WANTED_6_HEAD = "REVENGE"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_WANTED_6 = "Kill one of your killers in the open world: the book counts the revenge, shows {payback}; {revenge_take} undoes one noted by hand."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_UNSOLVED_TITLE = "{unsolved}"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_UNSOLVED_1_HEAD = "CASES"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_UNSOLVED_1 = "When it was not clear who killed you, or there is only a suspicion, the case waits here. A click on a candidate settles the killer."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_UNSOLVED_2_HEAD = "SUSPICION"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_UNSOLVED_2 = "{confirm} turns a suspicion into a kill, {dismiss} drops it. The red number on the tab {log} and on {unsolved} counts suspicions and open cases."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_UNSOLVED_3_HEAD = "VIEWS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_UNSOLVED_3 = "{unsolved} is a view of {log}: at the top right {deaths} · {unsolved}, plus {filed} once there are filed entries. Claims on bounties are in tab {tab_bounty}, chapter {ch_bounty}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_UNSOLVED_4_HEAD = "FILED AWAY"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_UNSOLVED_4 = "Entries with only suspicions or attacks, not by hand, go to {filed} at login after 30 play days without news; it keeps at most 200, the oldest go. {restore} brings one back for good; right-click, {keep}, holds it back before."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_ALARM_TITLE = "Alarm"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_ALARM_1_HEAD = "WHEN"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_ALARM_1 = "A killer of your book in sight as nameplate, target, focus, under the mouse or as your group's target sets off the alarm, with a red flash at the screen edge. Suspects only when switched on."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_ALARM_2_HEAD = "CLICK"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_ALARM_2 = "A click targets him (in combat only after the fight), a right click closes it."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_ALARM_3_HEAD = "OTHERS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_ALARM_3 = "Guild and friends' killers, hit list targets and players with a bounty of others ring too, each with its own title. A player of a feud guild gives only a soft sound and a chat line."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_ALARM_4_HEAD = "SETTINGS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_ALARM_4 = "{rules}, {sheet_alert}: sound, volume, cooldown, threshold, size, {test}, {move}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_ALARM_5_HEAD = "QUIET"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_ALARM_5 = "Instances stay silent by themselves. Otherwise /dn quiet switches the alarm off and on."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_ALARM_6_HEAD = "MARK"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_ALARM_6 = "A mark over nameplates: red pin with \"you : them\" if wanted, grey for attacks only, crosshair for the hit list; off and size: {rules}, {sheet_record}. Open world only, while the game shows enemy nameplates."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_GRUDGE_TITLE = "Grudge and call for help"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_GRUDGE_1_HEAD = "ATTACKED"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_GRUDGE_1 = "Attacked without dying: a small notice on the right names the attackers. Tick: into the book as {role_attack}. Cross or letting it run out: not entered."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_GRUDGE_2_HEAD = "HANDLING"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_GRUDGE_2 = "The mouse over it holds the time, dragging moves it, a right click closes it. Open world only; battlegrounds, arenas, time and size: {rules}, {sheet_record}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_GRUDGE_3_HEAD = "CALL"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_GRUDGE_3 = "{call} on the notice or a key sends your place and the attacker to guild, group and friends with the book, even in combat. Not in instances, once per 30 seconds."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_GRUDGE_4_HEAD = "RECEIVED"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_GRUDGE_4 = "With the alarm on, a call to you brings its sound and a slip at the top. A click on the slip opens the map at a pulsing red pin."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_GRUDGE_5_HEAD = "CHAT LINKS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_GRUDGE_5 = "In a guild and out of combat, a sent call's chat line carries {gchat}: a click posts your place in guild chat, readable without the book. Received calls and sightings carry {map_link}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_LOG_TITLE = "{log}"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_LOG_1_HEAD = "VIEWS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_LOG_1 = "Every death of yours, newest first: the view {deaths} at the top right. At the bottom left: {f_players}, {f_all} (a sign for each kind of death) and {f_causes}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_LOG_2_HEAD = "FILE"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_LOG_2 = "A click opens the death's file: killer, helpers, how it happened, the place as a link to the map. A click on the killer opens his poster. A death with an open case leads to {unsolved}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_LOG_3_HEAD = "CAUSES"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_LOG_3 = "{f_causes} ranks creatures and the world by your deaths; from three deaths the first wears {nemesis}. They never ring the alarm and are never shared; the switch for them stands in the foot of such a file."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_LOG_4_HEAD = "AWARDS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_LOG_4 = "Falls, drowning or the same creature again and again earn awards for dying on your file in {record}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_MAP_TITLE = "Map and crime scenes"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_MAP_1_HEAD = "PINS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_MAP_1 = "A red pin with a skull: here you died. Black with crossed blades: here you took one down. Light with a shield or a heart: a guildmate or friend died here."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_MAP_2_HEAD = "MORE PINS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_MAP_2 = "A call for help is a red diamond, a sighting an amber eye. Places close together are one pin with a number."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_MAP_3_HEAD = "CLICK"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_MAP_3 = "A pin's tooltip says who, whom, when and where; a click opens the book there. In the book every place with a small pin opens the map there."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_MAP_4_HEAD = "FILTER"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_MAP_4 = "The small book at the map's bottom left filters: period, open debts only, own, guild, friends. Off: {rules}, {sheet_book}, {opt_scene}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_MAP_5_HEAD = "SIGHTINGS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_MAP_5 = "A killer of yours, your guild's or friends' in your sight sends his place to them; their sightings reach you as a quiet chat line and an eye on the map."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_GUILD_TITLE = "Guild and friends"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_GUILD_1_HEAD = "SHARED"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_GUILD_1 = "Guildmates and friends from your friend list who have Revenge Book too silently get your confirmed deaths and their spot, entries by hand (both with a switch of their own), hit list calls and bounties. Never: notes, suspicions, assists, attacks, copied or imported entries."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_GUILD_2_HEAD = "TAB"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_GUILD_2 = "Tab {guild} shows what befalls them, by {by_killer} or {by_mate}. Their killers stay out of your book until you copy them."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_GUILD_3_HEAD = "CHRONICLE"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_GUILD_3 = "{chron_view} or the red ribbon on the fold opens the {chron_guild}: what happened, {holders}, {avengers}, {card}. A red dot on the tab means news."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_GUILD_4_HEAD = "SOURCE"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_GUILD_4 = "If your guild and friends have the book, {src_all} · {src_guild} · {src_friends} at the bottom left picks whose book you see; {sync} (/dn sync) asks at once. On the poster {take} copies one killer, {take_all} all shown after a preview; sorting offers {only_new}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_HUNT_TITLE = "Hit list"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_HUNT_1_HEAD = "CALL"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_HUNT_1 = "{release} on the poster or by right click puts a killer on the hit list for guild, friends or both, with a short reason; /dn hunt Name for both, without one. Whoever there has the book sees it and gets the alarm."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_HUNT_2_HEAD = "VIEW"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_HUNT_2 = "In tab {guild}, {hunt} is always there, the first view once there is a call. When someone with the book downs the target by his own killing blow, all see it."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_HUNT_3_HEAD = "YOURS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_HUNT_3 = "Each calls off only his own call: {calloff}. {hide} takes a target out of your alarm. Calls and bounties last forever or 30, 90, 180 days ({rules}, {sheet_guild}, {more})."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_HUNT_4_HEAD = "AVENGED"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_HUNT_4 = "When a guildmate or friend with the book takes down one of your killers, a chat line comes with a short sound; poster and row count how often he was taken down for others."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_BOUNTY_TITLE = "Bounty"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_BOUNTY_1_HEAD = "TAB"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_BOUNTY_1 = "{posted}: standing bounties; {cashed}: the last 50 cashed. A red tab: a claim on yours waits."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_BOUNTY_2_HEAD = "POST"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_BOUNTY_2 = "{post_new}: a name and 1 to 99999 gold; 0 takes it back. A name in no book goes into yours."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_BOUNTY_3_HEAD = "TWO WORDS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_BOUNTY_3 = "{book_value} is the book's estimate, never claimable; {bounty} is posted gold."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_BOUNTY_4_HEAD = "SHEET"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_BOUNTY_4 = "A target's sheet names the posters; {own_book} adds him for the alarm. It expires like a call ({ch_hunt})."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_BOUNTY_5_HEAD = "CASHED"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_BOUNTY_5 = "Your killing blow on someone's bounty brings {payday}, naming helpers with the book. You and the poster find it under {claims} for 30 days."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_BOUNTY_6_HEAD = "PAID"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_BOUNTY_6 = "The poster picks {paid}, {decline} or {reopen}; {paid} takes his bounty back. {earned_remove} clears settled ones; no gold moves."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_BOUNTY_7_HEAD = "GUILD CHAT"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_BOUNTY_7 = "{bounty_chat} is off at first and unsure; {payday_say} is the sure way, not in combat or instances."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_RECORD_TITLE = "{record}"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_RECORD_1_HEAD = "KILLS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_RECORD_1 = "Your killing blows on players and group kills you took part in, outside instances; only your rank is shared. A killing blow of yours on someone guild or friends hunt reaches them as avenged or taken down."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_RECORD_2_HEAD = "SCORE"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_RECORD_2 = "List and poster show \"you : them\": {state_open}, {state_even} or {state_ahead}. Rank 1 is always an open case."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_RECORD_3_HEAD = "RANK"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_RECORD_3 = "Kills earn points on four paths ({path_r}, {path_e}, {path_j}, {path_s}) for rank and needle; your file says what each pays for. Ten ranks are dots; above rank 10, every 250 points cut a notch. Plus {awards} and bests."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_RECORD_4_HEAD = "TAB"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_RECORD_4 = "Tab {record}: {victims_view} with your file, {log_head}, a sheet per victim; {ranking}: guild and friends sharing their rank. The minimap button names your rank."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_RECORD_5_HEAD = "SWITCHES"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_RECORD_5 = "{rules}, {sheet_record}: keep it or not, the chat line after kills, a quiet victim alarm, {settled}. {share_rank}: {sheet_guild}."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_POST_TITLE = "Post and back up"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_POST_1_HEAD = "POST"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_POST_1 = "{show} at the top right of a poster or in the menu opens a window: the line as it goes out and the channels that work now. One click sends it, at most every 10 seconds, never in combat."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_POST_2_HEAD = "TABS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_POST_2 = "{t_week} sums up your week, {t_discord} gives lines to copy. Never posted: notes, suspicions, attacks, names of guildmates or friends."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_POST_3_HEAD = "LINK"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_POST_3 = "With the book, the name in such a line is a link to a poster of him."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_POST_4_HEAD = "BACK UP"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_POST_4 = "{rules}, {sheet_book}: {export} gives your book as text, to keep or for players with the book outside your guild and friend list. Only {import} reads it; it merges and overwrites nothing."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_POST_5_HEAD = "RECOMMEND"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_POST_5 = "{recommend} in the {chron_guild}, view {holders}, writes one line about the book into the guild chat, at most every 30 minutes."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_RULES_TITLE = "{rules}"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_RULES_1_HEAD = "OPEN"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_RULES_1 = "The gear at the top, or Esc > Options > AddOns > Revenge Book."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_RULES_2_HEAD = "SHEETS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_RULES_2 = "{sheet_book}: tooltip line, minimap button, filing, {size}, {language} and {cover}, back up, map. {sheet_alert}: everything about the alarm."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_RULES_3_HEAD = "MORE SHEETS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_RULES_3 = "{sheet_guild}: sharing (rank too), receiving, warning; {show} on {payback} and rare things on {more}. {sheet_record}: rap sheet, victim alarm, {grudge_sec}, the mark over nameplates."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_RULES_4_HEAD = "COVERS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_RULES_4 = "Covers: {theme_1}, {theme_2}, {theme_3}, {theme_4}. They change colours and pictures, some also words, fonts and the look of the tabs, never the buttons. Language and cover count after a reload; /dn start asks the questions of the first start again."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_RULES_5_HEAD = "EMPTYING"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_RULES_5 = "{guild_clear} and {friends_clear} behind {more} empty that book on your computer after asking, with the calls and bounties of others; yours stay. {record_clear} on {sheet_record} empties victims and latest kills; rank, points and awards stay."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_LIMITS_TITLE = "Limits and commands"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_LIMITS_1_HEAD = "THE GAME"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_LIMITS_1 = "Addons get no combat log here: the book sees players only as nameplate, target, focus, under the mouse or as your group's target; no stealthed ones, no distance."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_LIMITS_2_HEAD = "TOGETHER"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_LIMITS_2 = "Sharing, hit list, bounties and calls for help only reach players who have Revenge Book too."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_LIMITS_3_HEAD = "COMMANDS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_LIMITS_3 = "/dn opens the book, /dn help lists the commands, /dn move places the alarm and the notices."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_LIMITS_4_HEAD = "KEYS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_LIMITS_4 = "Esc > Options > Key Bindings > Revenge Book: {k_toggle}, {k_add}, {k_hunt}, {k_alarm}, {k_help}. None is set at first."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.MANUAL_LIMITS_5_HEAD = "NAMES"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_LIMITS_5 = "A friend listed without a surname: if two players show up with his first name, the book takes nothing from either. Right-click in {by_mate} (tab {guild}) picks the right one; {tie_loose} undoes it."  -- manual paragraph, 232 px wide, wraps; at most three sentences
L.CHAT_NEWS_171 = "New in 1.7.1: the \"?\" button in the book ({help}) now explains everything the book can do, chapter by chapter."  -- chat, once per account after the update to 1.7.1; {help} = HEAD_HELP (the manual's head)
-- 1.8.0 cover
L.THEME_PARCHMENT = "The Old Parchment"  -- 1.8.0: name of the fourth cover "parchment" (an old book of parchment: worn dark leather, aged parchment, sepia ink, a wax seal); first-start tile, House Rules row "Cover", /dn theme, manual
L.CHAT_NEWS_180 = "New in 1.8.0: a fourth cover, {theme}, to pick in {rules} > {sheet} > {row} or with /dn theme."  -- chat, once per account after the update to 1.8.0, one sentence; {theme} = THEME_PARCHMENT, {rules} = HEAD_RULES, {sheet} = SHEET_BOOK, {row} = SET_THEME (the words of the surface)
-- 1.9.0 bounty
L.TAB_BOUNTY = "Bounties"  -- [max 16] tab 4: every bounty that stands, claims, cashed bounties (a number may follow)
L.VIEW_POSTED = "Posted"  -- [max 14] word switch at the top right of the tab Bounties: every bounty that stands (same verb as ACT_BOUNTY)
L.VIEW_CASHED = "Cashed"  -- [max 14] word switch at the top right of the tab Bounties: bounties somebody cashed in (also the head of its sheet)
L.ACT_POST_BOUNTY = "Post a bounty"  -- [max 24] button at the top left of the tab Bounties, head of its sheet, button on a target's sheet
L.ACT_TO_OWN_BOOK = "Into my book"  -- [max 30] button on a target's sheet: puts the target into your own book (then the alarm knows him)
L.BU_CHANGE = "Change yours"  -- [max 24] button on a target's sheet: change the amount of your own bounty
L.BU_TAKEBACK = "Take yours back"  -- [max 24] button on a target's sheet: take your own bounty back
L.BU_YOU = "you"  -- who posted it, when it is you ("from you", "you 50g")
L.BU_FROM = "from {names}"  -- row and notice: who posted; {names} = first name or NAMES_PLUS
L.BU_FROM_YOU = "from you"  -- the same when you posted it yourself; with more posters it stands in NAMES_PLUS
L.BU_MARK_MINE = "yours"  -- [max 10] small word at the right of a row: one of these bounties is yours
L.BU_MARK_EARNED = "earned"  -- [max 10] small word at the right of a row in Cashed: your killing blow
L.BU_MARK_OWED = "yours"  -- [max 10] small word at the right of a row in Cashed: your bounty was cashed
L.BU_MARK_WITH = "with you"  -- [max 10] small word at the right of a row in Cashed: you took part
L.BU_ROW_BY = "killing blow {name}"  -- under a row in Cashed: who made the killing blow
L.BU_ROW_MINE = "your killing blow"  -- under a row in Cashed: your own killing blow
L.BU_BALANCE = "You: {count} cashed, {gold}"  -- [max 50] line at the bottom left of Cashed: your own killing blows on bounties (fixer D8: without the payments, they follow in BU_BALANCE_PAID)
L.BU_BALANCE_PAID = "{paid} paid out to you, {gold}"  -- [max 30] second part of that line after " · ", only when a poster paid you: how many of your claims were paid out to you and how much gold (fixer D8: "1 paid" did not say who paid whom)
L.BU_POSTER_LINE = "{name}: {gold}"  -- a line of a sheet: who posted how much
L.BU_TARGET = "On {name}"  -- a line of the sheet of a cashed bounty: the target
L.BU_WITH = "With {names}"  -- line on the notice and on sheets: who of the group took part (with the book, proved)
L.BU_CASHED_BY = "{name} cashed it"  -- big line of the sheet of a cashed bounty; {name} = first name or BU_YOU
L.BU_POINTS = "Rap sheet: {points}"  -- line on the notice "Bounty cashed": the points of the kill (rap sheet on)
L.BU_NOTE_PAYS = "The book pays nothing and checks no gold: you settle it among yourselves."  -- small print on a sheet and on "Post a bounty"
L.BU_NOTE_ALARM = "Take him into your own book, and the alarm warns you of him."  -- small print on the sheet of a target not in your own book
L.BU_NOTE_EARNED = "Your killing blow. The poster decides under Claims; the gold comes by trade or mail."  -- small print, cashed sheet
L.BU_NOTE_OWED = "Your bounty. Under Claims you mark it paid or decline it."  -- small print, cashed sheet
L.BU_NOTE_WITH = "You took part. The claim stays with the killing blow; the poster sees who was there."  -- small print, cashed sheet
L.BU_NOTE_HEARD = "Heard from guild or friends."  -- small print, cashed sheet
L.BU_POST_NAME = "Name"  -- label over the name field of "Post a bounty" (letter-spaced)
L.BU_POST_GOLD = "Gold"  -- label over the gold field of "Post a bounty" (letter-spaced)
L.BU_POST_UNIT = "gold, 1 to 99999"  -- next to the gold field
L.BU_POST_GO = "Post"  -- [max 14] button of the sheet "Post a bounty"
L.BU_POST_NEW = "{name} is in no book yet: he goes into yours, by hand."  -- hint on "Post a bounty" for a name in no book
L.BU_SEES_NONE = "Nobody will see it: no guildmate and no friend with Revenge Book heard yet."  -- who sees a bounty
L.BU_SEES_GUILD = "{guild} {guild|guildmate|guildmates} with Revenge Book will see it."  -- who sees a bounty
L.BU_SEES_FRIENDS = "{friends} {friends|friend|friends} with Revenge Book will see it."  -- who sees a bounty
L.BU_SEES_BOTH = "{guild} {guild|guildmate|guildmates} and {friends} {friends|friend|friends} with Revenge Book will see it."  -- who sees a bounty
L.BU_ERR_NAME = "Type a name (no digits)."  -- red line on "Post a bounty"
L.BU_ERR_GOLD = "Whole gold from 1 to 99999."  -- red line on "Post a bounty"
L.BU_ERR_SELF = "Not on your own characters."  -- red line on "Post a bounty"
L.BU_ERR_OURS = "Not on guildmates or friends with Revenge Book."  -- red line on "Post a bounty"
L.BU_ERR_PARDONED = "You pardoned him: no bounty on him."  -- red line on "Post a bounty"
L.BU_ERR_CAP = "At most {count} bounties per character. Take one back first."  -- red line on "Post a bounty"
L.STAMP_PAYDAY = "BOUNTY\nCASHED"  -- [max 20] stamp on the notice "Bounty cashed"
L.BANNER_PAYDAY_KICKER = "Payday"  -- [max 24] kicker of the notice "Bounty cashed" (letter-spaced)
L.ACT_PAYDAY_SAY = "Announce in guild chat"  -- [max 26] button on the notice "Bounty cashed": one line into the guild chat
L.BANNER_WITH = "Bounty assist"  -- [max 24] kicker of the slip for whoever took part in a cashed bounty (letter-spaced)
L.BU_WITH_LINE = "Killing blow {name}, {gold} from {owner}"  -- line of that slip
L.CHAT_BU_WITH = "Bounty taken down with your group: {target}. {line}."  -- chat line for whoever took part
L.CHAT_BU_HEARD = "{name} cashed the bounty on {target}: {gold} from {owner}."  -- quiet chat line for guild and friends (switch of the news)
L.BU_SAY_COMBAT = "Not in combat: the line goes after the fight, with another click."  -- chat after the button on the notice
L.BU_SAY_WAIT = "One line at most every 10 seconds. Click again in a moment."  -- chat after the button on the notice
L.BU_SAY_INSTANCE = "Not in instances."  -- chat after the button on the notice
L.BU_SAY_NOGUILD = "You are in no guild."  -- chat after the button on the notice
L.BU_SAY_SAID = "Already announced in the guild chat."  -- chat after the button on the notice
L.BU_SAY_FAILED = "The guild chat took no line."  -- chat after the button on the notice
L.PAYDAY_GCHAT = "{name} cashed the bounty on {target}: {gold}."  -- the line in the guild chat (plain, everybody reads it)
L.PAYDAY_GCHAT_FROM = "Posted by {names}."  -- added to the guild chat line: posters who are guildmates
L.PAYDAY_GCHAT_WITH = "With {names}."  -- added to the guild chat line: guildmates who took part
L.GLOG_EV_CASHED = "{by} cashed the bounty on {name}: {gold} from {owner}"  -- guild chronicle: a bounty cashed
L.OPT_BOUNTY_CHAT = "Announce cashed bounties in guild chat"  -- [max 44] switch on the House Rules sheet Guild (off by default)
L.OPT_BOUNTY_CHAT_TIP = "Your book writes one line into the guild chat after your killing blow on a bounty. Whether the game takes a line without a click is not sure: the button on the notice is the sure way (not in combat, not in instances)."  -- tooltip of that switch
L.EMPTY_BUPOSTED_HEAD = "No bounty stands."  -- right page, Bounties > Posted without any bounty
L.EMPTY_BUPOSTED_SUB = "Bounties of yours, your guild and friends stand here. Post one with the button at the top left."  -- under it
L.EMPTY_BUCASHED_HEAD = "Nothing cashed yet."  -- right page, Bounties > Cashed without any entry
L.EMPTY_BUCASHED_SUB = "When somebody takes down a target of a bounty, it stands here, with the helpers who have the book."  -- under it
L.CHAT_NEWS_190 = "New in 1.9.0: the tab {tab}. Post bounties there and see who cashed them. {record} now has a {ranking} with guild and friends; whether your rank is in it: {rules} > {sheet}. {unsolved} now sits in {log}."  -- chat, once per account after the update to 1.9.0; {tab} = TAB_BOUNTY
L.BU_POST_HALF = "No surname: the book adds it at the next sighting, the bounty follows."  -- hint on "Post a bounty" for a name without a surname
L.BU_ERR_ZERO = "0 only takes back a bounty of yours; there is none of yours on him."  -- red line on "Post a bounty"
L.BU_NO_BOOK = "In no book: class and level unknown."  -- line under the name on a target's sheet when no book knows him
L.BU_SEEN_LINE = "Last seen: {time} · {zone}"  -- line on a target's sheet; {time} = "8 min ago"
L.BU_SEEN_LINE_NOZONE = "Last seen: {time}"  -- the same without a place
-- 1.9.0 overview
L.REPUTE_NOTCHES = "{count} {count|notch|notches}"  -- [max 16] 1.9.0: notches above rank 10 (every 250 points one), after the rank line of the Rap Sheet: "Rank 10 · Path: Hunt · 3 notches"
L.RECORD_NEXT_NOTCH = "{points} {points|point|points} to the next notch"  -- 1.9.0: line under the bar above rank 10; the word for points as in SORT_POINTS
L.BANNER_NOTCH = "NEW NOTCH"  -- [max 24] 1.9.0: head of the notice for a new notch (as BANNER_RANK)
L.STAMP_PROMOTED = "PROMOTED"  -- [max 16] 1.9.0: stamp on the notice of a new rank
L.STAMP_NOTCH = "NOTCHED"  -- [max 16] 1.9.0: stamp on the notice of a new notch
L.CHAT_RANK = "New rank: {rank} ({line})."  -- 1.9.0: chat line for a new rank (switch Report own kills in chat); {rank} = rank name, {line} = REPUTE_LINE
L.CHAT_RANK_PLAIN = "New rank: {line}."  -- 1.9.0: the same where there are no rank names; {line} = REPUTE_LINE
L.CHAT_NOTCH = "New notch: {rank} ({line})."  -- 1.9.0: chat line for a new notch; {line} = REPUTE_LINE with REPUTE_NOTCHES
L.CHAT_NOTCH_PLAIN = "New notch: {line}."  -- 1.9.0: the same where there are no rank names
L.CHAT_KILL_NEXT = "{line} {points} more to {rank}."  -- 1.9.0: the chat line after an own kill ({line} = CHAT_OWN_KILL) with the way to the next rank; the gap between the sentences belongs to the language
L.CHAT_KILL_NEXT_NOTCH = "{line} {points} more to the next notch."  -- 1.9.0: the same above rank 10
L.RECORD_RANKS = "RANKS"  -- [max 14] 1.9.0: small label over the row of the ten ranks (letter-spaced, like RECORD_AWARDS)
L.RECORD_RANK_N = "Rank {tier}"  -- 1.9.0: a rank by its number (tooltip of the ladder, where no name exists)
L.RECORD_RANK_FROM = "from {points} {points|point|points}"  -- 1.9.0: tooltip of the ladder: the sum a rank begins at
L.RECORD_RANK_GOT = "reached"  -- 1.9.0: tooltip of the ladder: rank reached
L.RECORD_RANK_MISSING = "{points} {points|point|points} to go"  -- 1.9.0: tooltip of the ladder: points still missing
L.RECORD_AWARD_LAST = "latest: {name}"  -- 1.9.0: line under a row of awards: the award given last
L.RECORD_AWARD_HOVER = "Point at an award to see what for."  -- 1.9.0: the same line without any award yet
L.VIEW_CHRONICLE = "Chronicle"  -- [max 13] 1.9.0: fourth view word in Guild & Friends, opens the guild chronicle (like the ribbon)
L.SEARCH_TIP = "Type a name; Enter adds it."  -- 1.9.0: tooltip of the search field of Wanted
L.TIP_STATUS_CLICK = "Click: {chronicle} > {holders}"  -- 1.9.0: last line of the tooltip of the status line in Guild & Friends; {chronicle} = GLOG_HEAD, {holders} = GLOG_VIEW_HOLDERS
-- 1.9.0 overview: seen
L.VIEW_SEEN = "Seen"  -- [max 13] 1.9.0: third view word at the bottom left of Wanted: enemy players seen lately
L.EMPTY_SEEN_HEAD = "Nobody seen lately."  -- 1.9.0: view Seen, empty
L.EMPTY_SEEN_SUB = "Enemy players you had in sight in the last day stand here, newest first."  -- 1.9.0: under it, what will stand here
L.SEEN_WHERE = "You were in: {place}"  -- 1.9.0: sheet of a sighting; {place} = zone and subzone where YOU were when you saw him (not his spot)
L.SEEN_NOTE = "Only in your book, never sent. At most 60, for one day."  -- 1.9.0: sheet of a sighting, small print: kept only here, never sent
L.ACT_SEEN_ADD = "Add to book"  -- [max 19] 1.9.0: button on the sheet of a sighting: enter him by hand (like Enter in the search field)
L.SEEN_CLEAR = "Clear list"  -- [max 16] 1.9.0: word under the list Seen: empty the list
L.RECORD_ACC_E = "kills at your level, payback"  -- 1.9.0: short line of an account on the Rap Sheet's file, after "Honour 156 · "; must stay one line
L.RECORD_ACC_J = "higher levels, hit list, bounties"  -- 1.9.0: short line of an account on the Rap Sheet's file, after "Honour 156 · "; must stay one line
L.RECORD_ACC_S = "killers of guildmates and friends"  -- 1.9.0: short line of an account on the Rap Sheet's file, after "Honour 156 · "; must stay one line
L.RECORD_ACC_R = "kills of greys and greens"  -- 1.9.0: short line of an account on the Rap Sheet's file, after "Honour 156 · "; must stay one line
L.SET_PAGE1 = "« Page 1"  -- [max 12] 1.9.0: the word at the foot of the House Rules sheet Guild while its second page is open (SET_MORE leads there)
L.ACT_TO_OWN_BOOK_ALL = "All in my book …"  -- [max 30] 1.9.0: poster button in Guild & Friends: opens the preview of putting all shown into your own book (ACT_TO_OWN_BOOK)
-- 1.9.0 overview: ranking
L.VIEW_RANKING = "Ranking"  -- [max 13] 1.9.0: view word at the top of the Rap Sheet: the ranking with guild and friends
L.VIEW_VICTIMS = "Victims"  -- [max 13] 1.9.0: view word at the top of the Rap Sheet: the list of your victims (as before)
L.RANKING_PLACE = "Place {place} of {count}"  -- 1.9.0: head row of the ranking (letter-spaced small print)
L.RANKING_SUB = "Guild and friends who share their rank."  -- 1.9.0: under the head row: who stands in the ranking
L.RANKING_EMPTY = "Here stand those in your guild and among your friends who have the book and share their rank. So far only you."  -- 1.9.0: under the head row while nobody else is there
L.RANKING_OFF = "You do not share your rank, so you do not see the others' either. The switch is in House Rules, sheet Guild."  -- 1.9.0 (final fix G7): the ranking while "Share my rank" is off, instead of a place: one sentence why the list is empty and where the switch is (HEAD_RULES and the sheet word of SYNC_GUILD_OFF)
L.RANKING_POINTS = "{points} {points|point|points}"  -- 1.9.0: a row of the ranking: the sum of points
L.OPT_SHARE_RANK = "Share my rank with guild and friends"  -- [max 44] 1.9.0: check box, House Rules, sheet Rap Sheet; on by default
L.OPT_SHARE_RANK_TIP = "Only rank, path and sum of points are shared, no kills and no victims. Off: nothing, and your place goes from the others' lists."  -- 1.9.0: its tooltip: exactly what goes out

-- 1.9.0 unsolved: Unsolved is a view of the Death Log ("Deaths · Unsolved · Filed away" at its top right)
L.VIEW_DEATHS = "Deaths"  -- [max 13] 1.9.0: first view word at the top right of the Death Log: every death (the list of before, with Players · All · Causes at the bottom left)
L.EMPTY_OPEN_SUB = "Deaths where it is unclear who killed you land here, and suspicions. One click then settles the killer."  -- 1.9.0: Death Log, view Unsolved, empty: under EMPTY_OPEN_HEAD, two sentences: what lands here and what you do then

-- 1.10.0 debts
L.STAMP_DUE = "BOUNTY\nDUE"  -- [max 20] stamp on the notice 'Bounty due' (the poster owes the gold now)
L.STAMP_PAIDOUT = "PAID\nOUT"  -- [max 20] stamp on the notice 'Paid out' (the poster paid the shooter)
L.DEBT_DUE_KICKER = "Debt of honour"  -- [max 24] kicker of the notice 'Bounty due' (letter-spaced)
L.DEBT_DUE_LINE = "{name} took down {target}. You owe {name} {gold}."  -- line of the notice 'Bounty due'; {name} = first name of the shooter, {target} = the target, {gold} = '50g'
L.DEBT_DUE_MANY = "Bounties due: {count}. You owe {gold} in all."  -- line of the notice when several claims came at once; {count} = number, {gold} = the sum
L.DEBT_SHOW = "Show debts"  -- [max 20] button on the notice 'Bounty due': opens Bounties > Claims
L.DEBT_PAIDOUT_KICKER = "Paid out"  -- [max 24] kicker of the notice for the shooter when the poster paid (letter-spaced)
L.DEBT_PAIDOUT_LINE = "{name} paid you {gold} for {target}."  -- line of that notice; {name} = first name of the poster, {gold} = '50g', {target} = the target
L.DEBT_PAIDOUT_SHORT = "{name} paid you {gold}."  -- the short form of DEBT_PAIDOUT_LINE without the target (fix O4: before the line would be cut)
L.DEBT_PAIDOUT_MAIL = "It is waiting in your mailbox."  -- small line of that notice when the poster paid by mail
L.DEBT_SETTLED_KICKER = "Debt settled"  -- [max 24] kicker of the small slip for the payer (letter-spaced)
L.DEBT_SETTLED_LINE = "{gold} to {name}."  -- line of that slip; {gold} = '50g', {name} = first name of the shooter
L.DEBT_MARK_SETTLED = "settled"  -- mark of a debt paid a moment ago (row in Claims, for half a minute)
L.DEBT_HOW_MAIL = "by mail"  -- way of a payment, in DEBT_CHAT_BOOKED
L.DEBT_HOW_TRADE = "in a trade"  -- way of a payment, in DEBT_CHAT_BOOKED
L.DEBT_HOW_HAND = "by hand"  -- way of a payment (ticked off by the player)
L.DEBT_CHAT_BOOKED = "Paid {way} and booked: {gold} to {name} for {target}. Wrong? '{button}' opens it again."  -- chat after the book booked a payment by itself; {way} = DEBT_HOW_*, {button} = the button word ACT_REOPEN
L.DEBT_CHAT_LATER = "Guild and friends drop it as soon as {char} is online."  -- added to DEBT_CHAT_BOOKED when the bounty was another own char's: {char} = that char (first name)
L.DEBT_CHAT_HEARD = "{name} paid {shooter} {gold} for {target}."  -- quiet chat line for guild and friends (switch of the news); {name} = the poster, {shooter} = who earned it
L.DEBT_CHAT_HALF = "Gold to {name}: the book books by itself only with the full name. Tick it off with '{button}'."  -- chat: a letter to a first name only; {button} = ACT_PAID
L.DEBT_CHAT_SHORT = "{gold} sent to {name}, {open} are open. Paid in full? Then '{button}'."  -- chat: less gold than the debt; {gold} = sent, {open} = the debt, {button} = ACT_PAID
L.DEBT_CHAT_TRADE = "You owe {name} {gold}."  -- chat when a trade with someone you owe opens
L.DEBT_REMIND = "Open bounty debts: {list}"  -- chat once after the login; {list} = 'Anna 50g, Bert 80g'
L.DEBT_TIP = "You owe: {gold} ({count})"  -- line in the minimap tooltip; {gold} = the sum, {count} = number of debts
L.DEBT_RECORD = "Debts of honour: {count} paid out, {gold} · open: {open}"  -- line on your file (rap sheet); {count} = bounties you paid out, {gold} = their sum, {open} = still open
L.DEBT_MORALE_PAID = "pays reliably: {count} paid out"  -- small note next to a poster on the sheet of a target; {count} = payments this book heard of
L.DEBT_BALANCE_OUT = "you paid out {count}, {gold}"  -- third part of the line at the bottom left of Cashed: what you paid out yourself
L.DEBT_HEAD_OWE = "You owe {people} {people|player|players} {gold} in all"  -- under the head 'You owe' in Claims: one sentence; {gold} = the sum, {people} = how many players (plural form)
L.DEBT_HEAD_OWED = "{people} {people|player owes|players owe} you {gold} in all"  -- under the head 'Owed to you': one sentence; {people} = how many players (plural form)
L.DEBT_SHEET_HOW = "Send {name} {gold} by mail or hand it over in a trade. The book sees the payment and tells {name}."  -- small print on an open debt's sheet: what to do now
L.DEBT_PREPARE = "Prepare a letter"  -- [max 20] button on an open debt's sheet while the mailbox is open: fills in name, subject and gold (you send it yourself)
L.DEBT_MAIL_HEAD = "Pay a bounty"  -- [max 24] head of the small bar next to the mail window
L.DEBT_MAIL_BUTTON = "{name} · {gold}"  -- button in that bar: one open debt
L.DEBT_MAIL_SUBJECT = "Bounty: {target}"  -- subject of the letter the book fills in; {target} = the target
L.OPT_DEBT_NOTICE = "Notices for bounty debts"  -- [max 44] switch on the House Rules sheet Guild: Bounty due, Paid out, Debt settled (on by default)
L.OPT_DEBT_REMIND = "Remind me of open debts at login"  -- [max 44] switch on the House Rules sheet Guild: one chat line per day (on by default)
L.MANUAL_BOUNTY_5 = "Your killing blow on a bounty brings {payday}, with helpers; the poster gets a notice what he owes; both find it under {claims}."  -- the chapter Bounty: the notice Bounty due
L.MANUAL_BOUNTY_6 = "The poster picks {paid}, {decline} or {reopen}; mail or trade with the gold books {paid} itself. {earned_remove} clears settled ones."  -- the chapter Bounty: paying by mail or trade is booked
-- 1.10.0 announce
L.AN_ALERT_TITLE_BOUNTY = "BOUNTY {gold}"  -- [max 30] 1.10.0: alarm title of the wanted version: a posted bounty on the one in sight; {gold} = '50g', all of it (others and yours)
L.AN_ALERT_TITLE_HUNT = "OPEN SEASON"  -- [max 30] 1.10.0: alarm title of the wanted version without gold: somebody else put him on the hit list (the word of STAMP_HUNT)
L.AN_ALERT_ONE = "{name} has put {gold} on him"  -- 1.10.0: alarm, own line of the wanted version, never cut; {name} = first name of the one who posted, {gold} = '50g'; a sentence of its own per language, about 40 characters
L.AN_ALERT_MANY = "{names} have put {gold} on him"  -- 1.10.0: the same for several; {names} = 'Anna, Bert +1' (or 'Anna +2' when it does not fit), {gold} = their sum
L.AN_ALERT_YOU = "You have put {gold} on him"  -- 1.10.0: the same when only you posted; {gold} = your bounty
L.AN_ALERT_WITH_YOU = "{text}, you {gold}"  -- 1.10.0: AN_ALERT_ONE or AN_ALERT_MANY ({text}) plus your own bounty ({gold})
L.AN_ALERT_HUNT = "{name} declared open season: {reason}"  -- 1.10.0: own line of the wanted version without gold; {name} = first name of who put him on the hit list ('Anna +1'), {reason} = the free text of the call (never translated)
L.AN_ALERT_HUNT_PLAIN = "{name} declared open season on him"  -- 1.10.0: the same without a reason
L.AN_KICKER_BOUNTY = "Bounty"  -- [max 24] 1.10.0: kicker of the notice when a guildmate or friend posts a bounty (letter-spaced, small, above the gold)
L.AN_KICKER_HUNT = "Open season"  -- [max 24] 1.10.0: kicker of the notice when a guildmate or friend puts somebody on the hit list (the word of STAMP_HUNT)
L.AN_POST = "{name} puts {gold} on {target}"  -- 1.10.0: notice and chat: a new bounty; {name} = first name of who posted, {gold} = '50g', {target} = the player's name
L.AN_RAISE = "{name} raises it to {gold} on {target}"  -- 1.10.0: the same when he raised his bounty; {gold} = the new amount
L.AN_TOTAL = "{text} · now {gold} in all"  -- 1.10.0: AN_POST/AN_RAISE ({text}) when others posted on him too; {gold} = all of it now
L.AN_HUNT = "{name} declares open season on {target}"  -- 1.10.0: notice and chat: a new call on the hit list; {name} = who called, {target} = the player's name (a reason follows after HUNT_LINE_REASON)
L.AN_HUNT_POST = "{name} declares open season on {target} and puts {gold} on him"  -- 1.10.0: one notice for both when the same player put him on the hit list and posted a bounty at once
L.AN_IN_BOOK = "In your book: {tally}"  -- 1.10.0: second line of the notice when the target is in your own book; {tally} = '2× killed' as in the book
L.AN_SUM_BOUNTY = "{count} new {count|bounty|bounties}, {gold} in all"  -- 1.10.0: notice for several at once (logging in, a sync): {count} = new bounties, {gold} = their sum
L.AN_SUM_TOP = "Highest: {gold} on {target} from {name}"  -- 1.10.0: second line of it: the biggest one; {gold}, {target}, {name} = who posted it
L.AN_SUM_HUNT = "{count} new {count|call|calls} for the hunt"  -- 1.10.0: notice for several at once: {count} = new calls on the hit list (alone, or after AN_SUM_BOUNTY)
L.AN_ACT_BID = "Bid too"  -- [max 14] 1.10.0: small button on the notice: post your own bounty on the same target too (opens ACT_POST_BOUNTY with the name filled in)
L.AN_OPT_BOARD = "Show new bounties and hunts as a notice"  -- [max 44] 1.10.0: check box on the House Rules, sheet Alert: the notice for new bounties and hit list calls of guildmates and friends
L.AN_OPT_BOARD_TIP = "When a guildmate or friend posts a bounty or declares open season on somebody, a notice pops up once (never in combat or in an instance; several at once as one). Off: one chat line, under the switch for hit list news. This switch decides the windows, the switch for hit list news the chat lines."  -- 1.10.0: its tooltip: what pops up when, never in combat or instances, off = one chat line
L.MANUAL_START_5 = "Notices come by themselves: a guildmate's or friend's death, hit list and bounty news, {banner_rank}, {banner_award}, and {banner_claim} when someone earned your bounty; after your kills, a chat line. Switches: {rules}, {sheet_guild}, {more}, {sheet_record}."  -- 1.10.0 announce: new bounties among the notices that come by themselves
L.NEWS1100_ANNOUNCE = "New bounties and calls for the hunt from guild and friends pop up once as a notice, and the alarm says in large letters who put how much on a target."  -- 1.10.0 announce: chat, part of the line once per account after the update to 1.10.0 (one sentence, after NEWS1100_HEAD)
-- 1.10.0 input
L.POSTER_WORD_POST_SHORT = "post"  -- [max 8] the word POSTER_WORD_POST where it does not fit even at 9 pt (a stamp moved the value to the left); may equal it
L.POSTER_WORD_CHANGE_SHORT = "change"  -- [max 8] the same for POSTER_WORD_CHANGE
L.BIND_BOUNTY = "Bounty on my target"  -- key binding (1.10.0): the book on the tab Bounties with the sheet Post a bounty for your hostile target
L.MANUAL_LIMITS_4 = "Esc > Options > Key Bindings > Revenge Book: {k_toggle}, {k_add}, {k_hunt}, {k_alarm}, {k_help}, {k_bounty}. None is set at first."  -- manual paragraph, 232 px wide, wraps; at most three sentences (1.10.0: with the key {k_bounty}, replaces the line above)
L.POSTER_WORD_POST = "post"  -- [max 14] underlined word in handwriting left of the keyword over the value on a poster (BOOK VALUE / BOUNTY): opens the sheet Post a bounty
L.POSTER_WORD_CHANGE = "change"  -- [max 14] the same word when you have a bounty on him already (tooltip: POSTER_BOUNTY_CHANGE)
L.NEWS1100_HEAD = "New in 1.10.0:"  -- chat: the start of the line once per account after the update to 1.10.0 (the sentences NEWS1100_* follow)
L.POSTER_BOUNTY_CHANGE = "Change bounty"  -- [max 24] tooltip of the word POSTER_WORD_CHANGE on a poster: you have a bounty on him already
L.BU_POST_HEAD_ON = "Bounty on {name}"  -- [max 40] head of the sheet Post a bounty with a target set, 320 px, Morpheus 26/22/19/16; {name} = the target's name
L.BU_POST_GO_GOLD = "Post {gold}"  -- [max 22] button of the sheet Post a bounty while gold is typed; {gold} = "50g" (MONEY_GOLD)
L.BU_POST_CHANGE_GOLD = "Change to {gold}"  -- [max 22] the same button when you have a bounty on him already; {gold} = "50g" (MONEY_GOLD)
L.MANUAL_BOUNTY_2 = "{post_new} (top left, or on a poster): name, 1 to 99999 gold, Enter. A name in no book goes into yours."  -- manual paragraph, 232 px wide, wraps; at most three sentences (1.10.0: replaces the line above)
L.NEWS1100_INPUT = "Posting a bounty is easier: on every poster a word next to the value opens the sheet, and typing in the book is no longer cut off."  -- chat, part of the line once per account after the update to 1.10.0 (one sentence)
L.NEWS1100_DEBTS = "Bounty debts: a notice says whom you owe, mail and trade are recognised, and the guild sees who pays."  -- chat, part of the line once per account after the update to 1.10.0 (one sentence)
-- >>> 2.0.0 face
L.MEAN_FRESH = "in sight"  -- meaning of the eye sign (manual, {m_fresh}): he is in sight right now
L.MEAN_REST = "at rest"  -- meaning of the stroke sign (manual, {m_rest}): nothing to do any more (pardoned, declined, does not count)
L.STAND_OPEN_N = "{count} still open"  -- [max 22] mark at the right of a row and line on the poster: he leads by {count} kills, that many are still open; the score '1 : 3' follows
L.STAND_AHEAD_N = "{count} ahead"  -- [max 22] the same when you lead by {count} kills; the score '4 : 3' follows
L.FACE_LIVE = "His real face: he is in sight right now."  -- tooltip of the photo on a poster: it is his real portrait, because he is in sight right now
L.FACE_RACE = "A sketch: only race, sex and class are known."  -- the same: a picture of his race and sex, not of him (a sketch as the police draws it)
L.FACE_CLASS = "No picture: only the class is known."  -- the same: only the class is known, the photo shows the class picture
L.FACE_NONE = "No picture: only the name is known."  -- the same: neither race nor class is known, the photo shows a silhouette
L.EMPTY_STEP_ADD = "Enter a name"  -- [max 24] button on the empty page of Wanted: puts the cursor into the search field to enter a name by hand; after a search without a match it enters the typed name
L.MANUAL_SIGNS_TITLE = "Signs and photos"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_SIGNS_1_HEAD = "SIGNS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_SIGNS_1 = "Every colour has its sign: circle {state_open} (he leads, or gold is owed), tick {state_even} or paid, coin a bounty, eye {m_fresh}, stroke {m_rest}. The bar at a row's right edge is the class colour."  -- manual paragraph, 232 px wide, wraps; at most three sentences: what the five signs and the bar mean
L.MANUAL_SIGNS_2_HEAD = "PHOTO"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_SIGNS_2 = "In sight, the poster shows his real face. Otherwise a sketch from race, sex and class if the game has the pictures, else the class or a silhouette. The mouse over the photo says which."  -- manual paragraph, 232 px wide, wraps; at most three sentences: what the photo shows
-- <<< 2.0.0 face
-- 1.11.0 net
L.NP_HEAD = "Channel test"  -- 1.11.0 net: head of the window of /dn probe net (a test for two testers: does a chat channel of our own carry addon messages)
L.NP_INTRO = "Both testers open this window and press the steps from top to bottom, one after the other."  -- 1.11.0 net: first line under the steps: what the two testers do
L.NP_S1 = "Send and receive"  -- 1.11.0 net: button of a step: join the channel, send, get an answer
L.NP_S2 = "By number and by name"  -- 1.11.0 net: button of a step: send to the channel's number and to its name
L.NP_S3 = "Third player"  -- 1.11.0 net: button of a step: the same with a third player who is no guildmate and no friend
L.NP_S4 = "Sender's name"  -- 1.11.0 net: button of a step: is the sender's full name right although the text says another one
L.NP_S5 = "Horde and Alliance"  -- 1.11.0 net: button of a step: do Horde and Alliance hear each other
L.NP_S6 = "Numbers of /1 and /2"  -- 1.11.0 net: button of a step: do /1 and /2 keep their numbers after joining
L.NP_S7 = "Combat, instance, reload, zone"  -- 1.11.0 net: button of a step: sending in combat, in an instance, after /reload, after a zone change
L.NP_S8 = "Measure the throttle"  -- 1.11.0 net: button of a step: how many messages the game lets through (30 at most)
L.NP_S9 = "Who owns the channel"  -- 1.11.0 net: button of a step: who owns the channel
L.NP_S10 = "Remember target"  -- 1.11.0 net: button of a step: remember name and GUID of the targeted enemy
L.NP_S11 = "Again tomorrow"  -- 1.11.0 net: button of a step: step 1 again on the next day
L.NP_S12 = "YELL (measurement only)"  -- 1.11.0 net: button of a step: the same with YELL, only measured
L.NP_H3 = "A third player who is neither guildmate nor friend has this window open and has pressed step 1."  -- 1.11.0 net: what to do for NP_S3
L.NP_H5 = "A tester of the other faction has this window open and has pressed step 1."  -- 1.11.0 net: what to do for NP_S5
L.NP_H7 = "Press it once each: in combat, in a dungeon, after /reload, after a zone change."  -- 1.11.0 net: what to do for NP_S7
L.NP_H9 = "Whoever joined first also presses “{button}”."  -- 1.11.0 net: what to do for NP_S9; {button} = NP_PASS
L.NP_H10 = "Both target the same enemy player and press it, one after the other."  -- 1.11.0 net: what to do for NP_S10
L.NP_H11 = "Press it on the next day, both again."  -- 1.11.0 net: what to do for NP_S11
L.NP_GO = "works"  -- 1.11.0 net: result of a step: it works
L.NP_NO = "fails"  -- 1.11.0 net: result of a step: it does not work
L.NP_UNCLEAR = "unclear"  -- 1.11.0 net: result of a step: nobody can tell yet
L.NP_TODAY = "Today"  -- 1.11.0 net: head of a column: results of today
L.NP_EARLIER = "Earlier"  -- 1.11.0 net: head of a column: results of an earlier day (before there is one)
L.NP_NEXT = "Next: {step}."  -- 1.11.0 net: {step} = number and name of the next step
L.NP_BUSY = "Running: {step}. Please wait."  -- 1.11.0 net: a step is running; {step} = its number and name
L.NP_CHANNEL = "{name} (/{id})"  -- 1.11.0 net: the channel joined; {name} = its name, {id} = its number in the chat
L.NP_NOCHANNEL = "Not in the channel"  -- 1.11.0 net: no channel joined
L.NP_PASS = "Set password (test)"  -- 1.11.0 net: button: set a password on the channel and take it off again
L.NP_RESULT = "Result"  -- 1.11.0 net: button: show the page with all results
L.NP_BACK = "Steps"  -- 1.11.0 net: button: back to the page with the steps
L.NP_GREEN = "Green: the channel carries. Build the whole plan."  -- 1.11.0 net: suggestion: everything needed works
L.NP_YELLOW = "Yellow: it works in part. The realm list only as a beta, switched off."  -- 1.11.0 net: suggestion: works in part
L.NP_RED = "Red: the channel does not carry. Only guild and friends."  -- 1.11.0 net: suggestion: does not work
L.NP_OPEN = "Open: step 1 has no result yet."  -- 1.11.0 net: suggestion: step 1 has no result yet
L.NP_SUGGEST = "A suggestion only; a human decides."  -- 1.11.0 net: line under the suggestion
L.NP_WHY_NOACK = "No answer: is the second window open?"  -- 1.11.0 net: why a step is unclear
L.NP_WHY_ONEWAY = "The other one is heard but does not answer: one direction only."  -- 1.11.0 net: why a step does not work
L.NP_WHY_FIRST = "There is no result from an earlier day yet."  -- 1.11.0 net: why step 11 is unclear
L.NP_WHY_TARGET = "Target an enemy player first."  -- 1.11.0 net: why step 10 is unclear
L.NP_WHY_STATES = "Still missing: {list}."  -- 1.11.0 net: why step 7 is unclear; {list} = NP_ST_* joined by commas
L.NP_WHY_CODE = "Refused: {code}."  -- 1.11.0 net: why a step does not work; {code} = result code or notice of the game
L.NP_ST_COMBAT = "combat"  -- 1.11.0 net: one of the states of NP_S7: in combat
L.NP_ST_INSTANCE = "instance"  -- 1.11.0 net: one of the states of NP_S7: in a dungeon, raid or battleground
L.NP_ST_RELOAD = "reload"  -- 1.11.0 net: one of the states of NP_S7: after /reload
L.NP_ST_ZONE = "zone change"  -- 1.11.0 net: one of the states of NP_S7: after a change of zone
-- >>> 2.0.0 reach
L.TAB_REACH = "In Reach"  -- [max 16] cover tab, Friz 11 (down to 9 in the band of six), no count
L.REACH_V_WANTED = "Wanted"  -- [max 14] view word at the top right of the tab, Friz 11 (10, 9), shares about 260 px with two more
L.REACH_V_BOUNTY = "Bounties"  -- [max 14] view word at the top right of the tab, Friz 11 (10, 9), shares about 260 px with two more
L.REACH_V_AVENGERS = "Avengers"  -- [max 14] view word at the top right of the tab, Friz 11 (10, 9), shares about 260 px with two more
L.REACH_RULES = "Rules"  -- [max 14] ink button at the top left, 64 to 110 px, Friz 10
L.REACH_ASK = "Are you in?"  -- [max 24] head of a sheet, 304 px, Morpheus 26
L.REACH_PITCH = "Who kills many different players around you? Their victims' books tell yours, and yours writes the list."  -- left page before the answer, handwriting, wraps: what the list is, inviting, no technical words
L.REACH_JOIN = "Join in"  -- [max 20] ink button, 148 px, Friz 10
L.REACH_STAY = "Guild and friends only"  -- [max 28] ink button, 148 px, Friz 10 (9 when longer)
L.REACH_L_SENT = "WHAT IS SENT"  -- [max 30] label, 296 px, letter-spaced, Friz 10
L.REACH_SENT_1 = "When a player kills you: his name, class, level, guild and character number, time and zone, with your level, your guild, your number of kills and whether it was a feud or a crowd."  -- complete list of what is sent when a player kills you; "feud" = you had killed him the day before; also the tooltip of the switch in the House Rules
L.REACH_SENT_2 = "When you or your group takes down a wanted player: who, when and where, with your class and rank."  -- complete list of what is sent after a revenge or as a witness of one
L.REACH_SENT_3 = "With a bounty for all: your name, the target, the gold, who earned it and whether the gold was paid and arrived. Every message also carries your level and your faction."  -- complete list of what is sent around a bounty for all, also without a click (paid, received); level and faction stand in every message
L.REACH_L_NEVER = "WHAT IS NEVER SENT"  -- [max 30] label, 296 px, letter-spaced, Friz 10
L.REACH_NEVER = "Notes, suspicions, entries by hand, your exact spot, duels, battlegrounds, instances."  -- what is never sent
L.REACH_HONEST = "What was sent nobody can take back. It only runs out: after {days} days it no longer counts."  -- {days} = days (14)
L.REACH_OUT = "You are not taking part. Nothing is sent, nothing comes in."  -- after the answer Guild and friends only; two lines at most, 304 px
L.REACH_LEAVE = "Stop taking part"  -- [max 24] ink button at the foot of the page Rules, 148 px, Friz 10 (9 when longer)
L.REACH_LEAVE_SURE = "Really stop?"  -- [max 24] the same button after the first click, while a bounty or gold is open: the second click stops
L.REACH_LEAVE_BOUNTY = "The book takes your bounty back if it can send right now. If not, others still see it for up to {days} {days|day|days}."  -- above that button and on the page afterwards: what becomes of his own bounty for all; true whether the message still goes out or not; {days} = days one stands (7)
L.REACH_LEAVE_DEBT = "You still owe {gold}. It stays under {tab} > {view}."  -- the same places: gold he owes for a bounty for all; {gold} = "50g", {tab} = TAB_BOUNTY, {view} = VIEW_CLAIMS
L.REACH_LEAVE_EARNED = "You are still owed {gold}. You only see that again once you join in."  -- the same places: gold others still owe him; {gold} = "50g"
L.REACH_FROM = "As told by {count} {count|player|players} in your reach, last word {time}."  -- the situation above the list, two lines at most, 316 px; {count} = players heard, {time} = "5 min ago"
L.REACH_ST_WAIT = "Getting connected. This takes a few seconds."  -- situation: joining
L.REACH_ST_START = "The list is being opened."  -- situation: the saved list is being read
L.REACH_ST_ALONE = "Nobody to be heard yet. The list fills as soon as others join in."  -- situation: joined, nobody heard yet
L.REACH_ST_BLOCKED = "Sending does not work right now. The book keeps trying by itself."  -- situation: sending is refused
L.REACH_ST_FULL = "The game has no room left. Leave one of your own chats, the book tries again by itself."  -- situation: the player is in too many chat channels of his own (do not say channel)
L.REACH_ST_MOVED = "The old meeting place was closed. The book has moved, everything goes on."  -- situation: another meeting place is used now
L.REACH_ST_NOSIDE = "Horde or Alliance? The book does not know your character's side yet. /reload asks again."  -- situation: joined, but the client has not said yet whether this character is Horde or Alliance (use the names your players use)
L.REACH_SEES = "Seen by all in your reach"  -- [max 40] label in the foot line, about 160 px, Friz 10 (9 when longer), tooltip
L.REACH_SEES_TIP = "Everybody in your reach who takes part can see this. What you hide, only you know."  -- tooltip of the label REACH_SEES
L.REACH_F_ZONE = "My zone"  -- [max 24] word and menu entry of the filter, 156 px, Friz 11
L.REACH_F_ME = "Killed me"  -- [max 24] word and menu entry of the filter, 156 px, Friz 11
L.REACH_F_BOUNTY = "With a bounty"  -- [max 24] word and menu entry of the filter, 156 px, Friz 11
L.REACH_F_HIDDEN = "Hidden"  -- [max 24] word and menu entry of the filter, 156 px, Friz 11
L.REACH_HIDE = "Hide"  -- [max 14] word on the poster of the tab, 64 to 120 px, Morpheus 13 (11), and menu entry: hides him on this list for the player alone
L.REACH_UNHIDE = "Show again"  -- [max 14] the same word on a hidden player: brings him back
L.REACH_LEVELS = "Level {range}"  -- [max 20] word and menu entry of the levels, 116 px, Friz 11
L.REACH_LEVELS_ALL = "All levels"  -- [max 20] word and menu entry of the levels, 116 px, Friz 11
L.REALM_WHY = "{victims} {victims|victim|victims} from {guilds} {guilds|guild|guilds}, {days} {days|day|days}"  -- why he is on the list, sub line of a row and strip on the poster; the victims stand first
L.REALM_WHY_LOW = "{victims} {victims|victim|victims}, mostly far lower, {days} {days|day|days}"  -- the same when most victims were far below his level; the victims stand first
L.REACH_WHY_SHORT = "{victims} {victims|victim|victims}, {days} {days|day|days}"  -- the short form when a row has no room; the victims stand first
L.REACH_MOST = "Most Wanted"  -- [max 20] head row, poster line, Friz 11
L.STAMP_MOST = "MOST WANTED"  -- [max 20] stamp 140x70 px, two lines
L.REACH_PLACE = "No. {place}"  -- his place on the list
L.REACH_LAST = "Latest deed: {time}"  -- fact line on the poster; {time} = "3 hrs ago"
L.REACH_SERVED = "Paid for it: {times}"  -- fact line on the poster: how often others took revenge on him; {times} = "2×"
L.REACH_ZONES = "ZONES"  -- [max 14] label on the poster, letter-spaced
L.EMPTY_REACH_HEAD = "Nobody has enough independent victims yet."  -- empty page, large
L.EMPTY_REACH_SUB = "Quiet around here. Enjoy it."  -- under it, small
L.EMPTY_REACH_HID_HEAD = "You have hidden everybody."  -- empty page, large: everybody on the list is hidden by the player himself
L.REACH_SHOW_HIDDEN = "Show the hidden"  -- [max 24] ink button on that page: shows the hidden players
L.EMPTY_REACH_SOON_HEAD = "This page is still to come."  -- a view that is not built yet
L.REACH_RULE_1 = "Only who killed many different players gets on the list: {victims} {victims|victim|victims} from {guilds} {guilds|guild|guilds} on {days} {days|day|days}."  -- page Rules, one sentence; the numbers come from the code
L.REACH_RULE_2 = "Most Wanted takes {victims} {victims|victim|victims} from {guilds} {guilds|guild|guilds} on {days} {days|day|days}."  -- page Rules
L.REACH_RULE_3 = "Everybody speaks only for himself: who killed me. Nobody can put a name on the list by hand."  -- page Rules
L.REACH_RULE_4 = "All victims without a guild count as one guild."  -- page Rules
L.REACH_RULE_5 = "After {days} {days|day|days} without a new deed the name goes by itself. Each witnessed revenge moves it down the list."  -- page Rules
L.REACH_RULE_6 = "Your game works out the list itself. With others it can look a little different."  -- page Rules
L.REACH_RULE_7 = "\"{hide}\" works only for you. Nobody hears of it."  -- page Rules; {hide} = the word REACH_HIDE
L.OPT_REACH = "Take part in your reach"  -- [max 44] check box label on the House Rules, 300 px, Friz 11
L.MANUAL_REACH_TITLE = "In your reach"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_REACH_1_HEAD = "THE LIST"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_REACH_1 = "{tab_reach} shows who kills many different players around you. Each book tells only who killed its owner, your game works out the list. Exact numbers: {reach_rules}."  -- manual paragraph, 232 px wide, wraps; at most three sentences: what the list is
L.MANUAL_REACH_2_HEAD = "JOINING IN"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_REACH_2 = "Without your {reach_join} nothing is sent and nothing is heard. You can stop at any time, under {reach_rules} or {rules} > {sheet_guild}."  -- manual paragraph, 232 px wide, wraps; at most three sentences: how to take part and to stop
L.MANUAL_REACH_3_HEAD = "WHAT IS SENT"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_REACH_3 = "Sent are your deaths by players and revenge on the wanted, with name, class, level, guild, time and zone. Never notes, suspicions or your exact spot. What was sent cannot be taken back, it only runs out."  -- manual paragraph, 232 px wide, wraps; at most three sentences: what is sent
L.MANUAL_REACH_4_HEAD = "THE POSTER"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_REACH_4 = "A click on a row opens his poster, a skull marks the worst. Filter and levels stand below the list. {reach_hide} takes a name off your list, the filter brings it back."  -- manual paragraph, 232 px wide, wraps; at most three sentences: row, poster, filter, hiding
-- <<< 2.0.0 reach
-- >>> 2.0.0 reach avengers
L.AV_BOARD = "Roll of Avengers"  -- [max 20] head of the board, 270 px, Morpheus 22 (19, 16), a word of the covers
L.AV_WEEK = "This week"  -- [max 14] view word under the head, Friz 11 (10, 9)
L.AV_ALL = "All time"  -- [max 14] view word under the head, Friz 11 (10, 9)
L.AV_CATCHES = "{count} {count|catch|catches}"  -- how many wanted players he took down (confirmed)
L.AV_YOU = "You"  -- start of my own line at the foot of the board: "You · Place 3 · 2 catches"
L.AV_YOU_NONE = "no catch yet"  -- the same line without a catch
L.AV_YOU_WAIT = "no confirmed catch yet"  -- the same line without a confirmed catch while one of mine still waits for a witness
L.AV_OPEN_N = "{count} without a witness"  -- on that line: kills of mine nobody has confirmed yet
L.AV_OPEN = "Still without a witness: {count}. It counts as soon as somebody from your group who takes part confirms it, or the bounty is paid out."  -- my sheet: what is missing; {count} = such kills. A witness is a group member who saw it and takes part, too
L.AV_HOW = "Take down somebody who stands under {wanted}. If somebody from your group who takes part is there, he is your witness, and you are on the board."  -- my sheet without a catch: how to get on the board; {wanted} = the view word Wanted
L.AV_L_CATCHES = "CATCHES"  -- [max 20] label, 296 px, letter-spaced, Friz 10
L.AV_GONE = "no longer wanted"  -- in the place of the target's name once he is off the list
L.AV_WITNESS = "{count} {count|witness|witnesses}"  -- at a catch: how many witnesses
L.AV_PAID = "bounty paid out"  -- at a catch: the bounty was paid out
L.AV_NOWITNESS = "no witness yet"  -- at a catch of mine: not confirmed yet
L.AV_OLDER = "And {count} older."  -- under the catches: more that are too old to be listed
L.AV_B_FIRST = "First of the week"  -- [max 24] badge, 130 px, Friz 10 (9 when longer), tooltip
L.AV_B_FIRST_TIP = "The first confirmed catch in your reach since Monday."  -- tooltip of that badge
L.AV_B_MOST = "Took a Most Wanted"  -- [max 24] badge, 130 px, Friz 10 (9 when longer), tooltip
L.AV_B_MOST_TIP = "Took down somebody who was Most Wanted at the time."  -- tooltip of that badge
L.AV_B_PAID = "Cashed a bounty"  -- [max 24] badge, 130 px, Friz 10 (9 when longer), tooltip
L.AV_B_PAID_TIP = "Was paid a bounty for a catch."  -- tooltip of that badge
L.AV_B_THREE = "Three different targets"  -- [max 24] badge, 130 px, Friz 10 (9 when longer), tooltip
L.AV_B_THREE_TIP = "Took down three different wanted players."  -- tooltip of that badge
L.AV_B_COUNT = "{count} catches reached"  -- [max 24] badge, 130 px, Friz 10 (9 when longer), tooltip
L.AV_B_COUNT_TIP = "At least {count} confirmed catches."  -- tooltip of that badge; {count} = 10, 25 or 50
L.AV_THANK = "Thank"  -- [max 14] ink button at a catch, 76 px, Friz 10 (9 when longer)
L.AV_THANKED = "Thanked"  -- [max 18] word in the place of the button, 100 px, Friz 10 (9 when longer)
L.AV_THANK_TIP = "This catch avenged you, too. Only the avenger sees your thanks."  -- tooltip of the button: he caught somebody who had killed me
L.AV_THANK_FAIL = "That did not work just now. Try again in a moment."  -- under the catch when sending did not work
L.AV_GOT = "{name} thanks you"  -- quiet line at my own catch
L.AV_GOT_MORE = "{name} and {count} more thank you"  -- the same for several: {name} and {count} more
L.STAMP_CATCH = "CONFIRMED"  -- [max 20] stamp on the notice, text area 96 px, two lines
L.AV_BANNER_LINE = "Your catch is confirmed. It is on the board."  -- line of the notice after my own confirmed catch
L.EMPTY_AVENGERS_HEAD = "No confirmed catch this week yet."  -- empty page, this week
L.EMPTY_AVENGERS_SUB = "The wanted ones are right next door."  -- under it; the button below leads to Wanted
L.EMPTY_AVENGERSALL_HEAD = "No confirmed catch yet."  -- empty page, all time
L.MANUAL_REACH_5_HEAD = "THE BOARD"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_REACH_5 = "{reach_avengers} shows who took down wanted players. Only what a witness or a paid bounty confirms counts. If a catch avenged you, too, say thanks with {av_thank}."  -- manual paragraph, at most three sentences: what counts, thanks; {av_thank} = the button AV_THANK
-- <<< 2.0.0 reach avengers
-- >>> 2.0.0 reach bounty
L.REACHB_POST = "Post a bounty"  -- [max 20] second button on the poster of a Most Wanted, about 100 px, Friz 10 (9): opens the sheet for a bounty everybody in reach sees
L.REACHB_ONLY_MOST = "A bounty for all is only for a Most Wanted."  -- line on the poster of anybody else, 312 px, Friz 10 (9), and reason on the sheet: why there is no such button
L.REACHB_PROMISE = "You promise {gold} to the first who kills him. The book does not pay for you."  -- sheet "Bounty on X", handwriting, four lines at most: the promise before posting; {gold} = "50g"
L.REACHB_SEEN = "All in your reach see your name, the target and the gold. It stands {days} {days|day|days}; you can raise it, not lower it."  -- small print there and on the sheet of an own bounty: who sees it, how long it stands; {days} = days (7)
L.REACHB_FREE = "gold, at most {max}"  -- right of the gold field, 170 px, two lines at most; {max} = the most he may promise now
L.REACHB_MAX = "You have no more gold free right now."  -- red line: he typed more than he has free, the field took the most possible
L.REACHB_ERR_OFF = "You have to take part for that. Press \"Join in\"."  -- why no bounty can be posted, and what to do: he does not take part
L.REACHB_ERR_NAME = "His full name is not known yet. Take him into your target once."  -- the same: only half of the target's name is known
L.REACHB_ERR_ME = "Your own name is not loaded yet. Try again in a moment."  -- the same: the game has not told the own name yet
L.REACHB_ERR_GOLD = "Enter whole gold, from 1 to {max}."  -- red line under an empty field; {max} = the most possible now
L.REACHB_ERR_LOWER = "You have already posted {gold} here. You can only raise it. To lower it, take it back first."  -- red line: his bounty stands already with more; {gold} = its amount
L.REACHB_ERR_CAP = "You have already posted {count} bounties. Take one back first."  -- the same: too many own bounties; {count} = how many he may have (3)
L.REACHB_ERR_MONEY = "Your gold does not cover all your bounties together. Take one back or fetch gold."  -- the same: his gold does not cover all his bounties together
L.REACHB_ERR_NOGOLD = "You have no gold free right now."  -- the same without another own bounty: no gold at all, or all of it is in this one bounty
L.REACHB_ERR_DEBT = "You have owed somebody gold for more than {days} {days|day|days}. Pay first, then you can post again."  -- the same: he owes somebody gold for too long; {days} = days (7)
L.REACHB_MINE = "Your bounties"  -- [max 24] head row in the list over the own bounties, and button that leads there
L.REACHB_TAG = "in your reach"  -- label, lower case, in a sub line: this debt or sum belongs to the tab "in reach"
L.REACHB_LEFT = "{days} {days|day|days} left"  -- time left of a bounty; {days} = whole days
L.REACHB_LEFT_TODAY = "ends within a day"  -- the same with less than a day left
L.REACHB_M_PAID = "pays reliably"  -- how a poster pays, after his name: shooters confirmed payments
L.REACHB_M_NONE = "no confirmed payment yet"  -- the same: nobody has confirmed a payment yet (neutral, no blame)
L.REACHB_M_UNPAID = "several payments open"  -- the same: three or more shooters got no gold yet
L.REACHB_M_OPEN = "still owes you gold"  -- the same: he still owes the reader
L.REACHB_LATER = "came later"  -- [max 16] mark of a claim: somebody else was first
L.REACHB_REPORTED = "reported as paid"  -- [max 26] mark: the poster says he paid, the shooter has not confirmed it
L.REACHB_EV_WHO = "Avenger: {name}, level {level}"  -- sheet of a claim: who claims it; {name} = full name, {level} = his level
L.REACHB_EV_WITNESS = "Witnessed by {names}"  -- sheet of a claim: who else saw the kill
L.REACHB_EV_ALONE = "Nobody else has witnessed it. When in doubt, ask him."  -- sheet of a claim: nobody else saw the kill
L.REACHB_EV_RIVALS = "More claims on this bounty: {count}. The first kill wins, in a dispute you decide."  -- sheet of a claim: more claims on the same bounty; {count} = how many
L.REACHB_EV_AGAIN = "He has been paid for this target before."  -- sheet of a claim: he was paid for this target before
L.REACHB_EV_GOT = "He says he has the gold."  -- sheet of a claim: the shooter says he has the gold
L.REACHB_EV_NOT = "He says no gold came."  -- sheet of a claim: the shooter says no gold came
L.REACHB_LATER_NOTE = "{name} was first. If you decline that claim, this one moves up."  -- sheet of a claim that stands behind an earlier one; {name} = who was first
L.REACHB_PAID_NOTE = "Waiting for {name}: it only counts as paid once he confirms it."  -- sheet of a claim marked paid, not confirmed yet; {name} = the shooter
L.REACHB_DONE_NOTE = "{name} has confirmed the gold."  -- sheet of a claim, confirmed; {name} = the shooter
L.REACHB_HOW = "HOW TO PAY"  -- [max 30] label over the three buttons, capitals, letter-spaced, Friz 10
L.REACHB_TELL = "Whisper"  -- [max 18] ink button, 96 px, Friz 10 (9): opens the chat line to him, sends nothing
L.REACHB_INVITE = "Invite"  -- [max 18] ink button, 96 px, Friz 10 (9): invites him to the group
L.REACHB_TO_MAIL = "Go to a mailbox: the book fills in the letter there. You send it yourself."  -- answer to the button "Prepare a letter" away from a mailbox
L.REACHB_CANT = "That does not work here right now. Write to {name} yourself."  -- answer when the client does not allow whisper or invitation; {name} = his full name
L.REACHB_INVITED = "{name} is invited to your group."  -- answer after the invitation; {name} = his full name
L.REACHB_GOT = "Received"  -- [max 24] ink button, 148 px, Friz 10 (9): the shooter confirms the gold
L.REACHB_NOT = "Not received"  -- [max 24] ink button, 148 px, Friz 10 (9): the shooter says no gold came
L.REACHB_NOT_EARLY = "\"{button}\" works from {time} on, {days} {days|day|days} after the kill."  -- why that button rests; {button} = REACHB_NOT, {time} = date and time, {days} = days (7)
L.REACHB_NOT_SAID = "Noted. Others only see it once {count} different avengers say the same and the poster has told each of them that he paid. If the gold still comes, press \"{button}\"."  -- after that button; {count} = shooters it takes (3), {button} = REACHB_GOT
L.REACHB_GONE_ASKS = "Your book keeps asking by itself until {days} days after the kill."  -- a kill for which the poster says there is no bounty: my book asks him again now and then; {days} = 14, counted from the kill
L.REACHB_REPORTED_NOTE = "{name} says he paid. Look into your mailbox, then press \"{button}\"."  -- the poster says he paid; {name} = poster, {button} = REACHB_GOT
L.REACHB_GOT_NOTE = "You have the gold. Your confirmation shows all in your reach that {name} pays."  -- after the confirmation; {name} = poster
L.REACHB_OTHER_CHAR = "That only works while you play {char}."  -- this belongs to another own character; {char} = his full name
L.REACHB_OWN_HEAD = "Your bounty"  -- [max 20] head of the sheet of an own bounty, 180 px, Morpheus 26 (16)
L.REACHB_OWN_HIDDEN = "He is no Most Wanted right now. Your bounty goes on, but nobody sees it until he is one again."  -- there: the target is no Most Wanted at the moment
L.REACHB_RAISE = "Raise"  -- [max 24] ink button there, 148 px, Friz 10 (9)
L.STAMP_PAID = "PAID"  -- [max 16] stamp 140x70 px, two lines: the payment is confirmed
L.STAMP_DECLINED = "DECLINED"  -- [max 16] stamp 140x70 px, two lines: the poster declined the claim
L.REACHB_NEWS = "{count} {count|bounty|bounties} in your reach, {gold} in all"  -- notice after the login: {count} = bounties of others, {gold} = their sum
L.EMPTY_REACHB_HEAD = "No bounty in your reach yet."  -- empty page of the view Bounties, large
L.EMPTY_REACHB_SUB = "Post the first one on a Most Wanted."  -- under it, small; the button below leads to the wanted players
L.REACHB_OPEN = "Check and pay"  -- [max 24] ink button, 150 px, Friz 10 (9), on a debt in Bounties > Claims: opens its sheet in the tab "in reach"
L.MANUAL_REACHB_TITLE = "Bounty for all"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_REACHB_1_HEAD = "BOUNTIES"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_REACHB_1 = "{reachb_post} stands on the poster of a Most Wanted. You promise the gold to the first who kills him, the book never pays for you."  -- manual paragraph, 232 px wide, wraps; at most three sentences: posting a bounty for all
L.MANUAL_REACHB_2_HEAD = "PAYING"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_REACHB_2 = "Debts and earnings stand under {reach_bounty}, and only the avenger can confirm a payment."  -- manual paragraph, 232 px wide, wraps; at most three sentences: debts, earnings, who confirms
-- <<< 2.0.0 reach bounty
-- >>> 2.0.0 text
L.CHAT_NEWS_200 = "New in 2.0.0: every colour now has its sign, every row says how things stand between you, and a bounty stands there as a price with a coin. The mouse over the photo says what it is. More under \"?\" > {signs}."  -- the line in the chat after the update, once; {signs} = MANUAL_SIGNS_TITLE. Only what everybody sees: no word about "in reach"
L.REACH_RULE_8 = "Victims below level {level} do not count."  -- page Rules and manual; {level} = level (10) at the deed
L.REACH_RULE_9 = "A name only appears once your book has heard something new about him on at least {days} {days|day|days}. If you are new, you see at once what the others know."  -- page Rules and manual; {days} = days (2) on which this book heard of him
L.REACH_RULE_10 = "A bounty for all only goes on a Most Wanted, at most {count} at a time, for {days} {days|day|days}. The first kill wins."  -- page Rules and manual; {count} = own bounties at a time (3), {days} = how long one stands (7)
L.REACH_RULE_11 = "Points for the board: wanted {points}, Most Wanted {most}. The same target counts once a day, and if it is always the same person who confirms you, the catch counts less."  -- page Rules and manual; {points}, {most} = points of a catch (1 and 2)
L.REACH_RULE_12 = "Whoever owes gold for more than {days} {days|day|days} cannot post a bounty for all. If your gold is missing {unpaid} {unpaid|day|days} after the kill, you can say so. Others only see it once {count} different avengers say the same and the poster has told each of them that he paid."  -- page Rules and manual; {days} = days of owing (7), {unpaid} = days after the kill (7), {count} = shooters (3)
L.MANUAL_REACHR_TITLE = "Who is wanted"  -- [max 24] manual chapter: page head (320 px, Morpheus 26/22/19, one line, tooltip when cut) and a row of the contents (232 px, Morpheus 13, then 11, then two lines, tooltip when cut)
L.MANUAL_REACHR_1_HEAD = "WANTED"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_REACHR_2_HEAD = "WHO COUNTS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_REACHR_3_HEAD = "THE DAYS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_REACHR_4_HEAD = "RUNNING OUT"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_REACHR_5_HEAD = "POINTS"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_REACHB_3_HEAD = "RULES"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
L.MANUAL_REACHB_4_HEAD = "NO GOLD"  -- [max 14] keyword of a manual paragraph, 100 px, Friz: letter-spaced 10, letter-spaced 9, two lines broken only at a gap between words (10, 9), plain one line (10, 9), last cut with a tooltip; never broken inside a word
-- <<< 2.0.0 text
end)
