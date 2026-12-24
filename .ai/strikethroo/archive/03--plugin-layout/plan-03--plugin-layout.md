---
id: 3
summary: "Move every skill into skills/ and define the plugins/<plugin>/skills/ layout that the plugin, release and marketplace issues build on"
created: 2026-12-18
---

# Plan: Plugin Layout

## Original Work Order

> Lets look at https://github.com/Lullabot/lullabot-skills/issue/65 . Lets put together a plan for a plugin layout first, which this issue and other issues on the repo (read them to have them in mind for context) will need. Consider how other popular projects structure skills and plugins in the same repo. Also consider how tools like Microsoft APM and Vercel's skills CLI (https://www.npmjs.com/package/skills) expect to find skills and plugins in a repo layout for install. We do not necessarily have to keep the current layout that we have where skills occupy a root level folder, but if we change the layout, we need to consider backwards compatibility for this repo, as well as the integration with prompt_library (https://github.com/Lullabot/prompt_library). When it comes time to write the plan, create a new branch in a new git worktree, follow branch naming from https://architecture.lullabot.com/adr/20220920-git-branch-naming/ , and follow conventional commits for commit authoring.

## Plan Clarifications

| Question | Answer |
| --- | --- |
| Which layout: self-contained plugin folders (`plugins/<plugin>/skills/<skill>/`), or flat skills grouped only in `marketplace.json` (`source: "./"`, `strict: false`, `skills` arrays)? | Self-contained plugin folders. Each skill lives in exactly one place. |
| Where do the 27 existing top-level skills go? | Into `skills/<name>/`, which holds skills that aren't in a plugin. Plugin issues (#65, #66, #67) later move skills from `skills/` into `plugins/<plugin>/skills/`. |
| What backwards compatibility do existing `git clone … .claude/skills` installs get? | None. A clean break: no symlinks or legacy branch. Docs replace the clone instructions and carry a migration note. |
| How is the prompt_library change delivered? | The user is providing a fine-grained PAT that covers both repositories. prompt_library is worked on in the VM at `~/github.com/Lullabot/prompt_library`, and its change merges and deploys before the move merges here. Page URLs and content stay the same, and pages don't show plugin information. |
| How much plugin scaffolding does this plan commit? | Conventions and tooling only, tested with synthetic fixtures. No `plugins/` entries and no `marketplace.json` yet. #65 adds the first plugin and creates `marketplace.json`. |
| Defaults approved with the scope | Marketplace name `lullabot-skills`, owner Lullabot. Plugin names are kebab-case. Plugin manifests have no `version` until #63. Only `.claude-plugin/` manifests, with no Cursor or Codex-specific files. The move commit has one scoped `User-Facing-Change[<skill>]:` trailer per skill. Branch `65--plugin-layout` in a new worktree. The plan is committed and not pushed. |
| How should the plan account for internal-only skills and plugins that can't be public? | As a future step only. A private repository with the same layout and processes (CI, releases) would hold them, along with the private marketplace that organization sync needs. This plan's scope doesn't change; see Integration Strategy. *(Source: user, 2026-12-24)* |
| Does leaving `version` out of plugin manifests make every merge reach users? | No. Claude Code uses the commit SHA as the version, so each merge is a new version for people who added this repository's marketplace, and they get it when they update or through auto-update if they turned it on. How merges reach the team marketplace is #64's work. *(Source: user, 2026-12-24)* |
| Should the validator reject a plugin with a top-level `bin/` folder? | Yes, because organization sync rejects such plugins. No folder in the repository is named `bin/` today. *(Source: user, 2026-12-24)* |
| Should the plan say that skills in `skills/` aren't in any marketplace? | Yes. Marketplaces list plugins, so a skill reaches the team marketplace only once it's in a plugin. Which plugin is #56's decision. *(Source: user, 2026-12-24)* |
| Does this plan also create the Drupal dev plugin? | No. Scope stays at conventions and tooling; #65 creates the first plugin. *(Source: user, 2026-12-24)* |
| Rebase onto `main` before implementation? | Yes. Rebased on 2026-12-24 onto `d237732`. The plan now includes the Prettier check on `scripts/` and open PR #86. *(Source: user, 2026-12-24)* |

## Executive Summary

Issues #56 and #63–#68 group Lullabot's skills into plugins (Drupal dev, Onboarding, Sales), publish them through a team marketplace, and produce per-plugin changelogs with release-please. All of that needs a repository layout where a plugin is a folder. Today every skill is a top-level folder next to `scripts/`, `.github/` and tooling. This plan sets the target layout:

- Standalone skills live in `skills/<name>/`.
- Plugin skills live in `plugins/<plugin>/skills/<name>/`, next to a `.claude-plugin/plugin.json`.
- A root `.claude-plugin/marketplace.json` lists each plugin by its `./plugins/<plugin>` folder.

The plan moves all 27 existing skills into `skills/` and teaches this repo's validators, review scripts, CI, and the prompt_library site generator to find skills in both places.

Research picked the layout. This is the one shape that Vercel's `skills` CLI, Claude Code, OpenAI Codex, GitHub Copilot CLI and Microsoft APM all install from. trailofbits/skills, wshobson/agents, openai/plugins and anthropics/claude-plugins-official use it too. The alternative keeps skills flat and defines plugins only as `skills` arrays in `marketplace.json`, as anthropics/skills does. It was rejected for two reasons: APM discards those arrays, and release-please can't tell which plugin a commit belongs to, which would block #63.

