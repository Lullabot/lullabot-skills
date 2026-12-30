#!/usr/bin/env bash
# Check, and with --apply set up, the demo-recording toolchain for THIS DDEV
# project. Without --apply it only reports what's missing and changes nothing.
#
# Run from the DDEV project root:
#   bash <skill-dir>/scripts/ensure-tooling.sh                # check only (pick a mode, see below)
#   bash <skill-dir>/scripts/ensure-tooling.sh --apply        # set up the chosen mode
#   bash <skill-dir>/scripts/ensure-tooling.sh --container    # use container mode
#   bash <skill-dir>/scripts/ensure-tooling.sh --browser=firefox
#     Host mode's browser: chrome, msedge, chromium or firefox. By default it
#     uses an installed Chrome, then Edge, then Playwright's Chromium. Chromium
#     and Firefox are Playwright's own builds, downloaded the first time.
#
# --apply explicitly permits the reviewed setup effects of the chosen mode.
#
# Modes:
#   container  The project already has the e0ipso/ddev-playwright-cli add-on, or
#              you pass --container. playwright-cli and ffmpeg run in the web
#              container. Setting them up starts DDEV, changes .ddev/ (the
#              add-on and .ddev/web-build/Dockerfile.ffmpeg), restarts DDEV
#              once, and writes .playwright/cli.config.json (1080p) at the
#              project root.
#   host       The default when the add-on isn't installed. playwright-cli runs
#              on the host with an installed Chrome or Edge, against the site's
#              https://<project>.ddev.site URL, and ffmpeg runs on the host. The
#              project isn't changed: the config and the CLI's output go in a
#              work directory outside it. Needs Node.js (npx) and ffmpeg on the
#              host. Setting it up downloads @playwright/cli from npm and
#              Playwright's own ffmpeg build (and its browser, if needed) to
#              Playwright's cache.
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG_SRC="${SKILL_DIR}/assets/cli.config.example.json"
# Pinned so host runs are reproducible; bump it deliberately.
CLI_VERSION="0.1.25"

apply=0
MODE=""
BROWSER=""
for arg in "$@"; do
  case "$arg" in
    --apply) apply=1 ;;
    --container) MODE="container" ;;
    --browser=*) BROWSER="${arg#--browser=}" ;;
    --help|-h) echo "Usage: ensure-tooling.sh [--apply] [--container] [--browser=<chrome|msedge|chromium|firefox>] (default: check only)"; exit 0 ;;
    *) echo "✗ Unknown option '${arg}'. Use --apply, --container or --browser=<chrome|msedge|chromium|firefox>." >&2; exit 2 ;;
  esac
done

if ! command -v ddev >/dev/null 2>&1; then
  echo "ERROR: DDEV is required; no project changes made." >&2
  exit 127
fi

if [ ! -d .ddev ]; then
  echo "ERROR: no .ddev/ here. Run this from a DDEV project root." >&2
  exit 1
fi

# The project must be up so the site responds and we can exec into it. ddev
# describe also succeeds for a stopped or paused project, so read its status.
# grep reads all the output: with pipefail, grep -q's early exit can fail ddev.
if ! ddev describe -j 2>/dev/null | grep '"status_desc": *"running"' >/dev/null; then
  if [ "$apply" != 1 ]; then
    echo "DDEV unavailable or stopped. Review setup and start effects before --apply."
    exit 1
  fi
  echo "• DDEV not running — starting it…"
  ddev start
fi

container_check() {
  local missing=0 tool
  for tool in playwright-cli ffmpeg ffprobe; do
    if ! ddev exec which "$tool" >/dev/null 2>&1; then
      echo "Missing container tool: $tool"
      missing=1
    fi
  done
  if [ ! -f .playwright/cli.config.json ]; then
    echo "Missing project config: .playwright/cli.config.json"
    missing=1
  fi
  if [ "$missing" = 1 ]; then
    echo "Review package identity, project changes, and restart downtime before --apply."
  else
    echo "Tooling present (container mode); no changes made."
  fi
  exit "$missing"
}

container_mode() {
  local need_restart=0

  # 1) playwright-cli (DDEV add-on; builds chromium into the web image on restart).
  if ddev exec which playwright-cli >/dev/null 2>&1; then
    echo "✓ playwright-cli present"
  else
    echo "• Installing the e0ipso/ddev-playwright-cli add-on…"
    ddev add-on get e0ipso/ddev-playwright-cli
    need_restart=1
  fi

  # 2) ffmpeg + ffprobe (persistent, via a web-build Dockerfile so it survives rebuilds).
  if ddev exec which ffmpeg >/dev/null 2>&1 && ddev exec which ffprobe >/dev/null 2>&1; then
    echo "✓ ffmpeg/ffprobe present"
  else
    echo "• Adding ffmpeg to the web image (.ddev/web-build/Dockerfile.ffmpeg)…"
    mkdir -p .ddev/web-build
    if [ -e .ddev/web-build/Dockerfile.ffmpeg ] \
       && ! grep -q '^# Added by the drupal-demo-recorder skill' .ddev/web-build/Dockerfile.ffmpeg; then
      echo "ERROR: existing Dockerfile.ffmpeg requires manual review; refusing overwrite." >&2
      exit 1
    fi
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

# Whether the browser of a Playwright channel (chrome or msedge) is installed.
channel_installed() {
  # Playwright only launches these from /Applications, not ~/Applications.
  case "$1" in
    chrome) [ -d "/Applications/Google Chrome.app" ] || command -v google-chrome >/dev/null 2>&1 ;;
    msedge) [ -d "/Applications/Microsoft Edge.app" ] || command -v microsoft-edge >/dev/null 2>&1 ;;
  esac
}

