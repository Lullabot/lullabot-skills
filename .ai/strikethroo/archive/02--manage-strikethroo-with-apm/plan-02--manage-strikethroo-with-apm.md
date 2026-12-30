---
id: 2
summary: "Install Strikethroo with APM instead of committing it, upgrade the workspace to 4.9.2, and keep shared plans committed"
created: 2026-12-01
---

# Plan: Manage Strikethroo with APM

## Original Work Order

> Incorporate APM (Microsoft's Agent Package Manager) into Lullabot/lullabot-skills to manage Strikethroo as a dependency, resolving issue #54 ("Keep Strikethroo out of this repo"). Agreed middle ground in the issue thread: installed st-* skills (.agents/skills/st-*, .claude/skills/st-*) are gitignored and installed locally via `apm install` by devs who opt in; shared planning artifacts in .ai/strikethroo/ (plans, config) stay committed. Strikethroo 4.9.2 (includes e0ipso/strikethroo#185) no longer installs the plan-creator agent, so .claude/agents/plan-creator.md and .codex/agents/plan-creator.toml can be deleted.

## Plan Clarifications

| Question | Answer |
| --- | --- |
| Pin APM to v4.9.2 and refresh the committed workspace to 4.9.2 in the same change? | Yes. Pin `v4.9.2`, refresh `.ai/strikethroo/` with `npx strikethroo@4.9.2 init`, and delete the plan-creator agent files. |
| Include the cleanup issue #54 asks for in open PRs #45, #50 and #53? | No. This plan covers `main` only; those PRs are handled on their own branches. |
| Add Renovate configuration for `apm.yml`? | No. Upgrades are manual and documented in the README. |
| Is backwards compatibility or transition support needed for people who relied on the committed skills? | No. Delete the committed copies in one change; the README setup steps are the migration path. |
| Why change `scripts/validate-skills.js`? | It treats every top-level folder as a skill unless listed in `SKIP_DIRS`. `apm install` creates `apm_modules/` and `.apm-local/`, which make the validator fail locally (confirmed on this checkout). Adding them to `SKIP_DIRS` fixes that. |

## Executive Summary

Strikethroo was added to this repository in #43 by committing its seven `st-*` skills to `.agents/skills/`, linking them from `.claude/skills/`, and committing the `plan-creator` agent for Claude Code and Codex. Issue #54 objected that this vendored tooling clutters the public skill bundle, shows up in `npx skills add Lullabot/lullabot-skills --list`, and ties the repo to one tool. The agreed middle ground is to declare Strikethroo as an APM development dependency, so maintainers who want it run `apm install` locally, while the shared workspace in `.ai/strikethroo/` (configuration, templates and plans) stays committed for review and hand-off.

The plan adds `apm.yml` and its lockfile, deletes the committed skills, links and agent files, ignores what APM installs, and refreshes the workspace to Strikethroo 4.9.2. Release 4.9.2 includes e0ipso/strikethroo#185, which stopped `init` from installing `plan-creator`, so APM's skills plus `npx strikethroo init` now cover everything Strikethroo needs without hand-managed agent files. The README's Strikethroo section is rewritten around this flow.

## Context

### Current State vs Target State

| Current State | Target State | Why? |
| --- | --- | --- |
| Seven `st-*` skills and `LICENSE.strikethroo` committed under `.agents/skills/` | Installed locally by `apm install` and ignored by git | Keeps tooling out of the published bundle and out of `npx skills add … --list` (issue #54) |
| Seven `.claude/skills/st-*` symlinks committed | Created locally by `apm install` (Claude target) and ignored | Same as above |
| `.claude/agents/plan-creator.md` and `.codex/agents/plan-creator.toml` committed | Deleted | Strikethroo 4.9.2 no longer installs or uses the agent |
| No dependency manifest; the Strikethroo version is only implied by `.init-metadata.json` | `apm.yml` pins `e0ipso/strikethroo` at `v4.9.2`; `apm.lock.yaml` records the resolved commit | One reviewable place to see and change the version |
| No root `.gitignore` | Root `.gitignore` covers APM-installed skills, `apm_modules/` and `.apm-local/` | Installed files must never be committed by accident |
| Workspace `.ai/strikethroo/` on 4.1.1 | Workspace refreshed to 4.9.2; plans unchanged | Matches the pinned skills; skills check the workspace version |
| `scripts/validate-skills.js` fails locally after `apm install` | Validator skips `apm_modules/` and `.apm-local/` | Keep the hard-gate validator usable for maintainers |
| README tells maintainers to reinstall skills with "your skill installer" | README documents APM setup, manual upgrade, and not to use `strikethroo update` | Clear, repeatable steps for the new flow |

### Background

- Issue #54 thread: the repo owner wants planning artifacts committed; APM was suggested as the way to stop committing the skill code, and the owner agreed ("Middle ground sounds middling! So yes, let's do it!").
- `apm install` installs only skills. Strikethroo's `.claude-plugin/plugin.json` lists the seven `st-*` skills and no agents. With `skills: ["*"]`, APM deploys plain skill folders to `.agents/skills/` and copies them to `.claude/skills/`, rather than installing a native Claude plugin (which does not load in worktrees or `claude -p` runs).
- `npx strikethroo init` reuses the harness selection saved in `.ai/strikethroo/.init-metadata.json` (`codex`, `claude`). In 4.9.2 it writes only `.ai/strikethroo/` and records the workspace `.gitignore` in `managedFiles`. Without a TTY it exits non-zero if a tracked config file has local edits; `--force` or `--ignore` are the non-interactive routes.
- `strikethroo update` (and the update notice the skills print) runs `npx skills update st-*`. On an APM checkout this fails with "No installed skills found" after refreshing the workspace. The README must point maintainers to the APM upgrade steps instead.
- `init` rewrites the timestamp in `.init-metadata.json` on every run, so a routine local `init` produces a diff that maintainers should discard unless they are upgrading.
- `.ai/strikethroo/config/config.yaml` and `runtime/` are already ignored by the workspace's own `.gitignore`; `init` creates `config.yaml` locally.
- APM is installed via its own installer or run without installing through `uvx --from apm-cli apm install`.
- Pre-existing and out of scope: `lullabot-saas-security-review/meta.yml` lacks `discipline`, so `node scripts/validate-skills.js` already fails on `main` for that reason.

## Architectural Approach

```mermaid
flowchart LR
  A["apm.yml<br/>e0ipso/strikethroo@v4.9.2"] -->|"apm install"| B[".agents/skills/st-*<br/>.claude/skills/st-*<br/>apm_modules/, .apm-local/"]
  B -. "ignored by" .-> G["root .gitignore"]
  C["npx strikethroo@4.9.2 init"] --> D[".ai/strikethroo/<br/>config, templates, metadata"]
  D --> E[("committed")]
  F[".ai/strikethroo/plans/"] --> E
  A --> E
  L["apm.lock.yaml"] --> E
```

### APM manifest and lockfile

**Objective**: Declare Strikethroo as a development dependency with a single, reviewable version pin.

Add `apm.yml` at the repository root with Strikethroo under `devDependencies`, sourced from `e0ipso/strikethroo` at ref `v4.9.2`, with `skills: ["*"]` and targets `claude` and `codex` (matching the saved harness selection). A header comment states that the file is development tooling for maintainers and not part of the published bundle, and points to the README. A comment by the ref says it must match the version in `.ai/strikethroo/.init-metadata.json`, and why `skills: ["*"]` is used. Generate `apm.lock.yaml` with `apm install` and commit it so everyone resolves the same commit.

### Removing committed Strikethroo files

**Objective**: Take vendored tooling out of the repository, per issue #54.

Delete with git: every `.agents/skills/st-*` folder, `.agents/skills/LICENSE.strikethroo`, every `.claude/skills/st-*` symlink, `.claude/agents/plan-creator.md` and `.codex/agents/plan-creator.toml`. Nothing else under `.agents/`, `.claude/` or `.codex/` is tracked, so those directories disappear from the repository. The license file was only needed because the skill code was vendored; APM-installed copies carry their own `LICENSE`.

### Root `.gitignore`

**Objective**: Make sure APM's output is never committed.

Add a root `.gitignore` that ignores `.agents/skills/st-*`, `.claude/skills/st-*`, `apm_modules/` and `.apm-local/`, with a short comment that these come from `apm install` and pointing to the README. Use the `st-*` patterns rather than whole directories so non-Strikethroo files maintainers may keep in `.claude/` (for example local settings) are not affected by this change. Do not ignore the plan-creator paths: 4.9.2 no longer creates them, and the README tells maintainers they can delete old copies.

### Workspace refresh to 4.9.2

**Objective**: Bring the committed workspace in line with the pinned skills.

After `apm install`, run `npx strikethroo@4.9.2 init` from the repository root. It reuses the saved `codex`/`claude` selection, refreshes `config/` files whose templates changed since 4.1.1, updates the workspace `.gitignore` and `README.md` if they changed, and records version 4.9.2 in `.init-metadata.json`. Commit the resulting changes under `.ai/strikethroo/`. Plans under `.ai/strikethroo/plans/` must be unchanged. If `init` reports conflicts, stop and review them rather than forcing; no local edits to tracked config are expected.

### Validator

**Objective**: Keep `scripts/validate-skills.js` usable after `apm install`.

Add `apm_modules` and `.apm-local` to `SKIP_DIRS`. No other validator behavior changes.

### README

**Objective**: Give maintainers clear setup and upgrade steps for the new flow.

Rewrite the "Planning repository changes" section:

- What Strikethroo is used for here, that it is optional and not part of the published bundle, and which parts are committed (`.ai/strikethroo/`, including plans, plus `apm.yml` and `apm.lock.yaml`) versus installed locally and ignored (the skills).
- Setup: Node.js 22+, APM (or `uvx --from apm-cli apm install` with uv); run `apm install`; run `npx strikethroo@4.9.2 init` to create the local `config/config.yaml` and confirm the workspace, discarding the `.init-metadata.json` timestamp change; run `npx strikethroo validate`.
- Upgrade: change `ref` in `apm.yml`, run `apm install`, run `npx strikethroo@<same version> init`, commit `apm.yml`, `apm.lock.yaml` and `.ai/strikethroo/` together, and update the version in the setup steps.
- Do not use `strikethroo update` (or the command in the skills' update notice) on this repository; it expects skills installed by skills.sh and fails here.
- Existing clones: after pulling, run `apm install`; old `.claude/agents/plan-creator.md` and `.codex/agents/plan-creator.toml` copies left on disk can be deleted.

Keep the existing guidance on using `st-create-plan` and reviewing plans before `st-execute-blueprint`.

## Risk Considerations and Mitigation Strategies

<details>
<summary>Technical Risks</summary>

- **`init` reports conflicts during the 4.1.1 → 4.9.2 refresh**: template changes could collide with any local edits in tracked config files.
    - **Mitigation**: Run `init` interactively, review each reported diff, and prefer the template version unless a committed customization exists. Do not use `--force` blindly.
- **Gitignore patterns hide or miss files**: a too-broad pattern could ignore unrelated files; a too-narrow one could let APM output be committed.
    - **Mitigation**: After `apm install` on a fresh clone, `git status --short` must be empty; check `git check-ignore -v` for each installed path.
- **APM is pre-1.0 and changes quickly**: lockfile format or install layout may change between versions.
    - **Mitigation**: Record the APM version in the lockfile (APM does this), and document the `uvx --from apm-cli` route so the version used is explicit when needed.
</details>

<details>
<summary>Implementation Risks</summary>

- **Maintainers run `strikethroo update` because the skills' update notice suggests it**: the command fails on APM checkouts after partly refreshing the workspace.
    - **Mitigation**: README states the APM upgrade steps and explicitly warns against `strikethroo update`.
- **Existing clones lose the skills after pulling**: git deletes the committed copies.
    - **Mitigation**: Accepted (no backwards compatibility required). README tells existing clones to run `apm install`.
</details>

## Success Criteria

### Primary Success Criteria

1. `git ls-files` lists no files under `.agents/skills/`, `.claude/skills/st-*`, `.claude/agents/` or `.codex/`.
2. A fresh clone of the branch, after `apm install`, has all seven `st-*` skills in `.agents/skills/` and `.claude/skills/`, and `git status --short` is empty.
3. `apm.yml` pins `e0ipso/strikethroo` at `v4.9.2` and `apm.lock.yaml` resolves to the `v4.9.2` commit (`c49ecfbc4088dd059bf15bcb7e18f0ac91f4b887`).
4. `.ai/strikethroo/.init-metadata.json` records version `4.9.2`; existing plans are unchanged.
5. On that fresh clone, `npx strikethroo@4.9.2 init` exits 0 without a TTY and creates no agent files; `npx strikethroo validate` exits 0.
6. `node scripts/validate-skills.js` reports no errors for `apm_modules/` or `.apm-local/`.
7. The README's Strikethroo section documents setup, upgrade, and the `strikethroo update` warning as described above.

## Self Validation

1. In the scratchpad, `git clone --branch <branch>` this repository into a new directory. Run `git ls-files | grep -E '^(\.agents/|\.codex/|\.claude/agents/|\.claude/skills/st-)'` and confirm no output.
2. In the clone, run `uvx --from apm-cli apm install` (or `apm install`). List `.agents/skills/` and `.claude/skills/` and confirm the seven `st-*` entries exist in each. Run `git status --short` and confirm empty output; run `git check-ignore -v` on `apm_modules`, `.apm-local`, `.agents/skills/st-create-plan` and `.claude/skills/st-create-plan` and confirm each is matched by the root `.gitignore`.
3. Read `apm.lock.yaml` and confirm `resolved_ref: v4.9.2` and `resolved_commit: c49ecfbc4088dd059bf15bcb7e18f0ac91f4b887` for `e0ipso/strikethroo`.
4. In the clone, run `npx --yes strikethroo@4.9.2 init < /dev/null` and confirm exit 0, that no `.claude/agents/` or `.codex/agents/` files were created, and that `git status --short` shows at most the `.init-metadata.json` timestamp change. Then run `npx --yes strikethroo@4.9.2 validate` and confirm exit 0.
5. Read `.ai/strikethroo/.init-metadata.json` and confirm `"version": "4.9.2"`; run `git diff origin/main -- .ai/strikethroo/plans` and confirm no output.
6. Run `node scripts/validate-skills.js` in the clone and confirm no lines mention `apm_modules/` or `.apm-local/` (the pre-existing `lullabot-saas-security-review/meta.yml` error may remain).
7. In the clone, invoke the `st-create-plan` skill's `scripts/find-strikethroo-root.cjs` from `.claude/skills/st-create-plan/` and confirm it prints the clone's `.ai/strikethroo` path, showing the APM-installed skills work against the committed workspace.
8. Read the rewritten README section and check each item listed under "README" in the Architectural Approach is present, with the version `4.9.2` in the setup command.

## Documentation

- **README.md**: yes. The "Planning repository changes" section is rewritten as described in the Architectural Approach.
- **AGENTS.md / CLAUDE.md**: no update needed. They do not mention Strikethroo, `.agents/`, or the committed tooling directories.
- **`apm.yml`**: carries short comments explaining its purpose and the version-matching rule.

## Resource Requirements

### Development Skills

- Git, including deleting tracked symlinks and writing ignore patterns.
- Familiarity with APM manifests and Strikethroo's `init`/`validate` commands.
- Markdown documentation writing.

### Technical Infrastructure

- Node.js 22 or later (`npx strikethroo@4.9.2`).
- APM CLI, or `uv` to run `uvx --from apm-cli apm install`.
- Network access to github.com (APM fetches `e0ipso/strikethroo`) and npm.

## Integration Strategy

Work happens on branch `54--adopt-apm` off `main`. The open PRs #45, #50 and #53 may conflict with the deletions or `.gitignore`; they are rebased or adjusted on their own branches, outside this plan. Because every push to `main` triggers the prompt_library submodule bump, the change should land as one reviewed PR.

## Notes

- Out of scope: cleanup in #45, #50 and #53; Renovate configuration; backwards-compatibility shims; the pre-existing `lullabot-saas-security-review/meta.yml` validation error.
- Use a Conventional Commits PR title, for example `chore: install Strikethroo with APM instead of committing it`. No `User-Facing-Change:` trailer is needed because no published skill changes.

## Execution Blueprint

**Validation Gates:**
- Reference: `/config/hooks/POST_PHASE.md`

### Dependency Diagram

```mermaid
graph TD
    001["Task 001: Switch the Strikethroo install to APM"] --> 002["Task 002: Refresh the workspace to 4.9.2"]
    001 --> 003["Task 003: Rewrite the README's Strikethroo section"]
```

### ✅ Phase 1: Switch to APM
**Parallel Tasks:**
- ✔️ Task 001: Switch the Strikethroo install to APM

### ✅ Phase 2: Workspace and documentation
**Parallel Tasks:**
- ✔️ Task 002: Refresh the workspace to 4.9.2 (depends on: 001)
- ✔️ Task 003: Rewrite the README's Strikethroo section (depends on: 001)

### Post-phase Actions

### Execution Summary
- Total Phases: 2
- Total Tasks: 3

## Execution Summary

**Status**: ✅ Completed Successfully
**Completed Date**: 2026-12-01

### Results

Strikethroo is now an APM dev dependency instead of committed files. `apm.yml` pins `e0ipso/strikethroo` at `v4.9.2` and `apm.lock.yaml` resolves it to `c49ecfbc4088dd059bf15bcb7e18f0ac91f4b887`. The committed `st-*` skills, their Claude links, `LICENSE.strikethroo`, and both `plan-creator` agent files are removed, and a root `.gitignore` keeps everything in `.agents/skills/` and `.claude/skills/`, plus `apm_modules/`, out of commits. APM ignores `.apm-local/` with its own `.gitignore`. `npx strikethroo@4.9.2 init` refreshed `.ai/strikethroo/` (`CODE_REVIEW.md`, `POST_EXECUTION.md`, `anti-rationalization.md`, `.init-metadata.json`) with no changes to existing plans. `scripts/validate-skills.js` skips APM's folders, and the README's "Planning repository changes" section documents setup, upgrades, and the `strikethroo update` warning.

All Self Validation steps passed on a fresh clone of the branch: no Strikethroo files tracked; `apm install` installs the seven skills with a clean `git status`; `init` exits 0 without a TTY and creates no agent files; `validate` reports "No findings. Workspace is consistent."; the APM-installed `find-strikethroo-root.cjs` resolves the committed workspace.

**Code Review**: Skipped; Code review is disabled. Set code_review.enabled to true in config/config.yaml or select Enable code review in Customize to opt in.

### Noteworthy Events

- Review gate result, verbatim: `{"kind":"skipped","reason":"review-disabled","detail":"Code review is disabled. Set code_review.enabled to true in config/config.yaml or select Enable code review in Customize to opt in.","action":"continue","codeReview":"Skipped; Code review is disabled. Set code_review.enabled to true in config/config.yaml or select Enable code review in Customize to opt in."}`. No findings were produced, so none were acted on or ignored.
- The first `apm install` in the working checkout skipped seven untracked `LICENSE` files left in `.agents/skills/st-*/` by an earlier local install. They were moved aside and the install re-run.
- On a fresh clone, `apm install` (APM 0.39.3) also creates an empty `.vscode/` folder. git ignores it, but `validate-skills.js` reported it as a skill folder missing `SKILL.md`. Fixed during post-execution cleanup by adding `.vscode` to `SKIP_DIRS`.
- `node scripts/validate-skills.js` still fails on `lullabot-saas-security-review/meta.yml is missing discipline`. This is pre-existing on `main` and out of scope.
- The 4.9.2 refresh changed `CODE_REVIEW.md`: the review gate now runs only when `code_review.enabled: true` is set in the local, ignored `config/config.yaml`.
- After this summary was first written, the root `.gitignore` was widened from the `st-*` patterns in the Architectural Approach to all of `.agents/skills/` and `.claude/skills/`, matching how APM's docs treat deployed files as build output rebuilt from `apm.lock.yaml`. `.apm-local/` was dropped from it because APM ignores that folder with its own `.gitignore`, so the `git check-ignore` check for `.apm-local` in Self Validation step 2 no longer matches the root file.

### Necessary follow-ups

- Add the missing `discipline` to `lullabot-saas-security-review/meta.yml` so the validator passes on `main`.
- Open PRs #45, #50 and #53 still carry Strikethroo-related changes from issue #54; handle them on their own branches.
