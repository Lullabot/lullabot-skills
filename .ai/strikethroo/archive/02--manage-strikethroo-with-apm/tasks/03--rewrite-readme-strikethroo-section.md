---
id: 3
group: "docs"
dependencies: [1]
status: "completed"
created: 2026-12-01
skills:
  - technical-writing
complexity_score: 3
execution_profile: "docs-and-config"
---
# Rewrite the README's Strikethroo section

## Objective
Replace the "Planning repository changes" section of `README.md` with setup and upgrade instructions for the APM-based flow.

## Skills Required
- `technical-writing`: concise maintainer documentation in Markdown.

## Acceptance Criteria
- [ ] The section says Strikethroo is optional, not part of the published bundle, and lists what's committed (`.ai/strikethroo/` including plans, `apm.yml`, `apm.lock.yaml`) versus installed locally and ignored (the `st-*` skills).
- [ ] Setup steps cover Node.js 22+, APM (with `uvx --from apm-cli apm install` as the alternative), `apm install`, `npx strikethroo@4.9.2 init` (discard the `.init-metadata.json` timestamp change), and `npx strikethroo validate`.
- [ ] Upgrade steps: change `ref` in `apm.yml`, `apm install`, `npx strikethroo@<same version> init`, commit `apm.yml`, `apm.lock.yaml` and `.ai/strikethroo/` together, update the version in the setup steps.
- [ ] A clear warning not to use `strikethroo update` (or the command in the skills' update notice) in this repository, with the reason.
- [ ] A note for existing clones: run `apm install` after pulling; old `.claude/agents/plan-creator.md` and `.codex/agents/plan-creator.toml` can be deleted.
- [ ] The existing guidance on `st-create-plan` and reviewing plans before `st-execute-blueprint` is kept.
- [ ] `grep -n '4.1.1' README.md` prints nothing, and `grep -c 'strikethroo@4.9.2' README.md` prints at least 1.

Use your internal Todo tool to track these and keep on track.

## Technical Requirements
Markdown only. No other files change.

## Input Dependencies
Task 1 (final file names: `apm.yml`, `apm.lock.yaml`, root `.gitignore`).

## Output Artifacts
Updated `README.md`.

## Implementation Notes
<details>

- Replace everything from `## Planning repository changes` up to (not including) `## License`.
- Write in plain, direct sentences, matching the rest of the README. Use `###` subsections: "Setting up Strikethroo", "Upgrading Strikethroo".
- Reason for the `strikethroo update` warning: it runs `npx skills update st-*`, which expects skills installed by skills.sh and fails with "No installed skills found" on an APM checkout.
- `init` re-uses the saved Codex and Claude harness selection, creates the ignored local `.ai/strikethroo/config/config.yaml`, and rewrites the timestamp in `.ai/strikethroo/.init-metadata.json`; tell readers to discard that change unless they're upgrading.
- APM link: https://github.com/microsoft/apm. uv link: https://docs.astral.sh/uv/. Strikethroo link: https://strikethroo.canpicasoft.com/ (already used in the README).
- Do not commit.
</details>
