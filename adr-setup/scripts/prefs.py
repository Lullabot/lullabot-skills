#!/usr/bin/env python3
"""Read the user's maintainer preferences.

A copy of setup-checkout's scripts/prefs.py in davereid/skills, where its
self-check lives; change both together so every skill reads the file the same way.

Usage:
  scripts/prefs.py [--project <id>] get <provider>.<section>[.<key>]   prints the value as JSON, or "unset"
  scripts/prefs.py show                                                  prints the whole file as JSON
  scripts/prefs.py path                                                  prints the file's path

The file is `$XDG_CONFIG_HOME/maintainer-skills/preferences.toml` (default
`~/.config/maintainer-skills/preferences.toml`), shared by every skill that
reads it. It's grouped by provider (`any`, `github`, `gitlab`, `drupalorg`),
then by section; keys inside a section are the provider's own API or CI names:

  [gitlab.project]
  merge_trains_enabled = false

A value of "ask" means the skill asks every time. `references/preferences.md`
lists the keys, their questions and recommended values.

A project's id is its repository's host and path, as in its remote URL:
`github.com/<owner>/<repo>` or `git.drupalcode.org/project/<name>`. Its values
override the user's for that project only, e.g. to opt one module out of ADRs:

  [projects."git.drupalcode.org/project/example".any.adr]
  enabled = false

To save a preference, edit the file (keeping its comments), then run `show` to
check it still parses. Needs Python 3.11 or later, for `tomllib`.

Audit scripts import `section()`, which overlays the user's values on the
script's own defaults.
"""
import json
import os
import sys
from pathlib import Path

ASK = "ask"


def path():
    base = os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config"
    return Path(base) / "maintainer-skills" / "preferences.toml"


def load():
    """Return the user's preferences, {} if there's no file; exit on invalid TOML."""
    p = path()
    if not p.exists():
        return {}  # before the import, so older Pythons still work without a file
    try:
        import tomllib
    except ModuleNotFoundError:
        sys.exit(f"reading {p} needs Python 3.11 or later (tomllib); this is {sys.version.split()[0]}")
    try:
        with p.open("rb") as f:
            return tomllib.load(f)
    except tomllib.TOMLDecodeError as e:
        sys.exit(f"{p}: invalid TOML: {e}")


def section(provider, name, defaults, prefs=None, project=None):
    """Return defaults overlaid with the user's provider.name values, then the project's.

    "ask" keeps the value underneath: the agent asks before running the script.
    Keys the defaults don't have are reported and ignored.
    """
    prefs = load() if prefs is None else prefs
    layers = [prefs, prefs.get("projects", {}).get(project, {})] if project else [prefs]
    merged = dict(defaults)
    for layer in layers:
        for key, value in layer.get(provider, {}).get(name, {}).items():
            if key not in defaults:
                print(f"warning: unknown preference {provider}.{name}.{key} ignored", file=sys.stderr)
            elif value != ASK:
                merged[key] = value
    return merged


def get(key, prefs, project=None):
    """Return the project's value for key if it has one, else the user's, else None."""
    for root in ([prefs.get("projects", {}).get(project, {})] if project else []) + [prefs]:
        value = root
        for part in key.split("."):
            if not isinstance(value, dict) or part not in value:
                value = None
                break
            value = value[part]
        if value is not None:
            return value
    return None


def main(args):
    project = None
    if args[:1] == ["--project"] and len(args) > 1:
        project, args = args[1], args[2:]
    if args == ["show"]:
        print(json.dumps(load(), indent=2, sort_keys=True))
    elif args == ["path"]:
        print(path())
    elif args[:1] == ["get"] and len(args) == 2:
        value = get(args[1], load(), project)
        print("unset" if value is None else json.dumps(value))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
