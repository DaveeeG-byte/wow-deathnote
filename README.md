# Revenge Book 2.0.0

An addon for WoW Forever (Interface 16001). In open-world PvP it writes down who killed you, shows your killers as a
book and warns you when one of them is in sight again. Confirmed kills are shared silently with your guildmates (the
guild book) and with friends from your friend list (the friends' book); together you can put killers on a hit list and
post your own bounties (1.9.0: in a tab of their own, Bounties). Since 1.3.0 it also keeps your own kills on players (the rap sheet: the score
"you : them" per killer and a repute with ranks), and the book comes in four covers (1.8.0). Changes per version:
`CHANGELOG.md`.

## Name (1.5.0)
Players see the addon as **Revenge Book** (it was DeathNote up to 1.4.0): the addon list, the book's title, the chat
lines, the minimap button, the key bindings. Everything that keeps books and versions together stays as it was: the
folder `DeathNote`, the saved data `DeathNoteDB`, the addon message prefix `DeathNote`, the frame names, the broker
object `DeathNote` (so `LibDBIcon10_DeathNote` and its saved position stay), the first line `DEATHNOTE:1` of the backup
text, and the commands `/dn`, `/deathnote`, `/deathlist`, `/todesliste`. New commands `/rb` and `/revengebook` do the
same as `/dn`. Who had the book before gets one chat line after the update (once per account, never in combat).

## Folders
- `DeathNote/` the addon (copy it as is to `_forever_/Interface/AddOns/DeathNote/`)
- `DeathNote/Media/` textures (TGA); `DeathNote/Media/Sounds/` alarm sounds (Ogg Vorbis, mono): `feder`, `glocke`,
  `gong`, `herzschlag`, `sirene`, each in 5 levels `_1` to `_5` (soft to loud); `DeathNote/Media/Fonts/` the fonts of
  the band with their licences (1.8.0, see Embedded libraries)
- `tests/` logic tests (`bash tests/run.sh`), `tests/ui/` UI tests (`bash tests/ui/run.sh`), both run with luajit;
  `tests/fixtures/` holds real SavedVariables from 1.0.1 as a migration case, and `addon-1.1.0/` and `addon-1.2.0/` as
  old clients for the mixed-version tests
- `DeathNote/Libs/` embedded libraries (see below)
- `DeathNote/Themes/` one data file per cover, `DeathNote/Locales/Themes/` the words of each cover that has its own (1.3.0, see Covers; The Old Parchment has only the head of the board of the avengers)
- `tests/ui/layout_guard.lua` checks every view in all 21 languages for overlapping or cut text (1.2.2);
  `tests/test_plates_libs.lua` and `tests/ui/minimap_real_libs.lua` (loader `tests/ui/real_libs.lua`) check the
  nameplate status and the minimap button with the real embedded libraries (1.2.2)
- `tests/test_ledger*.lua` and `tests/test_rank_debt.lua` check the rap sheet (formula, detection, score, migration,
  random runs, a differential run against 1.2.2, ranks, the order by open debt); `tests/test_theme.lua`,
  `tests/ui/theme_guard.lua` (with the test theme `tests/ui/theme_probe.lua`) and the contrast guard in
  `tests/ui/gesamtschau.lua` check the covers; `tests/ui/rapsheet.lua`, `rapsheet_off.lua`, `victim_alarm.lua`,
  `first_start.lua` and `notice_first.lua` check the rap sheet tab, the victim alarm, the first-start window and the
  notice (1.3.0); `tests/test_theme_parchment.lua`, `tests/test_theme_parchment_kontrast.lua` (also the alarm on the
  leather of every cover), `tests/ui/cover180_anleitung.lua`, `tests/ui/cover180_news.lua` and the proofs of the hunts
  of 1.8.0 `tests/ui/cover180_j*.lua` and `cover180_n*.lua` (with `tests/ui/_j180.lua`) check the fourth cover; the
  cell guard in `tests/ui/gesamtschau.lua` checks the worst place of every cover's page and poster where text can stand
  (1.8.0); `tests/ui/band180_schrift.lua`, `band180_band.lua` and `band180_kontrast.lua` check the bands and their
  fonts (1.8.0)
- `tests/ui/make_media.sh` rebuilds the textures (ImageMagick), `tests/ui/make_sounds.sh` the sounds
- `TRANSLATING.md` how to translate the addon

## Commands
`/dn` open/close the book · `/dn add <Name [Surname]>` add a killer by hand · `/dn del <Name [Surname]>` strike them ·
`/dn quiet` alarm off/on · `/dn test` test alarm · `/dn move` move the alarm and the notices (`/dn move reset`: back
to the default places; also `/dn unlock`, `/dn anchors`, German `/dn verschieben`, `/dn anker`) · `/dn guild` guild book status · `/dn friends` friends' book status ·
`/dn sync` sync guild and friends now · `/dn hunt <Name [Surname]>` put on the hit list (no name: show the hit list) ·
`/dn calloff <Name [Surname]>` call off your own hunt · `/dn bounty <Name [Surname]> <gold>` post your own bounty (0:
take it back; no gold: open the sheet Post a bounty with the name; nothing at all: list your own) · `/dn lang <code|auto>` language of the book (after `/reload`)
· `/dn theme <name>` cover of the book (name or id; nothing: show the current cover and the list; after `/reload`;
also `/dn cover`, `/dn einband`) · `/dn start` the first-start window again (language and cover) · `/dn grudge` the
notice after an attack on/off (`/dn grudge test`: a test notice with made-up names; German `/dn rachsucht`) · `/dn probe`
troubleshooting (`/dn probe combatlog` also tries the combat log; `/dn probe net` and `/dn probe faces`: see "Probes for testers") · `/dn debug` detailed log of every death and of
your own kills (`probe.kills`) · `/dn help`. Same thing: `/rb`, `/revengebook` (1.5.0), `/deathnote`, `/todesliste`,
`/deathlist`. The English subcommands work in every language (`help quiet guild friends test sync add del hunt calloff
bounty lang theme cover start`, plus the aliases `?`, `mute`, `rm`, `delete` and `language`); the German ones
(`hilfe still ruhe gilde freunde jagd abblasen kopfgeld sprache einband`) keep working too. On the first login (once per account) a greeting line
shows in chat 5 s later, never in combat; on a new installation the first-start window comes first and the rest of
the greeting follows it.

## Languages (1.2.0)
21 languages. The default is the client's language (`enGB` counts as English, `esMX` as Spanish, `ptPT` as
Portuguese); if the addon does not have it, English. Change it in the House Rules (sheet Book: first entry
"Automatic", then the 21 languages, each in its own spelling) or with `/dn lang <code>`, back with `/dn lang auto`;
the change takes effect after `/reload`. A new installation asks once in the first-start window (see First start);
everybody else keeps the client's language or the stored choice, and the greeting ends with the language and how to
change it. Each language file in `Locales/`
builds its table only when it is the chosen one (`Locale.lua`), English fills the gaps. Nothing translated is ever
stored, sent or exported. Translating: `TRANSLATING.md`, check with `luajit tests/test_locales.lua`.

## Roles of a deed (1.1.0)
Every deed of a killer has a role:
- `kill` confirmed killing blow (Death Recap, meter, or set by hand),
- `assist` took part: the Death Recap shows them as a damage source, but not the killing blow,
- `suspect` only the heuristic (had you targeted shortly before) or not proven.
- `attack` (1.4.0) attacked you without killing you, entered by you with the tick on the grudge notice (see Grudge).

Anyone with at least one kill or assist is wanted; anyone with only suspicions waits under "Unsolved" (1.9.0: a view of the Death Log).
Rank (1.3.0, rap sheet on, the default): the open debt first (their kills minus yours, biggest first), then open
cases without debt; ties keep the order of 1.2.x (kills, then assists, then the most recent kill, then the name).
A killer whose score is settled or overpaid has no rank and stands faded at the end, so rank 1 and the top title are
always an open case; with every score settled there is no rank 1. With the rap sheet off: the order of 1.2.x.
The alarm threshold counts kills plus assists. Confirm turns a suspicion or an assist into a kill, Dismiss only
removes suspicions.
DB version 3 converted older books once on the first login (co-attackers from the recap became assists). DB version
4 (1.3.0) adds the empty rap sheet `DeathNoteDB.ledger`; it books nothing from old data (the repute starts at zero),
and 1.2.2 keeps working on a version 4 file.
DB version 5 (1.4.0) adds attack deeds (`role = "attack"`, `source = "grudge"`) and the count `attacks` of an entry.
An older client reads an attack deed as a suspicion of source "grudge" without counting it; 1.4.0 gives it its role
back. Only books before version 4 get the old alarm sound on the upgrade (a 1.3.x book keeps the cover's suggestion).
"Back up book" writes a 22nd field on the `E` line of a copied entry only (`src;kills;at;from`: where it came from);
reading the own backup into a book that lacks the entry brings it back as copied. Older versions read 19 to 21 fields
and leave the rest alone.

## Grudge (1.4.0)
Attacked without dying: a small notice on the right edge (a little inward and up, clear of right action bars) lists
the attackers, each with class colour, name, level, a tick and a cross. Tick = into the book (role `attack`, under
Wanted, core line "attacked 2×", stamp GRUDGE when that is all he did, alarm like an entry by hand, revenge counts as
usual; bounty and rank formulas are unchanged). Cross, or letting the notice run out = not entered; who was answered
or let go is not asked again for 5 minutes. A thin bar counts down 20 s (10/20/30/60 in the House Rules) from the end
of the fight or from the last new attacker; the mouse over the notice holds it, and rows do not move under the mouse.
At most 8 rows ("… and n more"); with more attackers the open ones come up as the others are answered. Dragging
(since 1.5.0 without Shift) moves it (kept), the House Rules put it back, a right click closes it. No sound.
Who counts (no combat log on Forever): an enemy player (attackable, not in your group, not your duel partner, not the
opponent of a duel to the death) who has you targeted and is in combat while you take a hit (`UNIT_COMBAT` or falling
health, 2 s either way), or who casts a spell while he has you targeted; at your death the Death Recap (killing blow
with a skull; whoever the death puts into the book anyway stands as "in the book" without buttons); after the fight
the damage meter, only when it is readable and only for an episode that was already open. One episode per fight (a new
attacker while the notice of the last fight still stands joins it), a group shows all attackers; every episode ends
with its notice, or with the fight when there is nothing to ask, and a switch-off or a change into a battleground ends
it at once. After your death the notice waits until the death's notice has gone. Places: the open world
(on by default), battlegrounds and arenas only with their own switch (off by default: other rules there), never in
dungeons, raids or scenarios. Attacks are never shared with guild or friends (not even when you share entries by
hand); "Back up book" carries them (an extra field at the end of the `E` line, role `attack` in the `D` line; older
versions read such a text without error). What the client really delivers is unmeasured: `/dn probe` writes
`probe.grudge` (which proofs worked, episodes, notices, ticks, crosses, let go, whether the meter was readable; the
open questions on their own: `UNIT_COMBAT` on you arrived, your health, "in combat" and "has you targeted" readable or
secret, a secret name; with `/dn debug` the last five episodes).

## Post in the chat (1.5.0)
The word "Post" at the top right of a poster (own book, guild and friends' book, hit list) and in the row menu opens a
small window "Show in the chat": the line as it goes out and the channels that work right now (guild, party or raid or
instance group, say). One click sends one plain line in the plain words of your language, never the words of your
cover, e.g. `[Revenge Book: Grimwald Ashbrand] WANTED · Score 2 : 5 · 131g bounty · last seen Stranglethorn Vale`.
Anybody can read it; at most one line every 10 seconds, never in combat or while the game locks the chat. With the
addon the name in such a line is a link: your own poster of him, else the guild's or friends' one, else a guest poster
that shows only what the line says ("posted by Bertram"); its head follows the kind of the line (wanted, pardoned,
payback), "Copy to my book" only for a line about somebody wanted. A week line opens a plain card "Bertram's week". Tabs of the
window: the line, "My week" (who killed you most this week, payback taken, open debts) and "Discord" (a few lines
marked for Ctrl+C). The payback notice carries a "Post" button when the switch on the House Rules, sheet Guild,
section POST is on (off by default). Never posted: attacks, suspicion, notes, anything read in or copied from someone
else's book, names of guildmates or friends.

## Keys and the nameplate mark (1.5.0)
Key bindings: Esc > Options > Key Bindings, section Revenge Book (no keys set by default): open or close the book,
target into the book (like `/dn add`, with class, level and guild of the target), target onto the hit list, alarm off
and on. After the first `/dn add` typed by hand the chat says once that a key does this for the target (and which one,
when it is set).
The mark over a nameplate (House Rules, sheet Rap Sheet, section NAMEPLATES: off, small, medium, large; the label's
tooltip explains the marks): a red thumbtack with the score "you : them" for the wanted, a grey thumbtack with a light
rim for those who only attacked you, a crosshair stamp for the hit list. Open world only.

## Crime scenes and chronicle (1.5.0)
Crime scenes on the world map: own pins on the map's canvas (no embedded library). A red pin with a skull is a place
where you died, a black pin with crossed blades a place where you took one of your book down (revenge says so in the
tooltip), a light pin in a quiet colour (guild green, friends blue) a place where a guildmate or friend died. Guildmates'
pins carry a small shield, friends' pins a small heart, so they differ in shape and not only in colour. Places closer
than a pin's width on the map as it is shown are one pin with a count (bundled anew when the map's scale changes); its
picture is the scene that comes first in its list, a click opens the list to pick one. At most 40 pins per map (the
newest). A death without a sure killing blow says suspicion ("Here you died; suspicion: Grimwald Ashbrand"), never
"killed you". A pin's tooltip says who killed whom ("Here
Grimwald Ashbrand killed you", "Here Liora Stormwell was killed by Velka Thornheart"), when, where, the spell and who
helped; a click closes the map and opens the book there. A death of a guildmate or friend younger than 10 minutes
pulses: maybe you can still help. A pin needs the map ID and x/y the book stores at every death (since 1.1.0); an older
entry without them stays text, one with a map ID only opens the zone's map ("exact spot unknown").
From the book to the map: every place with a small pin in the margin is a link (deed lines on the poster, the place in
a death file, the rap sheet's kill lines and victim sheet, the chronicle, guild and friends' deed lines, the notice of a
guildmate's death). The map opens on that map and the pin pulses three times; a place without a pin of its own (an
attack) gets the red ring alone. In combat nothing on the map is touched: a click only says so in the chat, pins asked
for in combat come after it.
Closing the map without a pin's click after a click from the book opens the book again.
The switch at the map's bottom left corner (a small book of its own above the pins; its tooltip is the legend of the
pins): crime scenes on/off, period (7 days, 30 days, all; default 30), only open
debts, own scenes, guild, friends. House Rules, sheet Book, section MAP: crime scenes on/off.
Chronicle: the word "Chronicle" next to DEEDS on a poster (red ink, underlined, a link) opens one page of the file that tells the feud in sentences:
first encounter, every deed in order (kills, assists, suspicions and attacks each by their own name), your kills and
revenge noted by hand, entered by hand or copied, bounties, the turning points (even, ahead), who took him down for the
others, pardoned, and the standing now; long feuds are cut in the middle ("… and 9 more"). A turning point is only told when the
kept deeds prove it; when the book keeps fewer deeds than were counted, the chronicle says so once ("Earlier deeds are
no longer in the book") and takes the standing from the counters. Places in it are links too.
`/dn probe` writes `probe.scene`: map API, pins, bundles, clicks from the book, in combat, without a spot, places sent,
received and dropped (with the reason), errors.

## Guild chronicle (1.6.0)
In the guild tab a red ribbon on the book's fold opens two pages over the book (the ribbon or "Back to the book"
closes them; another tab, the manual, the house rules or another selection close them too). Left: the chronicle,
newest first and by day, built from what guild and friends already share (deaths K/R with their spot L, revenge V,
hit list J and E, bounties B); a line opens the killer's poster (own, guild or friends', else a guest poster), the pin
in the margin the map. Right, three views: who has the book (every guildmate heard on GUILD, version, last heard, the
online count from the guild roster where the client has it; "Recommend to the guild" sends one plain line into the
guild chat, at most every 30 minutes), the avengers and the most wanted of the last 7 days (your row with your rank),
the week's card with "Post" (guild chat) and "Copy for Discord". A dot on the guild tab says that something happened
since you last looked. Own deaths only while they are shared. Data: `DeathNoteDB.glog` (holders: 500, 30 days; a ring of
200 events the books do not keep, e.g. a hit list target taken down after the call-off). Other parts add events with
`ns.GuildLog.Add(kind, data)` (with `mapID`, `x`, `y` the place is a link to the map; `merge` = seconds joins events of
the same kind and key into one line with a count). Calls for help and sightings (see below) come in this way: a call of
the guild or a friend (of the group only from a guildmate) and every sighting, sightings of the same enemy within ten
minutes of the line's first as one line ("Grimm seen 3×, last by Bert"); sightings light no dot on the tab. Their pins
in the margin are the map's pins of a call and a sighting.

