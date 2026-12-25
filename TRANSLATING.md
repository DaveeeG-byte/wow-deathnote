# Translating Revenge Book (folder DeathNote)

1. You only write your own file `DeathNote/Locales/xxXX.lua`, never code. Start from `enUS.lua`: same keys, same order
   and sections, keep the `[max N]` comments. The head of your file (the `Locale.Wants` check, `Locale.Register`) stays
   exactly as it is.
2. Tone: dry, a little grim, a notebook full of enemies. Address the player informally (the "du", "tu", "ты" form).
   Write natural gamer language, not a word-for-word copy of the English.
3. Never changes: `Revenge Book` (the name, English in every language; endings of your grammar may follow it),
   `WANTED`, all `/dn` commands and their English subcommands (`/dn hunt`, `/dn lang` ...), `/rb`, `DEATHNOTE:1`, class, race and zone names (the game supplies those). The reason for a hit list call is the player's
   free text and is never translated.
4. Placeholders in curly braces (`{name}`, `{count}`, `{time}`, `{text}` ...) are copied unchanged; their order in the
   sentence is up to you. Do not add any, do not drop any. `{text}` is an already finished part of a sentence that you
   append to.
5. Plurals: `{count|form1|form2|...}` stands for the word only, the number itself is written as `{count}`. Use exactly
   as many forms as the head of your file says (German 2, Polish 3, Chinese 1). If it sounds natural, prefer a sentence
   without an inflected word ("Kills: 3").
6. `[max N]` is the maximum length in characters (Chinese, Korean: cells, one character = 2). Tabs and word tabs grow
   with their text, but the limit still applies. Stamps and headings in capitals where the English has them. Better
   short and to the point than cut off.
7. Not allowed: control characters, `|` (except colour codes that are already in the English), empty texts, keys that
   do not exist in the English. `\n` is allowed where the English has it. `TIME_FMT_*` are date formats
   (`%d %m %Y %y %H %M`, plus `%%`): only reorder them; with any other `%` code the test turns red and the game
   falls back to the English format. Save the file as UTF-8 without BOM.
8. Whatever you do not translate, leave out: it then shows in English. Never enter an empty text.
9. Client languages (deDE, enUS, frFR, esES, itIT, ptBR, ruRU, koKR, zhCN, zhTW): fill the `-- TOC-Notes:` line in the
   head with the sentence from `enUS.lua` in your language; it also appears as `## Notes-xxXX` in `DeathNote.toc`.
10. Checking: `luajit tests/test_locales.lua` (hints are fine); at the end `STRICT=1 luajit tests/test_locales.lua` must
    be green for your language; then `luajit tests/ui/sprachen.lua xxXX` (builds the book in your language).

Key terms (German / English, binding for the meaning): Buch / book · Gildenbuch / guild book · Freundesbuch / friends'
book · Täter / killer · Kollege / guildmate · Freund / friend · Gesucht / Wanted · Zu klären / Unsolved · Todesjournal /
Death Log · Gilde & Freunde / Guild & Friends · Hausordnung / House Rules · Gebrauchsanweisung / How it works · Plakat /
poster · Stempel / stamp · Kopfgeld / bounty · Notiz / note · Sichtung / sighting · streichen / strike · begnadigen /
pardon · Rache / revenge · Verdacht / suspect · Abschussliste / Hit List · zur Jagd freigeben / put on the hit list ·
Freigabe / call · Jagd abblasen / call off the hunt · erlegt / taken down · Buch sichern / Back up book · Buch einlesen /
Import book. Since 1.3.0: Strafregister / rap sheet · Stand / score ("ich : er" / "you : them", you first) · offen / open ·
quitt / settled · überzahlt / overpaid · Opfer / victim · Rang / rank · Weg / path · Verruf / Infamy · Ehre / Honour ·
Jagd / Hunt (the path) · Schutz / Protection · Orden / award · Einband / cover.

## New blocks in 1.3.0

