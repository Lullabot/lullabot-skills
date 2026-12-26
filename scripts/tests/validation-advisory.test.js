const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { reviewSkill, resolveTargets } = require("../review-skill.js");
function fixture(t, description, body) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), "skill-advisory-"));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  fs.mkdirSync(path.join(root, "skills/example/references"), {
    recursive: true,
  });
  fs.writeFileSync(
    path.join(root, "skills/example/SKILL.md"),
    `---\nname: example\ndescription: ${description}\n---\n` + body,
  );
  fs.writeFileSync(
    path.join(root, "skills/example/references/exists.md"),
    "Reference documentation.\n",
  );
  return root;
}

test("XML tags and missing local references remain mechanical advisory findings", (t) => {
  const root = fixture(
    t,
    '"Use when <trigger>validating</trigger> skills and metadata."',
    "[Valid](references/exists.md)\n[Missing](references/missing.md)\n[External](https://example.org/missing.md)\n",
  );
  const result = reviewSkill("skills/example", root);
  assert.ok(result.findings.some((f) => /XML/.test(f.msg)));
  assert.ok(result.findings.some((f) => /references\/missing.md/.test(f.msg)));
  assert.ok(
    !result.findings.some((f) =>
      /references\/exists.md.*missing|https.*missing/.test(f.msg),
    ),
  );
});

test("invalid scalar types do not crash the advisory reviewer", (t) => {
  const root = fixture(t, "[not, scalar]", "# Example\n");
  assert.doesNotThrow(() => reviewSkill("skills/example", root));
});

test("CLI targets accept skill names and folder paths and default to the full bundle", () => {
  const skills = [
    { name: "adr-review", dir: "plugins/dev/skills/adr-review" },
    { name: "humanizer", dir: "skills/humanizer" },
  ];
  assert.deepEqual(
    resolveTargets(
      [
        "humanizer",
        "skills/humanizer/",
        "./skills/humanizer",
        "adr-review/",
        "unknown",
      ],
      skills,
    ),
    ["skills/humanizer", "plugins/dev/skills/adr-review", "unknown"],
  );
  assert.deepEqual(resolveTargets([], skills), [
    "plugins/dev/skills/adr-review",
    "skills/humanizer",
  ]);
  assert.match(reviewSkill("unknown").findings[0].msg, /SKILL\.md not found/);
});