## Call for help and sightings (1.6.0)
Call for help: a key (Esc > Options > Key Bindings > Revenge Book) or the "Call" button on the grudge notice sends your
position and the attacker (hostile target, else the first attacker of the fight) to guild, party or raid and friends
with the book, at once and also in combat (never in instances, battlegrounds, arenas or a chat lockdown; one call per
30 seconds). The receiver gets the alarm sound, a slip at the top ("Anna calls for help: Ashenvale (other zone),
attacker Grimm", a click opens the map there) and a red pin with an exclamation mark that pulses for 3 minutes; at most
one call per sender per 30 seconds, five per minute; the last 20 calls are kept (`DeathNoteDB.call.calls`).
Sightings: an enemy who killed you or a guildmate or friend in the last 30 days, a hit list or bounty target, seen in the
open world goes with place and layer (read from creature GUIDs) to guild and friends, at most once per enemy every 2
minutes after a random wait of 2 to 6 s, and not when someone else just reported him. The receiver (only for enemies in
his own, the guild's or friends' book or on a hit list) gets his "last seen", a quiet chat line once per enemy every 5
minutes and an amber eye pin for 10 minutes. Switch: House Rules, sheet Guild, "Sightings of my killers to guild &
friends" (on by default; the only switch for sightings, it rules the old `S` as well, sent only for the same enemies). `/dn probe` writes `probe.call` (result codes per channel, in and out of combat); the first try of an own channel (`probe.call.net`)
is now the guided test `/dn probe net` (2.0.0, see "Probes for testers").

## Enemy guilds, feuds, claims, filing (1.6.0)
Every deed keeps the guild the killer wore at that moment (`deed.guild`), revenge the guild of the avenged kill. Wanted >
"Guilds" lists enemy guilds (deaths, standing, members in the book, last seen); "Declare feud" (at most 50,
`DeathNoteDB.feuds`) makes members of that guild who are not in the book give a quiet alarm when seen (once per guild
every 5 minutes, open world only; nothing is sent). Claims: a `V` also goes out when another's bounty lies on the target;
the bounty's owner gets a claim under Unsolved > Claims (1.9.0: Bounties > Claims, before the restart after the update Death Log > Unsolved > Claims; `DeathNoteDB.claims`, 50, 30 days; Paid, Declined, open
again). Filing: entries with only suspicions or attacks, not by hand, no revenge, no hit list, no bounty, no feud guild,
not marked "Keep", silent for 30 play days, go to Unsolved > Filed away at login (1.9.0: Death Log > Filed away) (`DeathNoteDB.expired`, 200; "Take back"
marks them Keep); the book with the filed holds at most 3000 entries (deaths never go). Switch: House Rules, sheet Book,
"File away old suspicions". The game's options have a page "Revenge Book" with a button to the House Rules.

## Friends' book (1.2.0)
The same silent messages as in the guild (protocol version 1), but as whispers to character friends on the friend
list who are online. First a hello to the friends online (at login after 22 to 34 s; a friend who comes online later
after 25 to 40 s; at most 30 hellos per 10 minutes, at most one per friend per 5 minutes, in friend list order). Live
messages only go to friends who answered in this session, i.e. who have Revenge Book, at most 10 at a time. A friend who is
certainly (by full name) in your own guild gets nothing by whisper (they hear it in the guild; only calls meant for
friends alone also reach them by whisper); if the client only gives first names, it whispers when in doubt (duplicates
are merged). Someone who leaves the guild is served by whisper right away. The same person on the friend list and on
Battle.net is one friend (whisper preferred). Only messages from a name on your own friend list are accepted; anything
else is dropped before it is read.

A friend listed without a surname: the hello to friends carries your own GUID; if the friend list gives the friend's
GUID, only a sender with that GUID is accepted (even when the client names the sender by first name only; if the proof
is missing, the status line says so; a name that is already linked waits quietly for its hello, see protocol item 17).
A guildmate listed without a surname gets calls meant for friends alone by whisper. Otherwise the first contact links
the full name provisionally; if a second full name with the same first name shows up, the book accepts nothing from
either of them, the linked name's data stays without alarm, a chat line and the status line name both, and the player
picks one in the "Guild & Friends" tab, view "By guildmate", by right-click ("My friend: …"). "Unlink name" is there too
(it deletes what the name brought in); removing and re-adding the friend also undoes the link (once they are missing
from three scans in a row); `/dn friends` lists the linked full names.

Shared are the same things as in the guild: your own confirmed deaths (since 1.5.0 with the spot on the map, switch
"Send the spot of my death"), your own entries added by hand, your own hit list calls. Never: notes, suspicions, assists, pardoned players, imported entries, copied entries. Everything is stored
account-wide in `DeathNoteDB.friends` (same caps as the guild).

Time limits count your own play days (days on which a character of the account was logged in), never calendar days of
a break you take. A friend removed from the friend list only disappears once they have been missing several times in a
row from the list of every one of your characters that had them, and have not been seen for 14 play days (an empty
list never deletes). A Battle.net friend counts as present as long as they are on the Battle.net list, even offline
(recognized by a checksum of their BattleTag; the tag itself is never stored); otherwise after 60 play days unseen. The
limit for one of your characters only runs on play days on which exactly that character was logged in; a character
that is never logged in loses nothing. The hello asks back per own character and friend (all the way back, as long as
that character has not yet had a complete answer from them). If the server refuses whispers to one friend three times,
only that friend rests; if nothing gets through to several of them, the book stops and says so in the status line.
Switch: House Rules, sheet Guild, "Share with friends" (on by default).

