#!/bin/bash
# After a recording in the lab: cuts Studio's newest capture into takes (cut.py) and lays parts of
# them out as time-stamped sheets (sheet.py).
#   bash tools/lab/look.sh <out dir> "<name>:<seconds> ..." "<take> <from> <to> <fps> <cols> <cell>" ...
# for example
#   bash tools/lab/look.sh review/tmp "front:3.8 back:3.8" "front 0.3 1.5 15 6 334" "back 0.3 1.5 15 6 334"
# Each sheet is written to <out dir>/<take>_<from>.png. CROP (left:top:right:bottom, fractions)
# trims every frame; the default keeps a performer on the mark.
cd "$(dirname "$0")/../.."
out="$1"; takes="$2"; shift 2
video=$(ls -t "$LOCALAPPDATA"/Roblox/tmp-capture-storage/mcp/*/*.mp4 2>/dev/null | head -1)
[ -z "$video" ] && { echo "no capture found"; exit 1; }
mkdir -p "$out"
# shellcheck disable=SC2086
python tools/lab/cut.py "$video" "$out" $takes || exit 1
for sheet in "$@"; do
  read -r take from to fps cols cell <<< "$sheet"
  python tools/lab/sheet.py "$out/$take.mp4" "$out/${take}_${from}.png" --from "$from" --to "$to" --fps "$fps" --cols "$cols" --cell "$cell" --crop "${CROP:-0.08:0.10:0.92:0.94}"
done
