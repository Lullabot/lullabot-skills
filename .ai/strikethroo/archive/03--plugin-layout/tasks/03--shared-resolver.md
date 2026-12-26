---
id: 3
group: "tooling"
dependencies: [1]
status: "completed"
created: 2026-12-24
skills:
  - nodejs
  - github-actions
complexity_score: 6
complexity_notes: "The resolver, layout checks and path updates have to land together for any required check to pass on the moved tree. The rules are fully specified, so splitting would only add a broken state."
---
# Add the shared skill resolver and layout validation

## Objective
Give every script one definition of where skills live, enforce the layout in the validator, and get the required CI checks working on the moved tree.

## Skills Required
`nodejs` for the scripts and `node:test` suites; `github-actions` for workflow paths.

## Acceptance Criteria
- [x] `npm run validate` reports 27 skills, and `npm run check:skills`, `npm run spellcheck` and `npm run format:check` exit 0.
- [x] `node --test scripts/tests/validation*.test.js` passes, with a fixture test for a valid plugin and marketplace, and coverage of each layout error below.
- [x] `node scripts/review-skill.js humanizer` and `node scripts/review-skill.js skills/humanizer` print the same report, and `bash scripts/sync-best-practices.sh` finds the rubric.
- [x] Every `python3 -m unittest` step in `skill-validation.yml` passes when run exactly as written, and the job names are unchanged.

Use your internal Todo tool to track these and keep on track.

## Technical Requirements
Files: `scripts/validate-skills.js`, `scripts/check-submissions.js`, `scripts/review-skill.js`, `scripts/sync-best-practices.sh`, `.github/workflows/skill-validation.yml`, `cspell.json`, `scripts/tests/validation*.test.js`. No new dependencies; manifests are parsed with `JSON.parse`.

## Input Dependencies
Task 1's moved tree. `npm ci` must have run in the worktree.

## Output Artifacts
Exports from `validate-skills.js` that task 4 uses: `listSkills(root)`, `skillOfPath(repoPath)` and `rubricPath(root)`.

## Implementation Notes
<details>

**Resolver** (in `validate-skills.js`, with comments that make it the source of truth for the layout)
- `listSkills(root = ROOT)` returns sorted `{ name, dir, plugin }` records for the folders in `skills/*/` and `plugins/*/skills/*/`. `dir` is repo-relative with forward slashes. `plugin` is the plugin's folder name or `null`. Folders without a `SKILL.md` are included, so the validator still reports them. Hidden folders and symlinks aren't.
- `skillOfPath(repoPath)` is pure string logic. It returns the same record for any path inside a skill folder, or `null`. A path to the folder itself, or to a hidden folder, gives `null`.
- `rubricPath(root = ROOT)` returns the repo-relative path of `references/skill-best-practices.md` inside wherever `reviewing-skills` lives. This is the only place the rubric's path is defined.
- These replace `listSkillDirs`. `llm-review.js` and `pr-review-report.js` import `SKIP_DIRS` until task 4 removes it, so leave that export in place.

**Layout checks** (in `validateAll`, each message telling a contributor what to do)
- A top-level folder containing `SKILL.md`: name both `skills/<name>/` and `plugins/<plugin>/skills/<name>/`.
- A skill name used in more than one folder: name both folders.
- Each folder in `plugins/`: `.claude-plugin/plugin.json` exists and is a JSON object; `name` equals the folder and is kebab-case; `description` is a nonempty single-line string; no `version`; at least one skill in `skills/`; no top-level `bin/` folder.
- If any plugin exists, the root `.claude-plugin/marketplace.json` must exist and be a JSON object with nonempty `name` and `owner.name` and a `plugins` array. Each plugin folder has exactly one entry, with matching `name` and `source` equal to `./plugins/<plugin>`. Each entry's source must exist. An entry `description`, if present, equals the plugin's.
- Malformed manifests produce errors, never a crash. Report every problem in one run.

**Other scripts**
- `checkSkill(dir, root)` and `reviewSkill(dir, root)` take the repo-relative skill folder. The skill name is its basename, which is what results show and what `SECTION_EXEMPTIONS` is keyed by.
- `resolveTargets` in `review-skill.js` accepts a skill name or a folder path, with or without a trailing slash, and returns folders without duplicates. An unknown name still gives the existing "SKILL.md not found" finding.
- `sync-best-practices.sh` gets the path from `rubricPath()` through `node -p`, and still exits 0 with a clear message if that fails.
- `cspell.json`: `**/reviewing-skills/references/skill-best-practices.md`.
- `skill-validation.yml`: prefix the five companion test paths with `skills/`.

**Tests.** Move root-level fixtures to `skills/`. Use a table of layout errors rather than a test each. **Test philosophy: write a few tests, mostly integration.** Test custom logic, critical workflows, edge cases and integration points. Don't test third-party code, trivial getters or static configuration. Combine related scenarios.

`llm-review.test.js` and `pr-review-report.test.js` belong to task 4 and may fail until then. Don't commit; the orchestrator commits the phase.

</details>