`enUS.lua` has four new blocks between `-- >>> NAME` and `-- <<< NAME`: `REPUTE` (path words and the rank line),
`ALARM` (victim alarm and the score in the alarm line), `START` (first-start window, the "Cover" row, the chat line
for players who had the book before) and `RECORD` (the rap sheet in the book: tab, stamps, states, your file, victim
sheet, chat lines, notices, House Rules sheet, help paragraph). Keep the blocks and their order in your file. Next to
them, in the chat section, stand `HELP_THEME`, `CHAT_THEME_*` and the names of the covers `THEME_NOTEBOOK`,
`THEME_HARBOR`, `THEME_TRADE`, `THEME_PARCHMENT` (1.8.0; every language has its own name for every cover).

- The score is always "you : them", in that order, with the same notation as in English (`{score}` comes filled).
- `STATE_*`, `STAMP_QUITT` and `STAMP_OVERPAID` are one word each where possible: open, settled, overpaid.
- `PATH_*` are the four accounts; use the word your client uses for "Honour" if it has one.
- Rank names and award names are not in the language files: `Ranks.lua` and `Humor.lua` carry them in German and
  English only. Every other language shows `REPUTE_LINE` ("Rank 6 · Path: Honour") and no awards. Do not add them to
  your file.

## New keys in 1.3.1

Four keys in the block `RECORD`: `KILL_WITH_GROUP` (a short sentence added to the chat line after a kill your group
member's killing blow made, and a line in that kill's tooltip; "With your group.") right after `KILL_TAG_GROUP`,
`CHAT_KILL_WITH_GROUP` right after `CHAT_OWN_KILL` (how the two sentences are joined: `{line} {group}`, without the
blank where your script puts none after a full stop, as in Chinese: `{line}{group}`), and `EMPTY_RECORD_HEAD` /
`EMPTY_RECORD_SUB` (the left page of an empty rap sheet: big line, small line) at the end of the block.

## Words of a cover (theme)

A cover may change the show words of the book: book title, poster head, tabs, page heads, stamps, alarm titles, the
currency of the book's bounty, the welcome and the empty pages. Buttons, menus, switches and commands never change.
Each cover with words of its own has its own file `DeathNote/Locales/Themes/<id>.lua` (now `harbor.lua` and
`trade.lua`; The Old Parchment has none and speaks the base words) with one block per language:

```lua
Locale.RegisterWords("harbor", "frFR", function(T)
  T.BOOK_TITLE = "Corsaire"
  T.STAMP_NR1  = "PLUS GROSSE PRIME"
end)
```

- Only keys of `Locale.THEME_KEYS` (list in `DeathNote/Locale.lua`); any other key turns the test red.
- A word you leave out keeps the base word of your own language from `xxXX.lua`, never the English word of the cover.
  A language without any block for a cover shows that cover with its own base words.
- German and English carry the same keys in every cover; the other languages may leave words out.
- Length: the `[max N]` of the base key in `enUS.lua` applies (`tests/sprachen/_limits.lua`). On top of that: a stamp
  (`STAMP_*`) must break into at most two lines of at most 12 characters each, the words wrapping where the spaces are;
  `BOOK_TITLE` at most 10; the currency word in `BOUNTY_GOLD` and `BOUNTY_SILVER` (the text without `{count}`) at most
  8, longer ones end in an ellipsis on the poster.
- Chinese and Korean count cells: one wide character counts 2, so a stamp line holds 6 characters and the book title 5.
- No names of the game world (zones, factions, persons) and no guild names in the words of a cover.
- Keep the tone of the cover: the Privateer's Ledger speaks like a ship's log, The Workshop like the customer file of
  a trade business.
- Fonts of the band (1.8.0): the book title and the tab words of a cover may stand in a font the addon ships
  (`face` in `DeathNote/Themes/<id>.lua`). Such a font is used in your language only when it has every character of
  those words; the list `langs` there names those languages and `tests/ui/band180_schrift.lua` reads the font files and
  turns red when the list and the characters disagree. If you change `BOOK_TITLE` or a `TAB_*` word (in `xxXX.lua` or
  in a cover's words) and the test turns red, take your code out of `langs` (the band then keeps the client's font in
  your language) or choose a word the font can write. Never change or subset a font file.

## The manual (1.7.1)

