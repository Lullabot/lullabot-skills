#!/usr/bin/env node

const fs = require("node:fs");
const path = require("node:path");
const YAML = require("yaml");

const ROOT = path.resolve(__dirname, "..");
// Repository tooling is not part of the published skill bundle. Keep discovery
// shared by structural, submission, and advisory checks.
const SKIP_DIRS = new Set([
  ".git",
  ".github",
  ".agents",
  ".ai",
  ".apm-local",
  ".claude",
  ".codex",
  ".vscode",
  "apm_modules",
  "node_modules",
  "scripts",
]);
const VALID_DISCIPLINES = new Set([
  "development",
  "content-strategy",
  "design",
  "project-management",
  "quality-assurance",
  "sales-marketing",
]);

function readFile(filePath) {
  return fs.readFileSync(filePath, "utf8");
}

function splitFrontmatter(raw) {
  const match = raw.match(/^---[ \t]*\r?\n([\s\S]*?)^---[ \t]*(?:\r?\n|$)/m);
  if (!match || match.index !== 0)
    return { yaml: null, body: raw, bodyLine: 1 };
  return {
    yaml: match[1],
    body: raw.slice(match[0].length),
    bodyLine: match[0].split("\n").length,
  };
}

function parseYamlDocument(raw, filePath) {
  const doc = YAML.parseDocument(raw, {
    uniqueKeys: true,
    keepSourceTokens: true,
  });
  if (doc.errors.length)
    throw new Error(`${filePath}: invalid YAML: ${doc.errors[0].message}`);
  // The public site's js-yaml loader rejects unknown tags; yaml reports them as warnings.
  if (doc.warnings.some((warning) => warning.code === "TAG_RESOLVE_FAILED"))
    throw new Error(`${filePath}: unsupported YAML tag`);
  if (!YAML.isMap(doc.contents))
    throw new Error(`${filePath}: metadata must be a YAML mapping`);
  return doc;
}

// Retain the export name used by the advisory checker; parsing is now real YAML.
function parseSimpleYaml(raw, filePath = "metadata") {
  return parseYamlDocument(raw, filePath).toJS({ maxAliasCount: 50 });
}

function parseFrontmatter(filePath) {
  const { yaml } = splitFrontmatter(readFile(filePath));
  if (yaml === null)
    throw new Error(`${filePath}: must start with closed YAML frontmatter`);
  const doc = parseYamlDocument(yaml, filePath);
  const data = doc.toJS({ maxAliasCount: 50 });
  for (const field of ["name", "description"]) {
    const pair = doc.contents.items.find((item) => item.key.value === field);
    const value = pair?.value;
    const source =
      pair && value?.range ? yaml.slice(pair.key.range[0], value.range[1]) : "";
    if (
      !YAML.isScalar(value) ||
      typeof data[field] !== "string" ||
      !data[field].trim() ||
      /[\r\n]/.test(data[field]) ||
      /[\r\n]/.test(source) ||
      value.anchor ||
      value.type === "BLOCK_FOLDED" ||
      value.type === "BLOCK_LITERAL" ||
      !new RegExp(`^${field}:[ \\t]+\\S`).test(source)
    ) {
      throw new Error(
        `${filePath}: ${field} must be a nonempty string scalar on one source line`,
      );
    }
  }
  return data;
}

// The source of truth for the repository layout. A skill lives in one of:
//   skills/<skill>/                    not part of any plugin
//   plugins/<plugin>/skills/<skill>/   part of that plugin
// Other scripts find skills through these functions, not by parsing paths.
const SKILL_PATH = /^(?:plugins\/([^/.][^/]*)\/)?skills\/([^/.][^/]*)\/./;
const MARKETPLACE = ".claude-plugin/marketplace.json";

// Maps a repo-relative path inside a skill folder to that skill's record.
function skillOfPath(repoPath) {
  const match = repoPath.match(SKILL_PATH);
  if (!match) return null;
  const [, plugin = null, name] = match;
  const parent = plugin ? `plugins/${plugin}/skills` : "skills";
  return { name, dir: `${parent}/${name}`, plugin };
}

function listFolders(root, dir = "") {
  const absolute = path.join(root, dir);
  if (!fs.existsSync(absolute)) return [];
  return fs
    .readdirSync(absolute, { withFileTypes: true })
    .filter((entry) => entry.isDirectory() && !entry.name.startsWith("."))
    .map((entry) => entry.name);
}

