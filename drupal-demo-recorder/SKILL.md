---
name: drupal-demo-recorder
description: Use when asked to record demo videos or screenshots of a Drupal site (running under DDEV) to share with people — e.g. "make a demo video of a feature", "record a walkthrough", "capture screenshots of this flow for the team", "show this working". Produces silent, validated 1080p captures with on-screen title cards and callouts, driven through the real UI with playwright-cli, on the host or in DDEV (e0ipso/ddev-playwright-cli). Do NOT use for writing automated/CI Playwright tests (use the playwright-cli skill), for recorded security exploit proofs (use the drupal-security-review skill), or for non-Drupal / non-DDEV recording.
---

# drupal-demo-recorder

## Requirements

Required:

- Bash, and standard Unix utilities (`sed`, `grep`, `cmp`, `seq` and the like).
- DDEV and a working container runtime. Setting up container mode needs DDEV 1.24.3 or later, which the `e0ipso/ddev-playwright-cli` add-on requires.
- A running Drupal project, and authorized demo-role access. Drush makes one-time login links; without it, use the site's own login command.
- One of these (see *Setup*):
  - Host mode: Node.js 20 or later with `npx`, ffmpeg and ffprobe on the host, and an installed Chrome or Edge or Playwright's own browser build.
  - Container mode: `e0ipso/ddev-playwright-cli` with Chromium, and ffmpeg and ffprobe in the web container.
- For setup with `--apply`: network access to npm and Playwright's downloads (host mode), or to GitHub and the web image's package sources (container mode).
- A way for the agent to inspect images and the final video.

Optional:

- For looping WebP animations: an ffmpeg with the `libwebp_anim` encoder, which DDEV's web container has, or in host mode, `img2webp` from libwebp. GIFs need neither.
- To check an animation's frames: ImageMagick 7 (`magick`).
- The `playwright-cli` skill, for how its commands work. The CLI's `--help` covers them too.

Resolve `SKILL_DIR` to the absolute directory containing the loaded `SKILL.md`, using the skill location supplied by the agent or locating this file. Set it explicitly (for example, `SKILL_DIR="/path/to/installed/drupal-demo-recorder"`); do not derive it from the project working directory. Run project-relative commands from the working project and use `"$SKILL_DIR/..."` for companions.

## Safety and review

Use an authorized demo environment and the least-privileged role that demonstrates the feature. A DDEV container is not automatically a secure sandbox: it can access host-mounted files and network services. A human reviews bootstrap installation/restart effects, generated run-code, login links, and content changes before execution unless code runs in a verified secure sandbox. Create/save/delete demo content only within the agreed storyboard and record exact IDs for cleanup. The overlay displays keystrokes, so never type passwords or personal information on camera; establish login before recording and scrub login links from captures and files. Inspect frames and the final video for private data, inaccurate claims, brand/accessibility issues, and client-required AI disclosure before handoff or upload.

Outside a verified secure sandbox, a human must read and understand unreviewed shell commands and generated code before execution. Always review MCP data-changing operations if an MCP alternative is used. Use least privilege; tool installation requires Security Team review and verification of upstream identity. Personal information requires approved tooling integrated with its source system; confidential information requires specifically approved tools; non-public information requires tools that neither train on nor retain it. Never send sensitive non-public data to public AI models. Stop when eligibility is unknown. An AI check does not replace human self-review before sharing, publishing, or handing work to another reviewer.


Produce **demo-ready-for-a-team-meeting** videos and screenshots of a Drupal site
running under DDEV. This skill is the *methodology + quality bar* layer on top of
the `playwright-cli` skill (which documents the raw CLI: `open`, `goto`, `run-code`,
`video-start/chapter/stop`, `screenshot`, sessions). If available, read that skill for CLI
mechanics; otherwise use the installed CLI help; read this one for **how to make the output good and prove it is**.