## Hit list (1.2.0)
"Put on hit list" in the row menu, on the poster (when there is no stamp on the photo) or with `/dn hunt`: for the
guild, friends or both, with a short reason (at most 60 characters, one line, cleaned on sending and on receiving).
Shared are name, class, level, reason and who made the call. Everyone can only take back their own call ("Call off the
hunt"); a target stays as long as any call on it stands. When someone with Revenge Book kills a target with their own
killing blow, everyone sees "taken down by …" (a counter on the entry, one message).

Targets trigger the alarm (own switch, on by default); the alarm shows the target's level next to the name; if it is
higher than yours, in warning colour with the gap ("Level 63 (+3)", skull: "Level ??"). In the fourth tab ("Guild &
Friends") the hit list is the first view as soon as there is a call (without calls the view does not exist); the source
(All, Guild, Friends) can be picked as soon as there is a guild and a friend with Revenge Book. New targets from others
arrive as one chat line (1.10.0: as a notice while the notice board is on, see "Notice board and bounty alarm"); every new target that is in sight right now gets the alarm (own switch "Warn about hit list
targets", even when the news switch is off). Since 1.7.0 the same switch also covers a player known only by a bounty
another one posted whose other alarms stay silent (in no book, or listed by hand, guild alarm off, a suspect, under
the threshold): the alarm "Bounty on him" names the bounty, with the usual cooldown, open world only, never for your own
characters or guildmates, a pardoned one, a hidden hit list target, a bounty of your own alone or one of a muted friend,
nor for a player of your own book while the alarm is off (`/dn quiet`);
when he comes onto the guild book or the hit list while it stands, it becomes that alarm. Every alarm (1.10.0: the plain alarm; with a bounty the alarm takes its wanted version, see "Notice board and bounty alarm") names a bounty of
others at the end of its line ("50g bounty from Anna"; several: the total and "Bert +1"; when the line is too long,
first the hit list part goes, then the "+1"), and the line follows a bounty that comes or goes while it stands.
"Hide for me" (row menu) takes a target out of the alarm and moves it,
faded, to the end; nothing is sent. "Call off all mine" in the row menu of one of your own calls (from two on) takes
back all your calls. "Empty guild book" and "Empty friends' book" (House Rules, sheet Guild, More) also remove the other
players' calls on that list; the same call does not come back with the next sync (a new call by the same player does).
Switch "Report hit list news: new, taken down" for the messages about new and taken-down targets. With both sharing
switches off, the hit list and your own calls stay visible and usable in the fourth tab as long as there are targets.

## Bounty (1.2.1)
Since 1.10.0 every way (the word "post" left of the value on the poster, a click on the value or the bounty line, row menu "Post a bounty",
right-click on the poster, `/dn bounty <name>`) opens the sheet "Post a bounty" (see the section of 1.10.0 below): a whole
number of gold from 1 to 99999; Enter sets it, empty or 0 takes it back to the book's own value. Not on pardoned
players (one already posted can be taken back there). `/dn bounty <name> <gold>` posts at once and only takes names from
a book (first name and surname as the game shows them; a typo posts nothing), `/dn bounty <name> 0` takes it back, with
no arguments it lists your own. When a killer is struck
from your own book and is in no other book and not on the hit list, your bounty on them goes too.

A posted bounty shows on the killer's poster (own book, guild and friends' book, hit list) as a line
"500g, posted by you" or "… posted by Anna"; several: the total and the biggest poster ("Bounty 700g: Anna +2"), all
amounts in the line's tooltip; if the line is too wide, the name is shortened. When the poster runs out of room, race
and guild give way first, then the bounty line; "Last seen" stays. On your own poster the total is written large in red
ink. In the lists a small coin sits next to the killer (gone once the bounty has expired).

Shared with guild and friends who have Revenge Book, independent of the hit list; no window, no sound when one arrives (1.10.0: a notice, see "Notice board and bounty alarm").
Everyone sends only their own, nobody passes anything on, everyone takes back only their own. At most 20 of your own per
character, not on your own characters, guildmates or friends with Revenge Book (also on receipt: a bounty on the receiver,
their characters, or guildmates and friends they have heard with Revenge Book under their full name is dropped). Bounties
expire like calls ("Calls last"); someone who leaves the guild loses their bounties in the guild book just like their
calls. The addon pays nothing and checks nothing: it is an announcement, you settle it among yourselves. The book's
automatic value (kills, assists, level, revenge) stays as it was and applies as long as nobody has posted a bounty.

Since 1.7.0 the poster keeps the two apart: the book's automatic value stands under its own word **BOOK VALUE**
(German BUCHWERT; the trade cover's INVOICE is this word now), its tooltip says that nobody can claim it and that a click
posts a bounty of your own; the word **BOUNTY** only stands over a posted bounty (large, red ink). "Show" (chat line,
payback line, Discord block) names only a posted bounty; the book's value never goes into a line. The sort "Book value"
(formerly "Bounty") sorts by the book's value as before.

## Claiming a bounty (1.7.0)
Only a posted bounty can be claimed, never the book's value. When your own killing blow (open world, no duel) takes
down a target on which a guildmate or friend posted a bounty, the chat says "Bounty earned: 50g from Anna for …" at
once and, a moment later, the slip "Bounty earned" shows the target, the gold and the poster; a click on it opens
Unsolved > Claims (1.9.0: the notice "Bounty cashed" opens Bounties > Claims, see Bounties tab). When a notice of the same kill stands (payback, taken down), it stays and the slip follows it; several
posters of one kill give one slip ("100g from Cora +1") and one chat line each. The poster gets the slip "Bounty due" as
in 1.6.0. A chat line tells the shooter when the poster marks it paid, declines it, has no such bounty (taken back,
expired, already paid to someone else, killed before it was posted), or opens it again; unconfirmed to open is silent.
A slip that a notice without a queue (an own death, a payback) pushes away within two seconds comes back after it.
(1.9.0) A bounty on half a name (an entry by hand without surname, key `Name-<realm>`) counts for the player with that
first name by the rule of the book for such entries (`Store.Promote`): also before the poster's own book has seen him.
When the killer's book knows two or more players of that first name with a surname (own, guild's or friends' book, the
ring Seen), it is ambiguous and nothing is claimed. An own entry without surname learns the full name only from your own
sighting (the same rule); a message of another book never renames it, also not a `B` on a full name with that first
name (it may mean another player). When your book learns it, your bounties on the half name move there (taken back on
the old key, posted on the new), and a claim made on the half name follows its bounty. Until then a bounty on the half
name and one on the full name stand as two targets.

One bounty, one paid claim: several claims may stand open on the same bounty (every valid kill, also a later one, also
on the bounties of several of your characters). The poster decides: marking one paid declines the other open ones on
that bounty by itself and takes the bounty back; while one is paid, a further kill on it gets "no bounty". Declining
changes nothing for the others. A kill counts when the bounty stood at the time of the kill, even if it has expired or
was taken back by the time the claim arrives. The shooter's book sends the claim again by itself (also after the poster
was offline or on another character) as soon as it hears the poster online, for up to 30 days.

Unsolved > Claims (1.9.0: Bounties > Claims) shows both ways, each under its own head once something is owed to you: **You owe** (claims on your
bounties: Paid, Decline, Open again; the sheet of an open one says that Paid also takes your bounty back, names further
open claims on the same bounty, and a chat line confirms it afterwards; a bounty of another of your characters is taken
back by guild and friends only once that character is online, and sheet and chat say so; a claim whose bounty is paid
to someone else shows no Paid or Open again, only to whom it is paid) and **Owed to you** (bounties you earned, with
their state: unconfirmed, open, paid, declined, no bounty). "Unconfirmed" means the poster has not confirmed yet (not
online, on another character, or an older version); the claim goes out from the character that made the kill, and the
sheet names him and says what to do next. "Remove from list" takes one of
yours out once it is settled, or after 30 days unconfirmed. After a click on the sheet its buttons wait half a second
(a double click never hits the button that took the place of the first). The switch Open | Claims | Filed comes as soon
as there is something either way; the number on "Claims" counts the open claims on your bounties. The red number on
the tab counts suspicions and open cases only, never claims: a claim on your bounty shows as the slip "Bounty due" and
under Claims (1.9.0: see "Unsolved in the Death Log"). Data and messages: see the guild protocol below.

## Posting a bounty: the input (1.10.0)
**Typing is no longer cut off.** The book rebuilt its right page at every sighting and guild message and hid the poster
for a moment; the game takes the keyboard from a hidden field, so the bounty field on the poster cancelled itself while
you typed. A refresh now never hides the surface that holds the keyboard focus (the list and the rest of the page still
refresh). Esc in a sheet with a field (Put on hit list, Read in, Back up) leaves the field first, then closes the
sheet, then the book.

**One way to post.** Every poster that allows a bounty (own book, guild and friends' book, hit list) has the underlined
word "post" ("change" when one is yours) left of the keyword over the value (BOOK VALUE / BOUNTY); that word, the value, the
bounty line, the row menu, the right click and `/dn bounty <name>` all open the same sheet with the name set and the
keyboard in the gold. The sheet names the target in its head ("Bounty on Grimm Bart"), the gold field is framed, shows
a pale 50 while empty and takes digits only; quick picks 10, 50, 100, 500; the button says what happens ("Post 50g",
"Change to 50g"); "Take yours back" is a button of its own. After posting: a chat line and Bounties > Posted with the
target. Esc in the sheet's fields closes the sheet at once (the book stays open). The key binding "Bounty on my target"
opens the book on Bounties with the sheet for the hostile target (empty without one), in combat too. The poster's own
small field of 1.2.1 is only used when BountyUI.lua is missing.

## Bounties tab (1.9.0)
The third tab, "Bounties" (between Death Log and Guild & Friends), is always there, also empty (then its page says what
will stand there and how to post one). Its number counts the targets with a standing bounty (own, guild, friends; one
per target); while a claim on a bounty of yours waits for your decision it shows the number of open claims instead, in
red (also when no bounty stands any more). Three views, the words at the
top right: **Posted** (every bounty that stands, one row per target, most gold first: the sum, who posted, last seen;
"yours" when one is yours), **Claims** (the claims of 1.7.0, moved here from Unsolved) and
**Cashed** (see below). The slips "Bounty due" and "Bounty earned" open Bounties > Claims; "?" in the tab opens the
chapter Bounty.

A row of Posted shows the target's sheet on the right: the sum large in red, one line per poster with his amount, last
seen, and three buttons: "Post a bounty" (or "Change yours"), "Take yours back" (only your own) and "Into my book"
(takes him into your own book: from the guild or friends' book as "Take over" does, a name known only by a bounty by
hand as `/dn add` does; then the alarm knows him). When he is in your book already, the button says so and opens his
poster. The book pays nothing and checks no gold: the sheet says so.

"Post a bounty" at the top left opens a sheet: name (filled with your hostile target, if any), whole gold 1 to 99999,
and in plain words who will see it ("Seen by 12 in the guild and 3 friends with Revenge Book": guildmates heard with the
book, friends who answered; nobody: it says so). A name in no book goes into your own book by hand first (the rules of
`/dn add`: without a surname the realm is the second part of the key). Refused, with the reason in red on the sheet: no
name or digits in it, an amount outside 1 to 99999, your own characters, guildmates or friends with the book, a pardoned
one, more than 20 of your own. The old ways lead to this sheet since 1.10.0 (the value on the poster, the row menu, `/dn bounty <name>`).

**Cashed**: the last 50 cashed bounties this book knows, newest first, one row per kill: your own killing blows on
bounties of others, claims on your bounties, and what guild and friends cashed (heard through `V`), with who took part.
The mark at the right of an own row is the state of its claim ("unconfirmed", "open", "paid", "declined", "no bounty";
with several posters the least settled one). The sheet of a row names the target, every poster with his amount and
state, and who of the group was there. At the bottom left your balance: "You: 3 cashed, 140g · 1 paid out to you, 50g"
(your own killing blows; declined and "no bounty" do not count; the second part only when a poster paid you). Data: `DeathNoteDB.payday` (see the protocol, item 25).

**The notice "Bounty cashed"** replaces the slip "Bounty earned" of 1.7.0: the stamp BOUNTY CASHED, the kicker PAYDAY,
the sum large in red, the target and the posters, who of your group took part, the points of the kill (while the rap
sheet is kept), a sound of coins (`Media/Sounds/muenzen_1..5.ogg`, at the alarm's volume and channel; until the game was
restarted once after the update the client does not know the file, then the reward sound of the revenge notice plays)
and, in German and English, a dry remark. It waits like every guild notice, stands where `/dn move` put the notices,
comes again when a notice without a queue pushes it away within two seconds, a click opens Bounties > Claims, a right
click closes it. Its button "Announce in guild chat" writes one line into the guild chat (a click, always allowed;
`Share.Send`: never in combat, never in a chat lockdown, at most one line per 10 seconds; never in an instance, never
without a guild, never twice for one kill); it goes once the kill was announced.

**Who took part**: a group kill your own book proves (a mate's killing blow plus your proof, as for the rap sheet:
`PLAYER_PVP_KILLS_CHANGED` or an honour line; also while the rap sheet is off, which then books nothing) on a target with
a bounty of others gives you the slip "Bounty assist" ("Killing blow Anna, 50g from Bert") and a chat line, and goes out
once as `W`. The shooter (notice, Cashed) and the poster (the claim's sheet) then see "With Cora, Dora" (four names, then
"+n"). The book shares no money: the claim stays the shooter's, the poster sees who was there and settles it himself.
Without a killing blow of somebody with the book there is no claim, as before.

**Guild and friends** hear it (friends only when it concerns them: their own bounty, or he killed them): a quiet chat line "Anna cashed the bounty on Grimm: 50g from Bert" (switch "Report hit
list news", never for a kill you took part in), an entry in the guild chronicle (kind "cashed", it stands for the
revenge line of the same kill) and in Cashed.

**Announce in the guild chat** (House Rules, sheet Guild, section POST: "Announce cashed bounties in guild chat", off by
default): the shooter's book writes one line per kill about 4 s after it, "Revenge Book: Anna cashed the bounty on Grimm
Bart: 50g. Posted by Bert. With Cora." in the plain words of the language (posters and helpers only when they are
guildmates; a friend outside the guild is never named there), several posters of one kill as one line with the sum; in
combat it waits for the end of the fight, then tries up to three times. Whether the client takes a chat line without a
click is unmeasured: `/dn probe` counts the lines sent and whether the own line came back (`probe.payday`, auto and click
apart). The button on the notice is the sure way; a line still waiting when you reload or log out is not sent
later by itself, the sheet of that kill in Bounties > Cashed keeps the button until something went out.

Without the new files (after an update while the game ran: the client loads new files only after a restart) the tab is
missing, the claims stay in the Death Log, view Unsolved, "Cases · Claims" at its bottom left (as in 1.8.0, one view
further in) and the line about 1.9.0 waits for the restart.

## Debts and paying out (1.10.0)
A bounty is a promise to the guild. When a guildmate or friend takes down your target, the book makes sure you notice,
remember and pay, and that the guild sees who pays.
- **Bounty due**: the notice of the poster (stamp BOUNTY DUE, the sum large, "Anna took down Grimm Bart. You owe Anna
  50g.", who was there, the button "Show debts", a gong). Claims of one moment (a login) make one notice with the sum.
  Never in combat, an instance or a battleground: it waits for the end of it. Your own kill notice comes first.
- **The book of debts** (Bounties > Claims): under "You owe" the sum ("in all 130g · to 2"), one row per debt ("Anna" /
  "50g · for Grimm Bart · 2 h ago"), the open ones first and the oldest on top, the settled ones pale below. The sheet
  says what to do ("Send Anna 50g by mail or hand it over in a trade. The book sees the payment and tells Anna.") and has
  Mark as paid, Decline and, while the mailbox is open, Prepare a letter. The minimap tooltip says "You owe: 130g (2)".
- **Reminder**: once per session after the login (not in combat) one chat line names the debts older than a day, each
  at most once a day.
- **Paying**: the book never moves gold and never presses a button for you. At the mailbox a small bar of its own next
  to the mail window lists your debts; a click switches to Send and fills in name, subject and gold, you send it.
  A letter with gold to the shooter (prepared or written by you) is booked as paid once the game says it went
  (`MAIL_SEND_SUCCESS`); a trade with gold from you once the game says the trade is complete. Only with the shooter's
  full name, never another realm, the oldest debts first, never twice; too little books nothing and says so. Every
  way ends in the one way of the button Mark as paid (the other claims on the bounty are declined, your bounty is
  taken back, the receipt goes out); "Open again" undoes any of them.
- **Receipt and honour**: the shooter gets the notice "Paid out" ("Bert paid you 50g for Grimm Bart", "It is waiting
  in your mailbox", the coins). You get the slip "Debt settled". Guild and friends get one quiet chat line under the
  news switch and see the row in Cashed as paid; the line "cashed" of that kill in the guild chronicle says "paid"
  once every poster of that kill paid (the same line, nothing twice); until then only the payer's share shows as paid
  on the sheet. Paying habits as a line, not a pillory: next to a poster on a
  target's sheet "pays reliably: 4 paid out" (only what is good: about others the book never says "open", a missed
  receipt or an older book would stand there by mistake), on your own file "Debts of honour: 5 paid out, 310g · open:
  0", in Cashed "you paid out 2, 100g". Only from what the book heard.
- Switches (House Rules, sheet Guild, page 2): "Notices for bounty debts" and "Remind me of open debts at login", both
  on by default. With the first one off the poster gets the slip "Bounty due" of 1.9.0.
- Not measured in the game: whether the client fills the mail fields this way, the name form the mail wants (the book
  fills "Name Surname"), the end of a trade (`UI_INFO_MESSAGE` with `ERR_TRADE_COMPLETE`) and the trade partner's name
  (`UnitName("NPC")`). Without any of them that way stays silent; Mark as paid always works. The probe keeps
  `probe.debt` (which pieces the client has, what was booked how) at logout and with `/dn probe`.
## Notice board and bounty alarm (1.10.0)
**The notice board.** When a guildmate or friend with the book posts a bounty or puts somebody on the hit list, the
book shows it once as a notice: the kicker BOUNTY (a call: the hit list's word, German ZUR JAGD), the gold large in red
ink (a call: the target's name), the sentence "Anna puts 50g on Grimm Bart" ("Anna raises it to 80g on Grimm Bart";
when others posted too: "now 130g in all"; a call: "Anna declares open season on Grimm Bart: <reason>"; a call and a
bounty of one player at once: one sentence), a second line ("In your book: 2× killed", else level and where he was
seen last) and two small buttons: "Into my book" (not when he is in it) and "Bid too" (the sheet "Post a bounty" with
his name). A click opens Bounties > Posted with him chosen (a call: the hit list), a right click closes it; it waits
like every guild notice, stands where `/dn move` put the notices, and comes back when a notice without a queue pushes
it away within two seconds. The sound is the quiet quill of the stock. A raised bounty counts as new, a lowered one or a repeat in a sync
does not; what the book reported stays reported after `/reload` and on the next day until the bounty or call ends the
way the book ends it (taken back, paid and taken back, a complete answer without it, expired, the poster gone;
"Empty guild book", a sync or a reload are no end), then one posted again is news. One poster on one target gives at
most one notice in 30 minutes: raises and a bounty taken back and posted again in that time are kept quietly (the book
shows the sum anyway); another poster on the same target is a notice of its own
(`DeathNoteDB.announce.seen`: per target and poster the gold reported and when, at most 300, 30 days, cleaned when the
book loads; an older book ignores it). Not annoying: what arrives in the first 40 seconds after logging in or in one
wave is one notice ("3 new bounties, 240g in all" · "Highest: 100g on Grimm Bart from Anna"); in the running game at
most one notice per 60 seconds (more gather in the next one); never in combat (after it), never in an instance,
battleground or arena (when you are out), never over another notice (after it); never for your own characters as the
poster, a muted friend, a target hidden for you, a pardoned one, your own characters or guildmates as the target. A
target the alarm shows right now gets no notice. Switch "Show new bounties and hunts as a notice" (House Rules, sheet
Alert, on). Off: one quiet chat line per bounty (more than three at once: one line with the sum) under "Report hit list news"; calls
keep their chat line of 1.2.0. So this switch decides the windows and "Report hit list news" the chat lines (switched off news
do not stop the windows; decided after the hunt, L12). Who posts a bounty gets, after the chat line of 1.2.1, a second one with how many got it
("Seen by 12 in the guild and 3 friends with Revenge Book", the words of the sheet). Inside: `Bounty.lua` and `Sync.lua`
fire `BOUNTY_ARRIVED` and `HUNT_ARRIVED` for data new to the book (never for an own character as poster), `Notice.lua`
gathers and decides, `Extras.Board` shows. No new message kind.

**The wanted version of the alarm.** A target with a posted bounty (of others, never of a muted friend; with them your
own) or, when he is in a book, a call of others on the hit list gets its own head: "BOUNTY 130g" (all of it; German
KOPFGELD), without gold the hit list's word. Below the name, in a line of its own in the warning colour, never cut:
"Anna has put 50g on him" (several: "Anna, Bert +1 have put 130g on him", yours too: "…, you 20g", only yours: "You
have put 50g on him", a call: "Bert declared open season: <reason>"); when it does not fit, one name with "+n" and a
short reason, then without your own part (the head has the sum) or without the reason, in the smallest size, last that
on two lines while the line below gives way. Otherwise the line of before stays below it in one line (the bounty no longer at its
end: nothing twice; what gives way: the place, "last", the hit list part, then all but the count of the deeds, last
the level alone). A short lead of coins plays before your alarm sound, and the edge pulse takes the warning colour.
It follows a bounty that comes or goes while the alarm stands. Whether and when the alarm rings is exactly as in
1.9.0 (cooldown, open world, `/dn quiet`, threshold, switches, pardoned, hidden, muted friends; a test counts the
alarms per player over a random run against the real code of v1.9.0). A hit list target without gold keeps its alarm
of 1.9.0 (its head already says it), the victim alarm keeps its calm look, the sample of the placing mode stays the
plain sample (same size and anchor).

Without the new file (an update while the game ran: the client loads `Notice.lua` only after a restart) no notice
comes, the switch is not on the sheet, bounties arrive silently and calls with their chat line as in 1.9.0; the
wanted version of the alarm is there (it lives in `Alert.lua`).

## Revenge (1.2.1)
"Note revenge" counts one revenge by hand; for about 8 seconds afterwards the same button reads "Undo" and takes back
exactly that revenge (its message goes too; a double click does not count twice and does not undo right away, "Undo"
only works after half a second). Later: "Take back one revenge" in the row menu or by right-click on the poster, as long
as there are revenges noted by hand. Revenge the book detected itself (own killing blow, honor) stays; it is counted
separately (`revengeHand` on the entry, additive; plus the times `revengeHandAt` and `revengeAutoAt`, so that "last
revenge" shows the newest one left after taking one back). Revenge from books of 1.2.0 and older counts as detected.
Stamp, counter, the book's bounty and rank follow the counter; a milestone already shown ("first revenge") does not come
back. (1.3.0) With the rap sheet on, list, poster and tooltip show the score "you : them" in place of
the revenge count, and the rank follows the open debt (see Rap sheet and repute).

Avenged for you: when someone with Revenge Book kills, with their own killing blow, a killer who stands in the guild or
friends' book for killing others, that goes to the guild, or only to the friends that killer killed. Anyone whom this
killer hurt in their own book (kill or assist) gets a chat line "Anna took down Grimm Bart for you." with the short
revenge sound, no window; everyone else only sees it on the poster ("Avenged by Anna 2×", several: "Avenged by
Anna +2", all with counts in the tooltip) and in the row of the guild and friends' book ("avenged 3×"). If the killer is
also a hit list target, there is only the taken-down message; both counters count (if the taken-down message does not
arrive, "for you" shows once). Only the one actually killed counts: if the tracker or your own book knows them by full
name, the same first name of another killer does not count (this also applies to "taken down"). The stamp REVENGE TAKEN
stays reserved for your own revenge. Switch: "Report hit list news: new, taken down".

## Rap sheet and repute (1.3.0)
Your own killing blows on players and, since 1.3.1, kills of your group you took part in, kept account-wide in
`DeathNoteDB.ledger` (`Ledger.lua`, rank data in `Ranks.lua`). Since 1.9.0 only your own rank, path, sum of points and
notches are shared (the ranking below, switch "Share my rank" on the House Rules sheet Guild, page 1, on by default); with the switch off nothing of it is.

**Detection.** `PARTY_KILL` with your GUID or your pet's as the attacker. Since 1.3.1 also a group kill: a
`PARTY_KILL` by a member of your party or raid (or their pet) on an enemy player counts for you when a proof that you
took part comes from 1 s before to 3 s after it (`Ledger.PROOF_BEFORE`, `Ledger.PROOF_AFTER`):
`PLAYER_PVP_KILLS_CHANGED` or an honour line of any form. Measured on Forever (probe of 13.11.2026, the group
member's killing blow): `PLAYER_PVP_KILLS_CHANGED` 0.4 s and the honour line (without the victim's name) 1.0 s after
the `PARTY_KILL`. Each proof counts for one `PARTY_KILL` only (per kind). Your own kills on players take their proofs
first, so a proof that comes after your own kill never books a group member's kill out of your reach; among the group
members' kills a proof goes to the kill that already has the other kind of proof, then to a victim that is your target
or was in sight in the last 10 s, then to the oldest. A proof that comes before your own `PARTY_KILL` can still book
an older kill of a group member (what is booked is never taken back; the measured order is `PARTY_KILL` first). Any
honour line counts as a proof, also honour from another source within the window. Right after a loading screen a
proof books nothing for 5 s unless a kill is waiting for it. Without a proof nothing is booked; a victim who is grey
for you probably brings none (the game counts honourable kills only; unmeasured), so a group kill on a grey is
probably not booked.
Not booked: non-players, your own faction, the opponent of a duel to the death, anything inside an instance (dungeon,
raid, battleground, arena), the same victim again within 10 s (by GUID: a group member's killing blow and yours on
the same victim are one kill). The honour line with the victim's name (`COMBATLOG_HONORGAIN`, made into a pattern)
is a fallback for kills without `PARTY_KILL`; it books nothing while `Ledger.HONOR_FALLBACK` is false (the default;
that form of the line was never seen on Forever). Kills by totems, guardians, traps or damage over time without a
`PARTY_KILL` are not booked. `/dn debug` writes each case without names to `DeathNoteDB.probe.kills`.

**Score.** "you : them" per player: you = your kills on them (killing blows and group kills), at least the revenge the
book recognised (plus kills before they were in the book), plus revenge noted by hand; them = their kills in your
book. States: open (they lead, or 0 : 0 in the book), settled (equal), overpaid (you lead), victim (only in the rap
sheet), pardoned, suspect. Revenge read in by "Import book" (`revengeForeign` on the entry) is foreign data and does
not count for you. The book's own bounty reads "you" as its revenge count, so it is never higher than in 1.2.x.

**Points per kill** (four accounts: r Infamy, e Honour, j Hunt, s Protection). The level colour is the game's, seen
from your level at the kill (grey after the classic formula):

| Level colour of the victim | Infamy | Honour | Hunt | Protection |
|---|---|---|---|---|
| grey | 4 | | | |
| green | 2 | | | |
| yellow (−2 to +2) | | 3 | | |
| orange (+3, +4) | | 2 | 3 | |
| red (+5 to +9) | | 1 | 6 | |
| skull (+10 or "??") | | | 10 | |
| unknown | | 1 | | |

Then, in this order: payback (they led before the kill): Infamy 0, Honour +2; protection (they killed someone else in
the guild or friends' book): Infamy 0, Protection +4; on the hit list by someone else: Hunt +3; a bounty posted by
someone else: Hunt +5 (no Hunt for greys); in a group (also a group kill with another one's killing blow): Honour and
Hunt halved, Infamy and Protection in full; the same player again within 10 minutes: Honour, Hunt and Protection 0,
Infamy at least 2. Wear per victim over 24 hours: the 1st to 5th kill count 100, 80, 60, 40, 20 %, from the 6th on
nothing. Each value is rounded and stays at least 1 where it was above 0.

**Ranks.** The sum of the four accounts gives the rank (`Ranks.THRESHOLDS`):

| Rank | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Points from | 0 | 10 | 25 | 50 | 100 | 175 | 300 | 500 | 800 | 1250 |

The path is the biggest account of a sliding value (each kill: value × 0.98 + points), named from 10 counted kills or
rank 3; another account takes over only when it is 15 % bigger. Ranks 1 and 2 have one name for all paths, ranks 3 to
10 one per path and per cover with names of its own (The Old Parchment takes those of The Black Book), in German and
English (`Ranks.NAMES`); other languages show "Rank 6 · Path: Honour".
The needle runs from −100 (ruthless) to +100 (honourable): 100 × (Honour + Protection − Infamy) / sum of the sliding
values. Hunt pushes it to neither side, but it counts in the sum and so draws the needle towards the middle.

**Awards and bests.** Six awards (two hidden until earned; names and conditions in `Humor.lua`, German and English)
and three bests: the biggest level gap of a kill, the longest streak of kills without dying, the fastest payback
(gap and payback only from your own killing blows, like the award for payback on the same day; a group kill counts
for the streak).

**In the book.** Fifth tab "Rap Sheet" while the rap sheet is kept (1.3.1: from the start; with no victim yet the left
page says what will stand there): your file, the latest 60 kills, a sheet per victim with the scene (zone and time),
up to 200 victims (the oldest one not in the book goes first). A chat line after each own kill (a group kill adds
"With your group."; its kill line carries one tag, "group" unless "kicked" or "revenge" applies, and its tooltip
always says "With your group."), a notice for a new rank or an
award (after combat), the score in list, poster, tooltip, alarm line and revenge notice, the game tooltip "RAP SHEET:"
over a victim. Clearing the rap sheet removes victims and kill list; rank, points and awards stay. Switched off ("Keep
a rap sheet"), nothing is booked, tab and score disappear and the book ranks as in 1.2.x; the data stays.

(1.6.1) The sheet of a victim also lists his deeds below the own kills (`RS.Deeds`, `RS.FillDeeds` in `UI.lua`): the
deeds of the own book (every own character, with their role) joined with what guild and friends sent, newest first,
the same deed once (an own killing blow stands in the shared list with the same time and victim), five lines, the last
one naming the rest. Nothing new is stored or sent. The row's tooltip names his latest victim; a victim known from the
guild book alone opens that poster by the click on his name. Test: `tests/ui/fix161_opferblatt_taten.lua`.

**Victim alarm** (`alert.victims`, off by default): a player you killed more often than they killed you, your last
kill on them at most 14 days ago, not pardoned, shows up: a quiet popup with the score and a soft sound, once per 10
minutes per player, never in front of the book's own alarm. **Settled scores** (`alert.settled`): `always` (as for
everybody), `quiet` (soft sound, no flashing edge) or `off` for killers whose score is settled or overpaid; open cases
are never touched.

## Ranks, ranking and Seen (1.9.0)
**The file.** Four account lines in a fixed order (Honour, Hunt, Protection, Infamy) with a short line of what earns
each, your path in full ink; the ladder of the ten ranks (reached ones filled, the next with a ring, ranks 9 and 10
named only once reached); the award given last under each row of awards; the word "Latest kills" opens the list. Above
rank 10 every further 250 points (`Ranks.NOTCH`) cut a notch: "Rank 10 · Path: Hunt · 3 notches", the bar runs from
notch to notch. `ledger.notch` keeps the notch reported last; a book from before 1.9.0 reports none of those it has.
**Events.** A new rank comes as a notice with the stamp PROMOTED, a new notch with NOTCHED, the stock's gong (level 3,
silent with "no sound"), a click opens the Rap Sheet, a chat line under "Report own kills in chat"; never in combat.
The minimap tooltip and the chat line after a kill name the way to the next rank or notch.
**Ranking.** The Rap Sheet's view "Ranking" (top right, next to "Victims"): everybody of guild and friends with the
book who shares his rank, and you, the most points first, a head row "Place 3 of 12", the source All | Guild | Friends
at the bottom. A long list opens rolled so that your own row is in sight. The own file names the place ("Place 7 of
13", red ink at the left of the points; alone in the list or not sharing: "Ranking"); a click opens the view. With
"Share my rank" off you neither share nor ask, so you do not see the others either: the view shows no rows and no place,
only the sentence that you do not share and that the switch is in House Rules, sheet Guild. Wire: message `G` (protocol, item 26).
**Seen.** The third view of Wanted: the enemy players the tracker had in sight in the last day (open world, the other
faction; at most 60, one row each, `DeathNoteDB.seen`, never sent), with class, level, zone and time; a click opens his
poster, else a sheet with the exact time, where you were (your own position), "Add to book", "Post a bounty" and the
map. `ns.Seen.Last(key)` gives other parts of the book the latest sighting (`t`, `zone`, `subzone`, `mapID`, `x`, `y`, `level`,
`class`, `classLoc`, `skull`; the bounty sheet takes level and class from it when no book has them).

## Covers (themes, 1.3.0)
Four covers: The Black Book (`notebook`, the look of 1.2.2 and the base of every other cover), Privateer's Ledger
(`harbor`), The Workshop (`trade`) and, since 1.8.0, The Old Parchment (`parchment`: an old book of aged parchment,
sepia ink, dark warm leather, a wax seal; it has no words of its own and speaks those of The Black Book). A cover sets colours, textures, stamps, fonts per role (the client's
fonts; since 1.8.0 also a font of its own for the band, see below) and its show words: book title, tabs, page heads,
stamps, alarm titles, the currency of the book's bounty, the welcome and the empty pages, and the top title (PUBLIC
ENEMY No. 1, HIGHEST BOUNTY, BEST CUSTOMER). Buttons, menus and switches keep their names in every cover.

The band (1.8.0): the strip at the top with the book title, the tabs, "?", the cog and the cross looks different in
every cover. The Black Book keeps its band and the client's fonts unchanged. Privateer's Ledger writes its title in
Pirata One and its tabs in Mate SC on riveted plates (the open tab polished brass) above a brass rail; The Workshop
writes title and tabs in Special Elite on index tabs (the open tab a light card) above the cards' red line; The Old
Parchment writes its title in Metamorphous and its tabs in Amarante on leather flaps (the open tab a flap of
parchment) above a stitched strip. The cover's own font is used only for these fixed words, never for player names or
running text, only in the languages whose words it covers completely and only for a text whose every character it
has; elsewhere (Russian, Ukrainian, Korean, Chinese for the tabs and for the localised titles) the band keeps the
client's fonts. In a band of its own every tab is written in one size, fixed for the book so that five tabs with
three-digit numbers fit; it does not change with the numbers. The fonts ship unchanged in
`DeathNote/Media/Fonts/<name>/` with their licence. A client that has not loaded the new files yet (an update without a
restart) writes the band in its own fonts and shows the tabs and the rail as plain areas in the cover's colours (each
cover names them as fallback colours), readable, until the next start (not measured in the game). Choice: House Rules, sheet Book, row "Cover", `/dn theme <name>` or the
first-start window; stored as `ui.theme` (an id), active after `/reload`. A new cover comes with new files, and 1.8.0
also with new fonts: after such an update restart the game once (a `/reload` loads no new files), then `/reload` is
enough (1.8.0; not measured in the game). An unknown or missing id falls back to The
Black Book without a word. Nothing of a cover is stored except its id.

How a cover is built:
1. `DeathNote/Themes/<id>.lua` (id: lower case letters, digits, `_`) calls `ns.Theme.Register("<id>", { ... })` with
   pure data, nothing else. Fields (schema in `Theme.lua`): `order` (place in lists), `nameKey` (language key of the
   name), `color` (roles in `Theme.COLORS`, `{ r, g, b [, a] }` or `"#rrggbb[aa]"`), `tex` (`Theme.TEXTURES`, a file
   in `Media/` or a client path), `tint` (a colour laid over a texture), `stamp = { blank = ..., baked = ... }`
   (`Theme.STAMPS`: frames without text, optional pictures with burnt-in text), `fallback` (colours when a texture
   file is missing), `font` (role → `title`, `hand`, `body` or `type`; 1.8.0 the roles `band` for the book title and
   `tab` for the tabs), `tone` (opacity of ink per role), `words` (id of the words file). 1.8.0: `face` (an own font
   per role of `Theme.FACES`, `band` and `tab`: `{ file = "Fonts\\<folder>\\<file>.ttf", langs = "<codes>",
   size = { [11] = 13 }, chars = "0021-007E ..." }`; `langs` lists exactly the languages whose words of that role the
   font covers, `chars` exactly the characters of the file (every text is checked against them before the font is
   used), both checked by `tests/ui/band180_schrift.lua`; `size` optionally maps a size of the role onto another of
   `Look.SIZE`) and `band` (`Theme.BAND`: pictures for an inactive and the open tab, 64 x 32 for a tab 24 high, drawn
   with their ends kept and the middle stretched; a rail under the band; `cap`, `inset`, `railH`, `mark`); the colour
   roles `tabOn` and `tabOnAccent` are the text and the red number of the open tab. A cover with band pictures also
   sets `fallback.tab`, `tabOn` and `rail` (the mean of each picture), shown until the client knows the files and
   checked for contrast by `tests/ui/band180_rueckfall.lua`. Anything left out comes from `notebook`;
   `Themes/trade.lua` is a short example.
2. Words: `DeathNote/Locales/Themes/<id>.lua`, one `Locale.RegisterWords("<id>", "<code>", function(T) ... end)` per
   language, only keys of `Locale.THEME_KEYS` (see `TRANSLATING.md`). German and English carry the same keys. The name
   (`nameKey`) goes into all 21 language files.
3. Media: textures as TGA from `tests/ui/make_media.sh` (ImageMagick, fixed seeds; `bash tests/ui/make_media.sh <part>`
   with the parts `all`, `base`, `kit`, `harbor`, `trade`, `parchment`). Files of a cover are named `<id>_*.tga`; the grey
   kit `g_*.tga` is shared and tinted. Edges a power of two, 32-bit, uncompressed (checked by the UI suite). A picture
   in place of one of the black book (`parchment_paper.tga` for `paper.tga`) has its edges and packs no bigger in the zip.
   Fonts (1.8.0): a free font (SIL OFL or Apache 2.0) as published, not subset or renamed, in
   `DeathNote/Media/Fonts/<folder>/` next to its licence text, at most 250 KB per file and 700 KB together, recorded in
   `tests/ui/band180_schrift.lua` and in the table below.
4. TOC: the words file after the 21 languages and before `Theme.lua`, the theme file after `Theme.lua` and before
   `Alert.lua`; the same files in `M.FILES` of `tests/mock_wow.lua`. Rank names per cover: `Ranks.NAMES` (optional,
   else those of `notebook`). A cover without `words` speaks the words of `notebook` (`parchment`).
5. Tests a new cover must pass: `tests/test_theme.lua` (schema, files exist, every `<id>_*.tga` named by its cover),
   `luajit tests/test_locales.lua` (also `STRICT=1`: words, length limits, name in 21 languages, TOC order), the
   contrast guard in `tests/ui/gesamtschau.lua` (every cover is measured), `tests/ui/theme_guard.lua` and
   `tests/ui/layout_guard.lua` with the cover as the stored choice (`DN_THEME=<id>`), the contrast of every role
   (`luajit tests/test_theme_parchment_kontrast.lua <id>`), then `bash tests/run.sh` and `bash tests/ui/run.sh`.
   The House Rules, `/dn theme` and the first-start window list the covers from `Theme.List()` by themselves. The
   manual does not: its paragraph on covers (`MANUAL_RULES_4`, 21 languages) needs `{theme_<n>}` for a new cover and
   `UX.MANUAL_WORDS` in `UI.lua` its key (a cover that is not loaded is left out of the sentence, `GF.ManualText`).

## First start (1.3.0)
Only on a new installation (no saved data before this login): 3 s after the first entering of the open world, never
in combat (it closes when a fight starts and comes back after it) or in an instance, one window asks for the language
and the cover (1.8.0: four covers in two rows of two; three per row at most, never one cover alone in the last row when
two per row avoid it, `Start.TileCols`). "Go" takes both at once, without `/reload`; Esc or the cross keeps the client's language and the
default cover. Members of the guild known to `Humor.lua` find The Workshop picked in advance. `/dn start` shows the
window again. Players with data from before get one chat line instead (the book now comes in other covers), once.
Marker: `firstRun` in the settings (`"new"` = the window is due, `"done"` = asked or told; absent = data from before
1.3.0).

## Moving the alarm and the notices (1.6.4)
The alarm stands at the top in the middle by default (190 units below the top edge). To put it elsewhere, type
`/dn move` (or `/dn anchors`) or press "Move alarm" in the book (House Rules, sheet Alert, next to "Test alarm"; the
book closes). The placing mode shows an anchor for each piece that appears on its own, each a sample with its name in
its head and "Drag to move" on it: **Alert** (the alarm), **Notice** (after a death, a revenge, a guild death, a rank;
with the room of its stamp and, with Humor on, of the remark's strip), **Call for help** (the slip of a help call) and
**Grudge notice** (the small notice on the right after an attack, where you tick who goes into the book); and a bar
with "Reset positions" and "Done". Windows you open yourself (the book, the window "Show", the guest poster from a
chat link) are dragged directly and keep their place too. `/dn move on`, `/dn move off` and `/dn move reset` do what
they say; any other word only shows the help line. Drag a sample with the left mouse button; its place is kept when you let go
(`alert.point`, `notice.point`, `call.point`, `grudge.point` in the saved data, never in `layout-local.txt`). Done:
right-click a sample or the bar, Esc, "Done", or `/dn move` again. The mode never starts in combat (one chat line says
so) and ends at once, before anything else, when combat starts, you die, a loading screen comes, the book opens, or a
new real alarm, notice, help call or grudge notice comes; that one then shows as always, at its kept place, and one chat
line says the mode ended. Alarms standing or waiting when you start it give way; they ring again at the next sighting
after the mode. During the mode the alarm's invisible
target button stays hidden. A notice you never moved behaves as in 1.6.3 (it goes below the alarm and the slip when
they meet, above them without room below); a moved notice and slip make room the same way. The size of the alarm
stays under House Rules, sheet Alert, "Alarm size"; a changed size keeps the alarm's kept place (the place is stored
in the units of the current size, so 1.6.3 finds it too, as long as the size is not changed in 1.6.3). Out of combat the
real alarm can still be dragged as before (in combat dragging stays locked: the target button cannot follow then).
Broken saved places (wrong type, missing field, text for a number, unknown anchor, off the screen) fall back to the
default place; a kept notice stays on the screen with its stamp and strip. Counters in `DeathNoteDB.probe.move`
(numbers only; `/dn probe` keeps them, it does not print them).

## Notice (1.3.0)
The notice in the middle of the screen (death, revenge, guild deaths, hit list, rank, award) is a slip torn from a page
of the book (texture `slip`, tinted per cover), 352 × 64, ink on paper, the stamp at its right end. It is built
hidden when the addon is ready, so its first appearance equals every later one.

## Instances (1.2.1)
In dungeons and raids the book sends outside of combat just as it does outdoors. If the client refuses there, only that
one route waits for this instance (the guild, the whisper to exactly that friend, or Battle.net to them; one attempt, no
retry loop), all other routes keep sending; after leaving, whatever waits goes out; it does not expire with time, and
answers to a hello on that route wait along with it. In battlegrounds and arenas, in combat and while chat is locked the
book waits; whatever waits goes out afterwards, even after a long fight (the queue is capped at 140, a message's age
counts in session time without the waiting time; if a lock ends without an event, a slow timer keeps checking every two
minutes for about an hour and starts again as soon as something went out; after a longer lock, what waits goes out with
the next event or the next own message). Whatever goes out at once after a long wait is taken live by the receiver only
up to their cap (5 new calls or bounties per sender in 10 minutes, "taken down" and "avenged" only up to 10 minutes
old); the next answer brings the rest. Receiving works everywhere. The status line and `/dn guild` say what the guild is
waiting for; `/dn probe` records the result of the first attempt in an instance and overwrites it with the first
refusal (`probe.guild.instanceSend`: kind, ok, throttle or refused, code, route, time). The book itself stays quiet in
instances as before (no alarm, no enemy names).

## Death Log (1.2.0, every death since 1.6.0)
The second tab lists your own deaths to players: confirmed PvP deaths and deaths with an unclear killer. Up to 1.5.0
deaths to monsters and the environment (`pve`) were only counted (`DeathNoteDB.tally`, for the dry remarks and
`/dn beichte`). Since 1.6.0 they are kept in `DeathNoteDB.fates` (300 deaths, 150 causes; creature name, NPC id, spell,
kind of the world, place) and the tab has three views: Players, All (default, a sign per kind) and Causes (ranked, a
NEMESIS stamp from three deaths). They never ring the alarm and are never sent; the switch "Also record deaths by
creatures and the world" stands in the foot of such a file. `/dn probe` writes `probe.pve`. A killing blow of a
creature or of the world is a player's death only by a hostile player's fresh damage: never of the own faction, never
during or within 30 s after a duel, his newest row at most 10 s before the killing blow (time stamps of the recap).
Then a creature's blow makes an open case under Unsolved (1.9.0: Death Log > Unsolved) with him as candidate (never wanted, no alarm from it), the
world's blow an unclear death with him as candidate; anything else counts as the creature's or the world's death. Old `pve` rows from 1.1.0
stay in the file (1.1.0 shows them again), they are just not shown.

## Unsolved in the Death Log (1.9.0)
Unsolved is no tab of its own any more but a view of the Death Log; the band has five tabs (Wanted, Death Log, Bounties,
Guild & Friends, Rap Sheet), four until the game restarted once after the update (Bounties is a new file), and lays
them out by one rule (`GF.InBand`: the row, the sizes and the title of 1.8.0 again). The views of the Death Log stand at
its top right: **Deaths** (every death, the list of 1.6.0), **Unsolved** (the open cases: deaths with an unclear killer
and suspects, as the tab was) and **Filed away** (only while something is filed). The words "Players · All · Causes"
narrow the list of deaths at the bottom left. The open cases count in red on the tab Death Log, in the place of its
deaths (as Bounties shows its open claims; the tab's tooltip says "3 unsolved" and the deaths), and on the word
Unsolved. In Deaths a death with an open case keeps its red "Killer unclear" or its mark "suspicion"; a click on a death
with an unclear killer opens its case under Unsolved (the death's notice and the map's pin lead there too), a click on a
death by a suspect opens the death's own sheet, where his name leads to his case. A right-click on a death opens no menu. The empty view says what lands
there and what you do then. Internally the filter keeps its id `open`: `UI.SetFilter("open")` and every old way in
open Death Log > Unsolved; its tab button is built and never shown. Nothing in `DeathNoteDB` changes; the book does not
store the last tab. Without `BountyUI.lua` the claims are under Death Log > Unsolved, "Cases · Claims" at the bottom left.

## Dry remarks (1.2.0, German and English only)
Switch "Dry remarks" (House Rules, sheet Book, on by default): now and then a line under a message, milestones (the same
killer ten times, first revenge, Public Enemy No. 1 taken down, 100 deaths, 30 days without dying) exactly once, at most
one random line per 10 minutes (also across `/reload`). The book has moods: a few hidden commands, a thumbtack on the
poster, a different line on the empty book. Members of the guild "Die Fachkräfte" get their own variants and a stamp on
taken-down targets, plus one line at the foot of "How it works". The other 19 languages get none of this. Only numbers
and times are stored (`DeathNoteDB.humor`).

## In reach (2.0.0, switched off as shipped)
`RealmUI.lua` is the tab "In Reach" between Guild & Friends and the Rap Sheet. It exists only while
`Realm.Available()` (`Realm.GATE`, or the hidden `/dn realm beta on`): off, there is no tab, no frame, no row in the
House Rules, no chapter in the manual and no client event of it. First the question on the page (nothing pops up, no
channel before the yes), then three views: Wanted (the list of `Realm.List`, filter and level bands, the poster),
Bounties and Avengers. Those two hang themselves in with `ns.RealmUI.RegisterView(id, spec)` (comment in the file).
"Rules" shows the numbers of `Realm.C` (`RU.RuleSentence(n)` fills `REACH_RULE_<n>`, `RU.RULE_ORDER` is the page). "Hide" works locally; the word
"Hidden (n)" at the foot (or the filter) brings a name back. The way out stands on the page "Rules" and in House Rules > Guild: with
a bounty or gold open the same button asks once and says what becomes of it (`RU.LeaveLines`); the check
box in House Rules then leads to that question. The tab carries a red digit while something waits for a click of mine: a claim
on my bounty, or gold reported as paid (`RU.Waiting`). Such a claim is not counted in the number of the tab Bounties
(`BU.TabClaims`) as long as this part runs. A character whose side the client does not name gets a sentence of its own. While the tab is there, the
manual has three more chapters after Bounty: `MANUAL_REACH_*`, `MANUAL_REACHR_*` (who is wanted: the sentences of the page
"Rules", never written twice) and `MANUAL_REACHB_*`; their rows in `tests/ui/manual_inventar.lua` stand in its field `gated`. Tests: `tests/ui/reach200_*.lua`.

`RealmHonorUI.lua` is the view Avengers: the board of `RealmHonor.lua` (the last seven days or all time, the titles are
the ranks of the rap sheet), the own line always at its foot, on the right the sheet of an avenger with badges and
catches, and "Thank" (one click) where a catch hit somebody who had killed me. Name (`AV_BOARD`), picture (`board`) and
colour come from the cover. A fresh own catch, once confirmed, brings the notice on the screen with the photo, a stroke
(`strike`) and a stamp: after the fight, not in an instance, off with "Report hit list news". Tests:
`tests/ui/reacha200_*.lua`; the pictures are drawn by `tests/ui/make_faces.py`.

`RealmBountyUI.lua` is the view Bounties: what I owe, what is owed to me, my own bounties, all bounties in reach. The poster of a
Most Wanted carries "Post a bounty"; the sheet takes digits only and never more than the own free gold, and every reason of
`RealmBounty.CanPost` has its sentence. A claim shows level, zone and witnesses and three ways to the avenger (chat line,
invitation, letter): each is a click, the book sends no chat and moves no gold. "Paid" and its stamp come with the word of the
avenger. After the login one bundled notice (`Notice.Once`); a target in sight has the alarm (`Look.OthersBounty` reads the
bounties in reach too). The manual has the chapter `MANUAL_REACHB_*` for it. Tests: `tests/ui/reachb200_*.lua`.

## Probes for testers (2.0.0)
Both only answer questions for the author, no player needs them; `/dn help` does not name them.

`/dn probe net` (`NetProbe.lua`, window `NetProbeUI.lua`) opens a window with twelve steps, one button each: send and receive,
number and name as target, a third player, the sender's name, both factions, the numbers of /1 and /2, fight, instance, reload
and zone, the throttle, who owns the channel (with a password test of its own button), the GUID of an enemy, the counter check
on the next day, yell. Two testers with the same version open it and press the steps one after the other. Only a button joins
the channel (`RevengeBookNet1` to `3`), closing the window leaves it. "Works" stands there only when the other client has
answered; at most 30 messages per session, none in a fight, a stop at the first refusal. "Result" sums up all days as green,
yellow or red, a proposal only. Data: `DeathNoteDB.probe.net` (seven days), after `/reload` in the saved file.

`/dn probe faces` prints three lines: whether the sheet of race pictures exists here (`sheet file`, `sheet id` or `sheet set`:
proved; `sheet false`: not) and how many pictures of the atlas the client knows; then for three GUIDs next to your own and for
killers of your book whether the client tells race and sex, at once and again after a few seconds. Data:
`DeathNoteDB.probe.faces`, no names, no GUIDs. The pictures of this version need a restart of the client before.

## How it works (1.7.1)
The button "?" left of the gear opens the manual, a reference in 15 chapters in all 21 languages: First steps,
Wanted and the poster, Signs and photos, Unsolved, Alarm, Grudge and call for help, Death Log, Map and crime scenes, Guild and friends,
Hit list, Bounty, Rap Sheet, Post and back up, House Rules, Limits and commands. The first page is a short way in and
the contents, one row per chapter; a chapter has "Contents" and "Next" in its foot. When a view with a chapter of its
own is open (Death Log > Unsolved and Filed away, the Death Log, Bounties (1.9.0, every view), Guild & Friends, Rap Sheet, the House Rules, Back up
book and Import book, the sheets Put on hit list and Copy all, or Wanted in its view Guilds), "?" opens that chapter;
otherwise the page you read last in this session (at first the contents); only turning pages yourself sets that page,
a chapter opened by "?" from a view does not. Nothing about it is stored. Opened from a sheet (Put on hit list, Copy
all, the House Rules on their sheet, Back up book, Import book, the guild chronicle), closing the manual leads back
into that sheet, with what you typed. The words of the surface in the texts (tabs, buttons, sheets, switches) come
from the language table, so they follow the language and the cover, and stand in colour.
`/dn help` stays the list of commands.

For contributors: every visible change of the book brings the manual along in the same update (the chapter's texts
in all 21 languages, the line in `tests/ui/manual_inventar.lua` with the key of the paragraph that explains it, then
`UI.MANUAL_CHECKED` in `UI.lua`).
`tests/ui/ma171_stand.lua` turns red when the version in the TOC differs from `UI.MANUAL_CHECKED`, or when the
inventory has neither a line with that version nor an entry
`unchanged["<version>"] = "nothing the player sees changes, because <a reason in words>"`. It only reminds: it cannot
see whether anybody read the chapters against the code. How the texts are built:
`TRANSLATING.md`, section "The manual".

## House Rules
Sheets Book, Alert, Guild, Rap Sheet (1.3.0). Sheet Book: language and, under it, the cover (both after `/reload`,
one hint line and one reload button). Sheet Alert: sound (No sound, Raid warning, Bell, Gong, Heartbeat, Quill, Siren; the
addon's own sounds are in `Media/Sounds/`), volume 1 to 5, channel (Master, Effects, Dialog), cooldown per killer,
threshold "Alarm at this many deaths by them" (counts kills plus assists), alarm size, test alarm.
Sheet Guild (as of 1.9.0), page 1: SHARING (with the guild, receiving the guild book, with friends, the spot of your
death, sightings of my killers (1.6.0, the only sightings switch), "Share my rank" (1.9.0, on)), ALERTS (killers from
guild and friends, hit list targets) and POST (announce cashed bounties in guild chat, off). The word "Page 2 »" at the
bottom right opens the rarely used rest (sharing entries added by hand, the button on the payback notice, "Calls last",
warning about entries added by hand, messages, threshold, status, emptying the books); which page is open is remembered. Sheet Rap Sheet: keep a rap sheet, report own kills in the chat, the
victim alarm, the alarm for settled scores (as usual, quiet, never), clear rap sheet. Quick off: `/dn quiet`.

Settings added in 1.3.0 (`DeathNoteDB.settings`): `ledger.enabled` (true), `ledger.chat` (true), `alert.victims`
(false), `alert.settled` (`always` | `quiet` | `off`), `ui.theme` (`notebook`), `firstRun` (see First start).

## Layout
| File | Job |
|---|---|
| `Locale.lua` | language choice, text table `ns.L`, formatter with named placeholders, plural rules, fonts per script |
| `Locales/xxXX.lua` | texts per language (`enUS` is the source and fallback, `deDE` keeps the 1.1.0 wording); length limits in `tests/sprachen/_limits.lua` (tests only) |
| `Core.lua` | namespace, event bus, helpers (including the time format `When`/`Ago`), secret guards, slash commands, greeting |
| `Store.lua` | SavedVariables `DeathNoteDB` (account-wide), roles, ranking, open cases, export/import as text |
| `Tracker.lua` | enemy players in sight (nameplate, target, mouseover, focus, group targets) |
| `Attribution.lua` | death → killer: Death Recap, otherwise exactly one player targeting you in the last 6 s (suspect only); revenge |
| `Probe.lua` | diagnostic probe, writes to `DeathNoteDB.probe` |
| `Theme.lua` | theme core: schema, registry, choice, fills `ns.Look` with the active cover (1.3.0) |
| `Themes/<id>.lua` | one cover as data: `notebook`, `harbor`, `trade` (1.3.0), `parchment` (1.8.0) |
| `Locales/Themes/<id>.lua` | the show words of a cover per language (1.3.0) |
| `Ranks.lua` | rank thresholds, paths, rank names per cover (or those of `notebook`) and language (1.3.0) |
| `Ledger.lua` | rap sheet: own kills, score, repute, awards, victim hook, `probe.kills` (1.3.0) |
| `Start.lua` | first-start window (language and cover), `/dn start` (1.3.0) |
| `Sync.lua` | guild book via addon messages on the GUILD channel, send queue for both channels, hit list |
| `Friends.lua` | friends' book: friend list, trust, hello to friends, whispers (1.2.0) |
| `Bounty.lua` | own bounties and "avenged for you": sending, receiving, snapshot, expiry (1.2.1) |
| `Alert.lua` | alarm popup with a target button, victim alarm, shared styling helpers |
| `UI.lua` | the book: Wanted, Death Log (with its views Deaths, Unsolved, Filed away), Guild, Rap Sheet, House Rules, How it works |
| `Extras.lua` | tooltip line, messages after a death, revenge and guild deaths, new hit list targets |
| `Scene.lua` | crime scenes: which places go on the map, filter, bundles, tooltip words, `probe.scene` (1.5.0) |
| `Chronicle.lua` | the feud's chronicle in sentences (1.5.0) |
| `SceneMap.lua` | pins on the world map, the map's switch, the way from the book to the map (1.5.0) |
| `Humor.lua` | dry remarks, milestones, hidden commands, names of the awards (German and English only) |
| `Fates.lua`, `FatesUI.lua` | deaths by creatures and the world, the Death Log's views All and Causes, awards for dying (1.6.0) |
| `GuildLog.lua`, `GuildLogUI.lua` | the guild chronicle, who has the book, the week (1.6.0) |
| `Call.lua`, `CallUI.lua` | call for help (prefix `DeathNoteSOS`), sightings with place and layer (`T`), their slip and pins (1.6.0) |
| `Feud.lua`, `FeudUI.lua` | guild per deed, enemy guilds, feuds, claims, filing and the cap, the options page (1.6.0) |
| `Claim.lua` | cashing in a bounty: the killer's records and the claim sent again, `C` and `Q`, one bounty one paid claim, tombstones of ended own bounties, Paid takes it back (also for another own char), `probe.claim` (1.7.0) |
| `NetProbe.lua`, `NetProbeUI.lua` | `/dn probe net`, the guided channel test for testers (2.0.0) |
| `Realm.lua`, `RealmNet.lua` | Most Wanted: rules, data and the one switch `Realm.GATE`; its channel (prefix `RevengeBookNet`) (2.0.0, off) |
| `RealmBounty.lua`, `RealmHonor.lua` | Most Wanted: bounties for all, the board of the avengers (data and messages) (2.0.0, off) |
| `RealmUI.lua`, `RealmBountyUI.lua`, `RealmHonorUI.lua` | the tab "In Reach" with its views Wanted, Bounties, Avengers (2.0.0, off) |
| `API.lua` | the interface for other addons, `RevengeBookAPI` (1.11.0) |
| `Libs/` | embedded LibStub, CallbackHandler, LibDataBroker and LibDBIcon for the minimap button (1.2.2) |

## Embedded libraries (1.2.2)
The minimap button is a standard LibDBIcon-1.0 button with a LibDataBroker-1.1 launcher, so minimap button collectors
recognise it. Its position and "Show minimap button" carry over from 1.2.1. The libraries sit unmodified in
`DeathNote/Libs/` and load through `Libs/embeds.xml` before `Core.lua`; LibStub loads each library only once per client,
the newest minor of all installed addons wins. Without them the addon falls back to its own button.

| Library | Minor | License |
|---|---|---|
| LibStub | 2 | Public Domain (header of `LibStub.lua`) |
| CallbackHandler-1.0 | 8 | Ace3 style BSD license, `CallbackHandler-1.0/LICENSE.txt` |
| LibDataBroker-1.1 | 4 | by tekkub, https://github.com/tekkub/libdatabroker-1-1 (no license file upstream) |
| LibDBIcon-1.0 | 57 | Ace3 style BSD license, `LibDBIcon-1.0/LICENSE.txt` |

Details: `DeathNote/Libs/README.txt`. The release zip contains the folder with its license files.

Fonts of the band (1.8.0), unchanged as published in Google Fonts, each with its licence text in its folder under
`DeathNote/Media/Fonts/`:

| Font | File | Cover, role | Designer, copyright | License |
|---|---|---|---|---|
| Pirata One | `PirataOne/PirataOne-Regular.ttf` | Privateer's Ledger, title | Rodrigo Fuenzalida, Nicolas Massi | SIL OFL 1.1, `OFL.txt` |
| Mate SC | `MateSC/MateSC-Regular.ttf` | Privateer's Ledger, tabs | Eduardo Tunni (The Mate Project Authors) | SIL OFL 1.1, `OFL.txt` |
| Special Elite | `SpecialElite/SpecialElite-Regular.ttf` | The Workshop, title and tabs | Astigmatic (Brian J. Bonislawsky) | Apache License 2.0, `LICENSE.txt` |
| Metamorphous | `Metamorphous/Metamorphous-Regular.ttf` | The Old Parchment, title | James Grieshaber (Sorkin Type Co) | SIL OFL 1.1, `OFL.txt` |
| Amarante | `Amarante/Amarante-Regular.ttf` | The Old Parchment, tabs | Karolina Lach (Sorkin Type Co) | SIL OFL 1.1, `OFL.txt` |

## Guild protocol (version 1)
1. Prefix `DeathNote`, GUILD channel only, silent addon messages, no visible chat.
2. At most 255 bytes per message, fields separated by tabs, `%`, `|` and control characters escaped as `%XX`.
3. `K` = a kill that just happened (killer, class, level, zone, time, victim character).
4. `H` = hello 8 to 20 s after login with `since`; `R` = answer, only your OWN confirmed kills, at most 30.
5. `S` = sighting of a guild enemy; since 1.6.0 under the one sightings switch and only for the enemies a `T` goes out for.
6. Nobody passes on other players' data. Notes, suspicions, pardons and imported entries are never sent.
7. A deed is identified by victim character plus timestamp; the victim must match the sender.
8. Caps: 400 enemies, 20 deeds per enemy, 40 enemies per sender, one list per guild (at most 5).
9. `M` = name added to my list by hand (killer, class, level, time, character), sent right away and in answers to `H`
   (at most 20).
10. `X` = struck again (killer, character); missed `X` come with the next answer (at most 10).
11. Never sent: suspicions, assists, pardoned players, imported entries, entries adopted from the guild list.
    The character in `M` and `X` must match the sender.
12. Caps: 20 entries by hand per sender; they count towards the 40 per sender and the 400 in total.
13. Clients on 1.0.x drop `M` and `X` silently.
14. (1.2.0) The same messages go as WHISPER to friends (see Friends' book); 1.1.0 only reads GUILD.
15. (1.2.0) `J` = put on the hit list (killer, class, level, time, character, reason, book id), sent right away and in
    answers (at most 10); `A` = hunt called off (killer, character), missed `A` come with the next answer (at most 10);
    `E` = target taken down (killer, character, time), only with your own killing blow (`PARTY_KILL`). The character
    must match the sender (with surname where the client provides one). Caps: 10 calls per sender (exactly one per
    target), 100 targets per list (when full, the oldest call by someone else goes, never your own). New targets from
    one sender: in the minute after your OWN hello at most 10 as an answer, otherwise live at most 5 in 10 minutes; the
    rest comes with the next answer, without a message; new targets from others are always announced together (one chat
    line). Calls last forever (default), 30, 90 or 180 days (House Rules, sheet Guild); when your own expires, an `A`
    goes out. `E` counts every kill (character, time) once, only up to 10 minutes old, at most 3 per sender in 10
    minutes, counter at most 99. 1.1.0 drops J, A, E, Z silently.
16. (1.2.0) `Z` = end of an answer (character, count, book id): this many `J` were ALL of the sender's calls (only when
    the answer was not capped). If the count matches on the receiver's side, the answer counts as a snapshot: whatever
    the sender no longer names is called off, but only calls of exactly this character with the same book id and only
    in the book of that channel (guild or friends). The book id is a short random word per SavedVariables
    (`DeathNoteDB.guild.book`, created once); it is an optional last field in `J` and `Z`. That way a second computer, a
    lost file or a namesake deletes nothing. Calls without an id only end by calling off, expiry or leaving the guild.
    As long as your own guild name is not known after login, the book does not answer. An `A` on GUILD also takes back
    the copy of the same call in the friends' book. When a caller leaves the guild (not in the roster, not heard on
    GUILD for 14 days) and is not a friend, their calls drop out of the guild book on the next roster check.
17. (1.2.0) The hello to a friend (never to the guild) has a fifth field: your own GUID. An answer to a friend starts
    with this hello. (1.2.1) The GUID in the hello of a provisionally linked name is remembered on the link (`tie.hg`).
    If the friend list later gives the GUID of a friend without a surname, the same GUID proves the link, and so does the
    guild roster when it names the linked full name with that GUID; otherwise the link stays with its data, the linked
    name's new messages are only accepted after the proof, and the friend is asked (at most three times per session,
    plus as always when they come online). Nothing is deleted on suspicion: a linked name's data only goes when its own
    hello carries a GUID other than the list's, or when the friend with the list's GUID shows up under a different name,
    by hello or in the guild roster (the status line then names the stranger once). Exception: a link the player chose
    themselves, whose own hello said nothing else, is not overruled by any hello; a hello with the list's GUID under a
    different name becomes a conflict, both sides' data stays, and the player picks (or the chosen one's hello with that
    GUID settles it). The GUID in a hello can be read off a player in the game: a namesake with a forged GUID still ends
    a merely provisional link together with its data (as in 1.2.0), and a link proven by GUID switches to them (its data
    goes at the next cleanup and comes back with the friend's next hello, as in 1.2.0; if the friend is also a guildmate,
    the forger stays linked until the link is undone by hand). The same applies when a Battle.net friend with a bare
    first name, to whom a name was linked by character whisper, is on the list with the same Battle.net account as a
    character with surname and GUID, and the linked name has a different surname (even if it was an alt of that friend:
    that cannot be told apart there). A guildmate listed without a surname whispers calls meant for friends alone; if
    the guild roster gives a different GUID for their full name than the list does, the message is dropped; if it gives
    no usable one, it is accepted as in 1.2.0. Known gap: a stranger who was linked before the list gave the GUID, and
    whose friend does not have the player on their own list (so that hello never comes), stays linked; the book accepts
    nothing new from them.
18. (1.2.1) `B` = own bounty (killer, character, gold, time, book id), sent right away to guild and friends and in every
    answer to `H` (all your own, at most 20); gold `0` takes it back (only your own and only one that is not newer).
    `Y` = end of the bounties of an answer (character, count, book id), after the `Z`: like `Z` for calls, whatever the
    sender no longer names is taken back (only this character, only the same book id, only when the number of `B` that
    arrived matches; a `Y` on GUILD also clears the copy in the friends' book). The amount is a whole number from 1 to
    99999, anything else is dropped. Caps: 20 per sender, 200 targets per book, new ones live at most 5 in 10 minutes
    (20 in the answer window). Expiry and leaving the guild work like calls. The answer window (for `J`, `Z`, `B`, `Y`)
    opens when your own hello really went out, and stays open for a sender as long as their answer keeps arriving (40 s
    after each part, at most 10 minutes): a long answer held back by the client's throttle still counts as an answer.
19. (1.2.1) `V` = avenged (killer, character, time, flag `1` when an `E` for the same kill went the same route): only
    with your own killing blow (`PARTY_KILL`), only in the open world, only for a killer who has killed others in the
    guild or friends' book; to the guild, or only to the friends affected. Like `E`: every kill once, only up to 10
    minutes old, at most 3 per sender in 10 minutes, counter per avenger at most 99, 200 killers. Only accepted for a
    killer who is in the book of the channel or who has done something to the receiver themselves.
20. (1.2.1) 1.2.0 and 1.1.0 drop `B`, `Y` and `V` as an unknown kind without changing their data; `E` stays as it was
    (1.2.0 keeps counting "taken down" exactly once). Answers contain one more `Y`; answers to friends wait for room for
    up to 103 messages (queue 140).
21. (1.3.0) No new message and no new field. Nothing of the rap sheet goes over the wire or into "Back up book" (1.9.0:
    except the own standing of `G`, see 26): no own
    kill, score, rank, award or cover. The opponent of a duel to the death gives no `E` and no `V`.
22. (1.5.0) `L` = the spot of your own death, right after its `K` (and after `R` in an answer, only for deaths of the
    last 7 days, at most 10): killer key, time, victim, map ID, x and y in tenths of a percent (0 to 1000). Whole
    numbers only, map ID 1 to 100000; the receiver puts it on the deed of the same killer, time and victim (the
    victim must be the sender) and drops anything else. Same for guild and friends. Only deaths that go out as `K` or
    `R` get a spot: never an attack, a suspicion, a note or anything copied. `K` and `R` keep their nine fields (1.4.0
    and older drop a `K` with a tenth field whole); 1.4.0, 1.2.0 and 1.1.0 drop `L` as an unknown kind. Switch: House
    Rules, sheet Guild, "Send the spot of my death" (on by default).
23. (1.6.0) `T` = sighting with place and layer (killer key, map ID, x and y in tenths of a percent, time, layer mark
    `server-instance-zone` or empty), to guild (while sharing with the guild) and friends, never to the group; the old
    `S` stays and is still read. The call for help has a prefix of its own, `DeathNoteSOS`, message `P` (map ID, x, y,
    time, attacker key and name, both may be empty), to guild, party or raid and friends (whisper or Battle.net). `V`
    also goes out when another's bounty lies on the target, even without a deed. No other new message and no new field;
    1.5.0 drops `T` as an unknown kind and never reads `DeathNoteSOS` (mixed-version tests).
24. (1.7.0) Cashing in a bounty. Only a bounty posted on purpose (`B`) can be claimed, never the book's own value.
    With your own killing blow (as for `V`) on a target whose key is sure by the GUID (tracker or your own book, never
    a first name alone), the book keeps one record per poster of a bounty of others (`DeathNoteDB.earned`: target,
    poster, own char, kill time, gold, guild or friends, state; 50, 30 days); a bounty posted more than 5 minutes after
    the kill does not count, and an earlier record covers a later kill only while the poster's bounty did not change
    after it. `V` goes out unchanged. `C` = claim (key, killer, kill time, poster, gold as the killer knows it), only
    while the record is unconfirmed or open, of the char logged in, and not older than 30 days: first in the answer to
    the poster's own hello; on its own when the book hears any message of the poster (guild or friends; a new record
    waits 90 seconds for the receipt of its `V`, an open one goes once per session); at most 10 at a time. The throttle
    lives on the record and holds over reloads and logins: 10 minutes apart, 4 hours once the kill is a day old, at
    most 6 a day per record. On GUILD only the named poster takes it, to a friend by whisper. `Q` = receipt of the
    poster (key, killer, kill time, poster, state `0` open, `1` paid, `2` declined, `3` no bounty, gold): at once on a
    valid `V` or `C` of the logged-in char's bounty, on every change (Paid, Declined, Reopen; to a friend by whisper
    too), and as the answer to a repeated `C` (one per kill per minute); it reaches the record of the same kill also
    with a time less than 60 seconds off. The sender of a `C` must be the killer, of a `Q` the poster (same check as for
    every message; friends by their GUID). At most 20 `C` and 20 `Q` per sender in 10 minutes. One bounty, one PAID
    claim: a bounty is target, own char and the time it was first posted (a new amount keeps it); a kill counts when the
    bounty stood: from 5 minutes before its first posting (two clocks) to its end, and after the end (taken back,
    expired, paid: heard by all at once) only one more minute; also when its `C` comes after the bounty ended (the book
    keeps a small tombstone of its own ended bounties, marked when paid: 50, 30 days, never sent). Of an own char's
    bounties the live one counts when it stood at the kill, else the tombstone that held it, never by gold; a `V` gives
    a claim on every own bounty on the target, on any own char. Claims stand open side by side; Paid for one declines
    the other open claims on that bounty (receipt `3`), and while one is paid a further kill gets `3`; Declined changes
    nothing for the others. Over the cap of 50 claims declined ones go first, paid ones last. Paid takes exactly that
    bounty back (the logged-in char's with `B` gold `0` to guild and friends; another own char's quietly in the own
    book, and that char sends the `B` gold `0`, with the time of the payment, at its next login); Reopen posts nothing
    again and is refused while another claim on the bounty is paid. Two kills of the same target by the same killer
    less than 60 seconds apart are one kill. 1.6.x drops `C` and `Q` as an unknown kind: a 1.6.x poster still gets his
    claim from `V` (no receipt, the record stays unconfirmed), a 1.6.x killer still makes a claim at a 1.7.0 poster; a
    paid 1.6.x claim holds the bounty when its kill came after the first posting. Known limit: a new amount set under
    1.6.x writes the bounty without its first posting, so back under 1.7.0 its open claims no longer find it (Paid
    takes nothing back, a new kill is a claim on a "new" bounty); taking back, expiry and Paid under 1.6.x leave no
    tombstone. Answers to friends wait for room for up to 123 messages (queue 140). Nothing of it goes into "Back up
    book".
25. (1.9.0) `W` = took part (key, char, kill time, shooter): the sender's own book proved a group kill (a mate's
    killing blow plus the sender's proof, Ledger.lua) on a target with a bounty of others that stood at the kill (never
    the sender's or the shooter's own); open world only, never a duel. Sent once: to the guild when a guild bounty lies
    on him or the shooter is a guildmate, by whisper to the friends among the posters and to the shooter when he is a
    friend. The sender must be the one who took part (same check as for every message); taken only live (`BAG_FRESH`,
    10 minutes), at most 3 per sender in 10 minutes, only for a target this book knows a bounty on (own, guild, friends,
    an earned record); never passed on. `V` goes out as in item 19 (to the guild, or by whisper only to the friends it
    concerns: their own bounty lies on him or he killed them); a receiver keeps it when a bounty of others in his book of
    that channel stood at the kill (heard payday). Data: `DeathNoteDB.payday` = `heard` (50, 30 days: target,
    shooter, time, sum, biggest poster, posters, guild or friends, took part myself), `help` (100, 30 days: who took part
    in which kill), `said` (50, 30 days: kills announced in the guild chat); repaired at login, never sent, never in "Back
    up book". 1.8.0 drops `W` as an unknown kind and keeps its data (mixed-version test `tests/test_kg190_misch.lua`
    with the real code of `v1.8.0`).
26. (1.9.0) `G` = the sender's own standing (char, tier 1 to 10, path `r` `e` `j` `s` or `-`, sum of points, notches,
    time, and after the login the mark `a`; `Ranking.lua`): to the guild and by whisper to the friends of this session,
    once a session after the login (that one asks: `a`), again on a new rank or notch, and in reply to a question.
    Each book sends at most one standing per 30 s (a withdrawal never waits); what comes in between waits for the end
    of the window and goes out once with the newest standing. A question is answered once, 2 to 8 s later (one answer
    serves every newcomer of the window), not when an own `G` went out while the asker was online already; a reply
    never asks, so replies make no replies; friends get their answer by whisper once a session. One answer per asker in
    10 minutes, however often he asks. A friend who answers the hello only after the login's `G` (the hello to friends
    goes 22 to 40 s after the login) gets that `G` once, with the question, when he becomes live; a whispered answer
    counts for the 30 s like any standing. Measured with 40 books
    on the test clock (all at once, 20 s apart, 15 minutes apart): 40, 519 and 820 `G` (before: 40, 88 and 820, but
    then 20 s apart the last one knew 2 of 39); everyone knows everyone about a minute after his login. Nothing
    else of the rap sheet: no kills, victims, single accounts or awards. Taken only with the sender's own name, the
    tier and notches the sum gives, one per sender in 20 s (shorter than the window: an honest standing is never dropped); `DeathNoteDB.ranking.rows` (200, 30 days, repaired at
    login, never passed on, never in "Back up book"). Tier 0 takes the sender's row back (switch "Share my rank" off,
    or the rap sheet off; never held back by the throttle; a standing sent in an earlier session is taken back after the
    next login, once, `DeathNoteDB.ranking.out`). 1.8.0 drops `G` as an unknown kind (`tests/test_ue190_rangliste.lua` with the real code of
    `v1.8.0`). The ring "Seen" (`DeathNoteDB.seen`) and `ledger.notch` are never sent.
