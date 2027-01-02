#!/usr/bin/env bash
# Extract evenly-spaced frames from a video for VISUAL validation.
# This script only PRODUCES the frames — you MUST then open/Read each PNG and
# check it against the validation checklist in SKILL.md. Do not trust a recording
# you have not looked at.
#
# Usage: extract-frames.sh <video.(mp4|webm)> <out-dir> [count]
#   <video>    the video
#   <out-dir>  output dir (created if missing)
#   [count]    number of evenly-spaced frames (default 8)
#
# Run from the DDEV project root. In container mode (the project has the
# ddev-playwright-cli add-on), ffmpeg runs inside the web container, and both
# paths must be relative to the project root, which is mounted at /var/www/html.
# In host mode, the host's ffmpeg runs with the paths as given.
#
# Also grab specific moments by hand when needed, e.g. a drag mid-motion or a
# modal — the even spacing can miss the exact instant that matters:
#   ffmpeg -y -ss <seconds> -i <video> -frames:v 1 <dir>/moment.png
#   (in the container: ddev exec ffmpeg … with /var/www/html/ paths)
set -euo pipefail
VID="${1:?usage: extract-frames.sh <video> <out-dir> [count]}"
DIR="${2:?missing out-dir}"
N="${3:-8}"

# Same mode choice as ensure-tooling.sh.
if ddev exec which playwright-cli >/dev/null 2>&1; then
  ROOT="/var/www/html/"
  ff() { ddev exec ffmpeg "$@"; }
  fp() { ddev exec ffprobe "$@"; }
  ddev exec mkdir -p "${ROOT}${DIR}"
else
  ROOT=""
  ff() { ffmpeg "$@"; }
  fp() { ffprobe "$@"; }
  mkdir -p "${DIR}"
fi

DUR=$(fp -v error -show_entries format=duration -of csv=p=0 "${ROOT}${VID}" | cut -d. -f1)
for i in $(seq 1 "${N}"); do
  T=$(( DUR * i / (N + 1) ))
  ff -y -ss "${T}" -i "${ROOT}${VID}" -frames:v 1 "${ROOT}${DIR}/frame-${T}s.png" >/dev/null 2>&1
done
echo "Extracted ${N} frames (of a ${DUR}s video) to ${DIR}/"
echo "NOW OPEN EACH FRAME and verify: single cursor, key badges while typing, real"
echo "content rendered, relevant element scrolled into view, no dead-air, clean layout."
