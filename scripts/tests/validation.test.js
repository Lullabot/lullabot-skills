const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const {
  validateAll,
  listSkills,
  parseFrontmatter,
  rubricPath,
  skillOfPath,
} = require("../validate-skills.js");

const EXAMPLE = {
  skill:
    "---\nname: example\ndescription: Use when validating a fixture.\n---\n# Example\n",
  meta: "title: Example\ndiscipline: development\ndate: 2026-10-08\n",
};

function write(root, files) {
  for (const [file, content] of Object.entries(files)) {
    fs.mkdirSync(path.join(root, path.dirname(file)), { recursive: true });
    fs.writeFileSync(
      path.join(root, file),
      typeof content === "string" ? content : JSON.stringify(content),
    );
  }
}

function skillFiles(dir) {
  return {
    [`${dir}/SKILL.md`]: EXAMPLE.skill.replace("example", path.basename(dir)),
    [`${dir}/meta.yml`]: EXAMPLE.meta,
  };
}

function fixture(t, { skill = EXAMPLE.skill, meta = EXAMPLE.meta } = {}) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), "skill-validation-"));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  write(root, {
    "skills/example/SKILL.md": skill,
    "skills/example/meta.yml": meta,
  });
  return root;
}

const PLUGIN = "plugins/dev-tools/.claude-plugin/plugin.json";
const MARKETPLACE = ".claude-plugin/marketplace.json";
const plugin = { name: "dev-tools", description: "Development tools." };
const entry = { ...plugin, source: "./plugins/dev-tools" };
const marketplace = {
  name: "lullabot-skills",
  owner: { name: "Lullabot" },
  plugins: [entry],
};

function pluginFixture(t) {
  const root = fixture(t);
  write(root, {
    ...skillFiles("plugins/dev-tools/skills/linting"),
    [PLUGIN]: plugin,
    [MARKETPLACE]: marketplace,
  });
  return root;
}

test("discovery finds standalone and plugin skills, including incomplete ones", (t) => {
  const root = pluginFixture(t);
  write(root, {
    "node_modules/dependency/index.js": "",
    "scripts/tool.js": "",
    "skills/.hidden/SKILL.md": "",
    "skills/README.md": "",
    "skills/unfinished/notes.md": "",
    "plugins/dev-tools/skills/reviewing-skills/SKILL.md": "",
  });
  fs.symlinkSync("example", path.join(root, "skills/linked"));
  assert.deepEqual(listSkills(root), [
    {
      name: "linting",
      dir: "plugins/dev-tools/skills/linting",
      plugin: "dev-tools",
    },
    {
      name: "reviewing-skills",
      dir: "plugins/dev-tools/skills/reviewing-skills",
      plugin: "dev-tools",
    },
    { name: "example", dir: "skills/example", plugin: null },
    { name: "unfinished", dir: "skills/unfinished", plugin: null },
  ]);
  assert.equal(
    rubricPath(root),
    "plugins/dev-tools/skills/reviewing-skills/references/skill-best-practices.md",
  );
  const result = validateAll(root);
  assert.equal(result.count, 4);
  assert.match(
    result.errors.join("\n"),
    /skills\/unfinished\/ is missing SKILL.md/,
  );
});

test("paths map to the skill folder that contains them", () => {
  const example = { name: "example", dir: "skills/example", plugin: null };
  const linting = {
    name: "linting",
    dir: "plugins/dev-tools/skills/linting",
    plugin: "dev-tools",
  };
  for (const [file, expected] of [
    ["skills/example/SKILL.md", example],
    ["skills/example/skills/nested/SKILL.md", example],
    ["plugins/dev-tools/skills/linting/scripts/run.js", linting],
    ["skills/example", null],
    ["skills/example/", null],
    ["skills/.hidden/SKILL.md", null],
    ["plugins/.hidden/skills/linting/SKILL.md", null],
    ["plugins/dev-tools/.claude-plugin/plugin.json", null],
    ["example/SKILL.md", null],
    ["docs/skills/example/SKILL.md", null],
  ])
    assert.deepEqual(skillOfPath(file), expected, file);
});

