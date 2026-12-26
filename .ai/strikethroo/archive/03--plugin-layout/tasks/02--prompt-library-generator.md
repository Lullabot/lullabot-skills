---
id: 2
group: "prompt-library"
dependencies: []
status: "completed"
created: 2026-12-24
skills:
  - nodejs
  - git
complexity_score: 5
---
# Teach the prompt_library generator every skill layout

## Objective
Make prompt_library's skill page generator find skills at the submodule root, in `skills/` and in `plugins/*/skills/`, and keep each skill's changelog history across moves, with no change to today's output.

## Skills Required
`nodejs` for the generator and its `node:test` suite; `git` for pathspecs and fixture history.

## Acceptance Criteria
- [x] The generator's tests pass, including new ones for each layout, history across a rename, and the duplicate-name failure.
- [x] With `_skills-vendor` at its recorded commit, `npm run generate-skills` writes byte-identical files before and after the change.
- [x] With `_skills-vendor` at the moved tree, the generated file list matches the one from lullabot-skills `origin/main`, and `adr-review` keeps its pre-move changelog entries.
- [x] `CLAUDE.md` describes discovery across layouts and history across moves, and no longer says to clone into `.claude/skills`.
- [x] The work is committed on a local branch, with the submodule pointer unchanged and nothing pushed.

Use your internal Todo tool to track these and keep on track.

## Technical Requirements
Repository: `/home/m4olivei.guest/github.com/Lullabot/prompt_library` (cloned, clean, on `main`, submodule initialised). Files: `scripts/generate-skill-pages.js`, `scripts/generate-skill-pages.test.js`, `CLAUDE.md`. No new dependencies. Match the existing style; this repository doesn't use Prettier.

## Input Dependencies
None for the change. The moved-tree check needs task 1's commit, so the orchestrator runs that criterion after phase 1's tasks finish.

## Output Artifacts
A branch `65--skills-plugin-layout` in prompt_library, ready for the user to push and open as a pull request.

## Implementation Notes
<details>

- **Discovery.** Add one function that returns skill folders relative to the vendor directory, sorted by skill name: `<name>` (non-hidden top-level folder with a `SKILL.md`, as today), `skills/<name>` and `plugins/<plugin>/skills/<name>`. If a name appears more than once, throw `GenerateSkillsError` naming both folders. Keep the existing "No skills found" failure.
- **Reading.** `readSkill` takes the discovered relative folder, and the skill name is its basename. Output paths don't change: `<discipline>/skills/<name>.md` and the resource folder. Pages don't show plugin membership.
- **History.** Both `git log` calls in `gitMetaForSkill` use the pathspecs `<name>/`, `skills/<name>/` and `:(glob)plugins/*/skills/<name>/**`. Pass arguments as an array, never through a shell. Trailer parsing doesn't change.
- **Tests.** Extend `makeFixture` and `makeGitFixture`. `vendorAvailable()` looks for a skill at the root, so make it work in either layout. Cover a fixture with one skill in each location; a commit at `<name>/` with a trailer followed by a rename commit with a scoped trailer, where both entries must appear; a later move into a plugin; and a duplicate name.
- **Test philosophy: write a few tests, mostly integration.** Test custom logic, critical workflows, edge cases and integration points. Don't test third-party code, trivial getters or static configuration. Combine related scenarios.
- **Out of scope.** Leave `_includes/skills-bundle-banner.njk` alone. It advertises the clone install, and the orchestrator is raising that with the user.
- **Commit.** Conventional Commits, for example `feat(skills): find skills in skills/ and plugins/ folders`, ending with `Co-Authored-By: Claude Code <noreply@anthropic.com>`. The submodule must be at its recorded commit when you commit. Generated pages are gitignored.

</details>