# Prints the CLI config for a browser and channel (empty for Playwright's builds).
host_config() {
  local browser="$1" channel="$2"
  if [ "$browser" = "firefox" ]; then
    # channel is Chromium-only.
    sed -e 's/"browserName": "chromium"/"browserName": "firefox"/' -e '/"channel":/d' "$CONFIG_SRC"
  else
    sed "s/\"channel\": \"chromium\"/\"channel\": \"${channel:-chromium}\"/" "$CONFIG_SRC"
  fi
}

# Prints how to run playwright-cli in host mode. Check mode prints it too, so a
# session on a project that's already set up gets the same details.
host_usage() {
  local work="$1" cli="$2"
  echo "  Run playwright-cli from the work directory:"
  echo "    cd \"${work}\""
  echo "    ${cli} -s=rec open --config=\"${work}/cli.config.json\" about:blank"
  echo "    ${cli} -s=rec video-start <name>.webm --size=1920x1080"
  echo "  Primary site URL: $(ddev describe -j 2>/dev/null | sed -n 's/.*"primary_url": *"\([^"]*\)".*/\1/p' | head -1)"
  echo "  Overlay path for addInitScript: ${SKILL_DIR}/assets/input-overlay.js"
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

  cli="npx -y @playwright/cli@${CLI_VERSION}"
  if [ -z "$browser" ]; then
    if channel_installed chrome; then browser="chrome"
    elif channel_installed msedge; then browser="msedge"
    else browser="chromium"
    fi
  fi
  case "$browser" in
    chrome|msedge)
      if ! channel_installed "$browser"; then
        echo "✗ --browser=${browser}: that browser isn't installed. Install it, or use chromium, Playwright's own build." >&2
        exit 1
      fi
      channel="$browser"
      ;;
    chromium|firefox) channel="" ;;
    *) echo "✗ Unknown browser '${browser}'. Use chrome, msedge, chromium or firefox." >&2; exit 1 ;;
  esac

  if [ "$apply" != 1 ]; then
    # shortcut: a matching config stands in for the earlier downloads; check the cache if a run fails on a missing build.
    if host_config "$browser" "$channel" | cmp -s - "${work}/cli.config.json"; then
      echo "Tooling present (host mode, ${browser}); no changes made."
      host_usage "$work" "$cli"
      exit 0
    fi
    if [ -f "${work}/cli.config.json" ]; then
      echo "The saved host config isn't for ${browser}: ${work}/cli.config.json"
      echo "Pass the --browser it was set up with, or use --apply to switch to ${browser}."
    else
      echo "Missing host config: ${work}/cli.config.json"
    fi
    if [ -n "$channel" ]; then
      echo "✓ Installed browser found (channel: ${channel})"
    else
      echo "• --apply would download Playwright's ${browser} build, if it isn't in Playwright's cache."
    fi
    echo "Review package identity and the downloads (@playwright/cli@${CLI_VERSION} from npm, Playwright's ffmpeg build) before --apply."
    exit 1
  fi

  mkdir -p "$work"
  if [ -n "$channel" ]; then
    echo "✓ Using the installed browser (channel: ${channel})"
  else
    # Playwright can't drive an installed Firefox, only its own patched build.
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

  host_config "$browser" "$channel" > "${work}/cli.config.json"
  echo "✓ Config: ${work}/cli.config.json (1920×1080, ${browser})"

  echo "--- verification ---"
  ffmpeg -version | head -1
  echo "✓ Tooling ready (host mode)."
  host_usage "$work" "$cli"
}

if [ "$MODE" = "container" ]; then
  echo "• Using container mode (--container)."
elif ddev exec which playwright-cli >/dev/null 2>&1; then
  echo "• The project has the ddev-playwright-cli add-on: using container mode."
  MODE="container"
else
  echo "• No ddev-playwright-cli add-on: using host mode (pass --container to install it instead)."
fi
if [ "$MODE" = "container" ] && [ -n "$BROWSER" ]; then
  echo "! --browser=${BROWSER} applies only to host mode; container mode uses the add-on's Chromium." >&2
fi

if [ "$MODE" = "container" ]; then
  if [ "$apply" = 1 ]; then container_mode; else container_check; fi
else
  host_mode "$BROWSER"
fi
