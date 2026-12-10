# Lullabot Skills

A bundle of [Claude Code skills](https://docs.claude.com/en/docs/claude-code/skills) maintained by Lullabot for use across client and internal projects. Each skill is also browsable individually in the [Lullabot Prompt Library](https://github.com/Lullabot/prompt_library); this repo exists to make installing all of them at once a one-liner.

## Install

From the root of any project:

```bash
git clone https://github.com/Lullabot/lullabot-skills.git .claude/skills
```

Or, to update an existing install:

```bash
cd .claude/skills && git pull
```

Claude Code will pick up every skill automatically on the next session.

> **Tip:** add `.claude/skills` to your project's `.gitignore` so each developer pulls their own copy.

## Skills included

<!-- skills-start -->
- **adr-review** — Review a project against its ADRs and Lullabot's, and help record new ones.
- **adr-setup** — Start recording a project's Architecture Decision Records, optionally following Lullabot's.
- **adr-suggestions** — Suggest and draft ADRs for decisions a project has already made, from its history and docs.
- **cloudflare-tunnel** — Expose a local dev server via Cloudflare Tunnel.
- **ddev-xhgui-analyze** — Analyze xhprof/xhgui profile runs from a DDEV environment.
- **github-attachments** — Upload screenshots and files to GitHub so they render in issues, PRs, and comments.
- **github-wiki** — Read and edit GitHub wikis.
- **gws-cli** — Drive Google Workspace (Gmail, Calendar, Drive, Sheets, Docs) from the CLI.
- **hemingway-editor** — Apply editing principles to make writing clear, direct, and powerful.
- **htmx-expert** — htmx patterns, attributes, and hypermedia-driven app guidance.
- **humanizer** — Strip AI-writing tells from text.
- **improve-test-quality** — Improve test quality with mutation testing analysis.
- **issue-writing** — Write issues, tickets, and bug reports someone else can act on.
- **nano-banana-prompt** — Craft prompts for Gemini Nano Banana image generation.
- **pencil-designer** — Work with Pencil design files via the Pencil MCP tools.
- **pull-request-description** — Write PR/MR descriptions and titles a reviewer can act on.
- **refresh** — Reset a repo to a clean, up-to-date default branch, halting if it finds unsaved work.
- **resolve-composer-conflicts** — Resolve `composer.lock` merge conflicts cleanly.
- **seo-expert** — SEO audits and prioritized recommendations.
- **slack-markdown-formatter** — Format messages for Slack's mrkdwn dialect.
- **tugboat-cli** — Manage Tugboat preview environments via the `tugboat` CLI.
<!-- skills-end -->

## Skill structure

Each skill lives in its own folder with two required files:

```text
<skill-name>/
  SKILL.md      # Claude Code skill definition (name + description frontmatter, then markdown body)
  meta.yml      # Lullabot prompt-library metadata
  …             # optional: scripts/, references/, assets/, etc.
```

`meta.yml` carries the metadata the [prompt library](https://github.com/Lullabot/prompt_library) site needs to categorize and render the skill — Claude Code ignores it at runtime.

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

## Contributing

This repo is the source of truth for skill content. Edits made here flow downstream to the prompt library site automatically on push to `main`. Open PRs directly against this repo.

Before opening a PR, validate skill structure:

```bash
node scripts/validate-skills.js
```

**Before committing, review your staged changes and write a `User-Facing-Change:` trailer for substantive skill changes.** Describe the user-observable effect in plain language; the public site renders these trailers as per-skill changelog entries. Cosmetic / internal commits skip the trailer. See `AGENTS.md` for the full convention.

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

1. Install Node.js 22 or later.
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
