#!/usr/bin/env bash
# Turn a raw screen recording into a small animated WebP that loops, for docs,
# READMEs, and PR, merge request and issue descriptions that show a flow with
# several steps. Lossy WebP is well under half the size of a GIF of the same
# recording, with full color.
#
# Usage: make-webp.sh <input.webm> <output.webp> [width] [fps] [start]
#   <input.webm>   raw recording
#   <output.webp>  output path
#   [width]        output width in pixels (default 960); the height keeps the ratio
#   [fps]          frames a second (default 8)
#   [start]        seconds to skip at the start, such as a blank first page (default 0)
#
# Record a 2-3 second pause on the final screen: the WebP keeps it before it loops.
#
# Run from the DDEV project root. In container mode (the project has the
# ddev-playwright-cli add-on), ffmpeg runs inside the web container, and both
# paths must be relative to the project root, which is mounted at /var/www/html.
# In host mode, the host's tools run with the paths as given.
#
# Encoder: ffmpeg's libwebp_anim when the ffmpeg in use has it (Debian's, in the
# web container, does). Otherwise, in host mode, ffmpeg extracts the frames and
# img2webp (from libwebp: macOS `brew install webp`, Debian/Ubuntu `apt install
# webp`) encodes them; Homebrew's default ffmpeg has no WebP encoder.
set -euo pipefail
IN="${1:?usage: make-webp.sh <input.webm> <output.webp> [width] [fps] [start]}"
OUT="${2:?missing output path}"
WIDTH="${3:-960}"
FPS="${4:-8}"
START="${5:-0}"
QUALITY=75

# Container mode when the add-on's playwright-cli is in the web container.
if ddev exec which playwright-cli >/dev/null 2>&1; then
  MODE="container"
  ROOT="/var/www/html/"
  ff() { ddev exec ffmpeg "$@"; }
  ddev exec mkdir -p "${ROOT}$(dirname "${OUT}")"
else
  MODE="host"
  ROOT=""
  ff() { ffmpeg "$@"; }
  mkdir -p "$(dirname "${OUT}")"
fi

FILTER="fps=${FPS},scale=${WIDTH}:-1:flags=lanczos"
if ff -hide_banner -encoders 2>/dev/null | grep -q libwebp_anim; then
  ff -v error -y -ss "${START}" -i "${ROOT}${IN}" -vf "${FILTER}" \
    -c:v libwebp_anim -lossy 1 -quality "${QUALITY}" -loop 0 "${ROOT}${OUT}"
elif [ "$MODE" = "host" ] && command -v img2webp >/dev/null 2>&1; then
  FRAMES="$(mktemp -d)"
  trap 'rm -rf "${FRAMES:?}"' EXIT
  ffmpeg -v error -y -ss "${START}" -i "${IN}" -vf "${FILTER}" "${FRAMES}/%05d.png"
  img2webp -loop 0 -lossy -q "${QUALITY}" -d $((1000 / FPS)) "${FRAMES}"/*.png -o "${OUT}" >/dev/null 2>&1
else
  echo "ERROR: no WebP encoder: ffmpeg (${MODE} mode) has no libwebp_anim, and img2webp is only used in host mode." >&2
  echo "Install libwebp's tools on the host (macOS: brew install webp; Debian/Ubuntu: apt install webp)." >&2
  exit 1
fi

SIZE=$(wc -c < "${OUT}" 2>/dev/null | tr -d ' ' || echo '?')
echo "Wrote ${OUT}  (${SIZE} bytes)"
echo "NEXT: validate it: magick ${OUT} -coalesce <frame-dir>/frame-%03d.png, then OPEN the frames, including the last."
