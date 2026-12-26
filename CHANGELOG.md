# Changelog

## 2.0.0 (2026-12-26)

### Visible for everybody
- **Every colour has its sign and its word**: circle open, tick settled or paid, coin a bounty, eye in sight, stroke at
  rest, the same in all four covers. Red now only means that something is still open.
- **The score as a statement**: a row and the poster say "2 still open · 1 : 3", "even · 3 : 3" or "1 ahead · 4 : 3",
  also before your first own kill.
- **Photo on poster and alarm**: in sight the real portrait; otherwise a sketch from race and sex with a badge of the class,
  if the game proves that it has these pictures; otherwise the class, or a silhouette of the cover. The tooltip
  over the photo says what it is.
- **A bounty stands there as a price** with a coin at the right of its row, on the target's sheet and on the poster.
- **Class colour in three places**: a bar at the right edge of a row, the name in the row's tooltip, the edge of the badge.
- **Empty pages show the next step**: a button (enter a name, post a bounty, show all, House Rules, Wanted) where
  there is something to do.
- **Wording**: the German alarm and the news of 1.10.0 say "ausgelobt" like the rest of the book (was "ausgesetzt"), and in
  the tab Bounties your own bounty reads "von dir" (was "von du"), corrected in twelve languages.
- The manual has a new chapter "Signs and photos"; one chat line after the update points to it (once per account).

### For other addons
- The interface `RevengeBookAPI` (see 1.11.0 below and `API.md`) ships with this version.

### For testers
- `/dn probe net` opens a window with twelve steps that measure a chat channel of the addon's own between two or three
  testers (it replaces the single try of 1.6.0). Nothing is joined or sent without a click; the results stand in
  `DeathNoteDB.probe.net`.
- `/dn probe faces` counts which pictures of the races this client has (`DeathNoteDB.probe.faces`, no names).

### Most Wanted (built, still switched off: it is measured in the game first)
As shipped there is no tab, no channel, no message and no saved data of it; the one switch is `Realm.GATE` in `Realm.lua`.
- **Tab "In Reach"**: the players who killed many different others around you. Each book says only who killed its owner, and
  every client works out the list itself: wanted from 5 victims of 3 guilds on 2 days, Most Wanted from 10 victims of 5
  guilds on 3 days, gone after 14 days without a new deed. Nobody can put a name on it by hand.
- First question before anything is joined or sent, with a complete list of what is sent and what never; stop at any time.
- **Bounty for all** on a Most Wanted: at most 3 at a time, 7 days; claims with witnesses, ways to pay, "paid" only by the
  word of the avenger. The book moves no gold.
- **Avengers**: the board of those who took down wanted players, confirmed by a witness or a paid bounty; badges, thanks.
- Page "Rules" and three chapters in the manual, their numbers taken from the code; all of it in 21 languages.

### Not measured in the game
- Everything above ran only against the test mock: the pictures of the races, widths in the real fonts, the look of the
  signs, and all of Most Wanted (own channel, delivery, names of the senders, timing).
- The new pictures need a **restart** of the client, `/reload` is not enough.

## 1.11.0 (not released on its own: it ships with 2.0.0)

### Added
- **Interface for other addons**: the global table `RevengeBookAPI` tells them who avenged you (`AVENGED`), when you took
  revenge (`REVENGE_TAKEN`) and when a bounty was paid out (`BOUNTY_PAID`); `GetAvengers` answers addons that load later.
  Each event at most once, also after `/reload`. It only reads and listens: it changes nothing, sends nothing, and never
  hands out your notes or mere suspicions. Description with an example: `API.md`. Nothing you see in the book changes.

## 1.10.0 (2026-12-19)

### Fixed
- **The bounty field threw you out while typing**: every refresh of the book (each sighting, guild message, claim) hid
  and showed the poster, and the game takes the keyboard from a hidden field. A refresh now never hides a surface that
  holds the keyboard focus; the note on the poster keeps its focus too.
- Enter in the sheet "Post a bounty" checks first: on a refusal the keyboard stays in the field and the reason
  stands in red (before, since 1.9.0: the field gave the keyboard away and your keys went to the game).

### Added
- **The word "post" on every poster** that allows a bounty ("change" when one is yours), underlined, always left of the
  keyword over the value. It, the value, the bounty line, the row menu, the right click and `/dn bounty <name>` all open the
  sheet "Post a bounty" with the name set and the keyboard in the gold.
- **Key binding "Bounty on my target"** (Esc > Options > Key Bindings > Revenge Book, no key set at first): opens the
  book on Bounties with the sheet for your hostile target; without a target the sheet is empty. Works in combat too.
- The sheet: the target in its head, a framed gold field with a pale 50, digits only, quick picks 10 · 50 · 100 · 500,
  a button that says what happens ("Post 50g", "Change to 50g") and "Take yours back" as a button of its own.