27. (1.10.0) `P` = paid out (key, payer, kill time, shooter, gold, way `m` mail, `t` trade, `h` by hand;
    `Debt.lua`): the poster's book after a payment, to the guild and by whisper to the shooter when he is a friend;
    again in the answer to a hello for the own payments of the last 7 days (at most 5). The sender must be the payer
    (same check as for every message), only the char that posted it sends it. Taken at most 6 per sender a minute;
    the shooter takes it only for his own record of that poster and kill (it books "paid" and the way, once); anyone
    else only for a kill it heard itself (`V`) where the sender stood among the posters. Never passed on; a third
    party never learns of debts it did not hear (`V` without `P` is open). Data: `DeathNoteDB.debts.heard` (100,
    30 days), the fields `how`, `pa`, `rd` on own claims and `how`, `pa` on earned records; repaired at login, never in
    "Back up book". 1.9.0 drops `P` as an unknown kind and keeps its data (mixed-version test
    `tests/test_de1100_misch.lua` with the real code of `v1.9.0`). Known limit: there is no way back for `P`. "Open again" undoes
    the payment for the payer and tells the shooter (receipt `Q` "open"), but a third party that heard the `P` keeps it
    as paid out (Cashed, "pays reliably") until it ages out after 30 days.

## For other addons (1.11.0)
`API.lua` offers the global table `RevengeBookAPI` (`API_VERSION = 1`): `RegisterCallback`, `UnregisterCallback` and
`GetAvengers`, events `AVENGED`, `REVENGE_TAKEN` and `BOUNTY_PAID`. Read and listen only; fields are added, never renamed.
`API.md` describes it for authors of other addons, `tests/api_example/RevengeBookExample` is a small addon that uses it.
`AVENGED` hangs on the arriving `V` (bus event `AVENGED_HEARD`, Bounty.lua), not on the notice "avenged", so the switch
"announceHunt" does not matter. Memory: `DeathNoteDB.api.log` (100 per event, additive; 1.10.0 leaves it alone), not in
"Back up book". Tests: `tests/test_api200_*.lua`.

## Client limits
No combat log for addons, no detection of stealthed players, no distance or direction. Only players visible as a
nameplate, target or mouseover are detected. In dungeons, battlegrounds and arenas enemy names cannot be read, so the
book stays quiet there. The target button cannot be changed in combat.

## Learned from
Approach and API calls (no code taken): Hitlist (Forever), Spy (Forever), Kill on Sight (MIT).

## License

All rights reserved, see `LICENSE`. You may install and use the addon free of charge; the code may
not be copied, modified or redistributed without permission. Bundled libraries keep their own licenses.