// Includes folders without a SKILL.md so the validator can report them.
function listSkills(root = ROOT) {
  const parents = [
    "skills",
    ...listFolders(root, "plugins").map((plugin) => `plugins/${plugin}/skills`),
  ];
  return parents
    .flatMap((parent) =>
      listFolders(root, parent).map((name) => `${parent}/${name}`),
    )
    .sort()
    .map((dir) => skillOfPath(`${dir}/SKILL.md`));
}

// The authoring rubric's path, or null if there's no reviewing-skills skill.
function rubricPath(root = ROOT) {
  const skill = listSkills(root).find(
    ({ name }) => name === "reviewing-skills",
  );
  return skill ? `${skill.dir}/references/skill-best-practices.md` : null;
}

function nonemptyString(value) {
  return typeof value === "string" && value.trim().length > 0;
}

function validDate(value) {
  return (
    typeof value === "string" &&
    /^\d{4}-\d{2}-\d{2}$/.test(value) &&
    !Number.isNaN(Date.parse(value)) &&
    new Date(value).toISOString().slice(0, 10) === value
  );
}

function validateMetadata(meta, file, errors) {
  if (!nonemptyString(meta.title))
    errors.push(`${file}: title must be a nonempty string`);
  if (!validDate(meta.date))
    errors.push(`${file}: date must be a valid YYYY-MM-DD string`);
  if (!VALID_DISCIPLINES.has(meta.discipline))
    errors.push(
      `${file}: discipline must be one allowed scalar (${[...VALID_DISCIPLINES].join(", ")})`,
    );
  if (
    "tags" in meta &&
    (!Array.isArray(meta.tags) || !meta.tags.every(nonemptyString))
  )
    errors.push(`${file}: tags must be a list of nonempty strings`);
  if ("version" in meta && !nonemptyString(meta.version))
    errors.push(`${file}: version must be a nonempty string`);
  if ("lastUpdated" in meta && !validDate(meta.lastUpdated))
    errors.push(`${file}: lastUpdated must be a valid YYYY-MM-DD string`);
  if (
    "changelog" in meta &&
    (!Array.isArray(meta.changelog) ||
      !meta.changelog.every(
        (entry) =>
          entry &&
          typeof entry === "object" &&
          !Array.isArray(entry) &&
          nonemptyString(entry.version) &&
          validDate(entry.date) &&
          nonemptyString(entry.summary),
      ))
  ) {
    errors.push(
      `${file}: changelog must be a list of entries with string version, valid date, and nonempty summary`,
    );
  }
}

function readManifest(root, file, errors) {
  const absolute = path.join(root, file);
  if (!fs.existsSync(absolute)) {
    errors.push(`${file}: missing; plugins need this file`);
    return null;
  }
  try {
    const data = JSON.parse(readFile(absolute));
    if (data && typeof data === "object" && !Array.isArray(data)) return data;
    errors.push(`${file}: must be a JSON object`);
  } catch (error) {
    errors.push(`${file}: invalid JSON: ${error.message}`);
  }
  return null;
}

function validatePlugin(root, plugin, skills, errors) {
  const dir = `plugins/${plugin}`;
  if (!/^[a-z0-9]+(-[a-z0-9]+)*$/.test(plugin))
    errors.push(
      `${dir}/: use a kebab-case plugin name, such as "my-plugin", for the folder and its manifests`,
    );
  if (!skills.some((skill) => skill.plugin === plugin))
    errors.push(`${dir}/: add at least one skill in ${dir}/skills/<name>/`);
  if (fs.existsSync(path.join(root, dir, "bin")))
    errors.push(
      `${dir}/bin/: move executables into a skill's scripts/ folder; plugins can't have a top-level bin/ folder`,
    );
  const file = `${dir}/.claude-plugin/plugin.json`;
  const manifest = readManifest(root, file, errors);
  if (!manifest) return null;
  if (manifest.name !== plugin)
    errors.push(`${file}: name must be "${plugin}" to match its folder`);
  if (
    !nonemptyString(manifest.description) ||
    /[\r\n]/.test(manifest.description)
  )
    errors.push(`${file}: description must be a nonempty single-line string`);
  if ("version" in manifest)
    errors.push(`${file}: remove version; plugins aren't versioned yet`);
  return manifest;
}

