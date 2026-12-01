---
id: 1
group: "apm-install"
dependencies: []
status: "completed"
created: 2026-12-01
skills:
  - git
  - yaml
complexity_score: 4
complexity_notes: "Several files, but each change is mechanical. Kept as one task because deleting the committed skills and installing them with APM must happen together, or the st-* skills disappear from the working tree mid-execution."
execution_profile: "docs-and-config"
---
# Switch the Strikethroo install to APM

## Objective
Stop committing Strikethroo's skills and agents. Declare Strikethroo v4.9.2 as an APM dev dependency, ignore what APM installs, install it locally, and make `scripts/validate-skills.js` skip APM's folders.

## Skills Required
- `git`: remove tracked files and symlinks, write ignore patterns.
- `yaml`: write `apm.yml`.

## Acceptance Criteria
- [ ] `git ls-files | grep -E '^(\.agents/|\.codex/|\.claude/agents/|\.claude/skills/st-)'` prints nothing.
- [ ] `apm.yml` exists at the repo root and pins `e0ipso/strikethroo` at ref `v4.9.2` under `devDependencies` with `skills: ["*"]` and targets `claude` and `codex`.
- [ ] `apm.lock.yaml` exists and contains `resolved_ref: v4.9.2` and `resolved_commit: c49ecfbc4088dd059bf15bcb7e18f0ac91f4b887`.
- [ ] After `uvx --from apm-cli apm install`, `.agents/skills/` and `.claude/skills/` each contain the seven `st-*` entries, and `git status --short` lists none of them and nothing under `apm_modules/` or `.apm-local/`.
- [ ] `git check-ignore -v apm_modules .apm-local .agents/skills/st-create-plan .claude/skills/st-create-plan` matches each path against the root `.gitignore`.
- [ ] `node scripts/validate-skills.js` prints no line mentioning `apm_modules/` or `.apm-local/` (a pre-existing `lullabot-saas-security-review/meta.yml` error may remain).
- [ ] No `.claude/agents/` or `.codex/agents/` files exist on disk afterwards.

Use your internal Todo tool to track these and keep on track.

## Technical Requirements
- APM CLI run as `uvx --from apm-cli apm install` (APM 0.39.x is available).
- Strikethroo tag `v4.9.2` resolves to commit `c49ecfbc4088dd059bf15bcb7e18f0ac91f4b887`.
- The seven skills: `st-code-review`, `st-create-plan`, `st-execute-blueprint`, `st-execute-task`, `st-full-workflow`, `st-generate-tasks`, `st-refine-plan`.

## Input Dependencies
None.

## Output Artifacts
- `apm.yml`, `apm.lock.yaml`, root `.gitignore`.
- Updated `scripts/validate-skills.js`.
- Deletions of the committed Strikethroo skills, links, license, and plan-creator agents.
- Locally installed (ignored) `st-*` skills at v4.9.2, which later tasks and the blueprint run rely on.

## Implementation Notes
<details>

Run everything from the repository root.

1. **Remove the committed files with git** (this also removes them from disk):
   - `git rm -r -q .agents/skills/st-* .agents/skills/LICENSE.strikethroo`
   - `git rm -q .claude/skills/st-*` (these are symlinks)
   - `git rm -q .claude/agents/plan-creator.md .codex/agents/plan-creator.toml`
   - Do not touch other untracked or ignored files in `.agents/skills/` or `.claude/skills/` (for example `self-review-*`); they belong to the developer's machine.
   - Immediately continue with steps 2-4 so the st-* skills are reinstalled; the blueprint runner uses them.

2. **Write `apm.yml`** at the repo root:
   ```yaml
   # Development tooling for maintainers of this repository, installed with APM
   # (https://github.com/microsoft/apm). Nothing here is part of the published
   # skill bundle; see the "Planning repository changes" section of README.md.
   name: lullabot-skills
   version: 0.0.0
   description: Development tooling for the Lullabot skills bundle
   targets:
     - claude
     - codex
   devDependencies:
     apm:
       # Keep this ref on the same release as `.ai/strikethroo/.init-metadata.json`.
       # `skills: ["*"]` installs the skills as plain folders instead of a native
       # Claude plugin, which doesn't load in worktrees or `claude -p` runs.
       - git: e0ipso/strikethroo
         ref: v4.9.2
         skills: ["*"]
   ```

3. **Write the root `.gitignore`**:
   ```
   # Strikethroo skills, installed locally by `apm install`. See README.md.
   .agents/skills/st-*
   .claude/skills/st-*

   # APM's dependency checkouts and local install state
   apm_modules/
   .apm-local/
   ```
   APM may append its own `apm_modules/` entry on install; if it does, remove the duplicate so each pattern appears once.

4. **Install**: `uvx --from apm-cli apm install`. Then confirm the lockfile fields above. If the install fails because of network or auth, stop and report the error output; do not hand-copy skill files.

5. **Validator**: in `scripts/validate-skills.js`, add `'.apm-local'` and `'apm_modules'` to `SKIP_DIRS`. Format the set one entry per line, sorted as: `.git`, `.github`, `.agents`, `.ai`, `.apm-local`, `.claude`, `.codex`, `apm_modules`, `scripts`. No other changes.

6. Run every acceptance-criteria command and record its output.

7. Clean up `.git/info/exclude`: remove the block headed `# Local APM leftovers (until the root .gitignore from plan 02 lands)` and its three lines, since the root `.gitignore` now covers them. This file is local and never committed.

Do not commit; the blueprint runner handles commits.
</details>
