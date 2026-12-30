#!/usr/bin/env bash
# Slow a raw screen recording for natural pacing and transcode to a shareable mp4.
#
# Usage: process-video.sh <input.webm> <output-basename> [speed-factor]
#   <input.webm>       raw recording
#   <output-basename>  output path (no extension), other than the input's: the
#                      .webm it writes can't replace the file it reads
#   [speed-factor]     PTS multiplier; 1.5 = 1.5x slower (default). Higher = slower.
#                      Pass 1.0 for transcode-only (no slowdown) when you already
#                      paced the run at record time (the preferred approach).
#
# Produces <output-basename>.webm (slowed, silent) and <output-basename>.mp4 (H.264).
# Run from the DDEV project root. In container mode (the project has the
# ddev-playwright-cli add-on), ffmpeg runs inside the web container, and both
# paths must be relative to the project root, which is mounted at /var/www/html.
# In host mode, the host's ffmpeg runs with the paths as given.
# Do NOT add a scale filter — record at the final resolution (see cli.config.example.json).
set -euo pipefail
IN="${1:?usage: process-video.sh <input.webm> <output-basename> [speed-factor]}"
OUT="${2:?missing output basename}"
SPEED="${3:-1.5}"
case "${OUT}" in
  *.webm | *.mp4) echo "Give the output name without an extension: ${OUT}" >&2; exit 1 ;;
esac
# -ef also catches the same file under another path or spelling.
if [ "${OUT}.webm" = "${IN}" ] || [ "${OUT}.webm" -ef "${IN}" ]; then
  echo "The output name must differ from the input's: ${OUT}.webm would replace ${IN}" >&2
  exit 1
fi

# Same mode choice as ensure-tooling.sh: the container wrote the video, so read
# it there rather than waiting for DDEV's file sync to copy it to the host.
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

ff -y -i "${ROOT}${IN}" -filter:v "setpts=${SPEED}*PTS" -an "${ROOT}${OUT}.webm"
ff -y -i "${ROOT}${OUT}.webm" -c:v libx264 -pix_fmt yuv420p -movflags +faststart "${ROOT}${OUT}.mp4"

DUR=$(fp -v error -show_entries format=duration -of csv=p=0 "${ROOT}${OUT}.mp4" 2>/dev/null || echo '?')
RES=$(fp -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "${ROOT}${OUT}.mp4" 2>/dev/null || echo '?')
echo "Wrote ${OUT}.webm and ${OUT}.mp4  (duration=${DUR}s, ${RES})"
echo "NEXT: validate with extract-frames.sh and OPEN the frames."
