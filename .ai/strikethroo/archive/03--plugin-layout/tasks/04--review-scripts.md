---
id: 4
group: "tooling"
dependencies: [3]
status: "completed"
created: 2026-12-24
skills:
  - nodejs
complexity_score: 5
---
# Use the resolver in the AI review and PR report

## Objective
Make `llm-review.js` and `pr-review-report.js` identify skills through the shared resolver, so advisory reviews work for skills in `skills/` and in plugins.

## Skills Required
`nodejs`: the review scripts and their `node:test` suites.

## Acceptance Criteria
- [x] `npm test` and `npm run format:check` exit 0.
- [x] Tests cover both `skills/` and `plugins/` paths through the AI review material, finding validation, the rendered comment, the PR snapshot and the quick checks.
- [x] A search of `scripts/*.js` and `scripts/*.sh` for first-segment splits, `length === 2` / `length !== 2` path checks, `SKIP_DIRS` and `reviewing-skills/references` finds only `rubricPath`'s definition and matches unrelated to skill identity.
- [x] Existing safety limits are unchanged: bounded fetches, omitted symlinks, redaction, and no execution of submitted content.

Use your internal Todo tool to track these and keep on track.

## Technical Requirements
Files: `scripts/llm-review.js`, `scripts/pr-review-report.js`, `scripts/tests/llm-review.test.js`, `scripts/tests/pr-review-report.test.js`, and removal of `SKIP_DIRS` from `scripts/validate-skills.js`.

## Input Dependencies
Task 3's `skillOfPath`, `rubricPath`, and `reviewSkill(dir, root)`.

## Output Artifacts
Both review scripts working on the new layout.

## Implementation Notes
<details>

- `publicPath(value)` in both files becomes "a valid path that `skillOfPath` maps to a skill".
- A definition is a path equal to `<dir>/SKILL.md` for the skill it maps to. A nested `skills/a/examples/SKILL.md` is a companion.
- Identify skills by folder (`dir`) internally, so a duplicate name in a bad PR can't merge two skills. Use skill names in output: the model's `relatedSkills`, headings and the "couldn't check" text.
- `trustedInstructions()` reads the rubric at `path.join(ROOT, rubricPath())`: the trusted checkout, never the submitted snapshot. The rubric link in the PR comment uses `rubricPath()` too.
- `locationText` shows paths relative to the skill folder, as today.
- In `mechanicalReview`, pass `reviewSkill` the skill's folder inside the temporary root.
- A deleted or moved-away skill folder has nothing to check, as today.
- Remove `SKIP_DIRS` from `validate-skills.js` once unused.
- Move test fixtures to `skills/…` and use a plugin path in the main scenarios rather than duplicating whole tests. **Test philosophy: write a few tests, mostly integration.** Test custom logic, critical workflows, edge cases and integration points. Don't test third-party code, trivial getters or static configuration. Combine related scenarios.
- Don't make live API calls. Don't commit; the orchestrator commits the phase.

</details>
