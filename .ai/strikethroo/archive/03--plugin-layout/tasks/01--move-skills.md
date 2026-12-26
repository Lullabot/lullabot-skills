---
id: 1
group: "skill-move"
dependencies: []
status: "completed"
created: 2026-12-24
skills:
  - git
complexity_score: 3
---
# Move all 27 skills into skills/

## Objective
Relocate every top-level skill folder to `skills/<name>/` in one rename-only commit whose message carries the breaking-change notice and one changelog trailer per skill.

## Skills Required
`git`: renames, commit trailers, rename detection.

## Acceptance Criteria
- [x] `find skills -mindepth 2 -maxdepth 2 -name SKILL.md | wc -l` prints 27, and `find . -maxdepth 2 -name SKILL.md -not -path './.*'` prints nothing.
- [x] `git show --find-renames --name-status --format= HEAD` prints only `R100` lines.
- [x] `git log -1 --format=%B | grep -c '^User-Facing-Change\['` prints 27, and the message has a `BREAKING CHANGE:` footer.
- [x] No file content changed, and no other file is in the commit.

Use your internal Todo tool to track these and keep on track.

## Technical Requirements
A skill folder is a tracked top-level folder containing `SKILL.md`. Generate the trailers with a throwaway script from the list of moved folders. Don't commit that script.

## Input Dependencies
None.

## Output Artifacts
`skills/<name>/` for all 27 skills, and the move commit. Task 3 updates the tooling, which fails on the moved tree until then.

## Implementation Notes
<details>

1. List the folders from `git ls-files '*/SKILL.md'`, keeping paths with exactly two segments.
2. Create `skills/`, then `git mv <name> skills/<name>` for each. If ignored or untracked files stay behind in an old folder, report them. Don't delete them.
3. Write the commit message to a file in the scratchpad directory and use `git commit -F`. Subject: `feat(skills)!: move every skill into skills/`. Body: each skill now lives in `skills/<name>/` so plugins can sit next to them in `plugins/`, and the files themselves are unchanged.
4. Final paragraph. Git only parses trailers in the last paragraph, with no blank lines inside it:
   - `BREAKING CHANGE: cloning this repository into .claude/skills no longer installs the skills. Remove the clone and reinstall with "npx skills add Lullabot/lullabot-skills".` on one line;
   - 27 lines of `User-Facing-Change[<name>]: Moved to skills/<name>/ in the lullabot-skills repository. If you cloned the repository into .claude/skills, reinstall with "npx skills add Lullabot/lullabot-skills"`;
   - `Co-Authored-By: Claude Code <noreply@anthropic.com>`.
5. Commit only the renames. Don't push.

</details>
