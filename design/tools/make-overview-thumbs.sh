#!/bin/sh
# Thumbnails for the research overview (research/index.qmd): a 4:3 crop of a
# figure that already sits on each theme page, at 640 x 480. Run from the
# repository root. Needs dwebp, cwebp and ffmpeg.
set -eu
tmp=$(mktemp -d)
crop() {   # source name, output name, crop width, height, x, y (source pixels)
  dwebp -quiet "images/derived/$1.webp" -o "$tmp/$1.png"
  ffmpeg -loglevel error -y -i "$tmp/$1.png" \
    -vf "crop=$3:$4:$5:$6,scale=640:480:flags=lanczos" "$tmp/$2.png"
  cwebp -quiet -q 82 "$tmp/$2.png" -o "images/derived/$2.webp"
}
crop bear-range-1400          overview-conservation  680 510 705  95   # high-permeability map
crop gbif-effort-globe-poster overview-monitoring    880 660  60 150   # the globe, no bars
crop stork-year-poster        overview-intraspecific 560 420  30  46   # Europe and the two routes
crop dispersal-kernels-1400   overview-movement      815 611  80   0   # the kernels
rm -r "$tmp"
