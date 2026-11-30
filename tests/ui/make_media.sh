#!/usr/bin/env bash
# Rebuilds DeathNote's own textures (ImageMagick 7, `magick`).
# Output: <addon folder>/Media/*.tga (DeathNote/, or the old Staatsfeind/), 32-bit RGBA, uncompressed, edges a power of two.
# Deterministic (fixed seeds). Usage: tests/ui/make_media.sh [all|base|kit|harbor|trade|parchment|grip|griprim|scene|scenefix|fates|call]
#   all (default) = everything; base = the black book's files; kit = the shared grey parts of the themes (g_*.tga);
#   harbor, trade, parchment = the kit plus the files of that theme only (<id>_*.tga). The header check runs over every file.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
ADIR="$ROOT/DeathNote"; [ -d "$ADIR" ] || ADIR="$ROOT/Staatsfeind"
OUT="$ADIR/Media"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$OUT"

# Fonts only for burning text into images (SIL OFL); in the game the client's fonts are used, and since 1.8.0 the fonts
# of the bands that ship in Media/Fonts/ (unchanged, not made here).
STAMPFONT="/usr/share/fonts/noto/NotoSans-Black.ttf"
SERIFFONT="/usr/share/fonts/noto/NotoSerif-Black.ttf"
SYMFONT="/usr/share/fonts/TTF/Symbola.ttf"
for f in "$STAMPFONT" "$SERIFFONT" "$SYMFONT"; do
  [ -f "$f" ] || { echo "Font missing: $f" >&2; exit 1; }
done

# 32-bit RGBA, uncompressed, classic origin bottom left (descriptor 0x08).
# ImageMagick only sets the flag with -orient, so flip the image ourselves first.
tga() { magick "$1" -alpha set -flip -orient BottomLeft -type TrueColorAlpha -depth 8 -compress None "$2"; }

# Note: always convert grayscale intermediate images back with -colorspace sRGB, otherwise
# ImageMagick tints the result gray. Always set -compose over after copy_opacity.

WHAT="${1:-all}"

# 1.8.0: the outline of the notice slip (ragged short ends, uneven long edges), shared by every slip picture
SLIP_POLY="  20,2 40,3 60,2 80,1 100,1 120,2 140,1 160,1 180,2 200,1 220,1 245,1 246,3 246,5 243,7 242,9 239,11 \
  237,13 239,15 245,17 243,19 244,21 245,23 242,25 241,27 240,29 239,31 243,33 243,35 242,37 243,39 \
  244,41 243,43 242,45 237,47 241,49 243,51 242,53 246,55 245,57 242,59 242,61 242,63 240,62 220,61 \
  200,61 180,62 160,60 140,62 120,60 100,62 80,61 60,61 40,60 20,62 13,63 14,61 18,59 16,57 13,55 \
  16,53 12,51 10,49 8,47 10,45 14,43 16,41 14,39 15,37 18,35 15,33 13,31 9,29 11,27 8,25 9,23 14,21 \
  13,19 18,17 14,15 13,13 13,11 10,9 13,7 10,5 10,3 12,1"

