# Agent Instructions

Conventions for any AI agent (Claude Code, Cursor, Copilot Chat, etc.) editing this repository.

## What this repo is

A bundle of Claude Code skills published to two surfaces:

1. **Direct install:** `git clone https://github.com/Lullabot/lullabot-skills.git .claude/skills` — every skill in this repo immediately becomes available in Claude Code.
2. **Public site:** [Lullabot/prompt_library](https://github.com/Lullabot/prompt_library) consumes this repo as a git submodule and renders each skill as a browsable page at `https://lullabot.github.io/prompt_library/`. Pushes to `main` here trigger an automatic submodule bump there via `repository_dispatch`.

Edits ship to both surfaces as soon as they hit `main`. Treat every commit as a release.

## Skill structure

Each skill folder must contain:

- `SKILL.md` — the Claude Code skill definition. Frontmatter must declare `name` and `description`. Both fields must be on a single line each (multi-line YAML breaks the prompt-library generator).
- `meta.yml` — prompt-library metadata: `title`, `discipline` (one of `development`, `content-strategy`, `design`, `project-management`, `quality-assurance`, `sales-marketing`), `date`, optional `tags`, optional manual `version` / `lastUpdated` / `changelog`.

Companion files (`scripts/`, `references/`, `assets/`, etc.) live alongside `SKILL.md` and are copied to the public site verbatim.

### Shared files

Skills can be installed one at a time, so a skill can't rely on another skill's files. When several skills need the same file, each keeps an identical copy. Change every copy together, and check they still match:

- ADR templates in `adr-review/assets/`, `adr-setup/assets/` and `adr-suggestions/assets/`: `diff -r adr-review/assets adr-setup/assets && diff -r adr-review/assets adr-suggestions/assets`
- The Lullabot ADR download script and its test, and `prefs.py` (a copy of `setup-checkout/scripts/prefs.py` from [davereid/skills](https://github.com/davereid/skills), which reads the user's maintainer preferences), in `adr-review/scripts/`, `adr-setup/scripts/` and `adr-suggestions/scripts/`: `diff -r adr-review/scripts adr-setup/scripts && diff -r adr-review/scripts adr-suggestions/scripts`

## Pull request titles

Title PRs in [Conventional Commits](https://www.conventionalcommits.org/) form: `<type>(<scope>): <summary>`, e.g. `feat(skills): add adr-review skill`, `fix(humanizer): …`, `docs: …`, `chore: …`. Use `feat` for a new skill or new skill behavior, `fix` for corrected output, and `docs`/`chore` for hygiene changes. Commit messages don't need this format.

## Required workflow when committing

Before committing, review the staged changes for each modified skill. For substantive changes, write a `User-Facing-Change:` trailer in the commit message body describing the user-observable effect in plain language. Use one scoped trailer per skill for multi-skill commits. Skip trailers for purely internal/cosmetic changes.

**Why:** The prompt-library site auto-builds a per-skill changelog from these trailers (see [its CLAUDE.md](https://github.com/Lullabot/prompt_library/blob/main/CLAUDE.md) for parser details). No trailer = no public changelog entry — which is the right outcome for hygiene commits, but the wrong outcome for substantive changes that users should see in the change history.

**Examples:**

Single-skill commit:
```
Add gollum link reference

User-Facing-Change: Added gollum link syntax reference for handling broken wiki links
```

Multi-skill commit (always scope the trailers):
```
Sync skills from local

User-Facing-Change[github-wiki]: Added gollum link reference
User-Facing-Change[gws-cli]: Reformatted description for clarity
```

Hygiene commit (no trailer):
```
Fix typo in pencil-designer SKILL.md
```

## When to skip the trailer

- Typo fixes
- Formatting / em-dash normalization
- Internal refactors with no observable change
- Dependency bumps with no behavior change
- Documentation tweaks that don't add information

When in doubt, ask whether the change affects what users can do with the skill or the results they receive. If it does, include a trailer.

## When the trailer is mandatory

- Adding or removing a skill
- New behavior in a skill (e.g., new commands, new triggers, new output format)
- New companion files (scripts, references) that users will see / use
- Fixed bugs that change observable output
- Renamed commands, flags, or files

## What NOT to do

- **Do not** edit `SKILL.md` and `meta.yml` to bump `lastUpdated` by hand — the prompt-library generator derives it from `git log`. Manual entries are an override, not the default path.
- **Do not** invent a `version` bump unless the change genuinely warrants it. Most changes don't need a version.
- **Do not** include implementation chatter in `User-Facing-Change:` ("refactored the helper", "moved logic to scripts/") — describe the *user-observable* effect, not how the change was made.
- **Do not** commit secrets or personal config to skills. The repo is public.
- **Do not** add skills that are tightly coupled to one developer's local setup. If it only works because of your `~/.config` or your specific time tracker workspace, keep it in `~/.claude/skills/` instead.

## Validating changes locally before pushing

Validate the skill bundle structure:

```bash
node scripts/validate-skills.js
```

This checks that each top-level skill directory has `SKILL.md` and `meta.yml`, that `SKILL.md` declares `name` and `description`, that the declared `name` matches the directory name, and that `meta.yml` has valid prompt-library metadata.

## Skill authoring best practices

Separate from the validator above (which is a **hard gate**), this repo carries an
**advisory** layer that surfaces Anthropic's skill-authoring best practices. It is
non-blocking by design — it suggests, it never fails a commit.

- **Rubric:** [`reviewing-skills/references/skill-best-practices.md`](reviewing-skills/references/skill-best-practices.md) — a vendored, version-pinned copy of the [upstream best practices](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices).
- **Quick check (run before adding or changing a skill):**

  ```bash
  node scripts/review-skill.js <skill-dir>   # or omit the arg to review every skill
  ```

  Reports mechanical findings (body length, `name`/`description` rules, Windows-style paths, nested references, missing tables of contents) as suggestions/issues and **always exits 0**.
- **Deeper review:** the `reviewing-skills` skill adds the judgment the script can't — description specificity, conciseness, progressive disclosure, concrete examples — and produces a prioritized report. It triggers when you're authoring or reviewing a skill in Claude Code.
- **CI:** the `.github/workflows/skill-review.yml` workflow runs `scripts/review-skill.js` automatically on any PR that touches a skill and posts the findings as a single sticky comment. It is advisory and never sets a failing status. The deeper `reviewing-skills` pass stays local — CI only runs the deterministic checker. (PRs from forks get a read-only token, so the comment is skipped for them.)
- **Monthly sync:** the rubric carries a `last_synced` date. `scripts/review-skill.js` warns once it's >30 days old; run `scripts/sync-best-practices.sh` (reports age + URL reachability), then ask the `reviewing-skills` skill to run its refresh mode (WebFetches the doc, proposes rubric edits, bumps `last_synced`).

If the prompt_library checkout is available as a sibling directory, you can preview the rendered page:

```bash
cd ../prompt_library
git submodule update --remote _skills-vendor
npm run generate-skills
npm start
# visit http://localhost:8080/<discipline>/skills/<name>/
```

The generator is strict about frontmatter — if `SKILL.md` has multi-line YAML or `meta.yml` is malformed, the build fails fast with a clear error pointing at the offending file.