The bar: a colleague watching in a meeting immediately understands what is happening,
sees every click/keystroke, sees real content (not empty boxes), and never waits on
dead air. If you would be embarrassed to play it in a meeting, it is not done.

## The one rule that drives everything

**Drive the REAL UI, never shortcuts.** Use `page.mouse.move/down/up`,
`locator.click()`, `locator.dragTo()`, and type with `locator.pressSequentially()` /
`page.keyboard.type()`. Do **not** use `locator.fill()` or `page.evaluate(() => el.click())`
or firing the app's AJAX directly. Two reasons:
1. The visible-input overlay only renders a cursor/keystroke for **real** events — shortcuts show nothing on screen.
2. A demo must show the **genuine workflow** a user would perform. "It works, trust me (via AJAX)" is exactly the kind of unconvincing capture this skill exists to prevent.

If a native interaction seems hard (HTML5 drag-and-drop, a modal in an iframe), **spike it** (see Phase 2) — it is almost always drivable. `page.mouse.down/move/up` fires real `dragstart/dragover/drop`; iframes are reachable via `page.frameLocator(...)`.

## Setup — inspect first, apply reviewed changes

From the DDEV project root, run the helper in check mode. It picks one of two modes and
reports missing tooling without installing, downloading, starting, restarting, or writing files:

```bash
bash "$SKILL_DIR/scripts/ensure-tooling.sh"                  # host mode, unless the add-on is installed
bash "$SKILL_DIR/scripts/ensure-tooling.sh" --container      # container mode instead
bash "$SKILL_DIR/scripts/ensure-tooling.sh" --browser=firefox  # host mode's browser
```

After human review of the downloads or project changes it lists (and restart downtime in
container mode), run the same command with `--apply` to authorize these setup effects. On an
already-equipped project it is a no-op. Check mode is the default; missing tooling is a setup
limitation until approved. In host mode, check mode looks only for the work directory's config,
not Playwright's cache, so it can report tooling present after a download is gone: if a
`playwright-cli` command fails on a missing browser or ffmpeg build, re-run setup with `--apply`
after review.

In host mode, `--browser` picks `chrome`, `msedge`, `chromium` or `firefox` (default: an
installed Chrome, then Edge, then Chromium). Chromium and Firefox are Playwright's own builds:
it can't drive an installed Firefox. Firefox records at 1080p with the overlay's cursor and
title cards; its key badges and this skill's drag-and-drop advice are untested there, so check
its frames closely.

- **Host mode** (the default when the project doesn't have the add-on): `playwright-cli`
  runs on the host with an installed Chrome or Edge (or Playwright's Chromium if neither is
  installed), against the site's `https://<project>.ddev.site` URL, and ffmpeg runs on the
  host. The project isn't changed: the 1080p config goes in a work directory outside it, which
  the script prints. Needs Node.js (`npx`) and ffmpeg on the host; `--apply` downloads the
  pinned `@playwright/cli` from npm and Playwright's own ffmpeg build for recording (and its
  browser, if needed) to Playwright's cache. Run every `playwright-cli`
  command from the work directory (its `.playwright-cli/` output goes there), as
  `npx -y @playwright/cli@<version> …` with the version the script prints, and pass the
  config when opening the browser: `open --config=<work dir>/cli.config.json about:blank`.
- **Container mode** (the project already has `e0ipso/ddev-playwright-cli`, or you pass
  `--container`): `playwright-cli` and ffmpeg run in the web container, through
  `ddev exec`. `--apply` installs the add-on with `ddev add-on get` (which builds Chromium
  into the web image), adds ffmpeg through `.ddev/web-build/Dockerfile.ffmpeg`, creates
  `.playwright/cli.config.json` from `assets/cli.config.example.json` if absent, and restarts
  DDEV once (brief downtime), only for what's missing.