// manifests maps each plugin folder's name to its plugin.json, or to null if
// that couldn't be read.
function validateMarketplace(root, manifests, errors) {
  const marketplace = readManifest(root, MARKETPLACE, errors);
  if (!marketplace) return;
  if (!nonemptyString(marketplace.name))
    errors.push(`${MARKETPLACE}: name must be a nonempty string`);
  if (!nonemptyString(marketplace.owner?.name))
    errors.push(`${MARKETPLACE}: owner.name must be a nonempty string`);
  if (!Array.isArray(marketplace.plugins)) {
    errors.push(`${MARKETPLACE}: plugins must be a list with every plugin`);
    return;
  }
  const sources = new Set();
  for (const [plugin, manifest] of manifests) {
    const source = `./plugins/${plugin}`;
    sources.add(source);
    const entries = marketplace.plugins.filter(
      (entry) => entry?.name === plugin || entry?.source === source,
    );
    const [entry] = entries;
    if (
      entries.length !== 1 ||
      entry.name !== plugin ||
      entry.source !== source
    )
      errors.push(
        `${MARKETPLACE}: plugins must have exactly one entry for "${plugin}", with that name and source "${source}"`,
      );
    else if (
      manifest &&
      "description" in entry &&
      entry.description !== manifest.description
    )
      errors.push(
        `${MARKETPLACE}: description of "${plugin}" must match its plugin.json, or be removed`,
      );
  }
  for (const entry of marketplace.plugins) {
    if (!sources.has(entry?.source))
      errors.push(
        `${MARKETPLACE}: source ${JSON.stringify(entry?.source ?? null)} isn't a plugin in this repository; use "./plugins/<plugin>" or remove the entry`,
      );
  }
}

function validateLayout(root, skills, errors) {
  for (const folder of listFolders(root)) {
    if (fs.existsSync(path.join(root, folder, "SKILL.md")))
      errors.push(
        `${folder}/: move this skill to skills/${folder}/, or to plugins/<plugin>/skills/${folder}/ if it belongs to a plugin`,
      );
  }
  for (const [name, matches] of Map.groupBy(skills, (skill) => skill.name)) {
    if (matches.length > 1)
      errors.push(
        `Skill name "${name}" is used by ${matches.map(({ dir }) => `${dir}/`).join(" and ")}; rename or remove one`,
      );
  }
  const manifests = new Map(
    listFolders(root, "plugins").map((plugin) => [
      plugin,
      validatePlugin(root, plugin, skills, errors),
    ]),
  );
  if (manifests.size) validateMarketplace(root, manifests, errors);
}

function validateAll(root = ROOT) {
  const errors = [];
  const skills = listSkills(root);
  validateLayout(root, skills, errors);
  for (const { name, dir } of skills) {
    const skillFile = path.join(root, dir, "SKILL.md");
    const metaFile = path.join(root, dir, "meta.yml");
    for (const file of [skillFile, metaFile]) {
      if (!fs.existsSync(file))
        errors.push(`${dir}/ is missing ${path.basename(file)}`);
    }
    if (fs.existsSync(skillFile)) {
      try {
        const frontmatter = parseFrontmatter(skillFile);
        if (frontmatter.name !== name)
          errors.push(
            `${dir}/SKILL.md: name "${frontmatter.name}" must match directory name "${name}"`,
          );
      } catch (error) {
        errors.push(error.message.replaceAll(root + path.sep, ""));
      }
    }
    if (fs.existsSync(metaFile)) {
      try {
        validateMetadata(
          parseSimpleYaml(readFile(metaFile), `${dir}/meta.yml`),
          `${dir}/meta.yml`,
          errors,
        );
      } catch (error) {
        errors.push(error.message);
      }
    }
  }
  return { errors, count: skills.length };
}

module.exports = {
  ROOT,
  SKIP_DIRS,
  VALID_DISCIPLINES,
  readFile,
  splitFrontmatter,
  parseFrontmatter,
  parseSimpleYaml,
  listSkills,
  skillOfPath,
  rubricPath,
  validateAll,
};

if (require.main === module) {
  const { errors, count } = validateAll();
  if (errors.length) {
    console.error("Skill validation failed:");
    for (const error of errors) console.error(`- ${error}`);
    process.exitCode = 1;
  } else {
    console.log(`Validated ${count} skill(s).`);
  }
}
