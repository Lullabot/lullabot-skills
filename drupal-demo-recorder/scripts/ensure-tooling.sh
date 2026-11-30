#!/usr/bin/env bash
# Ensure the demo-recording toolchain exists for THIS DDEV project. Idempotent:
# safe to run before every recording.
#
# Run from the DDEV project root:
#   bash <skill-dir>/scripts/ensure-tooling.sh              # pick a mode (see below)
#   bash <skill-dir>/scripts/ensure-tooling.sh --container  # install the add-on
#   bash <skill-dir>/scripts/ensure-tooling.sh --browser=firefox
#     Host mode's browser: chrome, msedge, chromium or firefox. By default it
#     uses an installed Chrome, then Edge, then Playwright's Chromium. Chromium
#     and Firefox are Playwright's own builds, downloaded the first time.
#
# Modes:
#   container  The project already has the e0ipso/ddev-playwright-cli add-on, or
#              you pass --container. playwright-cli and ffmpeg run in the web
#              container. Installing them changes .ddev/ (the add-on and
#              .ddev/web-build/Dockerfile.ffmpeg) and restarts DDEV once, and
#              writes .playwright/cli.config.json (1080p) at the project root.
#   host       The default when the add-on isn't installed. playwright-cli runs
#              on the host with an installed Chrome or Edge, against the site's
#              https://<project>.ddev.site URL, and ffmpeg runs on the host. The
#              project isn't changed: the config and the CLI's output go in a
#              work directory outside it. Needs Node.js (npx) and ffmpeg on the
#              host; Playwright's own ffmpeg build for recording is downloaded
#              to its cache the first time.
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG_SRC="${SKILL_DIR}/assets/cli.config.example.json"
# Pinned so host runs are reproducible; bump it deliberately.
CLI_VERSION="0.1.25"

if [ ! -d .ddev ]; then
  echo "ERROR: no .ddev/ here. Run this from a DDEV project root." >&2
  exit 1
fi

# Make sure the project is up so the site responds and we can exec into it.
if ! ddev describe >/dev/null 2>&1; then
  echo "• DDEV not running — starting it…"
  ddev start
fi