Both configs set a 1920×1080 viewport and `ignoreHTTPSErrors` for DDEV's self-signed
certificate. The `playwright-cli` commands are the same in both modes; the steps below say
where the modes differ (the overlay path, where the raw video lands, and where ffmpeg runs).
The `playwright-cli` skill documents the commands. The add-on installs that skill in container
mode. In host mode, run `npx -y @playwright/cli@<version> --help`: in Claude Code and GitHub
Copilot CLI, its `Agent skill:` line gives the path of the copy in the downloaded package, so
read that file. In other agents, use the help text.

Then decide within the approved demo scope:
- **Which user/role** to record as. Establish login before starting video; keep the token out of narration/files. Log in with a one-time link: `LOGIN=$(ddev drush --uri=<site-url> uli --name=<user>)`, then `goto` it. The link is single-use — **regenerate it every recording run**. On a site without Drush, such as Drupal core's own checkout, use the site's own login command (`ddev drupal login`). A one-time link without `/login` at the end opens a confirmation form, so click its **Log in** button in the login `run-code`.
- The overlay's path for `addInitScript`. In host mode, use `"$SKILL_DIR/assets/input-overlay.js"` (the script prints the full path), and `demo-helpers.js` next to it for title screens and callouts. In container mode, `playwright-cli` runs **inside the container**, so resolve the overlay into the container mount. If the loaded skill is outside the project, copy only `"$SKILL_DIR/assets/input-overlay.js"` (and `demo-helpers.js`, if you use it) to a reviewed project path such as `.demo-recording/` (check for existing files first). Verify the project mount with `ddev exec pwd` and `ddev exec test -f /var/www/html/.demo-recording/input-overlay.js` (and the same for `demo-helpers.js`); then use `/var/www/html/.demo-recording/input-overlay.js` for `addInitScript`. A host absolute skill path is not automatically available inside DDEV.

## Non-negotiable quality requirements

| Requirement | How |
| --- | --- |
| **1080p desktop frame** | `cli.config.json` viewport 1920×1080; also `await page.setViewportSize({width:1920,height:1080})` at the top of each script, and `video-start <name>.webm --size=1920x1080` (without `--size`, the video is scaled down to fit 800×800). |
| **Visible mouse + keyboard** | `await page.addInitScript({ path: '<verified overlay path>' })` BEFORE the first `goto`. Drive via real events (the one rule). Move the mouse in steps between targets (`page.mouse.move(x,y,{steps:8})`) so the cursor visibly travels; nudge it once after entering a view so it is on-screen. |
| **Step narration** | A full-screen title screen per section (*Title screens and callouts* below), or for a short clip a chapter title card: `await page.evaluate((t)=>window.__demoTitle(t,2600), 'Add a component')`. Also add `video-chapter "..."` markers. |
| **Point at what's new** | Put a callout around new UI, such as a button or setting the feature adds, before using it (*Title screens and callouts*). |
| **Key badges** | The overlay shows a badge only for shortcuts (Ctrl/Cmd/Alt + key) and Enter, Tab, Escape and arrow keys; typed text shows in its field. To badge every key or none, run `await page.addInitScript(() => { window.__demoKeyBadges = 'all'; })` (or `'off'`) before adding the overlay. |
| **Scroll the subject into view** | Before acting on / capturing an element: `await locator.scrollIntoViewIfNeeded()` or `window.scrollTo({top,behavior:'smooth'})`, then a short pause. Never act on or screenshot something off-screen. |
| **Real content** | Show genuine content that renders (real images, real text), not empty placeholders or Lorem. Decide its source in Phase 0. If a component renders blank, STOP and find out why before recording (commonly a broken text format, a missing field value, or an empty reference). |
| **Natural, even pacing** | Control pacing AT RECORD TIME (see *Pacing* below): dwell after each change, type with a per-key delay, move the mouse in steps. A light post-process slow is optional polish — not the primary lever, and never `slowMo`. |
| **No dead air** | A click that triggers a navigation/heavy re-render makes Playwright auto-wait; the frame freezes. After such a click wait only ~2s then `video-stop`, and/or trim the tail. Never ship >3s of a static screen. |
| **Screenshots = viewport, scrolled** | Capture the viewport with the relevant part scrolled in — NOT `--full-page` (full-page captures overlap fixed toolbars/palettes and look broken). 1080p stills pulled from the finished video are ideal. |
| **Screenshots for docs** | For stills taken on their own, for a README, docs page or blog post, use a narrower window, about 1440×1000 (`page.setViewportSize`), so the subject fills more of the image, and collapse Drupal's Navigation sidebar with its **Collapse sidebar** button (it stays collapsed for the session) unless the sidebar is the subject. Add numbered callouts only where they help, and check that none overlaps another callout, another box, or the content it points at. |