The move is a deliberate breaking change for people who cloned this repo into `.claude/skills`. After it, Claude Code finds no `SKILL.md` one level down, so the next `git pull` leaves those users with no skills. The user chose a clean break with notice over shims. The other consumer, prompt_library, only scans top-level folders and derives each skill's changelog from `git log -- <name>/`. It is changed first to read every layout and keep pre-move history, so the site keeps building and its URLs and changelogs stay the same.

Two things stay outside this plan. Skills in `skills/` aren't in any marketplace until a plugin includes them, which is #56's grouping decision. Internal-only skills will eventually need a private repository with this same layout; see Integration Strategy.

## Context

### Current State vs Target State

| Current State | Target State | Why? |
| --- | --- | --- |
| 27 skills as top-level folders (`<name>/SKILL.md`) | Standalone skills in `skills/<name>/`; plugin skills in `plugins/<plugin>/skills/<name>/` | A plugin must be a folder for Claude Code, Codex, Copilot CLI, APM and release-please (#63) to treat it as a unit; a tidy root separates skills from tooling |
| No plugin conventions | Documented conventions for `plugins/<plugin>/.claude-plugin/plugin.json`, the root `.claude-plugin/marketplace.json`, naming, and one location per skill | #65–#68 and #63–#64 build on one agreed shape instead of each inventing one |
| `scripts/validate-skills.js` treats every top-level folder not in `SKIP_DIRS` as a skill | One shared resolver finds skills in `skills/` and `plugins/*/skills/`; root-level skill folders are rejected with guidance | Discovery must match the new layout, and new PRs must not reintroduce root-level skills |
| No checks for repo-wide unique skill names or plugin manifests | Validator enforces unique skill names, name = folder, plugin manifest fields, and marketplace ↔ `plugins/` consistency when they exist | `npx skills` and Copilot CLI keep only the first skill with a given name; prompt_library writes pages by skill name |
| `llm-review.js` and `pr-review-report.js` assume a skill is the first path segment (`<name>/SKILL.md`) | Both use the shared resolver for skill identity | Advisory review must still know which skill a changed file belongs to |
| CI unit test paths, the cspell ignore path and the review rubric path are hard-coded at the root | Paths point at the skills' new locations, and the rubric path is resolved in one place | The move would otherwise break `Skill tests`, spelling and advisory review |
| README/AGENTS.md install: `git clone … .claude/skills` | Install via `npx skills add`, APM subpath, or (once #65 ships) `/plugin marketplace add`; migration note for direct-clone users | The clone install can't work with nested skills |
| prompt_library generator scans `_skills-vendor/<name>/SKILL.md` and runs `git log -- <name>/` | Generator finds skills at the root, in `skills/` and in `plugins/*/skills/`, and its git history query covers every location a skill has lived | Keeps the site building and keeps each skill's changelog and "last updated" history across moves |

### Background

**Related issues.** #56 is the marketplace umbrella. #65, #66 and #67 create the Drupal dev, Onboarding and Sales plugins; each one's skill list is "to be confirmed". #68 assigns plugins by role. #64 publishes a marketplace that syncs on merge. #63 sets up release-please with one package per plugin and says it "depends on the plugin layout from the plugin issues". This plan creates none of those plugins and sets up neither release-please nor marketplace sync.

**How the tools find skills.** Findings from source code and docs, read 2026-12-18:

- **Vercel `skills` CLI v1.11.0** (`src/skills/discovery.ts`, `src/skills/plugin-manifest.ts`):
  - Searches the repo root one level deep, then `skills/` (and `.curated`/`.experimental`/`.system`) up to three levels, then about 50 agent folders such as `.claude/skills`.
  - Reads only the **root** `.claude-plugin/marketplace.json` and `plugin.json`. For each entry whose `source` is a string starting with `./`, it searches `<source>/skills/`. Without a root `marketplace.json`, it finds `plugins/*/skills/*` only through a fallback full search that doesn't run when other skills are found.
  - When two skills share a `name`, the first one found wins.
  - `skills update` treats a skill whose locked path vanished as moved when exactly one skill of that name exists elsewhere.
- **Microsoft APM 0.39.3** (`models/format_detection.py`, `marketplace/models.py`; 1.0.0 was released 2026-12-18):
  - Classifies a dependency by its root folder. The root `apm.yml` declares `devDependencies`, so `apm install Lullabot/lullabot-skills` deploys nothing, today and after this change.
  - Subpath installs work: `Lullabot/lullabot-skills/skills/<name>` is a plain skill, and `Lullabot/lullabot-skills/plugins/<p>` is a Claude plugin.
  - Supports `apm marketplace add` with `.claude-plugin/marketplace.json`, but drops entry-level `skills` and `strict` fields.
  - Rejects plugin skill paths that leave the plugin folder.
  - Version ranges match tags such as `<plugin>-v1.2.0`, which is release-please's format.
- **Claude Code** (plugins and plugin-marketplaces docs):
  - A relative `source` must start with `./`, and `..` is rejected.
  - Installed plugins are copied into a cache, and files outside the plugin folder aren't copied.
  - With no `version`, Claude Code uses the commit SHA as the version. For people who added this repository's marketplace, each merge is a new version. They get it when they update the plugin, or through auto-update if they turned it on (it's off by default for marketplaces people add themselves). How merges reach the team marketplace is #64's work.
- **Codex and Copilot CLI** both read `.claude-plugin/marketplace.json`; Codex calls it "legacy-compatible". **Cursor** needs its own `.cursor-plugin/` files, which are out of scope.

**What popular repos do.** Six of the surveyed multi-plugin repos use `plugins/<p>/skills/<s>/` with a plugin manifest per plugin and a root marketplace file pointing at `./plugins/<p>`. Most use `.claude-plugin/`; openai/plugins and microsoft/hve-core use their own agents' marketplace files. The six are trailofbits/skills, wshobson/agents, openai/plugins, anthropics/claude-plugins-official, microsoft/hve-core and bdfinst/agentic-dev-team. bdfinst/agentic-dev-team runs release-please per plugin, with tags like `dev-team-v16.2.0`. Only github/awesome-copilot puts one skill in several plugins, by copying skills at build time onto a separate branch. Repos with standalone skills (anthropics/skills, vercel-labs/agent-skills) use `skills/<name>/`.

**prompt_library integration.**
- `Lullabot/prompt_library` vendors this repo as the `_skills-vendor` submodule. Every push to `main` here fires `notify-prompt-library.yml`, which makes prompt_library's `bump-skills.yml` bump the submodule and `deploy.yml` rebuild the site, with full history (`fetch-depth: 0`).
- `scripts/generate-skill-pages.js` keeps a folder only if it is top-level, not hidden, and has a `SKILL.md`. It fails the build when it finds none, and it derives `lastUpdated` and the changelog from `git log -- <name>/` plus `User-Facing-Change` trailers.
- Pages are written to `<discipline>/skills/<name>.md`, so URLs depend only on discipline and skill name, not on the source path.

**Constraints and context.**
- PRs are squash-merged, so `User-Facing-Change` trailers reach prompt_library only if they survive in the squash commit message.
- Open PRs #70 (adds `adr-setup` and `adr-suggestions` at the root), #73, #77 and #86 (change `drupal-demo-recorder`) will need rebasing after the move.
- Prettier checks `scripts/` in the `Skill tests` job (`npm run format:check`). `.prettierignore` ignores everything else at the root, which includes `skills/` and `plugins/`.
- `.claude/skills/` and `.agents/skills/` in this repo hold locally installed Strikethroo tooling and are gitignored. They are not part of the public layout.

**Organization sync and internal skills (future work, not in this plan).**
- **What organization sync is.** It's a claude.ai feature ([docs](https://claude.com/docs/plugins/org-sync)), and it's what #64 means by "the Claude admin panel". On Team and Enterprise plans, an Owner connects a repository that has a `.claude-plugin/marketplace.json`. Members then get its plugins in claude.ai, Cowork and Claude Code.
- **Its rules.**
  - The marketplace repository must be private or internal, and Lullabot/lullabot-skills is public.
  - It re-syncs only on pushes to that repository's default branch, or when someone re-syncs by hand.
  - It rejects any plugin with a top-level `bin/` folder.
  - It accepts plugin sources that are `./` paths, `github`, `url` or `git-subdir`, including sources in public repositories.
- **The expected next step** is a private repository with this same layout and processes (CI, releases). It would hold purely internal skills and plugins, which AGENTS.md keeps out of this public repository, and the private marketplace. That marketplace can list its own plugins (`./plugins/<p>`) and this repository's public plugins (`git-subdir` with `path: plugins/<p>`). Integration Strategy lists what that repository has to handle.
- **Marketplaces distribute plugins, not skills.** A skill in `skills/` reaches people only through `npx skills`, APM subpath installs and prompt_library. An Owner can upload a single skill to claude.ai by hand, but it doesn't sync from a repository.

## Architectural Approach

The work has six parts:

1. Define the layout and its conventions.
2. Give this repo's tooling one shared idea of where skills live.
3. Update CI and configuration paths.
4. Move the skills.
5. Update prompt_library ahead of the move.
6. Update docs and give the notice.

```mermaid
flowchart TD
  subgraph PL["Lullabot/prompt_library (lands first)"]
    GEN["generate-skill-pages.js<br/>discovers root, skills/, plugins/*/skills/<br/>git log over all past locations"]
  end
  subgraph LS["Lullabot/lullabot-skills (branch 65--plugin-layout)"]
    CONV["Layout conventions<br/>skills/&lt;name&gt;/ · plugins/&lt;p&gt;/skills/&lt;name&gt;/<br/>plugin.json · marketplace.json (added by #65)"]
    RES["Shared skill resolver<br/>validate-skills.js"]
    TOOLS["check-submissions · review-skill<br/>llm-review · pr-review-report"]
    CI["skill-validation.yml paths<br/>cspell · rubric path"]
    MOVE["git mv 27 skills → skills/<br/>scoped User-Facing-Change trailers"]
    DOCS["README · AGENTS.md · CONTRIBUTING<br/>new install commands + migration note"]
  end
  CONV --> RES --> TOOLS
  RES --> CI
  MOVE --> DOCS
  GEN -. "merged and deployed before" .-> MOVE
  MOVE -->|"push to main → bump → deploy"| GEN
  CONV -. "used by" .-> FUT["#65–#67 plugins · #63 release-please · #64 marketplace"]
```

### Layout and Conventions

**Objective**: One documented shape that every install tool reads and that later plugin, release and marketplace work can follow without re-deciding.

The repository root holds tooling and two content folders.

```text
skills/                         # standalone skills, not in any plugin
  <skill>/SKILL.md, meta.yml, companions
plugins/                        # created by the first plugin (#65)
  <plugin>/
    .claude-plugin/plugin.json
    skills/
      <skill>/SKILL.md, meta.yml, companions
.claude-plugin/marketplace.json # created by the first plugin (#65)
```

- **One location per skill.** A skill lives either in `skills/<name>/` or in exactly one `plugins/<plugin>/skills/<name>/`. Skill names are unique across the whole repository, and each must equal its folder name. Sharing a skill between plugins needs a separate decision, such as copying at build time.
- **Unchanged skill contents.** `SKILL.md` and `meta.yml` rules stay as they are: single-line `name` and `description`, the required sections, and the prompt_library metadata fields. Companions are still referenced relative to the skill folder.
- **`skills/` isn't in any marketplace.** Marketplaces list plugins, so a skill in `skills/` reaches the team marketplace only after it moves into a plugin. Which plugin is #56's decision.
- **No escapes.** No symlinks and no `..` paths in skill folders or manifests. Claude Code, APM and the Agent Plugins spec reject paths that leave a plugin's folder.
- **Plugin manifest.** `plugins/<plugin>/.claude-plugin/plugin.json` has:
  - a kebab-case `name` equal to the folder name, and a single-line `description`;
  - no `version` until #63 decides release versioning. Claude Code then uses the commit SHA, so people who added this repository's marketplace get each merge as a new version when they update;
  - no top-level `bin/` folder, because organization sync rejects such plugins. Executables go in a skill's `scripts/` folder;
  - no custom component paths, so skills are found in the default `skills/` folder.

  This plan only covers skills inside plugins. Commands, agents, hooks and MCP servers need their own decision.
- **Marketplace manifest.** The root `.claude-plugin/marketplace.json` has:
  - `name: lullabot-skills`, so users install `<plugin>@lullabot-skills`;
  - `owner.name: Lullabot`;
  - one entry per plugin, with `name` equal to the folder name and `source` equal to `./plugins/<plugin>`, written with the `./` prefix because `npx skills` skips other forms;
  - optionally a `description`, which must match the plugin's.

  Entries don't use `strict: false`, `metadata.pluginRoot` or entry-level `skills` arrays, because APM ignores them and the self-contained layout doesn't need them. `.claude-plugin/` is the only manifest family: Claude Code, Codex, Copilot CLI, `npx skills` and APM all read it.
- **Moving a skill** between `skills/` and a plugin, or between plugins, is a rename. Under AGENTS.md it needs a `User-Facing-Change[<skill>]:` trailer.

### Shared Skill Discovery in Repository Tooling

**Objective**: Every script agrees on what a skill is and where it lives, so the layout is enforced in one place.

`scripts/validate-skills.js` replaces "every top-level folder not in `SKIP_DIRS`" with a shared resolver that the other scripts import:

- **Listing.** It lists skill records (name, repo-relative folder, plugin or none) from `skills/*/` and `plugins/*/skills/*/`.
- **Path mapping.** It maps any repo-relative path to the skill folder it belongs to, or to nothing.
- **Validation.** The validator applies the existing per-skill checks to every record, plus these layout checks:
  - **Root-level skills:** any top-level folder containing a `SKILL.md` is an error that names the two allowed locations. This catches new PRs written against the old layout.
  - **Uniqueness:** skill names are unique across `skills/` and every plugin, and each name equals its folder.
  - **Plugins** (if `plugins/` exists): each plugin folder has a valid `.claude-plugin/plugin.json` (name = folder, kebab-case, single-line description, no `version`), a `skills/` folder with at least one skill, and no top-level `bin/` folder.
  - **Marketplace:** if any plugin exists, the root `marketplace.json` must exist. Its `name` and `owner.name` must be present. Each plugin folder needs exactly one entry whose name and `./plugins/<plugin>` source match. Each entry's source must exist, and any entry `description` must match the plugin's. Manifests are parsed with Node's built-in JSON support, so there's no new dependency.
- **Other scripts.**
  - `check-submissions.js` and `review-skill.js` use the resolver. `review-skill.js` accepts a skill name or a skill folder path.
  - `llm-review.js` and `pr-review-report.js` stop treating the first path segment as the skill name: definitions are the resolver's `SKILL.md` paths, and changed files map to skills through the resolver. Their existing safety limits stay as they are: bounded fetches, omitted symlinks, and never executing submitted content.
  - The `nano-banana-prompt` section exemption stays keyed by skill name.
- **Rubric path.** The `reviewing-skills` rubric path (`references/skill-best-practices.md`) is defined once and resolved from that skill's location. Today it's hard-coded in `review-skill.js`, `llm-review.js`, `pr-review-report.js` and `scripts/sync-best-practices.sh`.
- **Tests.** Existing tests that build temporary root-level fixtures move to the new layout. New tests use synthetic fixtures for:
  - a valid plugin plus marketplace;
  - each layout error above;
  - path-to-skill mapping for `skills/` and `plugins/` paths in the LLM review and PR report inputs.

### CI and Configuration Paths

**Objective**: Keep every required status check green with unchanged job names after the move.

- **`skill-validation.yml`:** the companion test steps point at the moved folders (`htmx-expert`, `tugboat-cli`, `drupal-security-review` and `seo-expert` tests under `skills/`). Job names stay `Skill structure`, `Skill disclosure and portability`, `Skill spelling` and `Skill tests`, because they are the required statuses named in AGENTS.md.
- **`cspell.json`:** the rubric ignore path becomes a pattern that matches the rubric wherever the `reviewing-skills` folder lives. The `files` globs already cover nested folders.
- **Prettier:** the `Skill tests` job runs `npm run format:check` on `scripts/`. New and changed script code must pass it (`npm run format` fixes formatting).
- **Unchanged:**
  - `.prettierignore`, which already ignores `skills/` and `plugins/`.
  - `CODEOWNERS` (extension-based patterns).
  - `notify-prompt-library.yml` and `.gitignore`.
  - The root `apm.yml`, which only declares this repo's own dev tooling.

### Moving the Skills

**Objective**: Relocate all 27 skills with history git can follow, and give prompt_library readers a visible notice.

- **The move commit.** All 27 top-level skill folders move to `skills/<name>/` in one commit that contains only renames, with no content edits, so git detects every file as a 100% rename.
  - Its message uses Conventional Commits with a breaking-change marker and a `BREAKING CHANGE:` footer that explains the install change.
  - It has one scoped `User-Facing-Change[<skill>]:` trailer per skill saying where the skill now lives and how to reinstall. A short script generates them from the list of moved folders rather than by hand.
  - Tooling, CI and documentation changes go in separate Conventional Commits on the same branch.
- **Squash merge.** The squash commit message must keep the 27 trailers and the breaking-change footer, because prompt_library reads trailers from the commit that lands on `main`. As a result, every skill page shows a changelog entry and a new "last updated" date from the merge. The user accepted this as part of the notice.
- **Open PRs.** Before merging, check open PRs that touch skills. On 2026-12-24 these are #70, #73, #77 and #86. Their authors will need to rebase. git carries edits to moved files across the rename, but new skills must be created under `skills/`, and the validator will say so.

### prompt_library Generator Update

**Objective**: The site builds and keeps its URLs and per-skill history before, during and after the move.

The work happens in `~/github.com/Lullabot/prompt_library` (cloned there if absent) on its own branch named per the branch-naming ADR. It uses the user's new PAT, and the PR goes to `Lullabot/prompt_library`.

- **Discovery.** The generator finds skill folders at `_skills-vendor/<name>/` (non-hidden top-level folders with a `SKILL.md`, as today), `_skills-vendor/skills/<name>/` and `_skills-vendor/plugins/<plugin>/skills/<name>/`. A skill name found in more than one place fails the build with a clear error. `readSkill` works from the discovered folder rather than assuming `_skills-vendor/<name>`.
- **History.** The `git log` queries for `lastUpdated` and changelog trailers use pathspecs that cover every location a skill of that name can have had: `<name>/`, `skills/<name>/` and any `plugins/*/skills/<name>/`. A skill's history then survives this move and later moves between plugins. Trailer parsing doesn't change.
- **Output.** Unchanged: `<discipline>/skills/<name>.md` and the resource folder. Pages don't show plugin membership.
- **Tests.** `generate-skill-pages.test.js` gains fixtures for each layout, a fixture git history with a commit at the old path followed by a rename commit (both trailers must appear), and the duplicate-name failure.
- **Docs.** prompt_library's `CLAUDE.md` describes the new discovery and drops the "clone into `.claude/skills`" wording.
- **Gate.** This PR is merged and its deploy succeeds before the lullabot-skills PR merges. While `main` here still has the old layout, the deployed site must be unchanged.

### Documentation and Notice

**Objective**: Anyone reading the repo knows where skills live, how to install them now, and what to do if they used the old clone install.

- **README.md**
  - Replaces the clone install with the supported methods:
    - `npx skills add Lullabot/lullabot-skills`, which lists and installs skills for many agents;
    - APM subpath installs (`Lullabot/lullabot-skills/skills/<name>`);
    - copying a folder from `skills/` by hand;
    - a forward reference to `/plugin marketplace add Lullabot/lullabot-skills` once #65 adds the first plugin.

    Commands that install a tool name the exact package and pin a version, consistent with the repo's install policy.
  - Adds a short migration note for `.claude/skills` clones: what broke, how to remove the clone, how to reinstall.
  - Updates "Skill structure" to the new layout, including the plugin and marketplace conventions, and keeps the skills list current.
- **AGENTS.md** (CLAUDE.md is a symlink to it)
  - Updates "What this repo is" (the direct-install surface), "Skill structure" (both locations, plugin and marketplace conventions, unique names, no plugin `version` until #63), the commit-trailer guidance (moves are renames), and the validation description.
  - Updates the stale `reviewing-skills` rubric path.
- **CONTRIBUTING.md:** "Each skill is a top-level folder" becomes the new locations, with a short pointer on adding a skill to a plugin.
- **PR description:** states the breaking change and the migration steps. The user may also want to announce it to the team. Drafting that message is not part of this plan.

## Risk Considerations and Mitigation Strategies

<details>
<summary>Integration Risks</summary>

- **prompt_library build breaks or history is lost**: Merging the move before the generator change would make the bump-and-deploy fail with "No skills found", or reset every skill's history.
    - **Mitigation**: Hard gate. The prompt_library change merges and deploys first. Its tests cover both layouts and history across a rename. Before merging here, generate the site from the lullabot-skills branch locally and compare it with the current output.
- **Trailers lost in the squash merge**: If the squash message is edited down, the 27 `User-Facing-Change[<skill>]` trailers and the `BREAKING CHANGE:` footer disappear.
    - **Mitigation**: Write the squash message in the PR description in advance. After merge, check `git log -1` on `main` for all trailers and confirm the prompt_library pages show the entry.
- **Open PRs conflict**: #70, #73, #77 and #86 target root-level skill paths.
    - **Mitigation**: List affected PRs before merge so the user can tell their authors. The validator's root-level error tells contributors where skills go.
- **Advisory review on the move PR is noisy**: The trusted reporter runs default-branch code, so on the move PR itself it still uses the old path logic. It also sees 27 changed skills and hits its size limits.
    - **Mitigation**: It's advisory only. Note it in the PR description. Required checks run the branch's own code.

</details>

<details>
<summary>Compatibility Risks</summary>

- **Direct-clone installs stop working**: People who cloned into `.claude/skills` lose every skill on their next pull, without an error.
    - **Mitigation**: Accepted by the user as a clean break. The README migration note, AGENTS.md, the PR description and the per-skill changelog entries on prompt_library carry the notice.
- **External tool behaviour changes**: The `skills` CLI, APM (1.0.0 released the day of this research) and the plugin docs change often.
    - **Mitigation**: The layout uses each tool's default, documented form (`skills/` and `./plugins/<p>` sources) rather than edge features. Validation records the tool versions it ran.
- **Name collisions**: `npx skills` and Copilot CLI keep only the first skill with a given name.
    - **Mitigation**: The validator enforces unique names across the repo.

</details>

<details>
<summary>Implementation Risks</summary>

- **Hard-coded paths missed**: Some script, workflow or doc might still assume `<name>/SKILL.md` at the root.
    - **Mitigation**: One shared resolver. Before finishing, search for the old patterns: first-segment splits and `.length === 2` checks on split paths, in either quote style (Prettier now writes `split("/")`), and root-level skill and rubric paths. Run every check against the moved tree.
- **Layout rules untested until #65**: No real plugin exists yet.
    - **Mitigation**: Synthetic fixture plugins in tests. One fixture is also checked with Claude Code's plugin validator and `npx skills --list` during self-validation.

</details>

## Success Criteria

### Primary Success Criteria

1. All 27 skills are under `skills/<name>/` with unchanged content (git reports 100% renames), and no top-level folder contains a `SKILL.md`.
2. `npm run validate`, `npm run check:skills`, `npm run spellcheck`, `npm test` and `npm run format:check`, plus the CI companion test steps, pass on the branch. The four required job names are unchanged.
3. The validator accepts a fixture with a valid plugin and marketplace. It rejects, each with a clear message:
    - a root-level skill;
    - a duplicate skill name;
    - a plugin without `plugin.json` or without skills;
    - a plugin with a top-level `bin/` folder;
    - a plugin without a marketplace entry;
    - an entry whose source or name doesn't match its folder.
4. The prompt_library generator produces the same set of page paths from the old and new layouts. Moved skills keep their pre-move changelog entries. Its PR is merged and deployed before the lullabot-skills PR merges.
5. `npx skills add` lists all 27 skills when pointed at the branch. With a fixture plugin and `marketplace.json`, it also lists the plugin's skills.
6. No README, AGENTS.md or CONTRIBUTING.md text tells people to clone the repo into `.claude/skills`, and the layout, plugin and marketplace conventions are documented.

## Self Validation

Run these after all tasks are complete. Record command output and tool versions in the PR description.

1. In the worktree, run `npm ci`, `npm run validate`, `npm run check:skills`, `npm run spellcheck`, `npm test` and `npm run format:check`. Then run each `python3 -m unittest discover …` step from `.github/workflows/skill-validation.yml` exactly as written there. All must pass.
2. Check the move with git:
   - `git show --find-renames --name-status --format= <move commit>` lists only `R100` entries, one per file of the 27 skills.
   - `find . -maxdepth 2 -name SKILL.md -not -path './.*'` prints nothing.
   - `find skills -mindepth 2 -maxdepth 2 -name SKILL.md | wc -l` prints 27.
3. Check the root-level guard. In a temporary copy of the worktree, add a `SKILL.md` folder at the root, run `npm run validate`, and confirm it fails with the message naming `skills/` and `plugins/<plugin>/skills/`.
4. Check a fixture plugin end to end:
   - Build a temporary repo from the test fixture: one plugin under `plugins/<p>/` and a root `.claude-plugin/marketplace.json`.
   - Run Claude Code's plugin validator (`claude plugin validate <fixture>`) and confirm it accepts the marketplace and plugin.
   - Run `npx skills@1.11.0 add <fixture> --list` and confirm the plugin's skill is listed.
   - Run the same command against the worktree and confirm all 27 skills are listed.
5. Check APM. Using the installed APM 0.39.3, install `skills/humanizer` and the fixture plugin folder into a scratch project, as local path dependencies if APM supports them, or otherwise from the pushed branch with the `#65--plugin-layout` ref once the user has pushed it. Confirm the skill folder and the plugin's skills are deployed.
6. Check prompt_library before the move:
   - In `~/github.com/Lullabot/prompt_library` on the generator branch, run its tests.
   - With `_skills-vendor` at current `main`, run `npm run generate-skills` and save the list of generated files.
7. Check prompt_library after the move:
   - Check out the `65--plugin-layout` commit in `_skills-vendor`, fetched from the local worktree, and generate again.
   - Diff the two file lists; they must be identical.
   - For two skills (`adr-review`, which has pre-move `User-Facing-Change` history, and `refresh`, which has none), confirm the generated page's changelog contains the old entries plus the move entry.
8. Run `npm run build` in prompt_library and open the built HTML for one moved skill. Confirm the page renders its body, resources and changelog.
9. After the lullabot-skills PR merges, if the user asks you to follow it through:
   - Confirm `git log -1 origin/main` contains all 27 scoped trailers and the `BREAKING CHANGE:` footer.
   - Confirm prompt_library's bump and deploy workflows succeeded.
   - Fetch one live skill page to confirm its URL is unchanged and the move entry appears.
10. Search the branch for leftover assumptions and review each hit. Patterns, in either quote style: `split("/")[0]`, `split("/").length === 2`, `reviewing-skills/references`, `.claude/skills` in user-facing docs, and "top-level folder".

## Documentation

Yes, this plan updates documentation, including AGENTS.md:

- **README.md:** install methods, the migration note for direct-clone users, the "Skill structure" section with the plugin and marketplace conventions, and skill list upkeep.
- **AGENTS.md** (CLAUDE.md is a symlink to it): publishing surfaces, skill structure and plugin conventions, the trailer guidance for moves, validation behaviour, and the rubric path.
- **CONTRIBUTING.md:** where new skills go, and how to add a skill to a plugin.
- **prompt_library `CLAUDE.md`:** generator discovery across layouts and history across moves, and removal of the clone-into-`.claude/skills` description.
- **Comments in `scripts/validate-skills.js` and the review scripts:** the resolver's rules, so later plugin work reads one source of truth.

## Resource Requirements

### Development Skills

- Node.js scripting and the repository's `node:test` suites.
- Git history, rename detection and pathspecs (including glob pathspecs) for the move and the prompt_library history query.
- Claude Code plugin and marketplace manifest formats; working knowledge of `npx skills` and APM install behaviour.
- GitHub Actions workflow edits that keep required check names stable.

### Technical Infrastructure

- Node.js 24 and the lockfile-pinned dev dependencies already in both repositories. No new dependencies are added to either repository.
- Git and `gh`, with the user's new fine-grained PAT covering Lullabot/lullabot-skills and Lullabot/prompt_library.
- For validation only, not added as dependencies:
  - Vercel `skills` CLI `skills@1.11.0` from npm, run through `npx`;
  - Microsoft APM 0.39.3, already installed in the VM;
  - the Claude Code CLI's `claude plugin validate`.
- A local clone of `Lullabot/prompt_library` at `~/github.com/Lullabot/prompt_library` with its `_skills-vendor` submodule initialised.

### External Coordination

- The user merges the prompt_library PR, confirms its deploy, and only then merges the lullabot-skills PR.
- The user tells the authors of open PRs that touch skills (#70, #73, #77, #86) to rebase onto the new layout.

## Integration Strategy

The two repositories are released in order:

1. **prompt_library generator PR.** It is merged and deployed while lullabot-skills `main` still has the old layout, and the site must be unchanged.
2. **lullabot-skills PR from `65--plugin-layout`.** It contains the move, tooling, CI and docs, and is squash-merged with the prepared message.
3. **Automatic bump.** The existing `notify-prompt-library.yml` → `bump-skills.yml` → `deploy.yml` chain picks up the move with no workflow changes.

Later work builds on this layout:

- #65, #66 and #67 add `plugins/<plugin>/`. The first of them creates `.claude-plugin/marketplace.json`.
- #63 treats each `plugins/<plugin>` folder as a release-please package and decides how plugin `version` fields and tags such as `<plugin>-v<version>` work.
- #64 publishes the team marketplace through organization sync, including how merges here reach it. Organization sync re-syncs only on pushes to the marketplace repository, so merges here need a bump step, similar to `notify-prompt-library.yml`.
- A private repository with this same layout and the same processes (CI, releases) is the expected home for purely internal skills and plugins, and for the private marketplace that organization sync requires. There's no issue for it yet. Whoever plans it needs to handle:
  - **Tooling drift.** Share the CI, validators, review scripts and release-please setup rather than copying them, for example through reusable workflows pinned to a commit. The scripts here find the repository root from their own location, so they'd need a root argument to check another checkout.
  - **Name collisions.** Skill and plugin names must be unique across both repositories, so the private repository's CI should check names against this one.
  - **Duplicate catalogs.** This repository's public `lullabot-skills` marketplace and the private one would both list the public plugins. Staff should use the private one.
  - **Separate setup.** The private repository needs its own AI review credentials and CODEOWNERS team. Its skills don't appear on prompt_library.

## Notes

- **Research sources and versions** (read 2026-12-18, no tools installed from them):
  - Vercel `skills` CLI v1.11.0 source (`vercel-labs/skills`).
  - Microsoft APM v0.39.3 source and docs (`microsoft/apm`).
  - The Claude Code plugins, plugin-marketplaces and org-sync docs.
  - The OpenAI Codex plugin build docs.
  - The GitHub Copilot CLI plugin reference.
  - Manifests and trees of anthropics/skills, anthropics/claude-plugins-official, obra/superpowers, openai/skills and openai/plugins, vercel-labs/agent-skills, trailofbits/skills, wshobson/agents, github/awesome-copilot, microsoft/hve-core and bdfinst/agentic-dev-team.
- **Cursor** reads its own `.cursor-plugin/` manifests, not `.claude-plugin/`. Supporting Cursor's plugin marketplace is out of scope. `npx skills` still installs these skills for Cursor.
- **Out of scope:**
  - creating any plugin (#65–#67);
  - role assignment (#68);
  - release-please (#63);
  - marketplace publishing and sync (#64), including how merges reach the team marketplace;
  - a private repository for internal skills and plugins;
  - deciding which plugin each skill in `skills/` joins (#56);
  - showing plugin membership on prompt_library pages;
  - transitional symlinks or a legacy branch;
  - Codex-, Copilot- or Cursor-specific manifests.
- **Change log:**
  - 2026-12-18: Plan created.
  - 2026-12-24: Rebased onto `main` (`d237732`). Reviewed the plan against #56. Added the private repository as a future step, corrected what a plugin without `version` means for updates, added the plugin `bin/` check, stated that `skills/` isn't in any marketplace, and added the Prettier check and open PR #86.
  - 2026-12-24: Generated tasks and the execution blueprint.

## Dependency Diagram

```mermaid
graph TD
    001[Task 001: Move skills into skills/] --> 003[Task 003: Shared resolver and validation]
    001 --> 005[Task 005: Docs]
    003 --> 004[Task 004: AI review and PR report]
    003 --> 005
    002[Task 002: prompt_library generator]
```

## Execution Blueprint

**Validation Gates:**
- Reference: `/config/hooks/POST_PHASE.md`

### ✅ Phase 1: Move the skills and prepare the site
**Parallel Tasks:**
- ✔️ Task 001 `completed`: Move all 27 skills into `skills/`
- ✔️ Task 002 `completed`: Teach the prompt_library generator every skill layout

### ✅ Phase 2: Shared discovery and validation
**Parallel Tasks:**
- ✔️ Task 003 `completed`: Add the shared skill resolver and layout validation (depends on: 001)

### ✅ Phase 3: Reviews and documentation
**Parallel Tasks:**
- ✔️ Task 004 `completed`: Use the resolver in the AI review and PR report (depends on: 003)
- ✔️ Task 005 `completed`: Document the layout, install methods and migration (depends on: 001, 003)

### Post-phase Actions

The checks fail on the moved tree between phase 1 and phase 2, because the move is a rename-only commit. The branch is squash-merged, so `main` never has that state.

### Execution Summary
- Total Phases: 3
- Total Tasks: 5

## Execution Summary

**Status**: ✅ Completed Successfully
**Completed Date**: 2026-12-24

### Results

- All 27 skills are in `skills/<name>/`. The move commit (`9313f0b`) has 135 files, all 100% renames, with one changelog trailer per skill and a `BREAKING CHANGE:` footer.
- `scripts/validate-skills.js` holds the one definition of where skills live. Every checking and review script uses it. It rejects root-level skills, duplicate names, and plugins that don't match their manifests or the marketplace.
- CI paths, spelling exclusions, README.md, AGENTS.md and CONTRIBUTING.md match the new layout. The required job names didn't change.
- The prompt_library generator reads the old and new layouts and keeps changelogs across moves. It's a local commit (`5e3be5f`, branch `65--skills-plugin-layout`), not pushed.

Self Validation, with `skills` 1.11.0, APM 0.39.3 and Claude Code 2.1.335:

- All `npm` checks pass (69 tests), and so do the five companion test steps from the workflow.
- `npx skills add --list` finds 27 skills in a clean clone, and the skill in a fixture plugin.
- `claude plugin validate` accepts the fixture marketplace and plugin with warnings, including the expected one for the missing `version`.
- APM installed `skills/humanizer` and the fixture plugin from local paths.
- prompt_library generates the same 115 files from `main` and from this branch, its 28 tests pass on both layouts, and `npm run build` succeeds. The built `adr-review` page shows its old changelog entries and the move entry.
- Step 9 (checks after the merge) hasn't run.

### Noteworthy Events

- The VM's GitHub token can't push to prompt_library (403), so success criterion 4 is met except for merging and deploying that change.
- prompt_library's "Bump lullabot-skills submodule" workflow has failed on every run since 2026-12-19. A rule on its `main` requires pull requests, and the workflow pushes directly.
- The checks failed on the moved tree between phases 1 and 2, as planned, because the move is a rename-only commit.
- The move notice shows on 23 of the 27 skill pages. `ddev-xhgui-analyze`, `drupal-demo-recorder`, `gws-cli` and `pencil-designer` set their own changelog in `meta.yml`, which overrides commit trailers.
- Git's own trailer parser doesn't recognise `User-Facing-Change[<skill>]`. prompt_library reads the lines itself, so check for them after the merge with `git log -1 --format=%B`, not `%(trailers)`.
- Code review gate: {"kind":"skipped","reason":"review-disabled","detail":"Code review is disabled. Set code_review.enabled to true in config/config.yaml or select Enable code review in Customize to opt in.","action":"continue","codeReview":"Skipped; Code review is disabled. Set code_review.enabled to true in config/config.yaml or select Enable code review in Customize to opt in."}
- Code Review: Skipped; Code review is disabled. Set code_review.enabled to true in config/config.yaml or select Enable code review in Customize to opt in. There were no findings to act on.

### Necessary follow-ups

1. Push the prompt_library branch, open its pull request, then merge and deploy it before merging this one.
2. Fix the bump workflow, or bump the submodule by hand after each merge here.
3. Change the install command on the prompt_library home and skills pages (`_includes/skills-bundle-banner.njk`). It still tells people to clone into `.claude/skills`, which stops working after the move.
4. When squash-merging, keep the generated message. GitHub builds it from the commit messages, which include the 27 trailers and the `BREAKING CHANGE:` footer.
5. Ask the authors of #70, #73, #77 and #86 to rebase.
