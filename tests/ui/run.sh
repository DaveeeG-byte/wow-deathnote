#!/usr/bin/env bash
# UI tests: syntax, smoke test against the contract stub, interplay with the logic files.
# Exit code != 0 as soon as anything is red. Optional: first argument = another source folder (red probe).
cd "$(dirname "$0")/../.." || exit 2
adir=DeathNote; [ -d "$adir" ] || adir=Staatsfeind
src="${1:-$adir}"
status=0

for f in "$src"/Alert.lua "$src"/UI.lua "$src"/Extras.lua "$adir"/Humor.lua tests/ui/mock.lua tests/ui/stub.lua \
         tests/ui/smoke.lua tests/ui/integration.lua tests/ui/gesamtschau.lua tests/ui/freunde.lua tests/ui/sprachen.lua \
         tests/ui/beleg_oberflaeche.lua tests/ui/beleg_alarm_eigenes_buch.lua tests/ui/fix_abschussliste.lua \
         tests/ui/humor.lua tests/ui/final_f05_kaputte_daten.lua tests/ui/final_f06_hoch_zurueck_hoch.lua \
         tests/ui/final_f10_oberflaeche_messen.lua tests/ui/final_f11_dialog_alarm_sprachwechsel.lua \
         tests/ui/final_f15_sprachdatei_fehlt_kaputt.lua tests/ui/final_f17_kampf_neue_stellen.lua tests/ui/fix2.lua tests/ui/fix3.lua \
         tests/ui/layout_guard.lua tests/ui/layout_belege.lua tests/ui/layout_kit.lua tests/ui/layout_fixes.lua \
         tests/ui/layout_red_probes.lua tests/ui/tabs_five.lua tests/ui/theme_probe.lua tests/ui/theme_guard.lua tests/ui/notice_first.lua tests/ui/notice_queue.lua tests/ui/namesake_keys.lua tests/ui/humor_cover.lua tests/ui/theme_fallback.lua tests/ui/theme_noslip.lua tests/ui/rapsheet_pardoned.lua tests/ui/alarm_test_rank.lua tests/ui/first_start_hidden_ui.lua tests/ui/theme_sound.lua tests/ui/victim_alarm.lua tests/ui/first_start.lua "$adir"/Start.lua tests/ui/rapsheet.lua tests/ui/rapsheet_off.lua tests/ui/rapsheet_group.lua tests/ui/overview.lua tests/ui/jagd_ui_140.lua tests/ui/fix140_rueckgaengig.lua tests/ui/fix140_meldung.lua \
         tests/ui/fix140_filter.lua tests/ui/fix140_news.lua tests/ui/fix140_klein.lua tests/ui/name150.lua \
         "$adir"/Grudge.lua "$adir"/GrudgeCard.lua tests/ui/grudge_card.lua \
         "$adir"/Grip.lua "$adir"/Plate.lua tests/ui/grip.lua \
         "$adir"/Share.lua "$adir"/ShareUI.lua tests/ui/share.lua \
         "$adir"/SceneMap.lua tests/ui/scene_map.lua tests/ui/scene.lua tests/ui/_ju.lua tests/ui/_ju160.lua tests/ui/_jukarte.lua tests/ui/fix150_*.lua tests/ui/fix160_*.lua tests/ui/fix161_*.lua tests/ui/fix162_*.lua tests/ui/fix163_*.lua tests/ui/to160_*.lua \
         "$adir"/GuildLog.lua "$adir"/GuildLogUI.lua tests/ui/gc160_*.lua \
         "$adir"/CallUI.lua tests/ui/ca160_*.lua \
         "$adir"/Place.lua tests/ui/_mv164.lua tests/ui/mv164_*.lua \
         "$adir"/FeudUI.lua tests/ui/_fe160.lua tests/ui/fe160_*.lua tests/ui/dr160_*.lua tests/ui/fd160_*.lua tests/ui/_fdwelt.lua \
         tests/ui/_cu170.lua tests/ui/cu170_*.lua tests/ui/_fx170.lua tests/ui/fx170_*.lua tests/ui/ma171_*.lua tests/ui/manual_inventar.lua \
         tests/ui/_j180.lua tests/ui/cover180_*.lua tests/ui/band180_*.lua tests/ui/_band180_kaputt.lua \
         "$adir"/BountyUI.lua tests/ui/_gesicht200.lua tests/ui/gesicht200_*.lua tests/ui/kg190_*.lua tests/ui/_jk.lua tests/ui/_jk4x.lua tests/ui/jk190_*.lua tests/ui/ue190_*.lua tests/ui/fix190_*.lua tests/ui/jn190_*.lua tests/ui/zk190_*.lua tests/ui/_ja.lua tests/ui/ja190_*.lua \
         tests/belege/_kopf_ui.lua tests/belege/_kopf_hu.lua tests/belege/beleg_ui_*.lua tests/belege/beleg_hu_*.lua; do
  if ! luajit -bl "$f" > /dev/null; then echo "SYNTAX RED: $f"; status=1; fi
