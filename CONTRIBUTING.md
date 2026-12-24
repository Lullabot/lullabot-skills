# Contributing

This repo is the source of truth for Lullabot's skills. Anything merged to `main`
flows to the [prompt library](https://github.com/Lullabot/prompt_library) site
automatically, so treat each merge as a release. Open pull requests directly
against this repo.

## Adding or changing a skill

Put a new skill in `skills/<name>/`. If it belongs to a plugin, put it in
`plugins/<plugin>/skills/<name>/` instead, never in both. Each skill needs a
`SKILL.md` and a `meta.yml`; the [README](README.md#skill-structure) shows the
layout and the rules for plugins. Keep `name` and `description` on one line each,
and refer to companion files relative to the skill's own folder so the skill
works in any agent.

Every `SKILL.md` also needs two sections:

- `## Requirements`: the tools, packages, services, accounts and permissions the
  skill needs. If it needs none, say so.
- `## Safety and review`: what could go wrong, and where a person should check the
  agent's work.

Before you ask for review, read the whole skill and make sure that:

- it contains no private information, such as credentials, client details,
  personal data or internal URLs;
- anything longer than a short code example lives in its own file, where it gets
  a code review;
- it shows the user commands before running them, asks before changing data, and
  names the exact package and version for anything it installs.

The automated review also checks skills against
[scripts/assets/review-policy.md](scripts/assets/review-policy.md), a short
summary of Lullabot's AI Usage Policy.

## Checks

CI runs these on every pull request. Use Node.js 24 or later and run them first:

```bash
npm ci
npm test
npm run validate
npm run check:skills
npm run spellcheck
npm run format:check
```

If spellcheck flags a real word, such as a product or command name, add it to
[cspell-words.txt](cspell-words.txt). If `format:check` fails, run
`npm run format`. Prettier only formats the files in `scripts/`.

Pull requests also get an automatic comment with suggestions for improving the
skill. It never blocks merging. To check a skill locally, run
`node scripts/review-skill.js <skill-dir>` or ask the `reviewing-skills` skill.

## Commits and pull request titles

For a change people using the skill will notice, add a `User-Facing-Change:`
trailer to the commit message that describes it in plain language. The prompt
library turns these into each skill's changelog. Leave it off for typos and
internal changes. [AGENTS.md](AGENTS.md) has examples.

Title pull requests in [Conventional Commits](https://www.conventionalcommits.org/)
form, for example `feat(skills): add adr-review skill`.