## Pacing — make it readable without making it sluggish

In order of preference:

1. **Record-time pacing (primary).** Make each step readable as it happens:
   - `await page.waitForTimeout(800–1500)` after each meaningful change (the "let it land" beat).
   - Type at human cadence: `locator.pressSequentially(text, { delay: 70 })` (never `fill()`).
   - Move the mouse in visible steps: `page.mouse.move(x, y, { steps: 10 })`; for drags, many small steps with brief pauses so the motion is followable.
   This produces natural, intentional pacing and needs no post-processing.
2. **Light global slow in post (optional polish).** `bash "$SKILL_DIR/scripts/process-video.sh" ... 1.5`
   (ffmpeg `setpts`) uniformly slows the finished video — handy to ease fast bits like AJAX
   swaps. Caveat: it ALSO stretches unavoidable reload/auto-wait pauses into dead air, so
   keep it modest (≤1.5×) and short-wait-then-stop / trim the tail. The default is `1.0`
   (transcode only), so pass `1.5` only when you want this.
3. **`slowMo` — avoid for final output.** Playwright's `slowMo` only inserts a fixed delay
   *before each action* → uneven snap-pause-snap motion; it does NOT slow page animations/AJAX
   or the cursor overlay, and it lengthens the live run (more timeout/flake risk). Debugging
   aid only.

## Workflow

Run **Setup** (above) first so the toolchain is present, then work the phases in order.

### Phase 0 — Content: use existing, or create? (ask the user first)

Demos live or die on showing *real* content. Before storyboarding, **ask the user**
(use the available question interface or plain conversation):

1. **"Does the site already have content we should demo with, or should I create demo content?"**
   - *Use existing* → ask which specific items/pages, then resolve their concrete IDs / URLs /
     titles with drush and use those. Confirm they render with real text + images.
   - *Create it* → continue to Q2.
2. If content must be created, ask **"Should I model the demo content on the site's existing
   content, or build it around a theme you give me?"**
   - *Model on existing* → inspect real examples of the relevant content type(s) — fields,
     structure, length, tone, which images/references they use — and create content that
     mirrors them so it looks authentic and on-brand.
   - *Provide a theme* → ask for the theme/topic (plus any tone/brand notes) and generate
     fitting content for it.
3. Either way: after choosing/creating content, **render it and confirm it actually displays**
   (real text + images, no empty placeholders, no broken-format blanks) BEFORE recording.
   Track exact created entity IDs in the demo notes; review deletion before cleaning them up if the
   environment is not throwaway.

### Phase 1 — Storyboard
Write the ordered list of steps and the chapter title for each, the exact node/page/URL,
the user/role, and the *specific real content* to use (sourced in Phase 0; resolve concrete
IDs/titles with drush). Decide endings (Save vs Discard — Discard keeps a live page pristine
while still demonstrating the edit).