done
echo "Syntax checked"

luajit tests/ui/smoke.lua "$src" || status=1
luajit tests/ui/gesamtschau.lua "$src" || status=1

if [ -z "$1" ] && [ -f "$adir/Core.lua" ] && [ -f tests/mock_wow.lua ]; then
  luajit tests/ui/integration.lua || status=1
  # 1.2.0: friends' book and hit list with the real logic
  if [ -f "$adir/Friends.lua" ]; then luajit tests/ui/freunde.lua || status=1; fi
  # 1.2.0 (fix-1): proofs from the bug hunt (UI, alarm with own book) and the fixes after it
  if [ -f "$adir/Friends.lua" ]; then
    luajit tests/ui/beleg_oberflaeche.lua || status=1
    luajit tests/ui/beleg_alarm_eigenes_buch.lua || status=1
    luajit tests/ui/fix_abschussliste.lua || status=1
  fi
  # 1.2.0: first-start dialog, the book in all 21 languages, a full run in English
  if [ -f "$adir/Locale.lua" ]; then
    luajit tests/ui/sprachen.lua || status=1
  fi
  # 1.2.0 (build d): humor only in German and English, with UI
  if [ -f "$adir/Humor.lua" ]; then luajit tests/ui/humor.lua || status=1; fi
  # 1.2.0 (fix-2): proofs from the final hunt with UI (short, fixed seed) and the fixes after it
  if [ -f "$adir/Friends.lua" ]; then
    for t in final_f05_kaputte_daten final_f06_hoch_zurueck_hoch final_f10_oberflaeche_messen \
             final_f11_dialog_alarm_sprachwechsel final_f15_sprachdatei_fehlt_kaputt final_f17_kampf_neue_stellen fix2 fix3; do
      out=$(luajit tests/ui/$t.lua . 2>&1) || status=1
      printf '%s\n' "$out" | grep -v "^  Reiter \|^  Blatt \|^  Alarm \|^  UIParent\|^  Dialog \|^[a-z][a-z][A-Z][A-Z]: "
    done
    # 1.2.2: layout guard (nothing overlaps, nothing cut without tooltip, scroll pages) in all 21 languages
    out=$(luajit tests/ui/layout_guard.lua . 2>&1) || status=1
    printf '%s\n' "$out" | grep -v "^[a-z][a-z][A-Z][A-Z]: 0 findings"
    # 1.8.0: the same views with the fourth cover (parchment) as the stored choice
    out=$(DN_THEME=parchment luajit tests/ui/layout_guard.lua . 2>&1) || status=1
    printf '%s\n' "$out" | grep -v "^[a-z][a-z][A-Z][A-Z]: 0 findings" | sed 's/^Layout guard/Layout guard (parchment)/'
    luajit tests/ui/layout_belege.lua . || status=1
    luajit tests/ui/layout_fixes.lua . || status=1
    luajit tests/ui/layout_red_probes.lua . || status=1
    # 1.3.1: five tabs with a three-digit count in every cover (1.8.0: 4) x 21 languages, nothing cut
    luajit tests/ui/tabs_five.lua . || status=1
    # 1.3.0: the look comes from the theme only (test theme "probe" against the black book)
    luajit tests/ui/theme_guard.lua . || status=1
    # 1.3.0: the on-screen notice: first appearance equals the second, calm fade, the slip
    luajit tests/ui/notice_first.lua . || status=1
    # 1.3.0: rank and award notices of one kill: never lost, at most two per kill (in combat, first start)
    luajit tests/ui/notice_queue.lua . || status=1
    # 1.3.0: a namesake's "#" key stays in the rap sheet (guild lists get the plain key, the tooltip follows the GUID)
    luajit tests/ui/namesake_keys.lua . || status=1
    # 1.3.0: the milestone "rank 1 paid back" follows the top title of the cover (stamp and remark)
    luajit tests/ui/humor_cover.lua . || status=1
    # 1.3.0: a missing texture file shows the theme's fallback colour untinted (it is the finished colour)
    luajit tests/ui/theme_fallback.lua . || status=1
    # 1.3.0: a pardoned enemy is pardoned on the rap sheet too (row and victim sheet)
    luajit tests/ui/rapsheet_pardoned.lua . || status=1
    # 1.3.0: the test alarm shows rank 1 of Wanted (open debt first while the rap sheet is on)
    luajit tests/ui/alarm_test_rank.lua . || status=1
    # 1.3.0: hiding the whole interface (Alt+Z) is no answer to the first-start window
    luajit tests/ui/first_start_hidden_ui.lua . || status=1
    # 1.3.0: the cover's alarm sound plays until the player picks one (new installations; older data keep theirs)
    luajit tests/ui/theme_sound.lua . || status=1
    # 1.3.0 (package C): the victim alarm and the alarm for an even or overpaid standing (alert.settled)
    luajit tests/ui/victim_alarm.lua . || status=1
    # 1.3.0 (first start): the window for language and cover on a new installation, the chat line for everybody else
    luajit tests/ui/first_start.lua . || status=1
    # 1.3.0: the rap sheet in the book (standing, order by open debt, fifth tab, notices, switches)
    luajit tests/ui/rapsheet.lua . || status=1
    luajit tests/ui/rapsheet_off.lua . || status=1
    # 1.3.1: a group kill in the chat line, the latest kills and on the victim sheet; the empty rap sheet's left page
    luajit tests/ui/rapsheet_group.lua . || status=1
    # 1.4.0 grudge: the notice after an attack (tick, cross, time, place, death, 8 rows), the book's side, 21 languages
    luajit tests/ui/grudge_card.lua . || status=1
    # 1.4.0 overview: taking over (row, poster, all with preview, undo), import with preview, filter, sorts, heads
    luajit tests/ui/overview.lua . || status=1
    # 1.4.0 fixer: proofs of the hunts (jagd_ui_140) and the fixes after them
    luajit tests/ui/jagd_ui_140.lua . || status=1
    luajit tests/ui/fix140_rueckgaengig.lua . || status=1
    luajit tests/ui/fix140_meldung.lua . || status=1
    luajit tests/ui/fix140_filter.lua . || status=1
    luajit tests/ui/fix140_news.lua . || status=1
    luajit tests/ui/fix140_klein.lua . || status=1
    # 1.5.0 name: Revenge Book in the book title, the covers, the first-start window, the line after the update
    luajit tests/ui/name150.lua . || status=1
    # 1.5.0 grip: the nameplate mark, the notice's probable rows and sizes, the House Rules rows in 21 languages
    luajit tests/ui/grip.lua . || status=1
    # 1.5.0 share: the window "Show", the word on the poster, the guest poster, the button on the payback notice
    if [ -f "$adir/ShareUI.lua" ]; then luajit tests/ui/share.lua . || status=1; fi
    # 1.5.0 scene: crime scenes on the (stand-in) world map, the book's places as links, the chronicle
    luajit tests/ui/scene.lua . || status=1
    # 1.6.0 guildlog: the guild's chronicle (ribbon, two pages, who has the book, avengers, the week's card, the dot)
    for t in tests/ui/gc160_*.lua; do luajit "$t" . || status=1; done
    # 1.6.0 call: the help call's slip, the map's pins, the button on the grudge notice, the links, the switch, 21 languages
    for t in tests/ui/ca160_*.lua; do luajit "$t" . || status=1; done
    # 1.6.0 deaths: the death log's views, deaths by creatures and the world, the cause's file, the awards for dying
    luajit tests/ui/to160_todesjournal.lua . || status=1
    # 1.6.0 wiring: calls and sightings in the guild chronicle, their own map pins, the line after the update
    for t in tests/ui/dr160_*.lua; do luajit "$t" . || status=1; done
    # 1.5.0 fixer: proofs of the two hunts (copies of dev/berichte/150/jagd-tests/ui) and the fixes after them
    # 1.6.0 feud: guild page of Wanted, claims and filed entries in Unsolved, options page, typing in another script
    # 1.6.0 design fixer: the help call's slip, the chronicle, the files and the pages of the new views
    # 1.6.1: the victim sheet names his deeds (whom he killed and when)
    # 1.6.4 move: the placing mode (ways in and out, real events, kept places, the notice as in 1.6.3, finding it)
    # 1.7.0 claim: book value and bounty on the poster, the alarm's bounty, the shooter's notice, Claims both ways, news170
    # 1.7.1 manual: the ways through the manual, placeholders in 21 languages and every cover, inventory, version guard, news171
    # 1.8.0 cover: the manual names every registered cover, the line news180; 1.8.0 band: fonts, fallback, contrast
    # 1.9.0 overview: the file of the Rap Sheet (ladder, accounts, notches), rank and notch notices, the guild tab's ways
    # 1.9.0 bounty: the tab Bounties (posted, claims, cashed, post a bounty, the notice), the line news190
    # 1.9.0 fixer of the second review (fix190_*) and the proofs of the last hunt (jn190_*, copied unchanged)
    # 1.9.0 package 3: Unsolved as a view of the Death Log (zk190_*)
    # 1.9.0 final fix: the proofs of the final hunt before installing (ja190_*, copied unchanged)
    for t in tests/ui/gesicht200_*.lua tests/ui/fix150_*.lua tests/ui/fix160_*.lua tests/ui/fix161_*.lua tests/ui/fix162_*.lua tests/ui/fix163_*.lua tests/ui/fe160_*.lua tests/ui/fd160_*.lua tests/ui/mv164_*.lua tests/ui/cu170_*.lua tests/ui/fx170_*.lua tests/ui/ma171_*.lua tests/ui/cover180_*.lua tests/ui/band180_*.lua tests/ui/kg190_*.lua tests/ui/jk190_*.lua tests/ui/ue190_*.lua tests/ui/fix190_*.lua tests/ui/jn190_*.lua tests/ui/zk190_*.lua tests/ui/ja190_*.lua; do
      # 1.9.0 fix round 1: the proofs of the hunt (copied unchanged); jk190_43 (taste) stays out, syntax only:
      # decided otherwise, see dev report fixer-kopfgeld
      case "$t" in *jk190_43_*) luajit -bl "$t" > /dev/null || status=1; continue ;; esac
      out=$(luajit "$t" . 2>&1) || { status=1; printf '%s\n' "$out" | grep "^ROT"; }
      printf '%s: %s\n' "$(basename "$t" .lua)" "$(printf '%s\n' "$out" | tail -1)"
    done
  fi
