#!/usr/bin/env bash
# Turn a raw screen recording into a small looping animation, for docs,
# READMEs, and PR, merge request and issue descriptions that show a flow with
# several steps. The output's extension picks the format:
#   .webp  animated WebP (default choice): lossy, full color, well under half
#          the size of a GIF of the same recording. GitHub, GitLab and docs
#          sites show it.
#   .gif   GIF, for places that don't accept WebP, such as drupal.org's issue
#          queue (its uploads allow jpg, jpeg, gif and png images).
#
# Usage: make-animation.sh <input.webm> <output.webp|output.gif> [width] [fps] [start]
#   <input.webm>   raw recording
#   <output>       output path, ending in .webp or .gif
#   [width]        output width in pixels (default 960); the height keeps the ratio
#   [fps]          frames a second (default 8)
#   [start]        seconds to skip at the start, such as a blank first page (default 0)
#
# Record a 2-3 second pause on the final screen: the animation keeps it before
# it loops.
#
# Run from the DDEV project root. In container mode (the project has the
# ddev-playwright-cli add-on), ffmpeg runs inside the web container, and both
# paths must be relative to the project root, which is mounted at /var/www/html.
# In host mode, the host's tools run with the paths as given.
#
# WebP encoder: ffmpeg's libwebp_anim when the ffmpeg in use has it (Debian's,
# in the web container, does). Otherwise, in host mode, ffmpeg extracts the
# frames and img2webp (from libwebp: macOS `brew install webp`, Debian/Ubuntu
# `apt install webp`) encodes them; Homebrew's default ffmpeg has no WebP encoder.
#
# GIF: a still screen becomes one frame with a longer delay instead of repeated
# frames (mpdecimate with variable frame timing), and frames only store the area
# that changed (diff_mode=rectangle). A copy of the last frame keeps the final pause.
set -euo pipefail
USAGE="usage: make-animation.sh <input.webm> <output.webp|output.gif> [width] [fps] [start]"
IN="${1:?${USAGE}}"
OUT="${2:?missing output path}"
WIDTH="${3:-960}"
FPS="${4:-8}"
START="${5:-0}"
QUALITY=75

case "$OUT" in
  *.webp) FORMAT="webp" ;;
  *.gif) FORMAT="gif" ;;
  *) echo "ERROR: the output must end in .webp or .gif. ${USAGE}" >&2; exit 2 ;;
esac

# Container mode when the add-on's playwright-cli is in the web container.
if ddev exec which playwright-cli >/dev/null 2>&1; then
  MODE="container"
  ROOT="/var/www/html/"
  # ddev exec runs its arguments through the container's shell, which would
  # split the filter graph at its semicolons: quote each argument first.
  ff() { ddev exec "$(printf '%q ' ffmpeg "$@")"; }
  ddev exec mkdir -p "${ROOT}$(dirname "${OUT}")"
else
  MODE="host"
  ROOT=""
  ff() { ffmpeg "$@"; }
  mkdir -p "$(dirname "${OUT}")"
fi

FILTER="fps=${FPS},scale=${WIDTH}:-1:flags=lanczos"
if [ "$FORMAT" = "gif" ]; then
  FILTER="${FILTER},mpdecimate=hi=512:lo=256:frac=0.1,tpad=stop_mode=clone:stop=1"
  FILTER="${FILTER},split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle"
  ff -v error -y -ss "${START}" -i "${ROOT}${IN}" -vf "${FILTER}" -fps_mode vfr -loop 0 "${ROOT}${OUT}"
# grep reads all the output: with pipefail, grep -q's early exit can fail ffmpeg.
elif ff -hide_banner -encoders 2>/dev/null | grep libwebp_anim >/dev/null; then
  ff -v error -y -ss "${START}" -i "${ROOT}${IN}" -vf "${FILTER}" \
    -c:v libwebp_anim -lossless 0 -quality "${QUALITY}" -loop 0 "${ROOT}${OUT}"
elif [ "$MODE" = "host" ] && command -v img2webp >/dev/null 2>&1; then
  FRAMES="$(mktemp -d)"
  trap 'rm -rf "${FRAMES:?}"' EXIT
  ffmpeg -v error -y -ss "${START}" -i "${IN}" -vf "${FILTER}" "${FRAMES}/%05d.png"
  img2webp -loop 0 -lossy -q "${QUALITY}" -d $((1000 / FPS)) "${FRAMES}"/*.png -o "${OUT}" >/dev/null 2>&1
else
  echo "ERROR: no WebP encoder: ffmpeg (${MODE} mode) has no libwebp_anim, and img2webp is only used in host mode." >&2
  echo "Install libwebp's tools on the host (macOS: brew install webp; Debian/Ubuntu: apt install webp), or make a .gif." >&2
  exit 1
fi

SIZE=$(wc -c < "${OUT}" 2>/dev/null | tr -d ' ' || echo '?')
echo "Wrote ${OUT}  (${SIZE} bytes)"
echo "NEXT: validate it: magick ${OUT} -coalesce <frame-dir>/frame-%03d.png, then OPEN the frames, including the last."
