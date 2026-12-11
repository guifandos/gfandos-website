#!/usr/bin/env bash
# Web copies of three images that were heavier than they are shown, made with
# cwebp and ImageMagick (Homebrew). The originals under images/ are not
# modified; the copies go next to the files the pages used before.
#
#   outreach-field.jpg (1600 px) -> derived/outreach-field-1400.webp, q70
#   teaching-group.jpg (1024 px) -> derived/teaching-group-1024.webp, q72
#   avatar.jpg (400 x 368, the largest copy in the repository) ->
#     derived/avatar-400.webp, q85, for the home-page portrait; the JPEG stays
#     as the social-card image
#   logos/ucm.webp (372 x 420, shown 104 px tall) -> logos/ucm-208.webp,
#     twice the height it is shown at, for high-density screens
#
# Usage, from the root of the repository:
#   sh design/tools/compress-photos.sh
set -eu
cwebp -quiet -q 70 -resize 1400 0 images/outreach-field.jpg -o images/derived/outreach-field-1400.webp
cwebp -quiet -q 72 images/teaching-group.jpg -o images/derived/teaching-group-1024.webp
cwebp -quiet -q 85 images/avatar.jpg -o images/derived/avatar-400.webp
magick images/logos/ucm.webp -resize x208 -quality 85 images/logos/ucm-208.webp
for f in images/derived/outreach-field-1400.webp images/derived/teaching-group-1024.webp images/logos/ucm-208.webp images/derived/avatar-400.webp; do
  printf '%s %s %s kB\n' "$f" "$(magick identify -format '%wx%h' "$f")" "$(( $(stat -f %z "$f") / 1024 ))"
done