### Phase 2 — Spike risky interactions FIRST
Before recording a full take, prove each non-obvious interaction in isolation and
**screenshot + look at the result**: native drag-and-drop, modal/iframe flows, anything
that re-renders. Capture the working selectors and the exact event sequence. This is what
prevents recording a 90-second take that fails at second 70. (Drag pattern: `mouse.move`
to the handle → `mouse.down()` → small `mouse.move` to start the native drag → read the
drop target's rect → `mouse.move` over it and PAUSE so `dragover` fires → `mouse.up()`.)

### Phase 3 — Record
After the storyboard and mutations have been reviewed, one continuous `run-code` session per video, or per take (*Several takes* below) (named session, e.g. `-s=rec`). Log in
first, in its own `run-code` before `video-start`: the one-time link lands on the user's
account form ("set your new password", with their email address), which shouldn't be in
the video. End that `run-code` with `await page.goto('about:blank')`: the video starts on
whatever page is open, and `playwright-cli` prints the page's URL, with the link's token,
after each command. Then `video-start`, and in the recorded `run-code` inject the overlay, set the
viewport, navigate (`{waitUntil:'domcontentloaded'}` — NEVER `'load'` on heavy/edit pages,
it can hang), and perform the storyboard with real input + title cards + scrolling. Save
the raw `.webm` to the work directory in host mode, or the project root in container mode.

### Several takes

A video with several users, or longer than a few minutes, is easier to record as one take per user or section, joined afterwards. Each take logs in its own session and starts with its section's title screen.

- **Reset first.** Before each recording, put back what the last one changed: delete the content it created, and restore edited content, so every take starts from the storyboard's state.
- **Trim each start.** A take starts on the page that was open before its title screen loaded. Find each take's first title frame (pull frames at 10 a second for its first 5 seconds and check a corner pixel's color), and start the join there with `-ss`.
- **Look for freezes.** A take can stall for a long time and then carry on. List each take's still stretches of 3 seconds or more with `ffmpeg -i <take>.webm -vf freezedetect=n=-60dB:d=3 -f null -` (in container mode, `ddev exec ffmpeg` with `/var/www/html/` paths), and cut or re-record any that isn't a planned pause.
- **Join** with ffmpeg's `concat` filter, giving each input `fps=25,format=yuv420p,setpts=PTS-STARTPTS`, to H.264 with `-movflags +faststart`. Keep the raw takes, scripts, and join command in `demos/<feature>/`, so one take can be re-recorded and joined again.

### Phase 4 — Process
Transcode to a shareable H.264 mp4, from the project root: `bash "$SKILL_DIR/scripts/process-video.sh" <raw>.webm demos/.../<name> [speed]`. Give `<name>` without an extension, and different from the raw file's: the script writes `<name>.webm` and `<name>.mp4`, and stops rather than replace its input.
In host mode the raw video is in the work directory, so pass `<work dir>/<name>.webm`.
Choose reviewed output paths: the video helpers overwrite existing output files. The default speed, `1.0`, only transcodes; pass `1.5` only for the optional light
slow (see *Pacing*). Never add a scale filter (you recorded at final resolution).