fi

# Proofs with UI: hit list views and alarm, poster, reason, humor
if [ -z "$1" ] && [ -f "$adir/Friends.lua" ]; then
  for t in tests/belege/beleg_ui_*.lua tests/belege/beleg_hu_*.lua; do
    out=$(luajit "$t" . 2>&1) || status=1
    printf '%s\n' "$out" | grep -v "^  ok\|^      \|^  Hinweis\|^  info" | tail -n 4
  done
fi

# 1.2.2: the minimap button with the real embedded libraries (DeathNote/Libs) instead of stand-ins
for f in tests/ui/real_libs.lua tests/ui/minimap_real_libs.lua; do
  if ! luajit -bl "$f" > /dev/null; then echo "SYNTAX RED: $f"; status=1; fi
done
if [ -z "$1" ] && [ -f "$adir/Libs/embeds.xml" ]; then
  luajit tests/ui/minimap_real_libs.lua . || status=1
fi

# "Staatsfeind" (the old addon name) may only appear in the UI files as the poster term
if grep -n "Staatsfeind" "$src"/Alert.lua "$src"/UI.lua "$src"/Extras.lua | grep -v "STAATSFEIND\|Staatsfeind Nr\. 1"; then
  echo "RED: old addon name in the UI files"; status=1
fi

