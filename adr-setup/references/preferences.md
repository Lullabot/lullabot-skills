# Preferences

The ADR choices a user can set once instead of answering every time. Answers are saved in `${XDG_CONFIG_HOME:-$HOME/.config}/maintainer-skills/preferences.toml`, a file other maintainer skills share:

- Read the file, if it exists. For each key below, use the value under `[projects."<id>".any.adr]` if the project has one, otherwise the one under `[any.adr]`. A key in neither is unset. The project's id is the host and path of `git remote get-url origin`, without the user or `.git`: `github.com/Lullabot/example` for `git@github.com:Lullabot/example.git`. If the file isn't valid TOML, say so and treat every key as unset.
- To save an answer, edit the file, keeping its comments, and create it if it doesn't exist (if it isn't valid TOML, ask the user to fix it first): `upstream = ["https://architecture.lullabot.com"]` under `[any.adr]` for all projects, or `enabled = false` under `[projects."<id>".any.adr]` for this project only. Then read it again to check it's still valid TOML. Saving for one project is how a project opts out of something the user otherwise wants, such as a module that doesn't use ADRs.

## How to ask

- **A value:** use it without asking, and list it in step 5's summary ("From your preferences: ADRs in `docs/adrs/`, following Lullabot's"), so it can be changed.
- **`ask`:** ask every time, with the recommended option first. Don't save the answer.
- **Unset:** ask, with the recommended option first, then offer to save the answers for all projects or for this project only.

First check for an ADR directory, an `AGENTS.md` or `CLAUDE.md`, and a pull request template, so you only ask what applies: an existing directory settles where ADRs go, their numbering and their format. Then ask the unset ones together, in one prompt, before step 1 changes anything.

## Keys

| Key | Question | Options (recommended first) |
|---|---|---|
| `any.adr.enabled` | Does this project record architecture decisions? A `false` for one project is its opt-out: this skill stops there, and other skills don't suggest ADRs for it. | `true`, `false`, `ask` |
| `any.adr.upstream` | Which shared architecture decisions do projects follow (step 3)? Each gets an adoption ADR. | `["https://architecture.lullabot.com"]`, `[]` for none, or other ADR sites' URLs |
| `any.adr.directory` | Where do new ADR directories go (step 1)? An existing directory always wins. | `docs/adrs` (or `adrs` without a `docs/` directory), or another path |
| `any.adr.numbering` | How are new ADR files numbered? An existing directory's ADRs always win. | `number` (`0001-…`), `date` (`20261111-…`) |
| `any.adr.format` | Which format do new ADRs use? An existing directory's ADRs always win. | `nygard`, `madr` |
| `any.adr.agents_section` | Add the ADR section to the project's `AGENTS.md` (step 4)? | `true`, `false` |
| `any.adr.pr_template_item` | Add the ADR checklist item to the pull or merge request template (step 4)? | `true`, `false` |