container_mode() {
  local need_restart=0

  # 1) playwright-cli (DDEV add-on; builds chromium into the web image on restart).
  if ddev exec which playwright-cli >/dev/null 2>&1; then
    echo "✓ playwright-cli present"
  else
    echo "• Installing the e0ipso/ddev-playwright-cli add-on…"
    ddev add-on get e0ipso/ddev-playwright-cli || ddev get e0ipso/ddev-playwright-cli
    need_restart=1
  fi

  # 2) ffmpeg + ffprobe (persistent, via a web-build Dockerfile so it survives rebuilds).
  if ddev exec which ffmpeg >/dev/null 2>&1 && ddev exec which ffprobe >/dev/null 2>&1; then
    echo "✓ ffmpeg/ffprobe present"
  else
    echo "• Adding ffmpeg to the web image (.ddev/web-build/Dockerfile.ffmpeg)…"
    mkdir -p .ddev/web-build
    cat > .ddev/web-build/Dockerfile.ffmpeg <<'EOF'
# Added by the drupal-demo-recorder skill — ffmpeg/ffprobe for slowing &
# transcoding demo recordings and extracting frames for validation.
RUN apt-get update && apt-get install -y --no-install-recommends ffmpeg && rm -rf /var/lib/apt/lists/*
EOF
    need_restart=1
  fi

  # 3) Apply image/add-on changes once.
  if [ "$need_restart" = "1" ]; then
    echo "• Restarting DDEV to apply changes (containers briefly stop)…"
    ddev restart
  fi

  # 4) Viewport config at the project root.
  if [ -f .playwright/cli.config.json ]; then
    echo "✓ .playwright/cli.config.json present"
  else
    echo "• Creating .playwright/cli.config.json (1920×1080)…"
    mkdir -p .playwright
    cp "$CONFIG_SRC" .playwright/cli.config.json
  fi

  # 5) Verify everything is now in place (fails loudly if not).
  echo "--- verification ---"
  ddev exec which playwright-cli ffmpeg ffprobe
  echo "✓ Tooling ready (container mode). Run: ddev exec playwright-cli …"
  echo "  Overlay path for addInitScript: the skill's assets/input-overlay.js as the container sees it."
}

# Prints the Playwright channel of an installed Chrome or Edge, or nothing.
find_browser_channel() {
  # Playwright only launches these from /Applications, not ~/Applications.
  [ -d "/Applications/Google Chrome.app" ] && { echo chrome; return; }
  [ -d "/Applications/Microsoft Edge.app" ] && { echo msedge; return; }
  command -v google-chrome >/dev/null 2>&1 && { echo chrome; return; }
  command -v microsoft-edge >/dev/null 2>&1 && { echo msedge; return; }
  return 0
}

host_mode() {
  local browser="$1" missing=0 channel project work cli

  if command -v npx >/dev/null 2>&1; then
    echo "✓ npx present"
  else
    echo "✗ Node.js (npx) is missing on the host. Install Node.js, or use --container." >&2
    missing=1
  fi
  if command -v ffmpeg >/dev/null 2>&1 && command -v ffprobe >/dev/null 2>&1; then
    echo "✓ ffmpeg/ffprobe present on the host"
  else
    echo "✗ ffmpeg/ffprobe are missing on the host. Install them (macOS: brew install ffmpeg; Debian/Ubuntu: sudo apt install ffmpeg), or use --container." >&2
    missing=1
  fi
  [ "$missing" = "0" ] || exit 1

  # Keep the config and the CLI's .playwright-cli/ output out of the project.
  # Installs run there too, so the project's own package.json doesn't matter.
  project="$(basename "$PWD")"
  work="${TMPDIR:-/tmp}"
  work="${work%/}/drupal-demo-recorder/${project}"
  mkdir -p "$work"

  cli="npx -y @playwright/cli@${CLI_VERSION}"
  case "$browser" in
    "") channel="$(find_browser_channel)" ;;
    chrome|msedge) channel="$browser" ;;
    chromium|firefox) channel="" ;;
    *) echo "✗ Unknown browser '${browser}'. Use chrome, msedge, chromium or firefox." >&2; exit 1 ;;
  esac
  if [ -n "$channel" ]; then
    echo "✓ Using the installed browser (channel: ${channel})"
  else
    # Playwright can't drive an installed Firefox, only its own patched build.
    browser="${browser:-chromium}"
    echo "• Making sure Playwright's ${browser} build is installed…"
    (cd "$work" && $cli install-browser "$browser")
  fi
  # Video recording needs Playwright's own ffmpeg build (separate from the host's).
  echo "• Making sure Playwright's ffmpeg build for recording is installed…"
  # Its install always warns about a missing package.json, so only report failures.
  if ! (cd "$work" && $cli install-browser ffmpeg >/dev/null 2>&1); then
    echo "✗ Couldn't install Playwright's ffmpeg. Run: (cd ${work} && ${cli} install-browser ffmpeg)" >&2
    exit 1
  fi

  if [ "$browser" = "firefox" ]; then
    # channel is Chromium-only.
    sed -e 's/"browserName": "chromium"/"browserName": "firefox"/' -e '/"channel":/d' "$CONFIG_SRC" > "${work}/cli.config.json"
  else
    sed "s/\"channel\": \"chromium\"/\"channel\": \"${channel:-chromium}\"/" "$CONFIG_SRC" > "${work}/cli.config.json"
  fi
  echo "✓ Config: ${work}/cli.config.json (1920×1080, ${channel:-$browser})"

  echo "--- verification ---"
  ffmpeg -version | head -1
  echo "✓ Tooling ready (host mode). Run playwright-cli from the work directory:"
  echo "    cd \"${work}\""
  echo "    ${cli} -s=rec open --config=\"${work}/cli.config.json\" about:blank"
  echo "    ${cli} -s=rec video-start <name>.webm --size=1920x1080"
  echo "  Primary site URL: $(ddev describe -j 2>/dev/null | sed -n 's/.*"primary_url": *"\([^"]*\)".*/\1/p' | head -1)"
  echo "  Overlay path for addInitScript: ${SKILL_DIR}/assets/input-overlay.js"
}

MODE=""
BROWSER=""
for arg in "$@"; do
  case "$arg" in
    --container) MODE="container" ;;
    --browser=*) BROWSER="${arg#--browser=}" ;;
    *) echo "✗ Unknown option '${arg}'. Use --container or --browser=<chrome|msedge|chromium|firefox>." >&2; exit 1 ;;
  esac
done

if [ "$MODE" = "container" ]; then
  container_mode
elif ddev exec which playwright-cli >/dev/null 2>&1; then
  echo "• The project has the ddev-playwright-cli add-on: using container mode."
  container_mode
else
  echo "• No ddev-playwright-cli add-on: using host mode (pass --container to install it instead)."
  host_mode "$BROWSER"
fi