# The black book (base theme "notebook") and the parts every theme shares (ink, check, edge, skull, icon, triangle)
base_media() {
# 1) Paper 512x512: bone white instead of western orange (centre #ebe3cc, edge #c2b493), cloudy, grain,
#    mild vignette, two foxing spots at 15 % opacity. Overview: lighter than 1.1.0 (#ddd3b8/#a89a7c),
#    so small text on the poster keeps 4.5:1 contrast (measured in a still rendered from the code)
magick -seed 11 -size 512x512 plasma:fractal -blur 0x6 -colorspace gray -auto-level +level 88%,100% \
  -seed 12 -attenuate 0.30 +noise Gaussian -colorspace gray -blur 0x0.4 -colorspace sRGB \
  \( -size 512x512 radial-gradient:'#ebe3cc'-'#c2b493' -fx 'p' \) -compose multiply -composite \
  \( -size 512x512 xc:none -fill 'rgba(120,88,40,0.15)' -draw 'ellipse 382,128 26,21 0,360' \
     -draw 'ellipse 112,408 17,15 0,360' -blur 0x5 \) -compose over -composite \
  \( -size 512x512 xc:white -fill none -stroke '#a08f6c' -strokewidth 10 -draw 'rectangle 0,0 511,511' -blur 0x7 \) \
  -compose multiply -composite -alpha off \
  "$TMP/paper.png"
tga "$TMP/paper.png" "$OUT/paper.tga"

# 2) Cover 256x256: black leather (grain, light embossing, wear at the edges)
magick -seed 21 -size 256x256 xc:gray50 -attenuate 2.0 +noise Gaussian -colorspace gray -blur 0x1.1 \
  -shade 120x45 -auto-level -level 30%,75% -colorspace sRGB \
  \( -size 256x256 xc:'#1b1918' \) -compose multiply -composite \
  \( -size 256x256 radial-gradient:white-black -fx '0.85+0.3*u' -colorspace sRGB \) -compose multiply -composite \
  -level 0%,70% "$TMP/cover.png"
tga "$TMP/cover.png" "$OUT/cover.tga"

# 3) Notebook page 256x512: bone white, slightly yellowed, darker towards the fold (right).
#    The addon draws the ruled lines itself so they sit exactly under the rows.
magick -seed 23 -size 256x512 plasma:fractal -blur 0x8 -colorspace gray -auto-level +level 88%,100% \
  -seed 24 -attenuate 0.25 +noise Gaussian -colorspace gray -blur 0x0.4 -colorspace sRGB \
  \( -size 256x512 xc:'#f3ecdc' \) -compose multiply -composite \
  \( -size 512x256 gradient:white-'#c9b896' -rotate 90 -fx 'pow(u,0.35)' -colorspace sRGB \) -compose multiply -composite \
  \( -size 256x512 xc:white -fill none -stroke '#8a7a5a' -strokewidth 8 -draw 'rectangle 0,0 255,511' -blur 0x6 \) \
  -compose multiply -composite \
  "$TMP/page.png"
tga "$TMP/page.png" "$OUT/page.tga"

# 4) Ink stroke 256x16: slightly wavy quill stroke (underline, strike-through)
magick -size 256x16 xc:none -stroke black -strokewidth 2.6 -fill none \
  -draw "path 'M 3,9 C 50,6 90,11 140,8 S 220,6 252,9'" -strokewidth 1.2 \
  -draw "path 'M 10,10 C 60,8 120,12 180,9 S 230,8 248,10'" -blur 0x0.5 "$TMP/ink.png"
tga "$TMP/ink.png" "$OUT/ink.tga"

# Stamp helper: rubber stamp in a bold serif font with a double frame (outer 10 px, inner 3 px, gap 8 px,
# corners 14 px), wear as a noise mask, rotated at an angle. Drawn at 512x256, saved at 256x128
# (shown at most 150x75 at scale 1.5 = 225 px; saves 2 MB).
# $1 output, $2 angle, $3 colour, $4 seed, $5.. lines (text|point size)
stamp() {
  local out="$1" ang="$2" col="$3" seed="$4"; shift 4
  local x0=46 y0=44 x1=465 y1=211
  local n=$# i=0 line txt size y
  local args=() total=0
  for line in "$@"; do size="${line##*|}"; total=$((total + size)); done
  # lines spread vertically around the centre by font size
  local acc=$(( -total / 2 ))
  for line in "$@"; do
    txt="${line%%|*}"; size="${line##*|}"
    y=$(( acc + size / 2 + 2 ))
    args+=( -pointsize "$size" -annotate +0+"$y" "$txt" )
    acc=$((acc + size))
    i=$((i+1))
  done
  magick -size 512x256 xc:none -fill none -stroke white -strokewidth 10 \
      -draw "roundrectangle $x0,$y0 $x1,$y1 14,14" -strokewidth 3 \
      -draw "roundrectangle $((x0+15)),$((y0+15)) $((x1-15)),$((y1-15)) 8,8" \
      -stroke none -fill white -font "$SERIFFONT" -gravity center "${args[@]}" \
      "$TMP/st_mask.png"
  # wear: noise, slightly blurred, everything above the threshold is punched out
  magick -seed "$seed" -size 512x256 xc:gray50 +noise Random -colorspace gray -blur 0x0.7 -auto-level \
      -threshold 82% -alpha copy "$TMP/st_holes.png"
  magick "$TMP/st_mask.png" "$TMP/st_holes.png" -compose DstOut -composite -blur 0x0.4 "$TMP/st_worn.png"
  magick -size 512x256 xc:"$col" \( "$TMP/st_worn.png" -alpha extract \) -alpha off -compose copy_opacity -composite \
      -channel A -evaluate multiply 0.94 +channel -compose over -background none \
      -virtual-pixel transparent -distort SRT "$ang" -resize 256x128 "$TMP/st_out.png"
  tga "$TMP/st_out.png" "$out"
}

# Stamps: blood red is the only accent colour, pardoned and suspect in ink black (German texts baked in)
stamp "$OUT/stamp_nr1.tga"     -11 '#b00a0a' 31 "STAATSFEIND|46" "Nr. 1|64"
stamp "$OUT/stamp_guild.tga"    -9 '#b00a0a' 71 "GILDENFEIND|46" "Nr. 1|64"
stamp "$OUT/stamp_rache.tga"     9 '#b00a0a' 41 "RACHE|64" "GENOMMEN|46"
stamp "$OUT/stamp_pardon.tga"   -6 '#1e1b19' 51 "BEGNADIGT|56"
stamp "$OUT/stamp_suspect.tga"   7 '#2e2a27' 61 "VERDACHT|60"
# 1.2.0: hit list
stamp "$OUT/stamp_hunt.tga"      8 '#b00a0a' 81 "ZUR JAGD|52" "FREIGEGEBEN|44"
# 1.2.0: the same stamps without text (same angle, colour, wear); the game puts the text from the language
# table on top (all languages except German, which keeps the images above)
stamp "$OUT/stamp_nr1_blank.tga"     -11 '#b00a0a' 31
stamp "$OUT/stamp_guild_blank.tga"    -9 '#b00a0a' 71
stamp "$OUT/stamp_rache_blank.tga"     9 '#b00a0a' 41
stamp "$OUT/stamp_pardon_blank.tga"   -6 '#1e1b19' 51
stamp "$OUT/stamp_suspect_blank.tga"   7 '#2e2a27' 61
stamp "$OUT/stamp_hunt_blank.tga"      8 '#b00a0a' 81

# Check mark for the boxes 32x32: hand-drawn cross (white, tinted ink black in the game)
magick -size 32x32 xc:none -fill none -stroke white -strokewidth 3.2 -draw "stroke-linecap round" \
  -draw "path 'M 6,7 C 12,12 19,19 26,26'" -strokewidth 2.6 \
  -draw "path 'M 25,6 C 20,12 13,19 7,27'" -blur 0x0.45 "$TMP/check.png"
tga "$TMP/check.png" "$OUT/check.tga"

# 7) Thumbtack 64x64: red head with highlight and shadow
magick -size 64x64 xc:none \
  -fill 'rgba(0,0,0,0.45)' -draw 'circle 36,38 36,55' -blur 0x3 \
  \( -size 64x64 xc:none -fill '#7a0d0d' -draw 'circle 31,30 31,47' \
     -fill '#c42222' -draw 'circle 30,29 30,44' \
     -fill '#e86a5a' -draw 'circle 25,23 25,29' \
     -fill 'rgba(255,255,255,0.8)' -draw 'circle 24,22 24,24' \) -compose over -composite \
  "$TMP/pin.png"
tga "$TMP/pin.png" "$OUT/pin.tga"

# 8) Red screen edge 256x256: transparent centre, red edges (stretched to full screen)
magick -size 256x256 xc:black -fill white -draw 'rectangle 22,22 233,233' -blur 0x20 -negate \
  -level 0%,85% "$TMP/edge_a.png"
magick -size 256x256 xc:'#ff1010' "$TMP/edge_a.png" -alpha off -compose copy_opacity -composite "$TMP/edge.png"
tga "$TMP/edge.png" "$OUT/edge.tga"

# 9) Mugshot background 128x128: police height chart (light wall, lines, numbers; light so stamps stay readable)
magick -size 128x128 xc:'#c4c0b6' \
  -stroke '#3d3a35' -strokewidth 1 \
  -draw 'line 0,16 127,16' -draw 'line 0,40 127,40' -draw 'line 0,64 127,64' \
  -draw 'line 0,88 127,88' -draw 'line 0,112 127,112' \
  -stroke '#5a5750' -draw 'line 0,28 10,28' -draw 'line 0,52 10,52' -draw 'line 0,76 10,76' -draw 'line 0,100 10,100' \
  -stroke none -fill '#2e2b27' -font "$STAMPFONT" -pointsize 8 \
  -annotate +114+14 '200' -annotate +114+38 '180' -annotate +114+62 '160' -annotate +114+86 '140' -annotate +114+110 '120' \
  \( -size 128x128 radial-gradient:white-'#9a958a' \) -compose multiply -composite \
  "$TMP/mug.png"
tga "$TMP/mug.png" "$OUT/mugshot.tga"

# 10) Skull 64x64 (glyph from Symbola), light with a dark outline, for the fallback photo and the journal
magick -size 64x64 xc:none -font "$SYMFONT" -pointsize 54 -gravity center \
  -fill '#1a1008' -stroke '#1a1008' -strokewidth 3 -annotate +0+2 $'☠' \
  -fill '#efe4c8' -stroke none -annotate +0+2 $'☠' "$TMP/skull.png"
tga "$TMP/skull.png" "$OUT/skull.tga"

# 11) Minimap icon 64x64: skull on a black circle with a blood red ring
magick -size 64x64 xc:none -fill '#8e0a0a' -draw 'circle 32,32 32,2' \
  -fill '#141212' -draw 'circle 32,32 32,6' \
  -font "$SYMFONT" -pointsize 40 -gravity center -fill '#f2e6c4' -annotate +0+1 $'☠' "$TMP/icon.png"
tga "$TMP/icon.png" "$OUT/icon.tga"

# 12) Tape 64x32: semi-transparent, frayed ends
magick -size 64x32 xc:white -fill black \
  -draw 'polygon 0,0 5,5 0,10 6,16 0,22 4,27 0,31' -draw 'polygon 63,0 58,6 63,12 57,18 63,24 59,28 63,31' \
  -evaluate multiply 0.7 "$TMP/tape_a.png"
magick -size 64x32 xc:'#f0e6c3' "$TMP/tape_a.png" -alpha off -compose copy_opacity -composite -compose over "$TMP/tape.png"
tga "$TMP/tape.png" "$OUT/tape.tga"

# 1.3.0) Notice slip 256x64: a strip torn out of the notebook page (bone white, grain, slightly darker rim),
#    ragged short ends that also fade out, top and bottom edge a little uneven. Shown stretched to 352x64 by
#    Extras.lua (on-screen notice, style "slip"); themes tint it like the paper.
magick -seed 91 -size 256x64 plasma:fractal -blur 0x4 -colorspace gray -auto-level +level 90%,100% \
  -seed 92 -attenuate 0.25 +noise Gaussian -colorspace gray -blur 0x0.4 -colorspace sRGB \
  \( -size 256x64 xc:'#f2ebdb' \) -compose multiply -composite \
  \( -size 256x64 xc:white -fill none -stroke '#b8ab92' -strokewidth 6 -draw 'rectangle 0,0 255,63' -blur 0x4 \) \
  -compose multiply -composite -alpha off "$TMP/slip_rgb.png"
magick -size 256x64 xc:black -fill white -draw "polygon $SLIP_POLY" -blur 0x0.8 \
  \( -size 64x256 gradient:black-white -rotate 90 -fx 'min(1,min(u*256/40,(1-u)*256/40))' \) \
  -compose multiply -composite -colorspace gray "$TMP/slip_a.png"
magick "$TMP/slip_rgb.png" "$TMP/slip_a.png" -alpha off -compose copy_opacity -composite -compose over "$TMP/slip.png"
tga "$TMP/slip.png" "$OUT/slip.tga"

for f in "$OUT"/*.tga; do magick identify -format '%f %wx%h %[channels] depth=%z compress=%C\n' "$f"; done
# 1.1.0) Triangle 32x32 for the sections of the "By guildmate" view: white (tinted in the game), points right;
#    when expanded the UI turns it 90 degrees to point down. Slightly irregular, as if drawn with a quill.
magick -size 32x32 xc:none -fill white -stroke white -strokewidth 1.6 -draw "stroke-linejoin round" \
  -draw "polygon 10,7 25,16.5 9.5,25" -blur 0x0.5 "$TMP/tri.png"
tga "$TMP/tri.png" "$OUT/tri.tga"
}

###########################################################################
# 1.3.0 themes. Shared kit files are g_*.tga, the files of one theme <id>_*.tga, all flat in Media\.
# Seed ranges: kit 100s, harbor 200s, trade 300s, parchment 400s, so a new theme never changes an older picture.
# Paper and page are not repeated: a theme tints paper.tga and page.tga (SetVertexColor multiplies).
###########################################################################

# Stamp frame without text: white or grey (the theme tints it, Look.TINT.stamp), worn like the black book's stamps,
# already turned (the game turns only the text). Drawn at 512x256, saved at 256x128 with 16 alpha steps (a quarter
# of the size in the zip, not visible at 140x70); the inner frame keeps the text area of the black book (104 px).
# $1 output, $2 angle, $3 shape (box|cut), $4 seed, $5 grey in percent (100 = white; a darker grey gives the
# theme's dark stamps, pardoned and suspect, from the same tint)
frame() {
  local out="$1" ang="$2" shape="$3" seed="$4" grey="$5"
  local x0=46 y0=44 x1=465 y1=211 c=24 i=15
  if [ "$shape" = box ]; then
    # box stamp: one heavy square frame, one thin inner line
    magick -size 512x256 xc:none -fill none -stroke white -strokewidth 16 \
      -draw "rectangle $x0,$y0 $x1,$y1" -strokewidth 5 \
      -draw "rectangle $((x0+i)),$((y0+i)) $((x1-i)),$((y1-i))" "$TMP/fr_mask.png"
  elif [ "$shape" = ink ]; then
    # 1.8.0 old ink: the black book's double frame (same lines, corners and free inside, so the words fit as there:
    # fixer F3), drawn with a wet pen: the ink ran a little into the paper (soft edges, mostly outwards)
    magick -size 512x256 xc:none -fill none -stroke white -strokewidth 10 \
      -draw "roundrectangle $x0,$y0 $x1,$y1 14,14" -strokewidth 3 \
      -draw "roundrectangle $((x0+15)),$((y0+15)) $((x1-15)),$((y1-15)) 8,8" \
      -channel A -blur 0x1.6 -level 12%,60% +channel "$TMP/fr_mask.png"
  else
    # cut corners: an octagon (ship's plate), double line
    magick -size 512x256 xc:none -fill none -stroke white -strokewidth 13 \
      -draw "polygon $((x0+c)),$y0 $((x1-c)),$y0 $x1,$((y0+c)) $x1,$((y1-c)) $((x1-c)),$y1 $((x0+c)),$y1 $x0,$((y1-c)) $x0,$((y0+c))" \
      -strokewidth 5 \
      -draw "polygon $((x0+c+6)),$((y0+i)) $((x1-c-6)),$((y0+i)) $((x1-i)),$((y0+c+6)) $((x1-i)),$((y1-c-6)) $((x1-c-6)),$((y1-i)) $((x0+c+6)),$((y1-i)) $((x0+i)),$((y1-c-6)) $((x0+i)),$((y0+c+6))" \
      "$TMP/fr_mask.png"
  fi
  magick -seed "$seed" -size 512x256 xc:gray50 +noise Random -colorspace gray -blur 0x0.7 -auto-level \
      -threshold 82% -alpha copy "$TMP/fr_holes.png"
  magick "$TMP/fr_mask.png" "$TMP/fr_holes.png" -compose DstOut -composite -blur 0x0.4 "$TMP/fr_worn.png"
  # turn and shrink the coverage only, then cut the faint fringe and keep 16 steps; the colour is one flat grey
  magick "$TMP/fr_worn.png" -alpha extract -background black -virtual-pixel black \
      -distort SRT "$ang" -resize 256x128 -level 6%,100% -posterize 16 -evaluate multiply 0.94 "$TMP/fr_alpha.png"
  magick -size 256x128 xc:"gray($grey%)" "$TMP/fr_alpha.png" -alpha off -compose copy_opacity -composite \
      -compose over "$TMP/fr_out.png"
  tga "$TMP/fr_out.png" "$out"
}

# Kit 1) Grey cover 256x256: woven cloth (fine warp and weft), grain, light embossing, darker edges. Mid grey
#    (centre about 60 %) so a theme tints it to any darker colour: canvas, hardboard, also the photo background.
#    Few grey levels on purpose: the file packs small in the zip.
kit_media() {
  magick -seed 101 -size 256x256 xc:gray50 -attenuate 1.4 +noise Gaussian -colorspace gray -blur 0x1.0 \
    -shade 120x45 -auto-level -level 18%,86% +level 62%,92% \
    \( -seed 102 -size 1x256 xc:gray50 +noise Random -colorspace gray -blur 0x0.6 -auto-level +level 86%,100% \
       -scale '256x256!' \) -compose multiply -composite \
    \( -seed 103 -size 256x1 xc:gray50 +noise Random -colorspace gray -blur 0x0.6 -auto-level +level 88%,100% \
       -scale '256x256!' \) -compose multiply -composite \
    \( -size 256x256 radial-gradient:white-gray62 \) -compose multiply -composite \
    -colorspace gray -posterize 40 -colorspace sRGB -alpha off "$TMP/g_cover.png"
  tga "$TMP/g_cover.png" "$OUT/g_cover.tga"
}

# 1.8.0 band: the pictures of a theme's band (Themes/<id>.lua, field band). A tab is 64x32 for a tab 24 high: the book
# keeps 8 px at each end as they are (cap 6 on the screen: rivets, round corners, the stitch at the side) and stretches
# the middle. The rail is a strip 512x8 under the band over the width of the book. Own colours, no tint; the text of a
# tab stands in the middle (x 12..52, y 8..24), tests/ui/band180_kontrast.lua measures it there. Seeds 500s.
# $1 output png, $2 seed, $3 fill (colour or gradient), $4 rim colour, $5 shape (plate|card|flap), $6 extra draw arguments
band_tab() {
  local out="$1" s="$2" fill="$3" rim="$4" shape="$5"; shift 5
  local mask
  case "$shape" in
    plate) mask="roundrectangle 1,2 62,30 3,3" ;;            # a plate with small round corners
    card)  mask="roundrectangle 1,1 62,40 7,7" ;;            # an index tab: round top corners, open at the bottom
    flap)  mask="roundrectangle 1,0 62,30 6,6" ;;            # a flap: square on top (sewn to the band), round below
  esac
  magick -size 64x32 xc:none -fill white -draw "$mask" "$TMP/bt_mask.png"
  magick -seed "$s" -size 64x32 $fill \( -size 64x32 xc:gray50 -attenuate 0.3 +noise Gaussian -colorspace gray -blur 0x0.5 \
       -auto-level +level 92%,100% \) -compose multiply -composite \
    \( -size 64x32 xc:none -fill none -stroke "$rim" -strokewidth 1.4 -draw "$mask" \) -compose over -composite \
    "$@" "$TMP/bt_rgb.png"
  magick "$TMP/bt_rgb.png" \( "$TMP/bt_mask.png" -colorspace gray -alpha off \) -compose copy_opacity -composite \
    -compose over -posterize 40 "$out"
}

# Privateer's Ledger (harbor): stamps with cut corners in oxblood, a dagger instead of the thumbtack, brass nails
# instead of tape. Cover, photo background, paper, page: kit and the black book's files, tinted (Themes/harbor.lua).
theme_harbor() {
  # 1) Stamp frames (angles as the black book: nr1 -11, rache 9, pardon -6, suspect 7, guild -9, hunt 8)
  frame "$OUT/harbor_stamp_nr1.tga"     -11 cut 201 100
  frame "$OUT/harbor_stamp_rache.tga"     9 cut 202 100
  frame "$OUT/harbor_stamp_pardon.tga"   -6 cut 203 34
  frame "$OUT/harbor_stamp_suspect.tga"   7 cut 204 46
  frame "$OUT/harbor_stamp_guild.tga"    -9 cut 205 100
  frame "$OUT/harbor_stamp_hunt.tga"      8 cut 206 100
  # 2) Dagger 64x64 (shown at 28x28 in place of the thumbtack, the top 12 px above the poster): brass pommel and
  #    guard, leather grip, a short blade that ends in a slit in the paper. Own colours, slightly turned.
  magick -size 64x64 xc:none \
    -fill 'rgba(0,0,0,0.45)' -draw 'polygon 31,34 39,34 37,52 34,56' -blur 0x1.6 \
    \( -size 64x64 xc:none \
       -fill '#2a1a10' -draw 'polygon 27,53 37,53 36,56 28,56' \
       -fill '#8c969b' -draw 'polygon 27,31 37,31 36,52 32,55 28,52' \
       -fill '#dfe5e8' -draw 'polygon 31,31 33,31 33,53 32,55 31,53' \
       -fill '#5f696e' -draw 'polygon 27,31 29,31 29,52 28,52' \
       -fill '#8a6824' -draw 'roundrectangle 15,26 49,32 3,3' \
       -fill '#e0c070' -draw 'rectangle 18,27 46,28' \
       -fill '#3a2418' -draw 'roundrectangle 27,9 37,27 3,3' \
       -stroke '#6a4630' -strokewidth 1.6 -draw 'line 27,13 37,16' -draw 'line 27,18 37,21' -draw 'line 27,23 37,26' \
       -stroke none -fill '#8a6824' -draw 'circle 32,6 32,1' -fill '#e8cc80' -draw 'circle 30,4 30,3' \) \
    -compose over -composite -background none -virtual-pixel transparent -distort SRT '32,30 1 -12 32,32' \
    "$TMP/harbor_dagger.png"
  tga "$TMP/harbor_dagger.png" "$OUT/harbor_dagger.tga"
  # 3) Nail 64x32 (in place of the tape strip, shown at 52x20 and 34x14): a round head drawn narrow so it stays round
  #    on the wide strip; light grey, the theme tints it to brass (tint.tape). The rest of the strip stays clear.
  magick -size 64x32 xc:none \
    -fill 'rgba(0,0,0,0.55)' -draw 'ellipse 34,18 8,10 0,360' -blur 0x1.4 \
    \( -size 64x32 xc:none -fill '#6e6e6e' -draw 'ellipse 32,16 7.5,9.5 0,360' \
       -fill '#c4c4c4' -draw 'ellipse 31.5,15.5 6,7.8 0,360' \
       -fill '#f4f4f4' -draw 'ellipse 29.5,12.5 2.2,2.8 0,360' \) -compose over -composite "$TMP/harbor_nail.png"
  tga "$TMP/harbor_nail.png" "$OUT/harbor_nail.tga"
  # 4) 1.8.0 band: tabs as riveted plates (inactive: dark sea-blue enamel in a brass rim; active: polished brass), a
  #    brass rail under the band
  band_tab "$TMP/harbor_tab.png" 501 "gradient:#1a2a34-#0c161c" '#8a6a2c' plate \
    -fill '#b08a3c' -draw 'circle 2.5,16 2.5,14.7' -draw 'circle 60.5,16 60.5,14.7' -fill '#e8cc80' -draw 'point 2,15' -draw 'point 60,15'
  tga "$TMP/harbor_tab.png" "$OUT/harbor_tab.tga"
  band_tab "$TMP/harbor_tab_on.png" 502 "gradient:#e6c878-#b08a3c" '#5c4218' plate \
    -fill '#6a4c1a' -draw 'circle 2.5,16 2.5,14.7' -draw 'circle 60.5,16 60.5,14.7' -fill '#f4e0a0' -draw 'point 2,15' -draw 'point 60,15'
  tga "$TMP/harbor_tab_on.png" "$OUT/harbor_tab_on.tga"
  magick -size 512x8 gradient:'#d8b45c'-'#6a4c1a' \( -size 512x1 xc:'#f0d890' \) -geometry +0+1 -compose over -composite \
    \( -size 512x1 xc:'#2a1c08' \) -geometry +0+7 -compose over -composite -alpha set -posterize 32 "$TMP/harbor_rail.png"
  tga "$TMP/harbor_rail.png" "$OUT/harbor_rail.tga"
}

# The Workshop (trade): box stamps in stamp-pad red, a clipboard clamp instead of the thumbtack. Tape and the
# height chart of the photo are the black book's; cover from the kit, paper and page tinted (Themes/trade.lua).
theme_trade() {
  # 1) Stamp frames (same angles as the black book)
  frame "$OUT/trade_stamp_nr1.tga"     -11 box 301 100
  frame "$OUT/trade_stamp_rache.tga"     9 box 302 100
  frame "$OUT/trade_stamp_pardon.tga"   -6 box 303 34
  frame "$OUT/trade_stamp_suspect.tga"   7 box 304 46
  frame "$OUT/trade_stamp_guild.tga"    -9 box 305 100
  frame "$OUT/trade_stamp_hunt.tga"      8 box 306 100
  # 2) Clipboard clamp 64x64 (shown at 28x28 in place of the thumbtack, the top 12 px above the poster): steel plate
  #    with two rivets, a lever with a hanging hole on top. Own colours.
  magick -size 64x64 xc:none \
    -fill 'rgba(0,0,0,0.45)' -draw 'roundrectangle 8,32 60,58 4,4' -blur 0x1.6 \
    \( -size 64x64 xc:none \
       -fill '#80878c' -draw 'roundrectangle 22,8 42,32 7,7' \
       -fill '#b9c0c4' -draw 'roundrectangle 24,10 40,20 5,5' \
       -fill none -stroke '#30363a' -strokewidth 2.2 -draw 'circle 32,17 32,13' \
       -stroke none -fill '#8d9499' -draw 'roundrectangle 5,28 59,54 4,4' \
       -fill '#d2d8db' -draw 'rectangle 8,30 56,34' \
       -fill '#5f666b' -draw 'rectangle 8,48 56,52' \
       -fill '#454b50' -draw 'circle 14,41 14,38' -draw 'circle 50,41 50,38' \
       -fill '#c9d0d4' -draw 'circle 13,40 13,39' -draw 'circle 49,40 49,39' \) \
    -compose over -composite "$TMP/trade_clamp.png"
  tga "$TMP/trade_clamp.png" "$OUT/trade_clamp.tga"
  # 3) 1.8.0 band: tabs as index tabs of a card file (inactive: blue-grey pressboard; active: a light card), the top
  #    edge of the cards under the band with its red line
  band_tab "$TMP/trade_tab.png" 511 "gradient:#46525e-#323c46" '#262e36' card
  tga "$TMP/trade_tab.png" "$OUT/trade_tab.tga"
  band_tab "$TMP/trade_tab_on.png" 512 "xc:#f4ecd4" '#b8a882' card
  tga "$TMP/trade_tab_on.png" "$OUT/trade_tab_on.tga"
  magick -size 512x8 xc:'#f4ecd4' -fill '#c0302a' -draw 'rectangle 0,4 511,4' -fill '#8a7a5a' -draw 'rectangle 0,7 511,7' \
    -alpha set -posterize 32 "$TMP/trade_rail.png"
  tga "$TMP/trade_rail.png" "$OUT/trade_rail.tga"
}

# 1.8.0 The Old Parchment (parchment): an old book of parchment. Poster, page and notice slip are their own pictures
# (warm yellow, cloudy, faint foxing, fibres, a slight shade towards the rim and a thin scorched seam at the very
# edge), not a tint of the white paper. Ink stamps that ran into the paper, a wax seal instead of the thumbtack. Cover
# from the kit, tinted to dark warm leather. Seeds 400s.
# Fixer F1/F5 of 1.8.0, second round N-2: the book writes nearly to the edge of its page and poster (measured in the
# rendered views, 78 scenes x 21 languages: page 0.79 % of the width and 0.92 % of the height, poster 0 % of the width
# and 2.65 % of the height; tests/ui/gesamtschau.lua holds the area). So the sheet holds the contrast of the small text
# up to there: the age comes from cloud, fibres, foxing and the rim shade; the dark scorch is a seam of a pixel or two
# outside that area only (none at the sides of the poster). The worst place is checked by the cell guard in
# tests/ui/gesamtschau.lua. Few grey levels so the pictures pack small in the zip.
# $1 width, $2 height, $3 seed, $4 centre colour, $5 rim colour, $6 output (png, no alpha), $7 seam at the sides in px,
# $8 seam at top and bottom in px (0: none)
parchment_sheet() {
  local w="$1" h="$2" s="$3" mid="$4" rim="$5" out="$6" sx="${7:-0}" sy="${8:-0}"
  local r=$(( (w < h ? w : h) / 2 ))
  # cloud (large blotches), fibres (short streaks across), fine grain: all gentle
  magick -seed "$s" -size "${w}x${h}" plasma:fractal -blur 0x9 -colorspace gray -auto-level +level 93%,100% \
    \( -seed $((s + 1)) -size "${w}x${h}" xc:gray50 +noise Random -colorspace gray -motion-blur 0x9+12 -auto-level \
       -level 25%,75% +level 96%,100% \) -compose multiply -composite \
    -seed $((s + 2)) -attenuate 0.06 +noise Gaussian -colorspace gray -blur 0x0.6 -colorspace sRGB \
    \( -size "${w}x${h}" radial-gradient:"$mid"-"$rim" \) -compose multiply -composite \
    "$TMP/pa_base.png"
  # foxing: faint brown spots of mould, a few large and soft, several small
  magick -size "${w}x${h}" xc:none -fill 'rgba(150,100,40,0.10)' \
    -draw "ellipse $((w * 72 / 100)),$((h * 22 / 100)) $((r / 9)),$((r / 11)) 0,360" \
    -draw "ellipse $((w * 24 / 100)),$((h * 80 / 100)) $((r / 12)),$((r / 13)) 0,360" \
    -draw "ellipse $((w * 86 / 100)),$((h * 66 / 100)) $((r / 14)),$((r / 16)) 0,360" -blur 0x5 \
    \( -size "${w}x${h}" xc:none -fill 'rgba(140,90,36,0.14)' \
       -draw "circle $((w * 15 / 100)),$((h * 30 / 100)) $((w * 15 / 100 + 3)),$((h * 30 / 100))" \
       -draw "circle $((w * 62 / 100)),$((h * 88 / 100)) $((w * 62 / 100 + 2)),$((h * 88 / 100))" \
       -draw "circle $((w * 80 / 100)),$((h * 12 / 100)) $((w * 80 / 100 + 2)),$((h * 12 / 100))" \
       -draw "circle $((w * 40 / 100)),$((h * 8 / 100)) $((w * 40 / 100 + 2)),$((h * 8 / 100))" -blur 0x1.2 \) \
    -compose over -composite "$TMP/pa_spots.png"
  magick "$TMP/pa_base.png" "$TMP/pa_spots.png" -compose over -composite -alpha off "$TMP/pa_aged.png"
  if [ "$sx" -gt 0 ] || [ "$sy" -gt 0 ]; then
    # the scorched seam: dark brown at the very edge, gone a pixel or two in, a little uneven
    magick \( -size "${w}x${h}" xc:black -fill white -draw "rectangle $sx,$sy $((w - 1 - sx)),$((h - 1 - sy))" \
         -blur 0x0.7 \) \
      \( -seed $((s + 3)) -size "${w}x${h}" plasma:fractal -blur 0x3 -colorspace gray -auto-level \) \
      -fx "1-0.85*min(1,max(0,(1-u)*(1.3+0.6*v)))" +level-colors '#4a2810',white "$TMP/pa_edge.png"
    magick "$TMP/pa_aged.png" "$TMP/pa_edge.png" -compose multiply -composite -alpha off -posterize 48 "$out"
  else
    magick "$TMP/pa_aged.png" -posterize 48 "$out"
  fi
}

theme_parchment() {
  # 1) Poster 512x512 (as paper.tga) and page 256x512 (as page.tga, lighter than the poster: the palest small text of the
  #    book, ink at 64 % in the guild chronicle's column of versions, keeps 4.5:1 where it stands, second fix round N-1;
  #    a little darker towards the left edge, which the book mirrors to the fold)
  parchment_sheet 512 512 401 '#f5c672' '#e2ac58' "$TMP/parchment_paper.png" 0 2
  tga "$TMP/parchment_paper.png" "$OUT/parchment_paper.tga"
  parchment_sheet 256 512 411 '#fdd083' '#f0bc6c' "$TMP/pp.png" 1 2
  magick "$TMP/pp.png" \( -size 512x256 gradient:white-'#f8eccc' -rotate 90 -fx 'pow(u,0.35)' -colorspace sRGB \) \
    -compose multiply -composite -alpha off -posterize 48 "$TMP/parchment_page.png"
  tga "$TMP/parchment_page.png" "$OUT/parchment_page.tga"
  # 2) Notice slip 256x64 (as slip.tga): a lighter strip of the same parchment (class ink of a name keeps 4.5:1),
  #    the outline of the black book's slip, no seam (the outline is its edge)
  parchment_sheet 256 64 421 '#fff8e0' '#fdf0cc' "$TMP/ps_rgb.png" 0 0
  magick -size 256x64 xc:black -fill white -draw "polygon $SLIP_POLY" -blur 0x0.8 \
    \( -size 64x256 gradient:black-white -rotate 90 -fx 'min(1,min(u*256/40,(1-u)*256/40))' \) \
    -compose multiply -composite -colorspace gray "$TMP/ps_a.png"
  magick "$TMP/ps_rgb.png" "$TMP/ps_a.png" -alpha off -compose copy_opacity -composite -compose over "$TMP/parchment_slip.png"
  tga "$TMP/parchment_slip.png" "$OUT/parchment_slip.tga"
  # 3) Stamp frames of run ink (same angles as the black book), white and grey, tinted seal red
  frame "$OUT/parchment_stamp_nr1.tga"     -11 ink 431 100
  frame "$OUT/parchment_stamp_rache.tga"     9 ink 432 100
  frame "$OUT/parchment_stamp_pardon.tga"   -6 ink 433 34
  frame "$OUT/parchment_stamp_suspect.tga"   7 ink 434 46
  frame "$OUT/parchment_stamp_guild.tga"    -9 ink 435 100
  frame "$OUT/parchment_stamp_hunt.tga"      8 ink 436 100
  # 4) Wax seal 64x64 (shown at 28x28 in place of the thumbtack, the top 12 px above the poster): a lump of dark red
  #    wax with an uneven rim, a pressed ring and a skull, light from the top left. Own colours, 32 levels so it packs
  #    no bigger than the thumbtack.
  magick -size 64x64 xc:none \
    -fill 'rgba(0,0,0,0.42)' -draw 'circle 34,33 34,52' -blur 0x2 \
    \( -size 64x64 xc:none -fill '#7a1610' -draw 'polygon 31,10 36,10 41,9 45,12 49,15 50,20 52,25 51,30 52,36 49,40 47,45 43,48 38,50 32,50 27,51 22,48 17,46 15,41 12,36 12,31 11,26 13,21 15,16 19,13 24,10 28,11' -blur 0x0.6 \
       -fill none -stroke '#4c0c08' -strokewidth 2.2 -draw 'circle 31,30 31,42' \
       -stroke '#a8322a' -strokewidth 1.2 -draw 'arc 19,18 43,42 200,270' \
       -stroke none -fill '#4c0c08' -font "$SYMFONT" -pointsize 17 -gravity center -annotate -1-2 $'☠' \) \
    -compose over -composite -posterize 32 "$TMP/parchment_seal.png"
  tga "$TMP/parchment_seal.png" "$OUT/parchment_seal.tga"
  # 5) 1.8.0 band: tabs as leather flaps sewn to the band (inactive: lighter leather with a light stitch; active: a flap
  #    of parchment with a brown stitch), a stitched leather strip under the band
  band_tab "$TMP/parchment_tab.png" 521 "gradient:#6a4a2c-#4a321c" '#2a1a0c' flap \
    -fill none -stroke '#c8a070' -strokewidth 1 -draw 'stroke-dasharray 3 2 roundrectangle 4,-3 59,27 4,4'
  tga "$TMP/parchment_tab.png" "$OUT/parchment_tab.tga"
  band_tab "$TMP/parchment_tab_on.png" 522 "gradient:#f2e0b4-#e2c890" '#8a6a44' flap \
    -fill none -stroke '#9a7448' -strokewidth 1 -draw 'stroke-dasharray 3 2 roundrectangle 4,-3 59,27 4,4'
  tga "$TMP/parchment_tab_on.png" "$OUT/parchment_tab_on.tga"
  magick -size 512x8 gradient:'#4e3620'-'#2a1a0c' -fill none -stroke '#c8a070' -strokewidth 1 \
    -draw 'stroke-dasharray 4 3 line 0,3.5 511,3.5' -alpha set -posterize 32 "$TMP/parchment_rail.png"
  tga "$TMP/parchment_rail.png" "$OUT/parchment_rail.tga"
}

# 1.5.0 grip: the crosshair stamp of the nameplate mark (hit list), 64x64: a red ring with four ticks and a dot, worn
# like the stamps (noise mask), drawn at 256x256 for clean edges. Shown at 14 to 24 px above a nameplate.
grip_media() {
  magick -size 256x256 xc:none -fill none -stroke white -strokewidth 22 -draw 'circle 128,128 128,40' \
    -strokewidth 18 -draw 'line 128,8 128,84' -draw 'line 128,172 128,248' \
    -draw 'line 8,128 84,128' -draw 'line 172,128 248,128' \
    -stroke none -fill white -draw 'circle 128,128 128,146' "$TMP/cx_mask.png"
  magick -seed 151 -size 256x256 xc:gray50 +noise Random -colorspace gray -blur 0x0.9 -auto-level \
    -threshold 86% -alpha copy "$TMP/cx_holes.png"
  magick "$TMP/cx_mask.png" "$TMP/cx_holes.png" -compose DstOut -composite -blur 0x0.6 "$TMP/cx_worn.png"
  magick -size 256x256 xc:'#b00a0a' \( "$TMP/cx_worn.png" -alpha extract \) -alpha off -compose copy_opacity -composite \
    -compose over -background none -virtual-pixel transparent -distort SRT 8 -resize 64x64 "$TMP/cx_out.png"
  tga "$TMP/cx_out.png" "$OUT/crosshair.tga"
}

# 1.5.0 scene: crime scene pins on the world map (64x64, the tip of the needle at the bottom centre is the spot), the
# highlight ring and the count badge of a bundle. Side view of a pin: shadow, steel needle, head with a sign.
scene_media() {
  pinhead() {   # $1 head colour, $2 dark rim, $3 glyph, $4 glyph colour, $5 out
    magick -size 64x64 xc:none \
      -fill 'rgba(0,0,0,0.40)' -draw 'ellipse 36,61 7,2 0,360' -blur 0x1.2 \
      \( -size 64x64 xc:none -stroke '#5b5f63' -strokewidth 3 -draw 'line 32,40 32,61' \
         -stroke '#c9ced2' -strokewidth 1 -draw 'line 31,40 31,59' \) -compose over -composite \
      \( -size 64x64 xc:none -fill 'rgba(0,0,0,0.35)' -draw 'circle 33,24 33,45' -blur 0x1.5 \) -compose over -composite \
      \( -size 64x64 xc:none -fill "$2" -draw 'circle 32,22 32,43' -fill "$1" -draw 'circle 32,22 32,40' \
         -fill 'rgba(255,255,255,0.22)' -draw 'ellipse 22,9 6,3 0,360' \) -compose over -composite \
      \( -size 64x64 xc:none -font "$SYMFONT" -pointsize 27 -gravity center \
         -fill "$4" -stroke none -annotate +0-9 "$3" \) -compose over -composite \
      "$TMP/$5.png"
    tga "$TMP/$5.png" "$OUT/$5.tga"
  }
  # my death: red wax head with a bone skull; my kill: black ink head with crossed blades; a mate's death: a light head
  # (tinted in the game: guild and friends get their own quiet colour) with a dark skull
  pinhead '#b51f1f' '#5e0b0b' $'☠' '#f3e8cc' scene_death
  pinhead '#2b2119' '#0c0805' ' ' '#efe4c8' scene_kill
  # crossed blades drawn by hand (the font's glyph reads as scissors at this size)
  magick "$TMP/scene_kill.png" -fill none -stroke '#efe4c8' -strokewidth 3.4 \
    -draw 'line 22,11 40,29' -draw 'line 42,11 24,29' -strokewidth 2.4 \
    -draw 'line 35,32 43,24' -draw 'line 21,24 29,32' -strokewidth 3.2 \
    -draw 'line 40,29 45,34' -draw 'line 24,29 19,34' "$TMP/scene_kill.png"
  tga "$TMP/scene_kill.png" "$OUT/scene_kill.tga"
  pinhead '#e4e1da' '#6c6a64' $'☠' '#3a3631' scene_mate
  # ring for the highlight: red ink, slightly uneven
  magick -size 64x64 xc:none -fill none -stroke '#c01818' -strokewidth 4 -draw 'ellipse 32,32 27,26 0,360' \
    -stroke 'rgba(192,24,24,0.5)' -strokewidth 2 -draw 'ellipse 33,31 29,28 20,330' -blur 0x0.5 "$TMP/scene_ring.png"
  tga "$TMP/scene_ring.png" "$OUT/scene_ring.tga"
  # count badge of a bundle: bone disc with an ink rim
  magick -size 32x32 xc:none -fill '#1b130c' -draw 'circle 16,16 16,2' -fill '#efe4c8' -draw 'circle 16,16 16,4' \
    "$TMP/scene_badge.png"
  tga "$TMP/scene_badge.png" "$OUT/scene_badge.tga"
}

# 1.5.0 fixer: guild and friends differ in shape, not only in colour (guild: a shield head; friend: a round head with a
# small heart), and the map's switch has its own sign (a closed book with a red pin in it), never a crime scene pin
scene_fix_media() {
  needle() {   # shadow and steel needle of a pin (the tip at the bottom centre)
    magick -size 64x64 xc:none \
      -fill 'rgba(0,0,0,0.40)' -draw 'ellipse 36,61 7,2 0,360' -blur 0x1.2 \
      \( -size 64x64 xc:none -stroke '#5b5f63' -strokewidth 3 -draw 'line 32,40 32,61' \
         -stroke '#c9ced2' -strokewidth 1 -draw 'line 31,40 31,59' \) -compose over -composite "$1"
  }
  needle "$TMP/n.png"
  # guild: a shield head with a dark skull
  magick "$TMP/n.png" \
    \( -size 64x64 xc:none -fill 'rgba(0,0,0,0.35)' -draw 'polygon 13,5 53,5 53,25 33,46 13,25' -blur 0x1.5 \) -compose over -composite \
    \( -size 64x64 xc:none -fill '#6c6a64' -draw 'polygon 11,2 53,2 53,24 32,45 11,24' \
       -fill '#e4e1da' -draw 'polygon 14,5 50,5 50,23 32,41 14,23' \
       -fill 'rgba(255,255,255,0.22)' -draw 'ellipse 22,9 6,3 0,360' \) -compose over -composite \
    \( -size 64x64 xc:none -font "$SYMFONT" -pointsize 24 -gravity center \
       -fill '#3a3631' -stroke none -annotate +0-11 $'☠' \) -compose over -composite "$TMP/scene_guild.png"
  tga "$TMP/scene_guild.png" "$OUT/scene_guild.tga"
  # friend: a round head with a dark skull and a small heart at its lower right
  magick "$TMP/n.png" \
    \( -size 64x64 xc:none -fill 'rgba(0,0,0,0.35)' -draw 'circle 33,24 33,45' -blur 0x1.5 \) -compose over -composite \
    \( -size 64x64 xc:none -fill '#6c6a64' -draw 'circle 32,22 32,43' -fill '#e4e1da' -draw 'circle 32,22 32,40' \
       -fill 'rgba(255,255,255,0.22)' -draw 'ellipse 22,9 6,3 0,360' \) -compose over -composite \
    \( -size 64x64 xc:none -font "$SYMFONT" -pointsize 22 -gravity center \
       -fill '#3a3631' -stroke none -annotate -4-12 $'☠' \) -compose over -composite \
    \( -size 64x64 xc:none -fill '#3a3631' -draw 'circle 44,31 44,41' -font "$SYMFONT" -pointsize 15 -gravity center \
       -fill '#efe4c8' -stroke none -annotate +12+0 $'♥' \) -compose over -composite "$TMP/scene_friend.png"
  tga "$TMP/scene_friend.png" "$OUT/scene_friend.tga"
  # the map's switch: a closed black book (bone page edge) with a red pin stuck into its cover
  magick -size 64x64 xc:none \
    -fill 'rgba(0,0,0,0.45)' -draw 'roundrectangle 13,13 55,61 4,4' -blur 0x1.5 \
    -fill '#efe4c8' -draw 'roundrectangle 14,9 53,57 3,3' \
    -fill '#1b1918' -draw 'roundrectangle 10,8 49,58 4,4' \
    -fill none -stroke '#5e4a3a' -strokewidth 1.5 -draw 'line 15,8 15,58' \
    -stroke '#8a7a62' -strokewidth 1 -draw 'roundrectangle 19,16 44,50 2,2' \
    -stroke none -fill '#efe4c8' -font "$SYMFONT" -pointsize 18 -gravity center -annotate -2+9 $'☠' \
    -stroke '#c9ced2' -strokewidth 2 -draw 'line 40,18 35,25' \
    -stroke '#5e0b0b' -strokewidth 1 -fill '#b51f1f' -draw 'circle 42,15 42,7' \
    -stroke none -fill 'rgba(255,255,255,0.35)' -draw 'ellipse 40,12 3,2 0,360' "$TMP/scene_switch.png"
  tga "$TMP/scene_switch.png" "$OUT/scene_switch.tga"
}

# 1.5.0 fixer: the light rim behind the grey thumbtack on a nameplate: a bone-white disc where the thumbtack's head is
# (pin.tga: head circle 31,30 radius 17), drawn 2 px bigger than the mark, so 1 px of light shows around the head
plate_rim_media() {
  magick -size 64x64 xc:none -fill '#f2ead8' -draw 'circle 31,30 31,47' -blur 0x0.6 "$TMP/plate_rim.png"
  tga "$TMP/plate_rim.png" "$OUT/plate_rim.tga"
}

# 1.6.0 deaths: the small signs of the causes in the death log (FatesUI.lua), one strip of eight 32x32 cells, white
# (the row tints them like the skull): creature (wolf), pet (paw), falling (arrow down), drowning (drop), fire, fatigue
# (hourglass), the world otherwise (biohazard: slime and the rest), unknown (question mark)
fates_media() {
  local glyphs=( $'\U0001F43A' $'\U0001F43E' $'\u2B07' $'\U0001F4A7' $'\U0001F525' $'\u231B' $'\u2623' '?' )
  local args=() i=0
  for g in "${glyphs[@]}"; do
    magick -size 32x32 xc:none -font "$SYMFONT" -pointsize 26 -gravity center -fill white -stroke white -strokewidth 1.2 -annotate +0+0 "$g" \
      "$TMP/fate_$i.png"
    args+=( "$TMP/fate_$i.png" ); i=$((i + 1))
  done
  magick "${args[@]}" +append "$TMP/fates.png"
  tga "$TMP/fates.png" "$OUT/fates.tga"
}

# 1.6.0 wiring: the pins of a call for help and of a sighting differ in shape from the others, not only in colour (light
# heads, tinted in the game like the guild's and the friend's): a call is a diamond head with an exclamation mark, a
# sighting a wide almond head drawn as an eye (iris and pupil). The chronicle's margin wears them too.
call_media() {
  magick -size 64x64 xc:none \
    -fill 'rgba(0,0,0,0.40)' -draw 'ellipse 36,61 7,2 0,360' -blur 0x1.2 \
    \( -size 64x64 xc:none -stroke '#5b5f63' -strokewidth 3 -draw 'line 32,40 32,61' \
       -stroke '#c9ced2' -strokewidth 1 -draw 'line 31,40 31,59' \) -compose over -composite "$TMP/n.png"
  # call: a diamond head, a thick exclamation mark drawn by hand (bar and dot)
  magick "$TMP/n.png" \
    \( -size 64x64 xc:none -fill 'rgba(0,0,0,0.35)' -draw 'polygon 33,2 55,24 33,46 11,24' -blur 0x1.5 \) -compose over -composite \
    \( -size 64x64 xc:none -fill '#6c6a64' -draw 'polygon 32,0 55,22 32,45 9,22' \
       -fill '#e4e1da' -draw 'polygon 32,4 51,22 32,41 13,22' \
       -fill 'rgba(255,255,255,0.22)' -draw 'ellipse 26,11 5,2 0,360' \
       -fill '#3a3631' -draw 'polygon 29,9 35,9 34,26 30,26' -draw 'circle 32,32 32,35' \) -compose over -composite \
    "$TMP/scene_call.png"
  tga "$TMP/scene_call.png" "$OUT/scene_call.tga"
  # sighting: an almond head (an eye's outline) with a dark iris and a light glint
  magick "$TMP/n.png" \
    \( -size 64x64 xc:none -fill 'rgba(0,0,0,0.35)' -draw "path 'M 4,25 Q 33,1 62,25 Q 33,49 4,25 Z'" -blur 0x1.5 \) -compose over -composite \
    \( -size 64x64 xc:none -fill '#6c6a64' -draw "path 'M 1,22 Q 32,-4 63,22 Q 32,48 1,22 Z'" \
       -fill '#e4e1da' -draw "path 'M 6,22 Q 32,1 58,22 Q 32,43 6,22 Z'" \
       -fill '#3a3631' -draw 'circle 32,22 32,32' -fill '#e4e1da' -draw 'circle 32,22 32,26' \
       -fill '#3a3631' -draw 'circle 32,22 32,24' -fill 'rgba(255,255,255,0.85)' -draw 'circle 36,18 36,20' \) \
    -compose over -composite "$TMP/scene_sight.png"
  tga "$TMP/scene_sight.png" "$OUT/scene_sight.tga"
}

case "$WHAT" in
  all) base_media; kit_media; theme_harbor; theme_trade; theme_parchment; grip_media; plate_rim_media; scene_media; scene_fix_media; fates_media; call_media ;;
  fates) fates_media ;;
  call) call_media ;;
  griprim) plate_rim_media ;;
  scenefix) scene_fix_media ;;
  grip) grip_media ;;
  scene) scene_media ;;
  base) base_media ;;
  kit) kit_media ;;
  harbor) kit_media; theme_harbor ;;
  trade) kit_media; theme_trade ;;
  parchment) kit_media; theme_parchment ;;
  *) echo "unknown part: $WHAT (all, base, kit, harbor, trade, parchment, grip, griprim, scene, scenefix, fates, call)" >&2; exit 2 ;;
esac

# Check the headers: type 2 (uncompressed), 32 bpp, descriptor 0x08, edges a power of two
bad=0
for f in "$OUT"/*.tga; do
  set -- $(od -An -tu1 -j2 -N1 "$f") $(od -An -tu2 -j12 -N4 "$f") $(od -An -tu1 -j16 -N2 "$f")
  typ=$1 w=$2 h=$3 bpp=$4 desc=$5
  pot() { [ $(( $1 & ($1 - 1) )) -eq 0 ]; }
  if [ "$typ" != 2 ] || [ "$bpp" != 32 ] || [ "$desc" != 8 ] || ! pot "$w" || ! pot "$h"; then
    echo "ERROR $f type=$typ ${w}x${h} bpp=$bpp desc=$desc" >&2; bad=1
  fi
done
du -ch "$OUT"/*.tga | tail -1
[ "$bad" = 0 ] && echo "TGA headers ok"
exit "$bad"
