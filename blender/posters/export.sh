#!/bin/bash
# Draw every poster in every size: ./export.sh FOLDER_WITH_RENDERS OUTPUT_FOLDER  (needs node with playwright)
# The renders come from scenes.py (NAME_tall.png, NAME_wide.png, card_ash_square.png, card_ana_square.png).
cd "$(dirname "$0")" || exit 1
export ART=$(realpath "$1") OUT=$(realpath -m "$2")
mkdir -p "$OUT"/{instagram,linkedin,itch}
one() {
  local p=$1 f=$2 name=$3
  case $f in
    ig)     node shot.js poster.html "$OUT/instagram/$name-post.jpg" 1080 1350 "?p=$p&f=$f&art=$ART" ;;
    square) node shot.js poster.html "$OUT/instagram/$name-square.jpg" 1080 1080 "?p=$p&f=$f&art=$ART" ;;
    story)  node shot.js poster.html "$OUT/instagram/$name-story.jpg" 1080 1920 "?p=$p&f=$f&art=$ART" ;;
    wide)   node shot.js poster.html "$OUT/linkedin/$name-wide.jpg" 1200 627 "?p=$p&f=$f&art=$ART" 1.6 ;;
    cover)  node shot.js poster.html "$OUT/itch/$name-cover.jpg" 630 500 "?p=$p&f=$f&art=$ART" 2 ;;
    banner) node shot.js poster.html "$OUT/itch/$name-banner.jpg" 960 300 "?p=$p&f=$f&art=$ART" 2 ;;
  esac
}
export -f one
for p in "always back-to-back" "walk four-places" "storm last-storm" "card playing-card" "manager it-manager" "masked masked-man"; do
  set -- $p
  for f in ig square story wide cover banner; do
    [ "$1 $f" = "card banner" ] || echo "$1 $f $2"      # the card has no room for a title at banner size
  done
done | xargs -P3 -L1 bash -c 'one "$@"' _