The manual behind the button "?" is the block `-- 1.7.1 manual` at the end of every language file. It replaced the
nine keys `MANUAL_<WORD>` / `MANUAL_<WORD>_HEAD` of 1.3.0.

- **Chapters.** `UI.lua` `UX.MANUAL` lists the 15 chapters in order, each with its id and the number of paragraphs.
  The keys of a chapter are `MANUAL_<KEY>_TITLE` (page head and row of the contents, `[max 24]`), then for each
  paragraph `MANUAL_<KEY>_<n>_HEAD` (keyword, capitals, `[max 14]`) and `MANUAL_<KEY>_<n>` (the text). `<KEY>` is the
  id in capitals (the chapter `alert` keeps its keys `MANUAL_ALARM_*`). Around them: `MANUAL_INTRO_HEAD` and
  `MANUAL_INTRO` (the way in above the contents), `MANUAL_TOC` and `MANUAL_NEXT` (the two buttons of a chapter),
  `CHAT_NEWS_171` (the line after the update). 1.8.0 adds the block `-- 1.8.0 cover`: `THEME_PARCHMENT` (the name of
  the fourth cover) and `CHAT_NEWS_180` (one sentence after the update; `{theme}`, `{rules}`, `{sheet}`, `{row}` are the
  cover's name and the words House Rules, Book and Cover of your table). `MANUAL_RULES_4` names the covers with
  `{theme_1}` to `{theme_4}` and no number, so it stays true when a cover comes. Since the band of 1.8.0 its second
  sentence also says that some covers change fonts and the look of the tabs (The Black Book changes neither, so the
  sentence keeps "some"). Write the covers as a plain list
  with commas (or your script's list sign, such as `、`), each name alone or in your quotes „…“, „…”, «…», never with
  "and" before the last: a cover the game has not loaded yet (after an update, before the restart) is left out of the
  sentence together with its comma (`GF.ManualText` in `UI.lua`), and `tests/ui/cover180_news.lua` checks that in all
  21 languages.
- **Placeholders.** Words the book shows somewhere else (tabs, buttons, sheets, switches, menu entries, stamps) are
  never typed out: write `{rules}`, `{claims}`, `{keep}` and so on, the list is `UX.MANUAL_WORDS` in `UI.lua` (key of
  the word in the language table). They fill from your own table, so the text names exactly the word the surface
  shows, also under another cover. `{guild}` is the label the fourth tab really carries (Guild or Guild & Friends),
  `{ch_bounty}` and `{ch_hunt}` the titles of the chapters Bounty and Hit list. Keep every placeholder of the English text, each where your sentence
  needs it; an unknown one turns the test red.
- **Length.** A paragraph has at most three short sentences; German and English at most 7 paragraphs and 150 words
  per chapter and 60 for the way in. Your language stays between 0.25 and 1.35 times the characters of the English chapter (Chinese and
  Korean are far shorter, that is fine). Write only what the book does; if you are unsure, follow the English text,
  not the README.
- **Guards.** The inventory `tests/ui/manual_inventar.lua` names every function with its chapter; `UI.MANUAL_CHECKED`
  in `UI.lua` is the version the manual was last checked against. Both are kept by whoever changes the book, not by
  translators. `tests/ui/ma171_stand.lua` turns red when the TOC names another version than `UI.MANUAL_CHECKED`, or
  when the inventory has neither a line with that version nor an entry
  `unchanged["<version>"] = "nothing the player sees changes, because <a reason in words>"`; it only reminds, it
  cannot see whether anybody read the chapters.

## Which test checks what

| Test | Checks |
|---|---|
| `luajit tests/test_locales.lua` | keys exist in English, placeholders and plural forms, `[max N]` in `enUS.lua` against `tests/sprachen/_limits.lua`, lengths (CJK in cells), date formats, UTF-8, the TOC; the words of every cover (only show keys, limits of the base key, stamps 2 × 12, currency 8, German and English the same keys), the name of every cover in all 21 languages. Untranslated keys are hints; `STRICT=1` turns them into errors. |
| `luajit tests/test_locale_waechter.lua` | no visible text written into the code outside `Locales/` (also not in `Themes/`), every key the code reads exists in `enUS.lua`. |
| `luajit tests/ui/sprachen.lua xxXX` | builds the whole book once in your language (every tab, poster, House Rules, help, alarm, notices): red on errors, missing keys or keys read too early. |
| `luajit tests/ui/layout_guard.lua . xxXX` | the guard per language: every view with the longest data, red on overlapping or cut text without a tooltip and on text that leaves its view. Run it for your language after every change of long words (tabs, House Rules sheets, rap sheet, stamps). |
| `luajit tests/ui/ma171_platzhalter.lua .` | the manual in all 21 languages and every cover: no placeholder open or unknown, every placeholder word really on the surface, the length per chapter (see "The manual"). |
| `luajit tests/ui/theme_guard.lua . xxXX` | the same views with a test cover: every show word of the cover reaches the screen, nothing of the black book shows through. |

`bash tests/run.sh` and `bash tests/ui/run.sh` run all of them (the layout guard over all 21 languages).


## New keys in 2.0.0 (signs and photos)

The block `-- >>> 2.0.0 face` at the end of every language file: `MEAN_FRESH` and `MEAN_REST` (two of the five
meanings, used by the manual as `{m_fresh}` and `{m_rest}`), `STAND_OPEN_N` and `STAND_AHEAD_N` (the score as a
statement, `[max 22]`, the numbers follow by themselves), `FACE_*` (one sentence each: what the photo on a poster is;
`FACE_RACE` must say that it is a sketch, never him), `EMPTY_STEP_ADD` (button on the empty page of Wanted) and the
manual chapter `MANUAL_SIGNS_*`.

## New keys in 2.0.0 (in reach)

The block `-- >>> 2.0.0 reach`: the tab with the wanted players around you. Say "in your reach", never "realm" or
"server": nobody knows how far it really goes. No technical words (channel, prefix), nothing insulting, nothing that
sounds like a report to the game. `REACH_SENT_*`, `REACH_NEVER` and `REACH_HONEST` say what is sent: complete and
exact, not nicer than it is. `REALM_WHY*` and `REACH_WHY_SHORT`: the number of victims stands first in the sentence.
`REACH_RULE_1..12` get their numbers from the code; the manual shows the same sentences. `TAB_REACH` is also a word of the covers (`Locales/Themes`): short,
it is the sixth word in the band.

The block `-- >>> 2.0.0 reach avengers`: the board of those who took down wanted players. `AV_BOARD` is its head and a
word of the covers, in `Locales/Themes/parchment.lua` too: a group, never the name of a rank of that cover (`Ranks.lua`).
A "catch" counts only when a witness (a group member who takes part) or a paid bounty confirms it: say "confirmed", not
"proven" or "safe". `AV_THANK` is the word on a small button.

## New keys in 2.0.0 (rules, manual, the line after the update)

The block `-- >>> 2.0.0 text`: `CHAT_NEWS_200` (once after the update; `{signs}` is the title of the chapter on signs and
photos; it says nothing of the tab "in reach", which is switched off as shipped), `REACH_RULE_8..12` and the heads of the manual
chapter `MANUAL_REACHR_*` ("Who is wanted"). That chapter has no texts of its own: its paragraphs are the sentences
`REACH_RULE_*`, so each of them stands alone and in at most three short sentences. One thing, one word, in every view: the word
of the tab Wanted for "wanted", "Most Wanted" untranslated (Chinese: 头号通缉, 頭號通緝), the word of the tab Bounties for a
bounty, your word for the poster and the book. `AV_BOARD` is not the title of a film: say board, roll or list of avengers.

## New keys in 2.0.0 (bounties in reach)

The block `-- >>> 2.0.0 reach bounty`: a bounty everybody in reach can see, claims and paying. Three things must stay exact:
the book never pays (`REACHB_PROMISE`), "reported as paid" (`REACHB_REPORTED`, only the poster says so) is not "paid" (the
shooter has confirmed it), and `REACHB_M_NONE` blames nobody. `REACHB_TELL` opens the chat line, it sends nothing. Buttons
(`[max N]`) short; `REACHB_TAG` is lower case, it stands inside a line.
