---
id: 2
group: "workspace"
dependencies: [1]
status: "completed"
created: 2026-12-01
skills:
  - strikethroo-cli
complexity_score: 3
execution_profile: "docs-and-config"
---
# Refresh the Strikethroo workspace to 4.9.2

## Objective
Bring the committed `.ai/strikethroo/` workspace in line with the pinned skills by running `npx strikethroo@4.9.2 init`, without changing any plans.

## Skills Required
- `strikethroo-cli`: run `init` and `validate`, review template conflicts.

## Acceptance Criteria
- [ ] `node -p "require('./.ai/strikethroo/.init-metadata.json').version"` prints `4.9.2`, and `harnesses` is still `["codex","claude"]`.
- [ ] `git diff HEAD --stat -- .ai/strikethroo/plans .ai/strikethroo/archive` shows no changes other than files under `plans/02--manage-strikethroo-with-apm/` (the plan being executed).
- [ ] `npx --yes strikethroo@4.9.2 validate` exits 0.
- [ ] `find .claude/agents .codex -type f 2>/dev/null` prints nothing.

Use your internal Todo tool to track these and keep on track.

## Technical Requirements
- Node.js 22+ and `npx strikethroo@4.9.2`.
- `init` reuses the harness selection saved in `.init-metadata.json`; do not pass `--harnesses` unless `init` demands it, and then pass `codex,claude`.

## Input Dependencies
Task 1 (APM-installed skills at v4.9.2; agent files removed).

## Output Artifacts
Updated files under `.ai/strikethroo/` (config templates, hooks, workspace `.gitignore`/`README.md` if changed, `.init-metadata.json`).

## Implementation Notes
<details>

1. From the repository root, run `npx --yes strikethroo@4.9.2 init < /dev/null` and capture its output and exit code.
2. If it exits non-zero because of conflicts (tracked config files with local edits), do not use `--force` blindly. Run `git diff HEAD -- .ai/strikethroo/config` to see whether any tracked config file was customized in this repository. If none were (expected), re-run with `--force` and note that in the task output; if some were, stop and report the conflicting files.
3. Review `git status --short .ai/strikethroo` and `git diff --stat HEAD -- .ai/strikethroo`. Expected: changes under `config/`, `.init-metadata.json`, possibly `.gitignore` and `README.md`. `config/config.yaml` and `runtime/` are ignored and will not show.
4. Run the acceptance-criteria commands and record their output.
5. Do not edit plan files and do not commit.
</details>
