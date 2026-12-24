# Lullabot Skills

A bundle of agent-neutral skills maintained by Lullabot for use across client and internal projects. Skills work with any capable agent using their declared tools; [Claude Code](https://docs.claude.com/en/docs/claude-code/skills) is one supported installation example. Each skill is also browsable individually in the [Lullabot Prompt Library](https://github.com/Lullabot/prompt_library); this repo exists to make installing all of them at once a one-liner.

## Install

Run these from the root of your project.

### With the skills CLI

The [`skills` CLI](https://github.com/vercel-labs/skills) works with many agents.
This lists the skills and asks which ones to install, and for which agents:

```bash
npx skills@1.11.0 add Lullabot/lullabot-skills
```

To install all of them, add `--skill '*'`. To update them later, run
`npx skills@1.11.0 update`.

### With APM

[APM](https://github.com/microsoft/apm) installs one skill at a time. Replace
`<name>` with a skill from the list below, and `claude` with your agent:

```bash
apm install Lullabot/lullabot-skills/skills/<name> --target claude
```

To update them later, run `apm update`.

### By hand

Copy a skill's folder from [`skills/`](skills/) into your agent's skills folder.
For Claude Code, that's `.claude/skills/<name>/`.

### As a plugin

There are no plugins yet. Once [the first one](https://github.com/Lullabot/lullabot-skills/issues/65)
is released, you'll be able to add this repository to Claude Code with
`/plugin marketplace add Lullabot/lullabot-skills`.

### If you cloned this repository into `.claude/skills`

That install method no longer works. Skills are now one folder deeper, so after
you pull, Claude Code can't find them. To switch:

1. Check the clone for uncommitted changes, skills of your own, and commits you
   haven't pushed. Copy anything you want to keep somewhere else.

   ```bash
   git -C .claude/skills status
   git -C .claude/skills log --branches --not --remotes
   ```

2. Remove the clone:

   ```bash
   rm -rf .claude/skills
   ```

3. Reinstall the skills using one of the methods above, then copy your own skills
   back into `.claude/skills/`.

## Skills included

<!-- skills-start -->
- **adr-review** — Review a project against its ADRs and Lullabot's, and help record new ones.
- **broken-link-report** — Turn a Screaming Frog outlinks export into a broken-links report in Excel.
- **cloudflare-tunnel** — Expose a local dev server via Cloudflare Tunnel.
- **content-inventory** — Turn Screaming Frog exports into content audit spreadsheets.
- **data-dict-extractor** — Generate Excel data dictionaries from exported Drupal configuration.
- **ddev-xhgui-analyze** — Analyze xhprof/xhgui profile runs from a DDEV environment.
- **drupal-demo-recorder** — Record narrated demo videos and screenshots of a Drupal site running in DDEV.
- **drupal-security-review** — Review a Drupal site's custom code for vulnerabilities and record videos that demonstrate them.
- **github-attachments** — Upload screenshots and files to GitHub so they render in issues, PRs, and comments.
- **github-wiki** — Read and edit GitHub wikis.
- **gws-cli** — Drive Google Workspace (Gmail, Calendar, Drive, Sheets, Docs) from the CLI.
- **hemingway-editor** — Apply editing principles to make writing clear, direct, and powerful.
- **htmx-expert** — htmx patterns, attributes, and hypermedia-driven app guidance.
- **humanizer** — Strip AI-writing tells from text.
- **idea-crucible** — Generate, compare, and refine several ideas before picking one.
- **improve-test-quality** — Improve test quality with mutation testing analysis.
- **issue-writing** — Write issues, tickets, and bug reports someone else can act on.
- **lullabot-saas-security-review** — Write a security review of a SaaS product for possible use at Lullabot.
- **nano-banana-prompt** — Craft prompts for Gemini Nano Banana image generation.
- **pencil-designer** — Work with Pencil design files via the Pencil MCP tools.
- **pull-request-description** — Write PR/MR descriptions and titles a reviewer can act on.
- **refresh** — Reset a repo to a clean, up-to-date default branch, halting if it finds unsaved work.
- **resolve-composer-conflicts** — Resolve `composer.lock` merge conflicts cleanly.
- **reviewing-skills** — Review a skill against skill-authoring best practices.
- **seo-expert** — SEO audits and prioritized recommendations.
- **slack-markdown-formatter** — Format messages for Slack's mrkdwn dialect.
- **tugboat-cli** — Manage Tugboat preview environments via the `tugboat` CLI.
<!-- skills-end -->

## Skill structure

A skill lives in `skills/` or, if it belongs to a plugin, in that plugin's folder:

```text
skills/
  <skill-name>/
    SKILL.md      # Agent-neutral skill definition (name + description frontmatter, then markdown body)
    meta.yml      # Lullabot prompt-library metadata
    …             # optional: scripts/, references/, assets/, etc.
plugins/
  <plugin-name>/
    .claude-plugin/
      plugin.json
    skills/
      <skill-name>/     # same files as above
.claude-plugin/
  marketplace.json      # lists every plugin
```

The first plugin will add `plugins/` and the root `.claude-plugin/`.

- Each skill lives in exactly one place. Its name matches its folder and is unique
  across the whole repository.
- Don't use symlinks, or `..` paths that lead outside the skill's or plugin's
  folder. Installed copies don't include files from outside it.
- Marketplaces list plugins, not single skills. A skill in `skills/` isn't in any
  marketplace until it moves into a plugin.

### Skill metadata

`meta.yml` carries the metadata the [prompt library](https://github.com/Lullabot/prompt_library) site needs to categorize and render the skill — agents do not need it at runtime.

```yaml
title: "Cloudflare Tunnel"
discipline: development          # one of: development, content-strategy, design,
                                 # project-management, quality-assurance, sales-marketing
date: "2025-01-22"               # original publication date
tags: [cloudflare, tunnels, networking]
# Optional version tracking:
version: "1.1.0"
lastUpdated: "2026-04-14"
changelog:
  - version: "1.1.0"
    date: "2026-04-14"
    summary: "What changed"
```

### Plugins and the marketplace

Plugins can contain only skills for now, in the plugin's `skills/` folder. Each
`plugin.json` has:

- `name`: the plugin's folder name, in kebab-case.
- `description`: a single line.

Leave out `version` until [#63](https://github.com/Lullabot/lullabot-skills/issues/63)
settles how plugins are released, and don't set custom paths for skills. A plugin
can't have a top-level `bin/` folder, because Claude's organization sync rejects
it. Put executables in a skill's `scripts/` folder.

`marketplace.json` has the name `lullabot-skills`, the owner name `Lullabot`, and
one entry per plugin:

```json
{
  "name": "lullabot-skills",
  "owner": { "name": "Lullabot" },
  "plugins": [
    { "name": "<plugin-name>", "source": "./plugins/<plugin-name>" }
  ]
}
```

An entry can also have a `description` if it matches the one in `plugin.json`.
Don't use `strict`, `skills` or `metadata.pluginRoot`, because some install tools
ignore them.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for how to add or change a skill.

## Planning repository changes

[Strikethroo](https://strikethroo.canpicasoft.com/) is an optional planning
workflow for maintainers. It is not part of the published skill bundle, and you
don't need it to use or contribute to these skills.

Use `st-create-plan` with a work order to prepare a plan. The skill confirms
scope and compatibility requirements before writing the plan. Review the plan
before using `st-execute-blueprint` to implement it.

[APM](https://github.com/microsoft/apm) installs the Strikethroo skills, pinned
to one release. This is what lives where:

- Committed: the `.ai/strikethroo/` workspace (including plans), `apm.yml` and
  `apm.lock.yaml`.
- Installed locally and ignored by git: everything in `.agents/skills/`
  and `.claude/skills/`.

### Setting up Strikethroo

1. Install Node.js 24 or later.
2. Install [APM](https://github.com/microsoft/apm). If you'd rather not install
   it, prefix the command in the next step with
   `uvx --from apm-cli` (this needs [uv](https://docs.astral.sh/uv/)), so it
   becomes `uvx --from apm-cli apm install`.
3. Install the skills:

   ```bash
   apm install
   ```

4. Create the ignored local configuration:

   ```bash
   npx strikethroo@4.9.4 init
   ```

   This reuses the saved Codex and Claude harness selection. It also rewrites
   the timestamp in `.ai/strikethroo/.init-metadata.json`. Discard that change
   with `git checkout .ai/strikethroo/.init-metadata.json`.
5. Check the workspace:

   ```bash
   npx strikethroo@4.9.4 validate
   ```

Already have a clone? After pulling, run `apm install`. If it stops on a
conflicting file in `.agents/skills/st-*`, that file is left over from an
earlier skill installer. Remove the old copies and run it again:

```bash
rm -rf .agents/skills/st-* .claude/skills/st-*
apm install
```

You can delete the old `.claude/agents/plan-creator.md` and
`.codex/agents/plan-creator.toml`, which are no longer used.

Before running Strikethroo, check its local configuration for permission-bypass
modes, and don't let it run unattended with elevated access.

### Upgrading Strikethroo

1. Change `ref` in `apm.yml` to the new release tag.
2. Run `apm install`.
3. Run `npx strikethroo@<same version> init`. This time, keep the changes it
   makes to `.ai/strikethroo/`.
4. Commit `apm.yml`, `apm.lock.yaml` and `.ai/strikethroo/` together.
5. Update the version in the setup steps above.

Do not run `strikethroo update`, or the command in the skills' update notice, in
this repository. It runs `npx skills update st-*`, which expects skills
installed by skills.sh and fails with "No installed skills found" on an APM
checkout.

## License

MIT — see `LICENSE`.
