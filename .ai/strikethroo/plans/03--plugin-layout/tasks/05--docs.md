---
id: 5
group: "docs"
dependencies: [1, 3]
status: "completed"
created: 2026-12-24
skills:
  - technical-writing
complexity_score: 3
---
# Document the layout, install methods and migration

## Objective
Update README.md, AGENTS.md and CONTRIBUTING.md so readers know where skills live, how to install them now, and what to do if they used the clone install.

## Skills Required
`technical-writing`: concise reference docs in plain language.

## Acceptance Criteria
- [x] No text in README.md, AGENTS.md or CONTRIBUTING.md tells people to clone the repo into `.claude/skills` or calls a skill a "top-level folder".
- [x] README covers each supported install method, the migration note, the new structure with plugin and marketplace conventions, and lists all 27 skills.
- [x] AGENTS.md covers both skill locations, plugin and marketplace conventions, the trailer rule for moves, and a working rubric link.
- [x] `npm run spellcheck` exits 0 and every local link in the three files resolves.

Use your internal Todo tool to track these and keep on track.

## Technical Requirements
`CLAUDE.md` is a symlink to `AGENTS.md`; edit `AGENTS.md`.

## Input Dependencies
Task 1's folder locations and task 3's validation rules.

## Output Artifacts
Updated contributor and user documentation.

## Implementation Notes
<details>

- **README install:** `npx skills@1.11.0 add Lullabot/lullabot-skills` (pinned); `apm install Lullabot/lullabot-skills/skills/<name>`; copying a folder from `skills/` by hand; and a note that plugins will be installable with `/plugin marketplace add Lullabot/lullabot-skills` once the first one ships (#65).
- **README migration note:** a clone in `.claude/skills` stops working after a pull because skills are now one level deeper. Check the clone for your own changes, remove it, reinstall.
- **README structure:** the tree from the plan's "Layout and Conventions" section plus its conventions, briefly.
- **README skill list:** add the skills missing from it, one line each in the existing style, taken from each `SKILL.md` description.
- **AGENTS.md:** keep it lean. Don't add sentences explaining files or settings that explain themselves. Moving a skill is a rename, so it needs a scoped trailer. Plugins have no `version` until #63.
- **CONTRIBUTING.md:** new skills go in `skills/<name>/`; one that belongs to a plugin goes in `plugins/<plugin>/skills/<name>/` instead, never both.
- Don't commit; the orchestrator commits the phase.

</details>