# Textures: type 2, 32 bpp, origin bottom left, edges a power of two
for f in "$adir"/Media/*.tga; do
  set -- $(od -An -tu1 -j2 -N1 "$f") $(od -An -tu2 -j12 -N4 "$f") $(od -An -tu1 -j16 -N2 "$f")
  if [ "$1" != 2 ] || [ "$4" != 32 ] || [ "$5" != 8 ] || [ $(( $2 & ($2 - 1) )) -ne 0 ] || [ $(( $3 & ($3 - 1) )) -ne 0 ]; then
    echo "TEXTURE RED: $f"; status=1
  fi
done
echo "Textures checked ($(ls "$adir"/Media/*.tga | wc -l) files, $(du -ch "$adir"/Media/*.tga | tail -1 | cut -f1))"

# Alarm sounds: 5 sounds x 5 levels (1.9.0: and the coins of "Bounty cashed", muenzen_1..5), names lower case without
# umlauts, Ogg Vorbis mono, at most 600 KB in total
snd="$adir/Media/Sounds"
n=$(ls "$snd"/*.ogg 2>/dev/null | wc -l)
bytes=$(cat "$snd"/*.ogg 2>/dev/null | wc -c)
[ "$n" -eq 30 ] || { echo "SOUND RED: $n files instead of 30"; status=1; }
[ "$bytes" -le 614400 ] || { echo "SOUND RED: $bytes bytes in total"; status=1; }
if ls "$snd" | grep -v '^[a-z]*_[1-5]\.ogg$'; then echo "SOUND RED: file name not lower case/without umlauts"; status=1; fi
for f in "$snd"/*.ogg; do
  [ "$(head -c 4 "$f")" = "OggS" ] || { echo "SOUND RED: not Ogg: $f"; status=1; }
done
if command -v ffprobe >/dev/null && command -v ffmpeg >/dev/null; then
  sndlog=$(mktemp)
  if bash tests/ui/make_sounds.sh --check > "$sndlog" 2>&1; then
    echo "Sounds checked ($n files, $((bytes / 1024)) KB, Vorbis mono, duration and level rising per step)"
  else
    cat "$sndlog"; echo "SOUND RED: measurement"; status=1
  fi
  rm -f "$sndlog"
else
  echo "Sounds checked ($n files, $((bytes / 1024)) KB; ffprobe missing, format/level not measured)"
fi

# 1.10.0 debts: the notices Bounty due / Paid out / Debt settled, the book of debts, the reminder (de1100_*)
for t in tests/ui/de1100_*.lua tests/ui/jl1100_*.lua; do
  out=$(luajit "$t" . 2>&1) || { status=1; printf '%s\n' "$out" | grep "^ROT"; }
  printf '%s: %s\n' "$(basename "$t" .lua)" "$(printf '%s\n' "$out" | tail -1)"
done
# 1.10.0 announce: the notice board (Notice.lua, the notice in Extras.lua) and the wanted version of the alarm
for f in "$adir"/Notice.lua tests/ui/_an1100.lua tests/ui/an1100_*.lua tests/ui/jl1100_0[347]_*.lua tests/ui/jo1100_04_*.lua tests/ui/jn1100_0[12]_*.lua; do
  if ! luajit -bl "$f" > /dev/null; then echo "SYNTAX RED: $f"; status=1; fi
done
# (not "$1": the texture check above sets the positional parameters; src is the folder argument)
if [ "$src" = "$adir" ] && [ -f "$adir/Notice.lua" ]; then
  # (the proofs of the hunt of round 1.10.0 for the notice board, copied unchanged: jl1100_03, _04, _07; hunt O: jo1100_04; last hunt: jn1100_01, _02)
  for t in tests/ui/an1100_*.lua tests/ui/jl1100_0[347]_*.lua tests/ui/jo1100_04_*.lua tests/ui/jn1100_0[12]_*.lua; do
    out=$(luajit "$t" . 2>&1) || { status=1; printf '%s\n' "$out" | grep "^ROT"; }
    printf '%s: %s\n' "$(basename "$t" .lua)" "$(printf '%s\n' "$out" | tail -1)"
  done
fi
# 1.10.0 input: the keyboard focus survives every refresh, Esc field > sheet > book, the one way to post a bounty
for t in tests/ui/in1100_*.lua tests/ui/jo1100_0[125]_*.lua tests/ui/jn1100_05_*.lua; do   # jo1100, jn1100: proofs of the hunts (fixed in input)
  luajit -bl "$t" > /dev/null || { echo "SYNTAX RED: $t"; status=1; continue; }
  [ "$src" = "$adir" ] || continue   # (the texture loop above reset $1: the red probe folder is in $src)
  out=$(luajit "$t" . 2>&1) || { status=1; printf '%s\n' "$out" | grep "^ROT"; }
  printf '%s: %s\n' "$(basename "$t" .lua)" "$(printf '%s\n' "$out" | tail -1)"
done

# 1.11.0 net: the window of the guided channel test (/dn probe net)
for t in "$adir"/NetProbeUI.lua tests/ui/sonde200_*.lua; do
  luajit -bl "$t" > /dev/null || { echo "SYNTAX RED: $t"; status=1; }
done
if [ "$src" = "$adir" ] && [ -f "$adir/NetProbeUI.lua" ]; then
  for t in tests/ui/sonde200_*.lua; do luajit "$t" . || status=1; done
fi

# 2.0.0 reach: the tab "in reach" (RealmUI.lua): switch, first question, states, list, rules, views, places, band
for t in "$adir"/RealmUI.lua tests/ui/_reach200.lua tests/ui/reach200_*.lua; do
  luajit -bl "$t" > /dev/null || { echo "SYNTAX RED: $t"; status=1; }
done
if [ "$src" = "$adir" ] && [ -f "$adir/RealmUI.lua" ]; then
  for t in tests/ui/reach200_*.lua; do
    out=$(luajit "$t" . 2>&1) || { status=1; printf '%s\n' "$out" | grep "^ROT\|^luajit\|error"; }
    printf '%s: %s\n' "$(basename "$t" .lua)" "$(printf '%s\n' "$out" | tail -1)"
  done
fi

# 2.0.0 reach avengers: the board of the avengers (RealmHonorUI.lua): board, sheet and thanks, places, the notice
for t in "$adir"/RealmHonorUI.lua tests/ui/_reacha200.lua tests/ui/reacha200_*.lua; do
  luajit -bl "$t" > /dev/null || { echo "SYNTAX RED: $t"; status=1; }
done
if [ "$src" = "$adir" ] && [ -f "$adir/RealmHonorUI.lua" ]; then
  for t in tests/ui/reacha200_*.lua; do
    out=$(luajit "$t" . 2>&1) || { status=1; printf '%s\n' "$out" | grep "^ROT\|^luajit\|error"; }
    printf '%s: %s\n' "$(basename "$t" .lua)" "$(printf '%s\n' "$out" | tail -1)"
  done
fi

# 2.0.0 reach bounty: the view Bounties (RealmBountyUI.lua): the whole way, posting, claims and earnings, outside the tab, places
for t in "$adir"/RealmBountyUI.lua tests/ui/_reachb200.lua tests/ui/reachb200_*.lua; do
  luajit -bl "$t" > /dev/null || { echo "SYNTAX RED: $t"; status=1; }
done
if [ "$src" = "$adir" ] && [ -f "$adir/RealmBountyUI.lua" ]; then
  for t in tests/ui/reachb200_*.lua; do
    out=$(luajit "$t" . 2>&1) || { status=1; printf '%s\n' "$out" | grep "^ROT\|^luajit\|error"; }
    printf '%s: %s\n' "$(basename "$t" .lua)" "$(printf '%s\n' "$out" | tail -1)"
  done
fi

# 2.0.0: proofs of the hunt "tempo" for the alarm, the photos (Alert.lua) and the view Bounties
for t in tests/jagd200/_tempo.lua tests/jagd200/tempo_0[348]_*.lua; do
  luajit -bl "$t" > /dev/null || { echo "SYNTAX RED: $t"; status=1; continue; }
  case "$t" in */_*) continue ;; esac
  [ "$src" = "$adir" ] || continue
  out=$(luajit "$t" 2>&1) || { status=1; printf '%s\n' "$out" | grep "^  ROT\|^luajit\|error"; }
  printf '%s: %s\n' "$(basename "$t" .lua)" "$(printf '%s\n' "$out" | tail -1)"