**Looping animation** (for docs, READMEs, and PR, merge request or issue descriptions that show
a flow with several steps, as an image that loops on its own): `bash "$SKILL_DIR/scripts/make-animation.sh" <raw>.webm <out>.webp [width] [fps] [start]`
(defaults 960 pixels wide, 8 frames a second). Prefer `.webp`: lossy WebP in full color, about
40% of a GIF's size; a 10-second flow came out under 100 KB. It needs ffmpeg with `libwebp_anim`
(as in DDEV's web container) or, in host mode, `img2webp` from libwebp. Use `.gif` where WebP
isn't accepted, such as drupal.org's issue queue, whose uploads allow only jpg, jpeg, gif and
png images. Pass `start` to skip a blank first second, and record a 2–3 second pause on the
final screen, which the animation keeps before it loops. Validate it like a video, pulling frames with ImageMagick (`magick <out> -coalesce <dir>/frame-%03d.png`),
and open the last one. Commit docs images to the repository rather than linking an upload.
When viewers need to pause or scrub, upload the mp4 instead: GitHub and GitLab play it inline.

### Phase 5 — VALIDATE (mandatory — see below). Iterate until it passes.

## Validation loop — you MUST look at the actual output

A recording you have not watched is not done. Reports of success are not evidence.

1. `bash "$SKILL_DIR/scripts/extract-frames.sh" demos/.../<name>.mp4 <project-relative-frame-dir> 8` to dump evenly-spaced frames, **and** hand-grab the key moments (mid-drag, modal open, the embed/result, a keystroke instant): `ffmpeg -ss <t> -i <video> -frames:v 1 <dir>/m.png` (in container mode, `ddev exec ffmpeg` with `/var/www/html/` paths).
2. **Open every frame** (Read the PNG) and check each item:
   - [ ] Exactly **one** cursor visible (watch modals/iframes — a stray second cursor is the classic bug).
   - [ ] Typed text **appears in the field character by character** (proves real keyboard input, not `fill()`), and **key badges** appear for shortcuts and Enter, Tab, Escape or arrow keys, not for ordinary typing.
   - [ ] The **subject is in view** for each step (nothing important off-screen / cut off).
   - [ ] **Real content rendered** — images load, text is genuine, no empty/placeholder boxes, no error/"Status:" noise.
   - [ ] **No dead-air** tail or >3s static stretch (AJAX re-renders that keep content on screen are fine).
   - [ ] Title screen or card present and readable for each step, with no flash of the page before it.
   - [ ] Each callout's box hugs its subject evenly, and its label covers no control or text that matters.
   - [ ] Clean **1080p** layout — no overlapping chrome, no clipping, correct resolution (`ffprobe`).
3. Confirm **duration and resolution** with `ffprobe`.
4. **Re-record anything that fails.** Then re-validate. Do not hand off until every box is checked on the final files.
5. Verify the environment is left clean (any temporary config like a front-page swap, draft node, or test content is reverted; the live site still responds 200).

## Common failure modes (seen repeatedly — design them out)

- **Empty / placeholder / Lorem content** → looks broken. Use real content; verify it renders BEFORE recording. Blank field output is often a broken text format (a CKEditor format with no working filter renders empty) or an unselected entity reference.
- **Too fast** → pace at record time (dwells + keystroke `delay` + mouse `steps`); optional light ≤1.5× post-slow. Not `slowMo` (uneven snap-pause).
- **Didn't scroll** → `scrollIntoViewIfNeeded` before each action and capture.
- **Full-page screenshots** → use viewport stills scrolled to the subject (or frames from the video).
- **A callout box that runs into empty space or sits off center** → it was drawn around the element's full box. Measure with `window.__demoTightRect(el)` and draw it with `window.__demoCallout()`, which keeps the border inside the box.
- **The page flashes before a title screen** → trim each take's start when joining (*Several takes*).
- **Dead air at the end** → the Save/submit click auto-waits for a heavy reload; short-wait then stop, or trim.
- **Invisible mouse/keyboard** → you used `fill()`/AJAX instead of real events. Drive the real UI.
- **Two cursors** → the overlay was injected into an iframe without single-cursor forwarding; use the bundled `input-overlay.js` (it forwards child-frame events to one top-frame cursor).
- **Page hangs on load / Edit surface won't open** → don't use `waitUntil:'load'`; use `domcontentloaded` and `waitForFunction` on a real readiness signal. Heavy/content-rich pages may be slow or hit limits — profile and fix, or pick a lighter representative page, but say so.
- **Recorded as the wrong user** → log in (drush uli) as the intended role; permissions change what's visible.
- **Video opens on the login page** → the one-time link's account form (with the user's email address) was recorded. Log in before `video-start` and go to `about:blank` before it starts, or trim the start (`ffmpeg -ss <seconds>`).
- **Edited PHP/templates and nothing changed** → after reviewing the target service and reload downtime, reload the workers: `ddev exec bash -c "killall -USR2 php-fpm"`.

