#!/usr/bin/env bash
# Turn a raw screen recording into a small animated GIF, for docs, READMEs and
# merge request descriptions that show a flow with several steps.
#
# Usage: make-gif.sh <input.webm> <output.gif> [width] [fps] [start]
#   <input.webm>  raw recording
#   <output.gif>  output path
#   [width]       output width in pixels (default 960); the height keeps the ratio
#   [fps]         frames a second (default 8)
#   [start]       seconds to skip at the start, such as a blank first page (default 0)
#
# A still screen becomes one frame with a longer delay instead of repeated
# frames (mpdecimate with variable frame timing), and frames only store the
# area that changed (diff_mode=rectangle), so pauses cost almost nothing. A
# copy of the last frame keeps the recording's pause at the end, so record a
# 2-3 second pause on the final screen before the GIF loops.
#
# Run from the DDEV project root. In container mode (the project has the
# ddev-playwright-cli add-on), ffmpeg runs inside the web container, and both
# paths must be relative to the project root, which is mounted at /var/www/html.
# In host mode, the host's ffmpeg runs with the paths as given.
set -euo pipefail
IN="${1:?usage: make-gif.sh <input.webm> <output.gif> [width] [fps] [start]}"
OUT="${2:?missing output path}"
WIDTH="${3:-960}"
FPS="${4:-8}"
START="${5:-0}"

# Container mode when the add-on's playwright-cli is in the web container.
if ddev exec which playwright-cli >/dev/null 2>&1; then
  ROOT="/var/www/html/"
  ff() { ddev exec ffmpeg "$@"; }
  fp() { ddev exec ffprobe "$@"; }
  ddev exec mkdir -p "${ROOT}$(dirname "${OUT}")"
else
  ROOT=""
  ff() { ffmpeg "$@"; }
  fp() { ffprobe "$@"; }
  mkdir -p "$(dirname "${OUT}")"
fi

FILTER="fps=${FPS},scale=${WIDTH}:-1:flags=lanczos"
FILTER="${FILTER},mpdecimate=hi=512:lo=256:frac=0.1,tpad=stop_mode=clone:stop=1"
FILTER="${FILTER},split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle"
ff -v error -y -ss "${START}" -i "${ROOT}${IN}" -vf "${FILTER}" -fps_mode vfr -loop 0 "${ROOT}${OUT}"

DUR=$(fp -v error -show_entries format=duration -of csv=p=0 "${ROOT}${OUT}" 2>/dev/null || echo '?')
SIZE=$(wc -c < "${OUT}" 2>/dev/null | tr -d ' ' || echo '?')
echo "Wrote ${OUT}  (duration=${DUR}s, ${SIZE} bytes)"
echo "NEXT: validate it: pull frames with ffmpeg -ss <t> -i ${OUT} -frames:v 1 and OPEN them."