- **Notice board**: a new bounty or hit list call of a guildmate or friend pops up once as a notice ("Anna puts 50g on
  Grimm Bart", the gold large, "Into my book", "Bid too"); a raise counts, a repeat does not, also after `/reload`.
  One notice for a wave (logging in, a sync), at most one per 60 s (checked when it shows), never in combat or inside;
  raises of one poster on one target at most once per 30 min; a bounty or call posted again after it ended is news. Switch on the sheet Alert
  (on); off: one chat line. Who posts sees how many got it.
- **Wanted version of the alarm**: a target with a posted bounty (others' and yours) or, in a book, a call of others
  gets the head "BOUNTY 130g" (or the hit list's word) and a line of its own: "Anna has put 50g on him"; coins before
  the alarm sound, the pulse in the warning colour. The alarm rings exactly when it did.
- **Bounty due**: when someone takes down your target, a notice like "Bounty cashed" says it plainly ("Anna took down
  Grimm Bart. You owe Anna 50g."), with its own stamp, a gong and the button "Show debts"; a login with several claims
  gives one notice with the sum. It waits for the end of a fight or an instance.
- **Paid out** for the shooter (the coins, "Bert paid you 50g for Grimm Bart", by mail: "It is waiting in your
  mailbox") and the slip **Debt settled** for the payer; dry remarks in German and English.
- **Paying at the mailbox and in a trade**: a bar next to the mail window fills in the letter; a letter or a trade with
  gold to the shooter is booked as paid once the game confirms it (full name only, oldest debts first, never twice).
  "Open again" undoes it.
- **The guild sees who pays**: new silent message `P` (the receipt) to guild and the shooter; a quiet chat line, the
  row in Cashed turns paid; paying habits as a small line on the target's sheet (only what is good: "pays reliably", never "open" about others), on your file and in Cashed.
- Reminder of debts older than a day once per session after the login; minimap tooltip "You owe".
- Switches "Notices for bounty debts" and "Remind me of open debts at login" (House Rules, sheet Guild, page 2).

### Changed
- `/dn bounty <name>` without an amount opens the sheet (before: it took your bounty back); `… 0` still takes it back.
- Esc in a sheet with a field (hit list, read in, back up) closes the field, then the sheet, then the book (before: field,
  then the whole book); in the sheet "Post a bounty" Esc closes the sheet at once.
- The line after the update is built from up to three sentences (`news1100`).
- The bounty no longer stands at the end of the alarm's line when the line of its own names it.
- Bounties > Claims reads as a book of debts: the sum under "You owe", rows by whom you owe, open ones first and the
  oldest on top, the sheet says what to do and has "Prepare a letter" at the mailbox.

### Not measured in the game
- That the client takes and gives back the keyboard exactly as the test mock does (focus model in `tests/ui/mock.lua`).
- Esc order with the game's own windows open at the same time.
- The coins before the alarm sound (timing 0.35 s), the edge pulse in the warning colour (the edge picture made grey).
- `IsInInstance` for holding the notice inside (used by the stock elsewhere; a missing function counts as outside).
- Filling the mail fields, the name form a letter needs, the end of a trade and the trade partner's name (see README,
  Debts and paying out).

## 1.9.0 (2026-12-04)

### Added
- **A tab of its own for bounties: "Bounties"**, third in the band, always there. Three views: **Posted** (every bounty
  that stands, own, guild and friends, most gold first), **Claims** (moved here from Unsolved) and **Cashed** (the last 50 cashed bounties the book knows, with who took part, and your own balance). Its
  number counts targets with a bounty; red only while a claim on your bounty waits.
- **Post a bounty in one step**: the button at the top left of the tab opens a sheet with name (your hostile target is
  filled in) and gold, says in plain words who will see it, and why it refuses. A name that is in no book goes into your
  own book by hand (the rules of `/dn add`). The target's sheet has "Into my book", so the alarm knows him.
- **The notice "Bounty cashed"** after your killing blow on someone else's bounty: stamp, the sum large, target,
  posters, who of your group took part, the points of the kill, a sound of coins, a dry remark (German and English) and a
  button "Announce in guild chat". It replaces the slip "Bounty earned".
- **Who took part**: when your own book proves a group kill on a target with a bounty of others, you get the slip
  "Bounty assist" and your book tells the shooter and the poster silently (new message `W`); they see "With Cora, Dora".
  The book shares no money: the claim stays with the killing blow.
- Guild and friends hear who cashed a bounty (friends when it concerns them: their own bounty, or he killed them): a
  quiet chat line, an entry in the guild chronicle and in Cashed.
- **Switch "Announce cashed bounties in guild chat"** (House Rules, sheet Guild, off by default): the shooter's book
  writes one line into the guild chat after the kill. Whether the game takes a line without a click is not measured;
  the button on the notice is the sure way (not in combat, not in instances).
- A chat line after the update names the new tab and that Unsolved now sits in the Death Log (once per account).
- The manual's chapter Bounty is rewritten for the tab; the chapters Unsolved and First steps follow.
- **Ranks go on and show the way**: above rank 10 every 250 points cut a notch (notice "New notch"); the file shows the
  ladder of the ten ranks, four account lines with what earns them, the award given last, "Latest kills" by name. A new
  rank is a notice with a stamp, the gong and a chat line; the minimap tooltip and the kill's chat line name the way on.
- **Ranking with guild and friends** (Rap Sheet, view "Ranking"): who has the book and shares his rank, and you. Only
  rank, path, sum of points and notches go out (new message `G`); switch "Share my rank" (House Rules, sheet Guild, page 1, under SHARING),
  on by default.
- **Seen** (Wanted, third view): the enemy players you had in sight in the last day, with zone and time, kept only in
  your book; a click opens the poster, "Add to book" or "Post a bounty" for a stranger.
- Guild & Friends: the hit list is always a view, "Chronicle" opens the guild chronicle next to the ribbon, the status
  line opens "Who has the book", a gear opens House Rules > Guild, the empty page offers "Recommend to the guild".

### Changed
- **Unsolved is a view of the Death Log**, no tab of its own any more: the band has five tabs (Wanted · Death Log ·
  Bounties · Guild & Friends · Rap Sheet; four before the restart after the update) and lays them out in the sizes of
  1.8.0 again. At the top right of the Death Log: **Deaths · Unsolved · Filed away** (Filed away only while something
  is filed); "Players · All · Causes" narrow the deaths at the bottom left. The open cases (suspects and deaths with an
  unclear killer) count in red on the tab Death Log, in the place of its deaths (its tooltip says both), and on the
  word Unsolved. A death with an unclear killer leads to its case with one click (a death by a suspect opens its own sheet, his name there leads to his case); the empty view says what lands there and
  what you do then. Everything that opened Unsolved (the notice after a death, the map's pin, chat lines, the claims
  before the restart) opens Death Log > Unsolved; the minimap's tooltip keeps "3 unsolved"; nothing in the saved book changes.
- The rap sheet's group kill detection follows a mate's killing blow also while the rap sheet is off (it books nothing
  then); the proof is needed for "who took part".

- Words: "Killers" and "Guildmates" instead of "By killer" and "By guildmate"; the guild poster says "Into my book";
  the sort word "Rank" says "Most wanted" where it meant your own rank too; the sheet Register is "Register & Combat"
  (where it fits); the guild sheet's "More" says "Page 2 »", "Receive the guild book" stands on page 1 and the button on the payback notice on page 2 (POST on page 1 holds the switch for cashed bounties). The search field of Wanted says in its tooltip that Enter adds a name.
- One rule in every tab: the words that switch the view stand at the top right, filter, sorting and source at the
  foot. Wanted had "Players · Guilds · Seen" at the bottom left and its filter and sorting at the top; now the other way
  round. The sort word for the last sighting is "Last seen" (it was "Seen", the word of the view).
- In every list the line under a name stands closer to its own name than to the next one (it sat on the ruled line
  above the next name). The own file names your place in the ranking ("Place 7 of 13", a click opens it), and the
  ranking opens with your row in sight. Cashed shows the state of your claim at the right (paid, open, declined) and the
  balance says what was paid out to you. One word for one thing: "Open in book" on the bounty sheet and on the sheet of
  a sighting, the row word of the guild tab says "into my book" like its button.

### Not measured in the game
- The overview (ranks, notches, notices, ranking, Seen) runs only in the test mock: the gong at a new rank, the ring of
  the next rank, whether nameplates bring enough sightings for Seen, whether the own position is readable then.
- Everything above runs only in the test mock so far: the group kill proof for "who took part", the guild chat line
  without a click, the coins sound (a new file: it plays only after a restart of the game; before that the reward sound
  of the revenge notice), the five tabs of the band in every cover and language on a real screen.
- The new files (the tab, the cashed bounties, the ranking, the sound) come only with a restart of the game after the
  update; until then the claims stay in the Death Log, view Unsolved, "Cases · Claims" at the bottom left (as in 1.8.0,
  only a view further in), and there is no ranking: no view, no place in the own
  file, no switch "Share my rank".

## 1.8.0 (2026-12-01)

### Added
- **A fourth cover: The Old Parchment** (`parchment`). An old book of parchment: the poster, the pages and the notice
  slip are aged parchment of their own (warm yellow, cloudy, faint foxing, fibres, a thin scorched seam at the very
  edge), the ink is sepia, the lines a faded brown, the red a muted seal red; the cover is worn dark warm leather, a wax
  seal takes the place of the thumbtack, the stamps are frames of run seal red ink and the tape is yellowed. It speaks
  the words of The Black Book (book title, tabs, stamps, rank names) and keeps its alarm sound. Choose it in the House
  Rules, sheet Book, row "Cover", with `/dn theme parchment` (or its full name in your language, in small or capital
  letters, or in English) or in the first-start window; it shows after a reload. The Black Book stays the default,
  nobody's cover changes by itself.
- The new cover brings new files: after the update, restart the game once (a `/reload` does not load new files);
  after that a `/reload` is enough to switch covers. Until the restart the book shows three covers, the manual names
  only those, and the chat line about the new cover waits for the restart (not measured in the game).
- One chat line after the update names the new cover and where to choose it (once per account, never in combat, only
  once the cover is loaded).
- **Every cover but The Black Book has a band of its own**: the strip at the top with the book title and the tabs.
  Privateer's Ledger writes its title in Pirata One and its tabs in Mate SC on riveted plates (the open tab polished
  brass) above a brass rail; The Workshop writes title and tabs in Special Elite, a worn typewriter, on index tabs (the
  open tab a light card) above the cards' red line; The Old Parchment writes its title in Metamorphous and its tabs in
  Amarante on leather flaps (the open tab a flap of parchment) above a stitched strip. The fonts are free (SIL Open Font
  License, Apache License 2.0), ship unchanged in `DeathNote/Media/Fonts/` with their licences and are used only for
  the book title and the tabs, only in the languages whose words they can write; names and all other text keep the
  game's fonts. In Russian, Ukrainian, Korean and Chinese the tabs (and the localised titles of the Privateer's Ledger
  and The Workshop) keep the game's fonts. The Black Book looks exactly as before.
- The fonts and the pictures of the bands are new files too: until the game has been restarted once after the update,
  the bands write in the game's fonts and show their tabs and rail as plain areas in the cover's colours, every text
  readable (not measured in the game).
- In a band of its own all tabs are written in one size, fixed for the book so that five tabs with three-digit numbers
  fit, and a tab keeps at least the room it has in The Black Book; a cover's font is used only for a text whose every
  character it has.

### Changed
- The first-start window shows the four covers in two rows of two (three covers would stay in one row); in one row of
  four the titles had to shrink and some names barely fitted.
- The manual's paragraph on covers names every cover and no longer says how many there are; it says that covers change
  colours and pictures, some also words, fonts and the look of the tabs.
- The Old Parchment is warmer: poster, pages and slip are an older ochre yellow-brown that sets it apart from The
  Workshop's carbon yellow; its sepia ink and seal red are a little darker so every text keeps its contrast.

### Fixed
- `/dn theme <name>` finds a cover by its name typed in small or capital letters also in Cyrillic, with accented
  letters and with the Turkish İ (before: only A to Z).

### For contributors
- `tests/ui/make_media.sh parchment` builds the cover's pictures (seeds 400s); each packs no bigger than the black
  book's picture of the same role (checked by `tests/test_theme_parchment.lua`). `tests/test_theme_parchment_kontrast.lua`
  measures every role of a cover on its surfaces (also every class colour on the slip, the alarm's warning and hint
  line, the stamp ink on the photo; `luajit tests/test_theme_parchment_kontrast.lua <id>` for another cover).
  `DN_THEME=<id> luajit tests/ui/layout_guard.lua .` runs the layout guard with that cover stored (the UI suite does it
  for parchment). A book that stored `parchment` and is read by 1.7.1 shows The Black Book without a word and keeps the
  id, so 1.8.0 finds the choice again (tested against the tag `v1.7.1`).
- The band of a cover is data: `face` (an own font per role `band` and `tab`, with the languages it covers and an
  optional size map onto `Look.SIZE`) and `band` (pictures of the tabs and a rail, `Theme.BAND`); the colour roles
  `tabOn` and `tabOnAccent` are the open tab's text and red number. `tests/ui/band180_schrift.lua` reads the fonts'
  character tables and checks the languages, the licences and the size caps; `tests/ui/band180_band.lua` the band in
  every cover, the fall back to the game's fonts when a font cannot be loaded and that The Black Book keeps its band;
  `tests/ui/band180_kontrast.lua` the contrast of every role of the band where its text stands. The image tool renders
  the shipped fonts from their files.

### Not measured in the game yet
- The new cover was measured in the stand-in of the client and in rendered pictures in 21 languages (contrast of
  every role, overlaps), not in the game: how the parchment, the leather and the seal look on a real screen, and the
  first-start window with four covers.
- The bands and their fonts: whether the game loads the shipped fonts at the sizes chosen, how wide they run there
  (the stand-in measures them from their files), and that a client not restarted after the update writes the bands in
  its own fonts.

## 1.7.1 (2026-11-26)

### Changed
- **The manual ("?") explains the whole book now.** It is a reference in 14 chapters instead of nine short paragraphs
  from 1.3.0: First steps, Wanted and the poster, Unsolved, Alarm, Grudge and call for help, Death Log, Map and crime
  scenes, Guild and friends, Hit list, Bounty, Rap Sheet, Post and back up, House Rules, Limits and commands, in all
  21 languages. The first page is a short way in and the contents (a row per chapter); a chapter shows its keywords on
  the left and its paragraphs on the right, with "Contents" and "Next" in the foot. Every change of page starts at the
  top. The words of buttons, tabs and sheets in the texts are the words the book shows, in your language and cover.
- "?" opens the chapter of the view that is open (Unsolved, Claims, Death Log, Guild & Friends, the hit list, Rap
  Sheet, House Rules, Back up book, Import book, Copy all, Wanted in its view Guilds); otherwise the page you read last
  in this session, at first the contents. Nothing about it is stored.
- The words of buttons, tabs and sheets stand in colour in the texts, readable on the paper of all three covers.
- "?" from a sheet (Put on hit list, Copy all, the House Rules on their sheet, Back up book, Import book, the guild
  chronicle) and closing the manual again leads back into that sheet; what you typed stays (the reason, the pasted
  text). Another tab or button drops the way back.
- Only turning pages yourself (a row of the contents, "Next", "Contents") sets the page "?" opens later; a chapter
  opened by "?" from a view is not remembered.
- A keyword of a paragraph never breaks inside a word.
- One chat line after the update says what is new.

### Fixed
- The red ribbon of the guild chronicle no longer stands over an open sheet of the fourth tab (Put on hit list after
  the way back from the manual, Copy all right after opening it); a click on it laid the chronicle over the sheet.

### For contributors
- Every visible change of the book brings the manual along in the same update: `tests/ui/manual_inventar.lua` lists
  every function with its chapter, and `tests/ui/ma171_stand.lua` turns red when the version in the TOC differs from
  `UI.MANUAL_CHECKED` in `UI.lua`, or when the inventory has neither a line with that version nor an entry
  `unchanged["<version>"] = "nothing the player sees changes, because <a reason in words>"`; it only reminds, it
  cannot see whether anybody read the chapters. Every number of a chapter is checked against the value the code uses
  (`tests/ui/ma171_wahrheit.lua`). The guard of 200 words for the whole manual became one per chapter (German and
  English at most 7 paragraphs and 150 words, at most three sentences per paragraph; every other language within 0.25
  to 1.35 times the English length). Every line of the inventory names the paragraph that explains it, and a test
  checks that the paragraph belongs to that chapter. German sentences put no article in front of a word that a cover
  changes (`tests/ui/ma171_einband_artikel.lua`).

### Not measured in the game yet
- The pages were measured against the stand-in of the client and in rendered pictures in 21 languages, not in the game.

## 1.7.0 (2026-11-25)

### Added
- **A bounty earned shows itself.** When your own killing blow takes down a target with a bounty a guildmate or friend
  posted, the chat says "Bounty earned: 50g from Anna for …" at once and a slip "Bounty earned" (target, gold, poster)
  follows; a click on it opens Unsolved > Claims. A notice of the same kill (payback, taken down) stays first and the
  slip follows it, never both at once; several posters of one kill give one slip; a slip pushed away within two seconds
  by a notice that does not wait (an own death, a payback) comes back after it. A click on it shows its own sheet. Chat
  lines tell you when the poster marks it paid, declines it, has no such bounty, or opens it again.
- **Unsolved > Claims shows both ways:** "You owe" (claims on your bounties, as before) and "Owed to you" (bounties you
  earned, each with its state: unconfirmed, open, paid, declined, no bounty, and a sheet that says what to do next).
  "Remove from list" takes one out once it is settled, or after 30 days unconfirmed. After a click on a sheet its
  buttons wait half a second, so a double click never hits the button that took the place of the first.
- **The alarm names a bounty of others** at the end of its line ("50g bounty from Anna"; several: the total and the
  biggest poster). A player known only by such a bounty (in no book, not on the hit list) now gives an alarm "Bounty on
  him" under the existing switch "Warn about hit list targets", with the usual cooldown, open world only, never for your
  own characters or guildmates, never for a pardoned one or a bounty of a muted friend, and never for a player of your own
  book while the alarm is switched off (`/dn quiet`). It also rings for a player a
  book knows whose own alarm stays silent (listed by hand, guild alarm off, a suspect), and turns into the guild or hit
  list alarm when he comes onto those lists while it stands.
- The sheet of an open claim on your bounty says before the click that "Mark as paid" takes your bounty back and how
  many other claims are open on it (they are declined then); a chat line confirms it afterwards. A claim whose bounty is
  paid to someone else shows no "Mark as paid" or "Open again", only to whom it is paid.
- **The claim reaches a poster who was offline.** Your book keeps the bounty you earned and sends the claim again by
  itself (new message `C`) as soon as it hears the poster online, also when he was offline or on another character at
  the time of the kill, for up to 30 days; it goes out from the character that made the kill, so the sheet of an
  unconfirmed entry names that character; the poster's book answers with a receipt (new message `Q`: open, paid,
  declined, or no bounty). 1.6.x drops both messages: a 1.6.x poster still gets the claim from the live message as
  before, without a receipt, and your entry stays "unconfirmed".
- **One bounty, one paid claim.** Several claims may stand open on one bounty (every valid kill, also a later one). The
  poster decides: "Mark as paid" for one declines the other open claims on that bounty and takes exactly that bounty
  back, also in the books of guild and friends; a bounty another of your characters posted goes there only once that
  character is online again, and the sheet and the chat line say so. While one claim is paid, a further kill on that
  bounty gets "no bounty". A kill counts when the bounty stood at the time of the kill (clocks may differ by 5 minutes),
  even if it expired or was taken back before the claim arrived; a kill before the bounty was posted gets "no bounty".
- A bounty is earned only by your own killing blow in the open world (not a duel, not a group kill without your blow),
  and only when the victim's full name is sure (known by the GUID, never by a first name alone).
- One chat line after the update says what is new.

### Changed
- **BOOK VALUE and BOUNTY are two words now.** The value the book works out by itself stands under BOOK VALUE (German
  BUCHWERT) with a tooltip that nobody can claim it; BOUNTY only stands over a bounty somebody posted. In the trade cover
  INVOICE is the word for the book's value. Only posted bounties can be claimed.
- "Show" (chat line, payback line, Discord block) names only a posted bounty; the book's value no longer goes into the
  line. The sort "Bounty" is called "Book value" (it always sorted by the book's value).

### Not measured in the game yet
- The slip's order against the payback notice of the same kill, the alarm for a player known only by a bounty, and the
  views of Claims were only tested against the stand-in of the client (with the real new messages between several
  stand-in clients). How often the alarm for such a player rings in the open world is unmeasured.
- When the claim goes out again in the game (the shooter's book hearing the poster), and whether half a second of deaf
  buttons on the sheet of Claims is enough against a double click, were only tested against the stand-in of the client.

## 1.6.4 (2026-11-25)

### Added
- **Moving the alarm is easy to find now.** `/dn move` (also `/dn anchors`, `/dn unlock`, German `/dn verschieben`, `/dn anker`) or the new button "Move alarm" in the House Rules, sheet Alert, starts a placing mode with an anchor for everything that pops up by itself, each named in its head and saying "Drag to move": **Alert**, **Notice**, **Call for help** and **Grudge notice**, and a bar with "Reset positions" and "Done". Drag them with the left mouse button; the places are kept. Done: right-click, Esc, "Done" or the command again. `/dn move reset` puts every place back; `/dn move on` and `/dn move off` work too.
- The notice after a death, a revenge or a guild death and the slip of a help call can be moved now (only in the placing mode); until you move them they stand where 1.6.3 put them.
- The window "Show" and the guest poster from a chat link keep the place you drag them to.
- `/dn help` names the command; `/dn test` says in one chat line how to move the alarm; one chat line after the update says what is new.

### Changed
- The mode ends cleanly when combat starts, you die, a loading screen comes, the book opens or a new real alarm, notice, call or grudge notice comes (one chat line then says so), and never starts in combat. Alarms on the screen or waiting when it starts give way and ring again at the next sighting. The alarm's target button stays hidden while it runs.
- A moved notice stays on the screen with its stamp and the remark's strip.
- A changed alarm size keeps the alarm's kept place, also before the first alarm of a session (before, a moved alarm shifted with its size).
- A broken saved place of the alarm or the grudge notice falls back to the default place instead of reaching the game unchecked.

### Not measured in the game yet
- Dragging the samples, Esc through the game's list of special frames, and how the client anchors a dragged frame were only tested against the stand-in of the client. Counters in the saved data under `probe.move` will tell (`/dn probe` keeps them, it does not print them).

## 1.6.3 (2026-11-22)

### Changed
- "Keep" is easier to find: the switch "File away old suspicions" (House Rules, sheet Book) has a tooltip that says where filed entries go and that a right-click on an entry, "Keep", holds it back for good. The poster of an entry you keep says so.

## 1.6.2 (2026-11-22)

### Changed
- A second call for help while the slip of the first still stands: the slip's head counts the calls ("+1") and its tooltip keeps the earlier ones. Before, the second call replaced the first without a trace.
- Guild chronicle: a line under "Yesterday" or a date says the time of day instead of "2 days ago" once more.
- The page of an enemy guild says what a feud does before you declare it, not only afterwards.
- A single cause of death carries no rank number "1." in the Death Log's view Causes.
- The dot on the tab Guild is round (it was a small square that read as a pixel fault).
- House Rules, sheet Book: "File old suspicions" stands with the book's own switches at the top; it stood below the section MAP and read as a map switch.

## 1.6.1 (2026-11-22)

### Added
- **The sheet of a victim names his deeds too.** In the Rap Sheet, the sheet of someone you killed now lists below your own kills whom he killed and when: you, your other characters, guildmates and friends, newest first, with spell and place, the role at the right as on his poster. Up to five lines; the last one names the rest. The list only shows when there is a deed. Before, the sheet showed only your side of the score, and why the alarm rang for him stood on his poster alone.
- The tooltip of a victim's row names his latest victim and when.
- A victim who never killed you but a guildmate or friend: the click on his name opens his poster in the guild book.

## 1.6.0 (2026-11-18)

### Changed
- The feud stays the heart of the book: deaths by creatures and the world are now kept too, but they never ring the alarm and are never shared.
- **Sightings of your killers go to your guild and friends now**, on by default (House Rules, sheet Guild, "Sightings of my killers to guild & friends"; its tooltip says what goes out and to whom): when you see an enemy who killed you or a guildmate or friend in the last 30 days, a target of the hit list or of a bounty, they get his place and layer (details under Added). It is the only switch for sightings now: the old "Share sightings with guild and friends" is gone, older versions get the plain zone line for the same enemies under the same switch, and switched off nothing is sent or taken in.
- Every death and attack keeps the guild the killer wore at that moment, so a later change of guild moves nothing; revenge counts for the guild he wore then. The guild on the poster stays "last seen".
- Lighter on big books: the lists are sorted once per change instead of on every refresh, a crowd of sightings rebuilds the list at most every half second, the guild and friends view is no longer joined anew after every message, the guild tab's number is counted once per change. The probe's death records are kept only while `/dn debug` is on.
- Play days are counted in one place for the whole book (the friends' book reads the same counter).
- A creature's killing blow right after a hostile player's damage no longer makes the death a plain creature death: when that player (never of your own faction, never during or within 30 seconds after a duel) hit you at most 10 seconds before the killing blow by the death recap's time stamps, the death waits under Unsolved with him as candidate (never wanted, never an assist, no alarm from this death alone). The same holds for the world's killing blow: a fresh hit before a fall stays an unclear death with the player as candidate, an old hit plus a fall is a fall. Anything else is the creature's or the world's death as in 1.5.0. A totem or guardian is told from a wild creature only by the owner's fresh damage.
- My week names the other deaths of the week and the deadliest creature, when there were any.
- Who had the book before gets one chat line after the update, once per account and never in combat: every death in the Death Log, the guild chronicle behind the red ribbon, the call for help and its key, sightings to guild and friends and where to switch them off. Who comes from 1.4 gets the line of 1.5.0 with the new name first.

### Added
- **Every death with its cause:** the book also keeps your deaths by creatures and the world, each with time, place (a link to the map), the creature's name and NPC id, the spell, or the kind of the world: falling, drowning, fire, lava, fatigue, slime. A death by a player gets no second row. At most 300 such deaths and 150 causes are kept (the oldest go first).
- The Death Log has three views at the top right: **Players** (as before), **All** (the default: every death by time, a small sign for each kind: the skull for players, a beast, a paw, an arrow, a drop, a flame, an hourglass) and **Causes** ("What else kills you": creatures and the world ranked by deaths, with last place and last spell; number one carries a NEMESIS stamp from three deaths on). The search finds creatures by name. "Also record deaths by creatures and the world" stands in the foot of the file of such a death (on by default; off records nothing new, what is there stays).
- Eight awards for dying on the rap sheet's file, in every language (first fall, drowned, burned, fatigue, three and ten times by the same creature, three deaths in ten minutes, ten different creatures); dry remarks per kind of death in German and English, and a line of its own when a creature gets you for the third time.
- **Guild chronicle:** in the guild tab a red ribbon on the book's fold opens two pages over the book. The left page tells what happened to the guild, newest first and by day: "Liora was killed by Grimwald Ashbrand, Stranglethorn Vale, 3 min ago", "Bertram took Grimwald Ashbrand down and avenged Liora", bounties, releases for the hit list, targets taken off it, calls for help ("Anna called for help: Ashenvale, attacker Grimm") and sightings ("Bert saw Grimm: Ashenvale"; sightings of the same enemy within ten minutes are one line, "Grimm seen 3×, last by Bert"). A click on a line opens the killer's poster (your book, else the guild's or friends', else a guest poster); the pin in the margin opens the place on the map, and calls and sightings wear their own pins there. Built only from what the guild and friends already share; your own deaths appear only while "Share deaths with the guild" is on.
- **Who has the book:** guildmates heard with Revenge Book, their version (an older one is marked) and when they were last heard, and "12 of 48 online have the book" (without the game's guild roster just the number). Only who sent something himself is listed; there is no list of those without it. Remembered for 30 days, at most 500. "Recommend to the guild" writes one plain line into the guild chat on your click, at most once in 30 minutes.
- **Avengers of the week** (who took the most killers of the guild down in the last 7 days, your own row with your rank, the most wanted of the week) and a **week card** to show, with "Post" (one line into the guild chat, on your click) and "Copy for Discord".
- A small red dot on the guild tab when something happened in the guild since you last looked there (no sound, no window; sightings do not light it); the ribbon counts what is new since the chronicle was last open.
- **Call for help:** a new key (Esc > Options > Key Bindings > Revenge Book, "Call for help") and a small "Call" button on the grudge notice while an attacker stands on it send your position (and the attacker: your hostile target, else the first attacker of the fight) to your guild, your party or raid and your friends with the book. It goes at once, also in combat, as an invisible addon message (never in dungeons, raids, battlegrounds or a chat lockdown; one call per 30 seconds). You get one line "Call for help sent to guild, friends (2)." or why not; a click on "Call in guild chat" in that line posts one visible line there.
- Receiving a call: your alarm sound and a slip at the top of the screen, "Anna calls for help: Ashenvale (other zone), attacker Grimm"; a click opens the world map there (out of combat), a right click closes it. A red pin pulses there for 3 minutes. Only from guild, group and friends; at most one call per sender per 30 seconds and five per minute. With the alarm off (/dn quiet) only the chat line.
- **Sightings with place and layer:** your guild and friends with the book get a quiet chat line "Grimm seen by Anna: Ashenvale, 1 min ago." (with "other layer" when he stands on another layer than you), a pin on the map for 10 minutes and his "last seen". At most once per enemy every 2 minutes, after a short random wait, and not when someone else just reported him.
- The map has two new pins with shapes of their own, also readable without colour: a call for help (a red diamond with an exclamation mark, pulsing) and a sighting (an amber eye); the legend of the map's switch shows them.
- **Which guilds kill you:** Wanted has a switch "Players | Guilds" at the bottom left. Guilds shows one row per enemy guild: how often its players killed you, the standing "you : them", how many of them are in your book and when one was last seen. A click opens its members; the search finds guilds and members.
- **A guild as a feud:** the small word "Declare feud" on a guild row (at most 50). A member of that guild who is not in your book and comes into sight gives the quiet alarm with a chat line "Guild X: feud. Name in sight.", at most once per guild every 5 minutes, never in instances. Nothing goes to guild or friends.
- **Claims on a bounty:** when a guildmate or friend with Revenge Book takes down a player you put a bounty on, you get a claim, also when nobody had a deed against him ("Anna got your target Grimm: 50 gold open", as a notice and a chat line). Unsolved has a switch "Cases | Claims | Filed away" while there is one; a claim says how much to whom and is marked "Mark as paid" or "Decline" (and can be opened again). The addon pays nothing. Kept for 30 days, at most 50.
- **Old suspicions are filed away:** an entry with nothing but suspicions or attacks, not entered by hand, with no new deed and no sighting for 30 play days goes to Unsolved > Filed away at the next login (one chat line says how many), at most 200 there; "Take back" brings it back for good. Never filed: anyone who killed you, entries by hand, the hit list, a bounty, a feud guild, revenge, and entries marked "Keep" (poster and row menu). Switch: House Rules, sheet Book, "File away old suspicions" (on by default). The book holds at most 3000 entries with the filed ones; above that the filed go first, then the oldest suspicions and attacks; deaths never.
- A page in the game's options (Esc > Options > AddOns > Revenge Book) with a button that opens the House Rules.
- `/dn probe` writes `probe.pve`, `probe.glog`, `probe.call` and `probe.feud`; `/dn probe net` tries once whether an own chat channel and yell carry addon messages (for a test with two clients).
- New texts in all 21 languages.

### Fixed
- A call for help from the guild comes as a quiet chat line only when both "Share with the guild" and "Warn of killers of guild and friends" are off.
- Names in another script (Cyrillic, Chinese, Korean) showed as boxes on a client of another language; every text of the book now takes the fonts of the script it needs. The same holds while typing such a name into the search, the note, the reason or the import field.
- Damage by the world (falling, drowning, lava and the like) in the death recap was taken for a player of unknown name; alone it is a death by the world now. After a player's damage the death stays in the player journal as before, with the players as candidates.

### Known open
- Unmeasured in the game: whether the death recap of Forever carries lines of the world (falling, drowning) and whether `C_CreatureInfo.GetCreatureID` exists (`probe.pve`); whether a call for help goes through in combat and in a chat lockdown, and over party, raid and Battle.net (`probe.call`); whether the layer mark read from creatures differs per layer; whether the guild roster says who is online (`probe.glog`); whether an enemy's guild is readable in the open world and in combat (`probe.feud`).
- A feud guild has no mark on the nameplate yet; a claim shows under Unsolved, not on the poster.
- The open guild chronicle steps aside when a new deed of the guild changes the row chosen in the guild tab; the ribbon opens it again.

---
## 1.5.0 (2026-11-18)

### Changed
- The addon is called **Revenge Book** now (it was DeathNote): the addon list, the title of the black book (the covers Privateer and Workshop keep their own), the red chat prefix, the minimap button and its tooltip, the addon compartment, the key bindings section and every sentence that names the addon, in all 21 languages (the name stays English everywhere). The folder `DeathNote`, your saved books (`DeathNoteDB`), the commands `/dn`, `/deathnote`, `/deathlist` and `/todesliste`, the minimap button's saved position, the backup text (`DEATHNOTE:1`, readable both ways between 1.4.0 and 1.5.0) and the messages between versions stay as they are. `/rb` and `/revengebook` do the same as `/dn` (listed in `/dn help`).
- Who had the book before gets one chat line after the update, once per account and never in combat: the new name, what stays, what is new in 1.5.0 and where to find it. It replaces the line of 1.4.0 for those who had not seen that one yet.
- Grudge detection is sharper. A spell cast by an enemy who has you targeted no longer counts on its own (a self-buff or mounting opened notices); it counts only together with a hit on you, and it belongs to the player who cast it. New second signals make a row sure: he goes into combat right with a hit on you, he has you targeted at two hits a second or more apart, or his pet is on you (where the client names the owner). A hostile creature that has you targeted (or you on its threat list) at the moment of a hit holds the player back for that hit only; a player's pet, demon or totem is no creature. Rather shown than kept quiet: a row once shown never goes again and only grows surer, and whoever is still held back at the end of the fight is shown then.
- The grudge notice moves with a plain drag; Shift is no longer needed. The place is kept as before.
- The book title steps down a size before it would reach the first tab.
- House Rules, sheet Guild: the foot speaks of sharing and alerts only and says that a post is for everyone in the chat.

### Added
- **Post in the chat:** the word "Post" at the top right of a poster (own book, guild and friends' book, hit list) and in the row menu opens a small window with the line as it goes out and the channels that work right now (guild, party or raid or instance group, say). One click sends one plain line, e.g. `[Revenge Book: Grimwald Ashbrand] WANTED · Score 2 : 5 · 131g bounty · last seen Stranglethorn Vale`, in the plain words of your language (never the words of your cover). Anybody can read it; at most one line every 10 seconds, never in combat or while the game locks the chat (the window says why and when).
- With the addon the name in such a line is a link: a click opens his poster from your book, else from the guild or friends' book, else a guest poster that shows only what the line says, marked "posted by …"; its head follows the kind of the line (wanted, pardoned, payback), and a line about somebody wanted offers "Copy to my book" (the entry is marked as copied from that player and never passed on). In dungeons and battlegrounds, where the game hides chat text from addons, the line stays plain text.
- Copy for Discord: a tab of the window marks a few lines (name, level, class, guild, score, bounty, last deed with place and time, last seen) for Ctrl+C.
- My week: a tab of the window makes one line of the week: who killed you most this week, payback taken, open debts. A click on such a line opens a plain card "Bertram's week".
- Payback notice: with the switch "Button "Post" on the payback notice" (House Rules, sheet Guild, section POST, off by default) the notice after a kill on a wanted enemy carries a small "Post" button; it opens the window with "PAYBACK · now 3 : 5". Nothing is ever sent without your click.
- Never posted: attacks, suspicion, notes, anything copied from someone else's book or read in from a text, names of guildmates or friends. An entry made only of such things offers no "Post".
- **Crime scenes on the world map:** a red pin with a skull where you died, a black pin with crossed blades where you took one of your book down, a light pin where a guildmate (green, with a shield) or a friend (blue, with a heart) died. Close places are one pin with a count, bundled by the map as shown (at most 40 pins per map); a click on a bundle lists its scenes to pick one. The tooltip says who killed whom ("Here Grimwald Ashbrand killed you", "Here Liora Stormwell was killed by Velka Thornheart"), when, where, the spell, who helped, revenge; a death without a sure killing blow says suspicion, never "killed you". A click opens the book there. A guildmate's or friend's death younger than 10 minutes pulses.
- From the book to the map: every place with a small pin in the margin is a link (deed lines on the poster, the place of a death file, the rap sheet's kills and victim sheet, the chronicle, guild and friends' deed lines, the notice of a guildmate's death). The map opens there and the pin pulses; without coordinates the zone's map opens with "exact spot unknown"; in combat a chat line instead. Closing the map brings the book back.
- A small book at the map's corner switches the crime scenes: on/off, period (7 days, 30 days, all), only open debts, own, guild, friends; its tooltip is a legend of the pins. House Rules, sheet Book, section MAP: on/off.
- **Chronicle:** the word "Chronicle" next to DEEDS on the poster opens one page that tells the feud in sentences: first encounter, every deed in order, your revenge, bounties, the turning points, the standing now. Long feuds are cut in the middle; a story whose early deeds are no longer in the book says so and claims no turning point it cannot prove. Places in it are links to the map.
- The spot of your death goes to guild and friends with it (new message `L`, older versions drop it unseen). Switch: House Rules, sheet Guild, "Send the spot of my death" (on by default). Attacks, suspicions, notes and copied entries never go out, nor their places.
- **Key bindings** (Esc > Options > Key Bindings, a section of their own, no keys set by default): open or close the book; target into the book (like `/dn add`, with class, level, guild from the target); target on the hit list (like `/dn hunt`, with the reason "Marked in a fight", no question in combat; releasing again from the book with another reason replaces it); alarm off / on. All of them work in combat. Without a target, or with a creature, a friendly player, a group member or a duel partner of your own faction as target, one clear line and nothing is written. After the first `/dn add` typed by hand the chat says once that a key does this.
- **A mark on the nameplate** of everyone in your book: a red thumbtack and the standing "me : him" for the wanted, a grey thumbtack with a light rim for those who only attacked you, a crosshair stamp for the hit list; pardoned players and suspects get none. Only in the open world and only while enemy nameplates are on; the mark is a small frame of its own on the plate, nothing of the plate itself is changed. House Rules, sheet Rap Sheet, section NAMEPLATES: off, small, medium (default), large; the tooltip there explains the marks.
- Grudge notice size: small, medium (default) or large (House Rules, sheet Rap Sheet, under GRUDGE).
- Grudge rows show how sure they are: a row seen only once (or while a creature also had you targeted) is paler and carries a "?", its tooltip says why; sure rows come first.
- `/dn probe` writes `probe.share`, `probe.scene` and `probe.grip` and shows the new grudge signals; the grudge cases (no names) are kept without `/dn probe`, at most 20, and the counters of a session are kept at logout.
- New texts in all 21 languages.

### Known open
- Unmeasured in the game: whether the server passes the posted line unchanged and the click on the name arrives; the map's API and hooks on Forever and the pins next to other map addons; the nameplate mark (whether `C_NamePlate.GetNamePlateForUnit` answers in the open world, how the mark sits on the client's plates and on plate addons); the creature cross-check, the pet queries and the new grudge signals. `/dn probe` counts all of it.

---
## 1.4.0 (2026-11-17)

### Added
- Grudge: when players attack you and you survive, a small notice on the right edge lists them, each with a tick and a cross. A tick writes the attacker into the book (new deed role "attacked"): he stands under Wanted with "attacked 2×", the stamp GRUDGE when that is all he did, and the alarm warns about him like about an entry by hand; revenge on him counts as usual. A cross, or letting the notice run out, enters nothing, and nobody answered is asked again within 5 minutes. A group shows all attackers (8 rows, then "… and n more"); after your death the killing blow is marked with a skull and whoever your death puts into the book anyway stands as "in the book". The notice waits until the death's notice has gone, holds while the mouse is over it, can be moved with Shift-drag and closed with a right click; no sound. It lies above the open book and below menus and dialogs; its tooltip says how to turn it off. Every episode ends: with its notice, at once when there is nothing to ask, or when you switch it off or go into a battleground; a real attack or death ends the test notice at once.
- Grudge rules per place: on in the open world, off in dungeons and raids, and battlegrounds and arenas have their own switch, off by default. House Rules, sheet Rap Sheet, section GRUDGE: on/off, battlegrounds and arenas, how long the notice stays (10, 20, 30 or 60 s), a test notice, reset position. `/dn grudge` (German `/dn rachsucht`) switches it, `/dn grudge test` shows a test notice with made-up names that enters nothing.
- Attacks are never shared with guild or friends. "Back up book" carries them; older versions read such a text and such a book without error (an attack shows there as a suspicion and is an attack again after the upgrade).
- `/dn probe` writes `probe.grudge`: which proofs worked, episodes, notices, ticks, crosses, let go, whether the damage meter was readable, and on their own: whether hits on you arrived, whether your health, "in combat" and "has you targeted" were readable or secret.
- After the update, players who had the book before get one chat line on what is new and where (once per account, never in combat).
- New texts in all 21 languages.
- Copy into your book: every guild and friends' row not yet in your book carries a small "copy" word, the poster (and the hit list) a "Copy to my book" button; the book stays in the tab, the row says IN BOOK, the foot line reports it and the button offers "Undo" for a few seconds.
- "Copy all": a preview of everything shown (by killer: source, search and "only what I lack" apply) or of one guildmate's or friend's section (right click on the head row): how many are new, how many are in your book already, the new names, what it means and what friends send at all. Then the result and "Undo" once.
- Copied entries keep where they came from and from whom: "copied from Wendell" in the row (once you have deeds of your own with him, those come first), "Copied from Wendell (killed friends 2×)." on the poster; the filter finds them. "Back up book" carries the origin (an extra field that older versions leave alone). As before they are never passed on.
- "Undo" never costs your own data: an entry that got a kill, a death, an attack, a note or a pardon since stays as it is, and the result line says how many stayed.
- Import a book with a preview: what is in the text, how many are new or in your book already, and whose book it is (recognised from the deaths in it, you can switch). Your own book is merged like a backup; a friend's book brings only the names wanted there that you lack, marked as copied, and his deaths stay his. Then "Undo" once.
- Wanted: a filter next to the sorting (killed me, assisted, grudge, added by hand, copied, a class; role and class together show both words or "2 filters") with "12 of 48 · show all" at the foot; a search that finds only entries the filter hides says so ("1 match hidden by the filter · show all") and Enter shows them, Enter adds a name only when it is nowhere in the book; new sorts kills on me, level, class and bounty. Sorting and filter are remembered. Guild & Friends: "only what I lack" in the sort menu; its sorting is remembered too.
- Wanted in parts: head rows "Settled" and "Pardoned" in small letter-spaced print with their number before the faded and the struck-through ones.

### Changed
- Book data version 5 (attack deeds). A book of 1.3.x keeps its alarm sound choice as it was.
- The search finds first or last names in any case, also with accents and in Cyrillic ("ärger" finds "Ärger").
- Long names in the list get smaller before they are cut.
- A friends' book entry's poster says FRIENDS' BOOK instead of GUILD BOOK.
- A right click on a section head (By guildmate) opens "Copy all from …"; a left click still opens and closes it.
- An attack deed never pushes out a kill or an assist: beyond 5 attack deeds or 30 deeds the oldest attack goes first.

### Fixed
- Copying a killer who stands only in a friend's book did nothing ("Into my book" looked at the guild's list only). Now it works for friends' killers too.
- Reading in a friend's backed-up book counted the friend's deaths as deaths of yours (core number, rank, bounty, rap sheet score). The import now asks whose book it is.

### Known open
- Unmeasured in the game: whether the client delivers hits on you (`UNIT_COMBAT`, health), who is in combat, casts at you and a readable damage meter in the open world. Without combat log the attacker is whoever has you targeted while you are hit: a hostile player who targets you while a monster hits you can show up (the notice is the filter). Damage over time from someone who no longer has you targeted, and attackers you never see, only appear through the Death Recap or the damage meter.
- Battlegrounds: enemy names are hidden in instances on Forever, so the notice may find nobody there even with its switch on.
- The help ("?") has no grudge paragraph: it is at its word limit.
- The grudge notice has no size setting of its own (fonts 10 and 11 units); readability in a fight on a large screen with a small UI scale is unmeasured.
- The section heads of Wanted still take a full row.

## 1.3.1 (2026-11-13)

### Fixed
- Kills made with your group were not booked when a group member landed the killing blow. Now they count when you took part (the game counts the kill for you or gives you honour within a few seconds), with half honour and hunt; infamy and protection count in full (a grey victim probably brings no such proof, so a group kill on a grey is probably not booked). Chat line, latest kills and the victim sheet show them as group kills (the tooltip of the kill line: "With your group."). The same player killed by you and a group member within 10 seconds is one kill. The biggest level gap, the fastest payback and the award for payback on the same day stay for your own killing blows.
- With five tabs, the Wanted tab no longer cuts a three-digit number in some languages and covers.
- Chinese: no blank between the two sentences of a group kill's chat line.

### Changed
- The Rap Sheet tab is there from the start, with an empty file.
- An empty rap sheet says on the left page what will stand there.
- How it works: the RAP SHEET paragraph names the group kills you took part in.
- The Workshop: the rap sheet tab is called "Work Done" ("Leistungen" in German), so it is found again.

### Known open
- Kills by totems, guardians, traps or damage over time without a `PARTY_KILL` are not booked, neither your own nor your group's.
- Grey victims in a group: whether the game gives a proof for a player who is grey for you is not measured; probably not, then such group kills are not booked.
- Two group kills within 3 seconds with one proof: the proof goes to your target or a player seen in the last 10 seconds, else to the older kill. When you took part in a kill of a player you never saw, the wrong one can be booked.
- Any honour line counts as a proof, also bonus honour from a quest or an objective: it can book a group member's kill out of your reach within a few seconds of it.
- Measured in the game so far: one evening in a group of two.

## 1.3.0 (2026-11-12)

### Added
- Rap sheet: the book now also keeps your own killing blows on players (yours or your pet's), in the open world only. Players of your own faction, the opponent of a duel to the death and the same player twice within 10 seconds are not booked. Each kill gets a line in the chat ("Rap sheet: Name, Level 34 (yellow). +3 Honour."), which can be switched off.
- Score "you : them" for every killer in the book: open (they lead, or nothing settled yet), settled (even) or overpaid (you lead). It shows in the list, on the poster (stamps SETTLED and OVERPAID), in the game tooltip, in the alarm line and in the revenge notice.
- Fifth tab "Rap Sheet", from your first own kill on: your file with rank, path, rank bar, needle (ruthless to honourable), kills, awards and bests; your latest 60 kills; a sheet per victim with your kills, the points they earned and the scene (zone and time). Victims can be struck one by one; "Clear rap sheet" removes victims and the kill list but keeps rank, points and awards. The game tooltip over a player you killed shows "RAP SHEET: killed by you 3×, last …".
- Repute with four accounts: Infamy (greys and greens), Honour (about your level, payback), Hunt (higher levels, hit list targets, bounties posted by others) and Protection (players who killed guildmates or friends). The level colour of the victim sets the base points; payback, protection, hit list and bounty add to them; group kills give half honour and hunt; a second kill of the same player within 10 minutes gives no honour, hunt or protection; the same player gives less with every kill within 24 hours and nothing from the sixth. Ten ranks, a path from rank 3 or 10 counted kills, and rank names per path and cover (German and English; the other languages show "Rank 6 · Path: Honour"). Notices for a new rank and for an award come after combat, at most two per kill (several awards share one notice, the chat names them all); a new path without a new rank is one chat line (while own kills are reported in the chat).
- Six awards (two of them hidden until earned; names and conditions in German and English) and three bests: the biggest level gap, the longest streak without dying, the fastest payback.
- Victim alarm, off by default: when a player you killed more often than they killed you shows up within 14 days of your last kill, a quiet popup ("HOLDS A GRUDGE?") with the score and a soft sound, at most once per 10 minutes per player and never in front of the book's own alarm.
- "Alarm when the score is settled": as usual, quiet (soft sound, no flashing edge) or never, for killers whose score is settled or overpaid. Open cases always alarm as before.
- Every switch of the rap sheet is on the new fourth sheet "Rap Sheet" of the House Rules: keep a rap sheet, report own kills in the chat, the victim alarm, the alarm for settled scores, clear rap sheet. With "Keep a rap sheet" off nothing is booked, tab and score disappear and the book ranks as in 1.2.2; the data stays.
- Covers: The Black Book (as before, the default), Privateer's Ledger and The Workshop. A cover changes colours, textures, stamps, the book title, tabs, page heads, alarm titles and the top title (PUBLIC ENEMY No. 1, HIGHEST BOUNTY, BEST CUSTOMER), never a button or a switch. Choose it in the House Rules (sheet Book, row "Cover" under "Language") or with `/dn theme <name>` (also `/dn cover`, `/dn einband`); without a name it lists the covers. Takes effect after `/reload`. On a new installation a cover may bring its own alarm sound; a sound you chose, or had before, stays.
- First start of a new installation: one small window asks for the language and the cover, 3 seconds after you enter the open world, never in combat or in an instance. The choice works at once, without `/reload`; Esc or the cross keeps the game's language and The Black Book. `/dn start` shows it again.
- All new texts in all 21 languages, also the words of the covers; rank names and awards in German and English only.

### Changed
- Wanted is ranked by open debt (their kills minus yours), the biggest first. Settled and overpaid killers stand faded at the end without a rank number. Rank 1 and the top title are always an open case; when every score is settled, nobody is No. 1, also not in the alarm.
- Players who had the book before get no window, only one chat line: the book now comes in other covers, where to change it.
- The notice in the middle of the screen is a smaller slip torn from the book instead of the black strip.
- Poster: "Last seen: zone, 2 hrs ago" (without the zone when it does not fit; then the whole line is in the tooltip).
- The book's own bounty counts your own killing blows on a killer like revenge, so it can sink further; it is never higher than in 1.2.2.
- Revenge that came in by "Import book" no longer counts as yours in the score and the alarm line (the book's bounty reads it as before).
- How it works has a ninth paragraph, RAP SHEET; `/dn help` lists `/dn theme` and `/dn start`.

### Fixed
- A duel to the death no longer counts as a death, a revenge, a kill or a "taken down" (only the opponent; anyone else in the fight still counts).
- A player seen without surname who shares a first name with a listed killer no longer sets off that killer's alarm, overwrites his last sighting, level or class, or has his kills booked on that killer; the GUID decides.
- Hungarian: the "pardoned" stamp says "pardoned" again (it said "mercy").

### Internal
- Theme core (`Theme.lua`): the look of the book is data, one file per cover in `Themes/`, its words in `Locales/Themes/`; the textures come from `tests/ui/make_media.sh`. New files `Ledger.lua` (kills, score, repute), `Ranks.lua` (rank thresholds and names) and `Start.lua` (first-start window).
- DB version 4 adds the empty rap sheet (`DeathNoteDB.ledger`) and books nothing from old data. Going back to 1.2.2 and up again is safe.
- `/dn debug` writes what the client sends at your own kills to `DeathNoteDB.probe.kills` (no names), for the check in the game.
- Tests: rap sheet formula, detection, score, migration, random runs and a differential run against 1.2.2 (the book stays the same, the bounty is never higher), ranks and debt order, themes against their schema, the theme guard (a test theme replaces every value; nothing of the black book may show through), contrast for every cover, the first-start window, the victim alarm, the rap sheet tab with the sheet switched on and off, the notice slip.
- The release pipeline no longer fails its zip check on a branch push whose commit already carries the release tag.

### Known open
- Kill detection is not yet checked in the game. Kills by totems, guardians or traps are probably not booked: the honour line that could catch them is switched off until the probe has shown that it comes only for your own killing blow.
- Repute starts at zero. Revenge from before 1.3.0 counts in the score, but earns no points.
- The translations of 1.3.0 are made by machine and not yet read by native speakers. Rank names and awards exist in German and English only.
- Text widths for Morpheus, Skurri, Nimrod, Cyrillic handwriting and Chinese/Korean are estimated in the tests, not measured with the game's fonts.
- Not yet checked in the game: the first own kill (chat line, the fifth tab, notices after combat), the notice slip in the real world, the first-start window on a fresh installation, the covers after `/reload`, the sound of the victim alarm, "quiet" and "never" for settled scores, a duel to the death from both sides.

## 1.2.2 (2026-11-12)

### Changed
- Nothing overlaps any more, in all 21 languages, with long names and with full books:
  - "How it works" scrolls with the mouse wheel; the imprint and the back button stand in a foot of their own and no longer lie over a paragraph. The House Rules sheets, the "Put on hit list" sheet and the case file of a death scroll the same way when their content is taller than the room. While more text follows below, the bottom edge fades softly into the paper.
  - Long names, counts, stamp words and labels get smaller or wrap instead of being cut. Where a text still has to be shortened, a tooltip shows it whole.
  - The alarm shows the level at the start of its text line, so a long name keeps the whole width (smaller rather than cut). Its text line shrinks down to 9 pt before anything is cut.
  - Stamps on the kill message may take a third line; the Hungarian "pardoned" stamp got a shorter word.
  - The bottom row of the poster shares its width: "Strike" no longer runs into the second button.
  - The row and sort menu takes its width from its longest entry, stays on the screen and opens away from the nearer edges.
  - The book checks its size again when the game's resolution or UI scale changes.
- The status line "Enemy nameplates are off" follows the nameplates at once, also when you switch them with a key while the book is open. `/dn probe` shows which event switched them.
- The minimap button now runs through LibDBIcon-1.0 and LibDataBroker-1.1, so minimap button collectors recognise it. Its position and "Show minimap button" carry over from 1.2.1. Without the libraries DeathNote falls back to its own button.

### Added
- Embedded libraries in `DeathNote/Libs/`: LibStub, CallbackHandler-1.0, LibDataBroker-1.1 and LibDBIcon-1.0, unmodified release files (versions and licenses in `DeathNote/Libs/README.txt`).

### Internal
- Layout guard test (`tests/ui/layout_guard.lua`): builds every view in all 21 languages with the longest data and turns red on overlapping or cut text, text that leaves its view, and menus off the screen.
- The zip check of the release pipeline now really fails on forbidden or missing files and requires the embedded libraries.
- README, translator guide (now `TRANSLATING.md`), pipeline, test scripts and code comments are in English.

### Known open
- Text widths for Morpheus, Skurri, Nimrod, Cyrillic handwriting and Chinese/Korean are estimated in the tests, not measured with the game's fonts.
- Not yet checked in the game: the new layout (scrolling, fitted texts, menus at the screen edge), the nameplate status and the new minimap button.

## 1.2.1

### Added
- Bounty of your own: click the bounty on a poster (or use the row menu, a right-click on the poster, or `/dn bounty Name [Surname] <gold>`) and type a whole number of gold, 1 to 99999. Empty or 0 takes it back.
- Your bounty is shared with guild and friends who run DeathNote, whether or not the killer is on the hit list. Posters show "500g, posted by Anna"; several: the sum and the biggest one ("Bounty 700g: Anna +2"), the tooltip shows every amount. A small coin marks such killers in the lists. No window, no sound when one arrives.
- A bounty is a promise only: the addon pays nothing and checks nothing; you settle it among yourselves.
- "Avenged for you": when someone with DeathNote kills, with their own killing blow, a killer who killed others in your guild or among your friends, those who were hit by that killer get one chat line with the short revenge sound. Everybody sees "Avenged by Anna 2×" (several: "Avenged by Anna +2", all in the tooltip) on the poster and the total in the guild and friends' book rows.
- Undo for "Note revenge": the same button turns into "Undo" for a few seconds; later, "Take back one revenge" in the row menu. Only revenge you noted by hand can be taken back, revenge the book recognised stays.
- `/dn probe` notes the result of the first send attempt in an instance and the first refusal (`probe.guild.instanceSend`).
- `/dn bounty` without anything lists your own bounties.

### Changed
- Dungeons and raids: the guild and friends' book now send there as well when you are out of combat. If the client refuses, sending waits for that instance and goes on after you leave; waiting messages no longer expire while they wait. The send queue stays capped at 140, and the receiver still takes "taken down" and "avenged" only up to ten minutes old; the rest comes with the next answer where it can. Battlegrounds, arenas, combat and the chat lockdown still wait.
- Answers to a hello wait while you are in a battleground, instead of filling the send queue.
- The status line and `/dn guild` tell what sending waits for.
- A killer that is also on the hit list still gives exactly one message ("taken down"), but both counters count.
- How it works: one more half sentence about bounties (all 21 languages).
- New messages (bounty, end of bounties, avenged) are ignored by 1.2.0 and 1.1.0 without touching their data; mixed guilds keep working.

### Fixed
- A friend listed without surname who was first bound to a stranger with the same first name: the GUID of the bound name's hello is kept. Once the friend list shows your friend's GUID, the same GUID proves the binding, and so does the guild roster when it shows the bound full name with that GUID; otherwise nothing is deleted on suspicion, the bound name gets nothing new until a hello settles it, and your friend is asked (at most three times per session, and as usual when he comes online). When your friend proves himself under another name (his hello, or the guild roster), the stranger's data goes and he is named once in the status line.
- A binding you chose yourself, as long as no hello has proved it: a hello with the listed GUID under another name becomes a conflict for you to resolve, and the data of both stays, also at the next clean-up. In 1.2.0 the chosen name lost its data at the next clean-up. The chosen name's own hello with that GUID settles it. Alerts for the data in question stay silent while the conflict is open.
- The same for a Battle.net friend known by first name only: when the same Battle.net account shows up on the friend list as a char with surname and GUID, a name bound by character whisper with another surname is undone with its data.
- A guildmate with the first name of a friend listed without surname: his releases for friends alone are refused when the guild roster shows another GUID for him, and taken as in 1.2.0 when it shows none.
- Waiting messages were dropped after ten minutes in an instance or in a long fight, or when the computer's clock was changed; they now wait and go out afterwards (the send queue stays capped).
- "Taken down" and "avenged for you" no longer count a namesake: when the tracker or your own book knows the killed player by full name, no other killer with the same first name is credited.
- In a dungeon, a refused send now holds only its own way (the guild, or one friend's whisper); the rest goes on. `/dn probe` shows the first refusal, not only the first attempt.
- A chat lockdown that ends without an event no longer leaves the queue waiting for the next message: a slow timer keeps checking for about an hour, and starts again after something was sent. After a longer lockdown, what waits goes out with the next event or message.
- Bounties in a long answer under the client's throttle, or after a hello that had to wait (login in combat), fell out of the answer window and were cut to five; the window now opens when the hello is really sent and stays open while the answer comes in. Releases benefit the same way.
- The bounty of a member who left the guild now goes like his releases.
- A bounty taken back by a friend who has become a guildmate is now also removed from the friends' book.
- A bounty on yourself, your own chars, or guildmates and friends you heard with DeathNote under their full name, sent by someone else, is no longer stored. A bounty repeated unchanged in an answer is no longer checked again (costs as before the check).
- "Avenged for you" stays silent no longer when its "taken down" message was dropped.
- Taking back a revenge set "last revenge" to the wrong time; it now shows the newest revenge that is left, also when 1.2.0 recognised a revenge in between.
- The poster can be dragged again to move the book.
- A double click on "Note revenge" no longer takes the revenge back at once ("Undo" waits half a second).
- `/dn bounty` with a typo in the name no longer posts an invisible bounty: only names from a book are taken. Without anything it lists your own bounties. Amounts with a unit ("50g") get the rule line. Striking a killer from your book takes back your bounty when no other book shows him.
- The bounty and "avenged by" lines no longer run over the poster in any language: the first name and "+2", all names in the tooltip; "last seen" always stays on the poster.
- The coin in the lists goes when a bounty expires; one rule for pardoned killers in menu and poster; the bounty field no longer lies over the input; the tooltip names how many more there are; fewer tables when the book is redrawn.
- "Set a bounty" is called "ausloben" throughout in German; Slavic languages no longer use male verb forms in the new lines.
- The "avenged by" tooltip in Chinese no longer ends its title with a colon.
- Reading the guild roster makes less garbage than in 1.2.0 (it had grown with the GUID).

### Known open
- A stranger bound to a friend listed without surname before the friend list showed the friend's GUID stays bound when that friend does not have you on his list (his hello never comes). Nothing new is taken from the stranger, but what he sent stays until you unlink him ("Unlink name").
- The GUID in a hello can be read off a player in the game. A namesake who sends your friend's GUID still ends a binding that was only provisional (its data goes, as in 1.2.0), and a binding the GUID proved switches to him; the friend's data goes at the next clean-up and comes back with the friend's next hello (as in 1.2.0). Only a binding you chose that no hello has proved yet is safe from it. If the friend is also a guildmate, the forger stays bound until you unlink him by hand, and until then the friend's releases for friends alone are refused.
- A Battle.net friend known by first name only, bound to a char by character whisper: when the same Battle.net account shows up on the friend list with another char of the same first name, the bound char's data goes, even when it was the friend's own alt. The addon cannot tell an alt from a namesake there.
- If you chose the wrong name and your friend proves himself by GUID later, you are asked again (conflict) instead of the binding switching by itself.

## 1.2.0

### Added
- Friends' book: friends from your friend list who run DeathNote share deaths, hand entries and hit list calls by hidden whisper, just like the guild.
- The same person on your friend list and on Battle.net counts as one friend.
- Hit List: put a killer on the list for guild, friends or both, with a short reason (`/dn hunt Name`, poster, row menu).
- Hit List: "taken down by ..." when someone with DeathNote kills a target with their own killing blow; counter per target.
- Hit List: targets raise the alarm; new targets of others arrive as one chat line, a target in sight gets the alarm right away.
- Hit List: call off your own call (`/dn calloff Name`), call off all of your own from the row menu, hide a target just for you.
- Hit List: calls can expire after 30, 90 or 180 days (default: never).
- 21 languages: English, German, French, Spanish, Italian, Portuguese (Brazil), Russian, Korean, Chinese (Simplified and Traditional), Swedish, Norwegian, Danish, Finnish, Dutch, Polish, Czech, Hungarian, Croatian, Ukrainian, Turkish.
- Language follows the game client by default; choose another in House Rules (Book sheet) or with `/dn lang <code>`, back with `/dn lang auto`.
- English subcommands in every language: help, quiet, guild, friends, test, sync, add, del, hunt, calloff, lang. The German ones keep working.
- Alarm shows the target's level next to the name; higher than yours in warning colour with the gap ("Level 63 (+3)", skull: "Level ??").
- Dry remarks under some messages and a few milestones, English and German only; switch: House Rules, Book sheet.
- `/dn friends`: state of the friends' book.

### Changed
- Fourth tab is now "Guild & Friends" with the views Hit List, By killer and By guildmate, and a source switch (All, Guild, Friends) once both exist.
- Death Log lists deaths by players only. Deaths to monsters and the environment are still counted, but no longer listed; old entries stay in the saved file.
- House Rules, Guild sheet: two groups, Sharing and Alerts; the rarely used switches moved behind "More".
- Welcome line ends with the current language and how to change it.
- Saved data stays language-neutral; a 1.1.0 book loads without loss, and 1.1.0 can still read a 1.2.0 book.
- Mixed guilds work: 1.1.0 clients keep reading the guild channel and ignore the new messages.

### Fixed
- Guild book poster showed the "Victims" label twice.
- The note on entries taken over from the guild book was stored as finished text; it is now built when shown, so it follows the language. Old notes are converted on load.