## Title screens and callouts

`assets/demo-helpers.js` adds both. Inject it with `addInitScript` before the first `goto`, from the same place as the overlay (in container mode, `/var/www/html/.demo-recording/demo-helpers.js`). It uses the colors of Lullabot's slide deck title pages; for a project's own colors, run `await page.addInitScript(() => { window.__demoTheme = { background: '#553c9a', accent: '#f2b632', muted: '#ffffff' }; })` before it (`muted` is the subtitle's color). Check text contrast meets WCAG AAA: 4.5:1 for the step label and title, which are large text, and 7:1 for the subtitle and callout labels.

**Title screens.** Save the section's title in `sessionStorage` before navigating, and it shows as the page loads, so the page never flashes before its title. Then fade it out:

```js
await page.evaluate(d => sessionStorage.setItem('demoScreen', JSON.stringify(d)),
  { step: 'Step 2 of 6', title: 'Schedule changes', text: 'One line on what this section shows.' });
await page.goto(url, { waitUntil: 'domcontentloaded' });
await page.waitForTimeout(2800);
await page.evaluate(() => window.__demoScreenHide());
await page.waitForTimeout(900);
```

Open the video with a title screen for the whole demo, then each section's.

Save the first title of each recording earlier, at the end of the login `run-code`: the recording starts on `about:blank`, where `sessionStorage` throws a `SecurityError`. In the recorded `run-code`, leave out the first `evaluate` for that title and start with the `goto`.

```js
await page.evaluate(d => sessionStorage.setItem('demoScreen', JSON.stringify(d)),
  { title: 'Scheduling content', text: 'One line on what the demo shows.' });
await page.goto('about:blank');
```

**Callouts.** Scroll the element to the middle of the screen, measure what it draws with `__demoTightRect()` (its text, controls, and anything with a background or border, not its full width), and box it with a short label. Pass several locators to box them together, such as a message and the form under it:

```js
const callout = async (locators, label, ms = 3000) => {
  locators = Array.isArray(locators) ? locators : [locators];
  await locators[0].evaluate(el => el.scrollIntoView({ block: 'center', behavior: 'smooth' }));
  await page.waitForTimeout(700);
  const boxes = [];
  for (const l of locators) boxes.push(await l.evaluate(el => window.__demoTightRect(el)));
  const x = Math.min(...boxes.map(r => r.x)), y = Math.min(...boxes.map(r => r.y));
  const rect = { x, y, width: Math.max(...boxes.map(r => r.x + r.width)) - x, height: Math.max(...boxes.map(r => r.y + r.height)) - y };
  await page.evaluate(({ rect, label }) => window.__demoCallout(rect, label), { rect, label });
  await page.waitForTimeout(ms);
  await page.evaluate(() => window.__demoCalloutHide());
  await page.waitForTimeout(500);
};
```

In the spike, screenshot each callout and check the box hugs its subject evenly on all sides, includes radios and checkboxes the theme redraws, and its label covers no text that matters: the label only avoids links, buttons, and fields, and not ones inside an iframe. Callouts show behind a native `<dialog>` modal (jQuery UI dialogs, which Drupal uses, are fine). After a long scroll, wait longer than 700 ms before measuring.

## Deliverables & housekeeping
- Put videos/screenshots under a `demos/<feature>/` dir with a short README: what each file shows, the demo node/URL/user, and any environment caveats.
- Keep `.mp4` (shareable) alongside `.webm`.
- Note in the README anything non-default you set up to make it work, and whether it was reverted.

## Optional — subagent orchestration for big jobs
For multi-video jobs you can delegate to subagents, but: the DDEV browser is a shared,
serial resource — **do not run two browser-driving subagents at once** (concurrent edit
renders go flaky). Spike in one agent, record serially, and always do an **independent**
validation pass yourself (open the frames) rather than trusting a subagent's self-report.
