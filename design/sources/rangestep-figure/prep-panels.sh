#!/bin/sh
# Crops the author's own panels out of the RANGESTEP proposal figure
# (RANGESTEP_figure.pptx, slide 10), exactly as the slide crops them, and
# scales them to at most 900 px. The .pptx is not in this repository; this
# records how the PNGs beside this script were made from it.
#
# Usage: sh prep-panels.sh /path/to/RANGESTEP_figure.pptx
set -eu
PPTX="$1"; OUT="$(cd "$(dirname "$0")" && pwd)/panels"
TMP="$(mktemp -d)"; mkdir -p "$OUT"
unzip -q -o "$PPTX" 'ppt/media/image*.png' -d "$TMP"
crop() {   # name media l t r b (fractions of the source cropped away)
  ffmpeg -loglevel error -y -i "$TMP/ppt/media/$2" -vf \
    "crop=iw*(1-$3-$5):ih*(1-$4-$6):iw*$3:ih*$4,scale='min(900,iw)':-2:flags=lanczos,format=rgba" \
    "$OUT/$1.png"
}
crop drone     image4.png  0.04684 0.04503 0.52342 0.69190
crop occupancy image9.png  0.05766 0.58859 0.51261 0.21142
crop movement  image38.png 0      0      0       0.26323
crop seasonal  image37.png 0      0.11515 0.08811 0.19974
crop range     image46.png 0      0      0       0
crop policy    image45.png 0      0      0       0
rm -rf "$TMP"
ls -la "$OUT"