done

# 2.0.0 text: the line after the update
for t in tests/ui/text200_*.lua; do
  luajit -bl "$t" > /dev/null || { echo "SYNTAX RED: $t"; status=1; continue; }
  [ "$src" = "$adir" ] || continue
  out=$(luajit "$t" . 2>&1) || { status=1; printf '%s\n' "$out" | grep "^ROT\|^luajit\|error"; }
  printf '%s: %s\n' "$(basename "$t" .lua)" "$(printf '%s\n' "$out" | tail -1)"
done

# 2.0.0 hunts: the proofs of the hunt "bedienung" and those of the others about the tab in reach (what the fixer changed in
# them stands in their heads)
if [ "$src" = "$adir" ]; then
  for t in tests/jagd200/bedienung_*.lua tests/jagd200/funktion_03_*.lua tests/jagd200/feature_07_*.lua tests/jagd200/nach_a_4[0145]_*.lua tests/jagd200/nach_c_00_*.lua; do   # nach_a, nach_c: the hunts after the fixes
    out=$(luajit "$t" 2>&1) || { status=1; printf '%s\n' "$out" | grep "^ROT\|^FAIL\|^luajit\|error"; }
    printf '%s: %s\n' "$(basename "$t" .lua)" "$(printf '%s\n' "$out" | tail -1)"
  done
fi

[ $status -eq 0 ] && echo "UI: ALL GREEN" || echo "UI: SOME TESTS ARE RED"
exit $status
