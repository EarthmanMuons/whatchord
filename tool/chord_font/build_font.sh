#!/usr/bin/env bash
# Trims Sofia Sans Condensed to the characters and weights chord symbols use.
set -euo pipefail
cd "$(dirname "$0")/../.."

source_url="https://github.com/google/fonts/raw/main/ofl/sofiasanscondensed/SofiaSansCondensed%5Bwght%5D.ttf"
source_font="tool/chord_font/SofiaSansCondensed.ttf"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

if [[ ! -f "$source_font" ]]; then
  curl -sfL "$source_url" -o "$source_font"
fi

fonttools varLib.instancer "$source_font" wght=400:700 \
  --output "$work_dir/limited.ttf"

# Chord symbols are mostly capitals and numbers, so use the parentheses the font
# centers on capitals. The default ones hang low to suit lowercase text.
python - "$work_dir/limited.ttf" <<'PY'
import sys

from fontTools.ttLib import TTFont

path = sys.argv[1]
font = TTFont(path)
for table in font["cmap"].tables:
    if table.isUnicode():
        table.cmap[ord("(")] = "parenleft.case"
        table.cmap[ord(")")] = "parenright.case"
font.save(path)
PY

pyftsubset "$work_dir/limited.ttf" \
  --unicodes="U+0020-007E,U+00A0-00FF,U+2192" \
  --layout-features="kern,mark,mkmk,ccmp,locl" \
  --output-file="assets/fonts/SofiaSansCondensed.ttf"

# The arrow is set at about half the size of the letters beside it. Raising it
# centers it between them.
python - assets/fonts/SofiaSansCondensed.ttf <<'PY'
import sys

from fontTools.ttLib import TTFont

path = sys.argv[1]
font = TTFont(path)
glyph = font["glyf"][font.getBestCmap()[0x2192]]
glyph.coordinates.translate((0, 215))
glyph.recalcBounds(font["glyf"])
font.save(path)
PY