test("layout errors are reported and a valid plugin and marketplace pass", (t) => {
  assert.deepEqual(validateAll(pluginFixture(t)), { errors: [], count: 2 });

  const remove = (file) => (root) =>
    fs.rmSync(path.join(root, file), { recursive: true });
  const files = (content) => (root) => write(root, content);
  const entries = (...plugins) =>
    files({ [MARKETPLACE]: { ...marketplace, plugins } });
  for (const [change, ...expected] of [
    [
      files(skillFiles("stray")),
      /stray\/.*skills\/stray\/.*plugins\/<plugin>\/skills\/stray\//,
    ],
    [
      files(skillFiles("skills/linting")),
      /"linting".*plugins\/dev-tools\/skills\/linting\/.*skills\/linting\//,
    ],
    [remove(PLUGIN), /plugin\.json: missing/],
    [
      files({ [PLUGIN]: "{", [MARKETPLACE]: "{" }),
      /plugin\.json: invalid JSON/,
      /marketplace\.json: invalid JSON/,
    ],
    [files({ [PLUGIN]: "null" }), /plugin\.json: must be a JSON object/],
    [
      files({ [PLUGIN]: { ...plugin, name: "other" } }),
      /name must be "dev-tools"/,
    ],
    [
      files(skillFiles("plugins/Dev_Tools/skills/testing")),
      /plugins\/Dev_Tools\/: use a kebab-case/,
    ],
    [files({ [PLUGIN]: { name: "dev-tools" } }), /description must be/],
    [
      files({ [PLUGIN]: { ...plugin, description: "Two\nlines" } }),
      /description must be/,
    ],
    [files({ [PLUGIN]: { ...plugin, version: "1.0.0" } }), /remove version/],
    [remove("plugins/dev-tools/skills"), /dev-tools\/: add at least one skill/],
    [files({ "plugins/dev-tools/bin/run": "" }), /dev-tools\/bin\//],
    [remove(MARKETPLACE), /marketplace\.json: missing/],
    [
      files({ [MARKETPLACE]: "[]" }),
      /marketplace\.json: must be a JSON object/,
    ],
    [
      files({ [MARKETPLACE]: { owner: null } }),
      /: name must/,
      /owner\.name must/,
      /plugins must/,
    ],
    [entries(), /exactly one entry.*"dev-tools"/],
    [entries(entry, entry), /exactly one entry.*"dev-tools"/],
    [entries({ ...entry, name: "other" }), /exactly one entry.*"dev-tools"/],
    [
      entries({ ...entry, source: "plugins/dev-tools" }),
      /exactly one entry.*"dev-tools"/,
    ],
    [
      entries(entry, null, { name: "gone", source: "./plugins/gone" }),
      /source null/,
      /source "\.\/plugins\/gone"/,
    ],
    [
      entries({ ...entry, description: "Something else." }),
      /description.*must match/,
    ],
  ]) {
    const root = pluginFixture(t);
    change(root);
    const errors = validateAll(root).errors.join("\n");
    for (const pattern of expected) assert.match(errors, pattern);
  }
});

test("real YAML rejects malformed syntax and typed placeholders", (t) => {
  for (const meta of [
    "title: [broken\ndiscipline: development\ndate: 2026-10-08\n",
    "title: true\ndiscipline: development\ndate: 2026-10-08\n",
    "title: Example\ndiscipline: [development]\ndate: 2026-10-08\n",
    "title: Example\ndiscipline: development\ndate: 2026-02-30\n",
    "title: Example\ndiscipline: development\ndate: 2026-10-08\ntags: some, tags\n",
    "title: Example\ndiscipline: development\ndate: 2026-10-08\nchangelog: [false]\n",
    "title: Example\ntitle: Duplicate\ndiscipline: development\ndate: 2026-10-08\n",
  ]) {
    assert.ok(validateAll(fixture(t, { meta })).errors.length > 0, meta);
  }
});

test("valid metadata lists and quoted scalar frontmatter pass", (t) => {
  const root = fixture(t, {
    meta: 'title: "Example: YAML"\ndiscipline: development\ndate: 2026-10-08\ntags: [nodejs, "skill authoring"]\nchangelog:\n  - version: 1.0.0\n    date: 2026-10-08\n    summary: Initial release\n',
  });
  assert.deepEqual(validateAll(root).errors, []);
});

test("name and description require strings represented on single source lines", (t) => {
  for (const description of [
    "true",
    "[use, when]",
    ">\n  Use when testing.",
    "|\n  Use when testing.",
    '"Use when\n  testing."',
    "'Use when\n  testing.'",
    "Use when testing\n  continuation",
    '"Use when testing.\\nSecond line."',
    "&text Use when testing.",
  ]) {
    const root = fixture(t, {
      skill: `---\nname: example\ndescription: ${description}\n---\n# Example\n`,
    });
    assert.ok(
      validateAll(root).errors.some((e) => /description/.test(e)),
      description,
    );
  }
  const root = fixture(t, {
    skill:
      '---\nname: example\ndescription: "Use when testing." # valid comment\n---\n',
  });
  assert.equal(
    parseFrontmatter(path.join(root, "skills/example/SKILL.md")).description,
    "Use when testing.",
  );
});

test("unsupported YAML tags fail in frontmatter and metadata before site rendering", (t) => {
  for (const field of ["name", "description"]) {
    const skill = `---\nname: ${field === "name" ? "!unsupported " : ""}example\ndescription: ${field === "description" ? "!unsupported " : ""}Use when validating a fixture.\n---\n# Example\n`;
    assert.match(
      validateAll(fixture(t, { skill })).errors.join("\n"),
      /unsupported YAML tag/,
    );
  }
  for (const meta of [
    "title: !unsupported Example\ndiscipline: development\ndate: 2026-10-08\n",
    "title: Example\ndiscipline: development\ndate: 2026-10-08\ntags: [!unsupported testing]\n",
  ]) {
    assert.match(
      validateAll(fixture(t, { meta })).errors.join("\n"),
      /unsupported YAML tag/,
    );
  }
  const root = fixture(t, {
    skill:
      "---\nname: !!str example\ndescription: !!str Use when validating a fixture.\n---\n# Example\n",
    meta: "title: !!str Example\ndiscipline: development\ndate: 2026-10-08\n",
  });
  assert.deepEqual(validateAll(root).errors, []);
});
