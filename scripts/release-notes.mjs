#!/usr/bin/env node
// Release notes check and extraction for REL-08 (D-24).
//
//   node scripts/release-notes.mjs --check --tag v0.1.0
//   node scripts/release-notes.mjs --tag v0.1.0 --notes-file release-notes.md
//   node scripts/release-notes.mjs --tag v0.1.0 --print
//   node scripts/release-notes.mjs --self-test
//
// Options: --root <dir> (repo root, default cwd), --tag <tag> (or the
// GITHUB_REF_NAME environment variable), --notes-file <path>, --print,
// --check, --self-test.
//
// Behaviour:
// - CHANGELOG.md is split into sections on `## ` headings. Recognised
//   headings are `## Unreleased` and `## <version> - <date>` /
//   `## v<version> - <date>` (Keep-a-Changelog). A section runs until the
//   next `## ` heading.
// - The tag (with or without a leading `v`) must equal the `version: "..."`
//   in package.blood, and a released heading for that version must exist.
//   Before the first release there is no released heading yet: `## Unreleased`
//   stands in for it, only when the tag equals the package version. That is
//   the documented pre-release path; promote Unreleased to a released
//   heading and add docs/upgrade/<major.minor>.md before tagging.
// - A released heading whose section contains `**Breaking:**` entries
//   requires docs/upgrade/<major.minor>.md to exist (e.g. 0.1.md for
//   v0.1.0). The Unreleased pre-release path is exempt from that gate:
//   guides for the first release are written while Unreleased is open.
//   A section with no breaking entries needs no guide.
// - --notes-file writes the matched section body, in the order written
//   (breaking entries first, as they appear), with a single trailing
//   newline, and nothing else. Without --notes-file the notes go to
//   stdout. No text is ever fabricated.
// - An empty matched section fails. A missing tag is a usage error.
// Exit codes: 0 pass, 1 check failure, 2 usage error.
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

const USAGE = `Usage: node scripts/release-notes.mjs [--check] [--tag <tag>] [--notes-file <path>] [--print] [--root <dir>]
       node scripts/release-notes.mjs --self-test
  --check            verify tag, package version, heading and guide
  --tag <tag>        release tag, e.g. v0.1.0 (default: $GITHUB_REF_NAME)
  --notes-file <path> write the matched section to this file
  --print            print the matched section to stdout
  --root <dir>       repo root (default: current directory)
  --self-test        run fixture cases and exit non-zero on any failure
`;

class UsageError extends Error {}

function parseChangelog(text) {
  const lines = text.replace(/\r\n?/g, '\n').split('\n');
  const sections = [];
  let current = null;
  for (let i = 0; i < lines.length; i++) {
    const heading = lines[i].match(/^##\s+(.+?)\s*$/);
    if (heading) {
      if (current) sections.push(current);
      const title = heading[1];
      const unreleased = /^Unreleased$/i.test(title);
      const released = !unreleased && title.match(/^(?:v)?(\d+\.\d+\.\d+)(?:\s*-\s*.+)?$/);
      current = {
        title,
        kind: unreleased ? 'unreleased' : released ? 'released' : 'other',
        version: released ? released[1] : null,
        headingLine: i + 1,
        bodyLines: [],
      };
      continue;
    }
    if (current) current.bodyLines.push(lines[i]);
  }
  if (current) sections.push(current);
  return sections;
}

function sectionBody(section) {
  const body = section.bodyLines.join('\n').replace(/^\n+/, '').replace(/\n+$/, '');
  return body ? `${body}\n` : '';
}

function readPackageVersion(root) {
  let text;
  try {
    text = readFileSync(join(root, 'package.blood'), 'utf8');
  } catch {
    throw new Error(`package.blood: not found under ${root}`);
  }
  const version = text.match(/version:\s*"([^"]+)"/);
  if (!version) throw new Error('package.blood: no `version: "..."` line found');
  return version[1];
}

function normalizeTag(tag) {
  if (!tag) throw new UsageError('a tag is required: pass --tag <tag> or set GITHUB_REF_NAME');
  const version = String(tag).replace(/^v/, '');
  if (!/^\d+\.\d+\.\d+$/.test(version)) {
    throw new UsageError(`invalid tag ${tag}: expected vX.Y.Z or X.Y.Z`);
  }
  return version;
}

// Resolve the section for a tag. Throws on any failure; returns the section
// and the tag version on success. The guide gate applies to released
// headings only (see the header comment).
export function resolveRelease(root, tag) {
  const version = normalizeTag(tag);
  let changelog;
  try {
    changelog = readFileSync(join(root, 'CHANGELOG.md'), 'utf8');
  } catch {
    throw new Error('CHANGELOG.md: not found under ' + root);
  }
  const packageVersion = readPackageVersion(root);
  if (version !== packageVersion) {
    throw new Error(`tag ${tag} is version ${version}, but package.blood has ${packageVersion}`);
  }
  const sections = parseChangelog(changelog);
  const released = sections.find((s) => s.kind === 'released' && s.version === version);
  let section = released;
  let via = 'released heading';
  if (!section) {
    const unreleased = sections.find((s) => s.kind === 'unreleased');
    if (unreleased) {
      // Pre-release path: Unreleased stands in for a heading not yet
      // written. The tag already equals the package version above.
      section = unreleased;
      via = 'Unreleased (pre-release)';
    } else {
      const newest = sections.find((s) => s.kind === 'released');
      if (newest) {
        throw new Error(
          `CHANGELOG.md: no heading for ${version}; newest released heading is ${newest.version} (## ${newest.title})`,
        );
      }
      throw new Error(`CHANGELOG.md: no heading for ${version} and no ## Unreleased section`);
    }
  }
  if (!sectionBody(section).trim()) {
    throw new Error(`CHANGELOG.md: the section for ${version} (${section.title}) is empty`);
  }
  if (section.kind === 'released' && sectionBody(section).includes('**Breaking:**')) {
    const guide = `docs/upgrade/${version.split('.').slice(0, 2).join('.')}.md`;
    if (!existsSync(join(root, guide))) {
      throw new Error(`CHANGELOG.md: section for ${version} has **Breaking:** entries, but ${guide} is missing`);
    }
  }
  return { version, section, via, notes: sectionBody(section) };
}

function runCheck(root, tag) {
  const { version, section, via } = resolveRelease(root, tag);
  console.log(`ok: tag ${tag} matches package.blood ${version} and CHANGELOG.md section "## ${section.title}" (${via})`);
}

function extractNotes(root, tag, notesFile) {
  const { version, section, via, notes } = resolveRelease(root, tag);
  if (notesFile) {
    writeFileSync(notesFile, notes);
    console.log(`ok: wrote release notes for ${version} (## ${section.title}, ${via}) to ${notesFile}`);
  } else {
    process.stdout.write(notes);
  }
}

function fixtureRoot() {
  return mkdtempSync(join(tmpdir(), 'kardio-release-notes-'));
}

function writeFixture(root, { changelog, packageVersion, guides = [] }) {
  writeFileSync(join(root, 'package.blood'), `Package {\n    name: "kardio"\n    version: "${packageVersion}"\n}\n`);
  writeFileSync(join(root, 'CHANGELOG.md'), changelog);
  if (guides.length) {
    mkdirSync(join(root, 'docs', 'upgrade'), { recursive: true });
    for (const guide of guides) {
      writeFileSync(join(root, 'docs', 'upgrade', guide), `# Upgrade guide for ${guide}\n`);
    }
  }
}

function selfTest() {
  const failures = [];
  const cases = [];

  const expectPass = (name, fn) => {
    try {
      fn();
      cases.push(`pass: ${name}`);
    } catch (e) {
      failures.push(`${name}: expected pass, got failure: ${e.message}`);
    }
  };
  const expectFail = (name, fn) => {
    try {
      fn();
      failures.push(`${name}: expected failure, but it passed`);
    } catch {
      cases.push(`fail (as expected): ${name}`);
    }
  };

  const make = (opts) => {
    const root = fixtureRoot();
    writeFixture(root, opts);
    return root;
  };

  const cleanup = (root) => rmSync(root, { recursive: true, force: true });

  // Matching released heading, with and without the v prefix on the heading.
  expectPass('released heading ## 1.2.3 - date matches tag v1.2.3', () => {
    const root = make({
      changelog: '# Changelog\n\n## 1.2.3 - 2026-12-30\n\n- Fixed a thing.\n',
      packageVersion: '1.2.3',
    });
    try { resolveRelease(root, 'v1.2.3'); } finally { cleanup(root); }
  });
  expectPass('released heading ## v1.2.3 - date matches tag 1.2.3 (plain tag)', () => {
    const root = make({
      changelog: '# Changelog\n\n## v1.2.3 - 2026-12-30\n\n- Fixed a thing.\n',
      packageVersion: '1.2.3',
    });
    try { resolveRelease(root, '1.2.3'); } finally { cleanup(root); }
  });

  // Unreleased pre-release path.
  expectPass('Unreleased + matching package version passes (pre-release, Breaking exempt from guide gate)', () => {
    const root = make({
      changelog: '# Changelog\n\n## Unreleased\n\n### Breaking\n\n- **Breaking:** something changed.\n',
      packageVersion: '1.2.3',
    });
    try { resolveRelease(root, 'v1.2.3'); } finally { cleanup(root); }
  });

  // Tag / package version mismatch.
  expectFail('tag v1.2.4 vs package 1.2.3 fails', () => {
    const root = make({
      changelog: '# Changelog\n\n## Unreleased\n\n- Something.\n',
      packageVersion: '1.2.3',
    });
    try { resolveRelease(root, 'v1.2.4'); } finally { cleanup(root); }
  });

  // Missing heading for a released version (no Unreleased to fall back on).
  expectFail('released version with only an older heading fails', () => {
    const root = make({
      changelog: '# Changelog\n\n## 1.2.2 - 2026-12-29\n\n- Fixed a thing.\n',
      packageVersion: '1.2.3',
    });
    try { resolveRelease(root, 'v1.2.3'); } finally { cleanup(root); }
  });

  // Breaking entries need a guide for released headings.
  expectFail('released section with **Breaking:** and no docs/upgrade/1.2.md fails', () => {
    const root = make({
      changelog: '# Changelog\n\n## 1.2.3 - 2026-12-30\n\n- **Breaking:** something changed.\n',
      packageVersion: '1.2.3',
    });
    try { resolveRelease(root, 'v1.2.3'); } finally { cleanup(root); }
  });
  expectPass('released section with **Breaking:** and docs/upgrade/1.2.md passes', () => {
    const root = make({
      changelog: '# Changelog\n\n## 1.2.3 - 2026-12-30\n\n- **Breaking:** something changed.\n',
      packageVersion: '1.2.3',
      guides: ['1.2.md'],
    });
    try { resolveRelease(root, 'v1.2.3'); } finally { cleanup(root); }
  });
  expectPass('released section with no breaking entries needs no guide', () => {
    const root = make({
      changelog: '# Changelog\n\n## 1.2.3 - 2026-12-30\n\n- Fixed a thing.\n',
      packageVersion: '1.2.3',
    });
    try { resolveRelease(root, 'v1.2.3'); } finally { cleanup(root); }
  });

  // Empty sections fail.
  expectFail('empty released section fails', () => {
    const root = make({
      changelog: '# Changelog\n\n## 1.2.3 - 2026-12-30\n\n## 1.2.2 - 2026-12-29\n\n- Fixed a thing.\n',
      packageVersion: '1.2.3',
    });
    try { resolveRelease(root, 'v1.2.3'); } finally { cleanup(root); }
  });
  expectFail('empty Unreleased section fails', () => {
    const root = make({
      changelog: '# Changelog\n\n## Unreleased\n',
      packageVersion: '1.2.3',
    });
    try { resolveRelease(root, 'v1.2.3'); } finally { cleanup(root); }
  });

  // Missing tag is a usage error.
  expectFail('missing tag is a usage error', () => {
    const root = make({
      changelog: '# Changelog\n\n## Unreleased\n\n- Something.\n',
      packageVersion: '1.2.3',
    });
    try { resolveRelease(root, null); } finally { cleanup(root); }
  });
  expectFail('malformed tag is a usage error', () => {
    const root = make({
      changelog: '# Changelog\n\n## Unreleased\n\n- Something.\n',
      packageVersion: '1.2.3',
    });
    try { resolveRelease(root, 'v1.2'); } finally { cleanup(root); }
  });

  // Deterministic extraction, preserving order (breaking first, as written).
  expectPass('extraction is byte-deterministic and preserves section order', () => {
    const root = make({
      changelog:
        '# Changelog\n\n## Unreleased\n\n### Breaking\n\n- **Breaking:** first.\n- **Breaking:** second.\n\n### Works\n\n- Works now.\n\n## 1.2.2 - 2026-12-29\n\n- Old.\n',
      packageVersion: '1.2.3',
    });
    try {
      const first = resolveRelease(root, 'v1.2.3').notes;
      const second = resolveRelease(root, 'v1.2.3').notes;
      if (first !== second) throw new Error('two extractions differ');
      if (!first.includes('**Breaking:** first.') || !first.includes('Works now.')) {
        throw new Error('extraction lost content');
      }
      if (first.indexOf('**Breaking:** first.') > first.indexOf('Works now.')) {
        throw new Error('extraction did not preserve order');
      }
      if (!first.endsWith('\n') || first.endsWith('\n\n')) throw new Error('extraction must end with exactly one newline');
    } finally { cleanup(root); }
  });

  if (failures.length) {
    console.error('release-notes --self-test failed:');
    for (const f of failures) console.error(`- ${f}`);
    for (const c of cases) console.log(c);
    process.exit(1);
  }
  for (const c of cases) console.log(c);
  console.log('release-notes --self-test: ok');
}

function main(argv) {
  let check = false;
  let print = false;
  let selfTestFlag = false;
  let root = process.cwd();
  let tag = null;
  let notesFile = null;
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--check') check = true;
    else if (arg === '--print') print = true;
    else if (arg === '--self-test') selfTestFlag = true;
    else if (arg === '--tag') {
      if (!argv[++i]) { console.error('error: --tag needs a value'); process.stderr.write(USAGE); process.exit(2); }
      tag = argv[i];
    } else if (arg === '--root') {
      if (!argv[++i]) { console.error('error: --root needs a value'); process.stderr.write(USAGE); process.exit(2); }
      root = resolve(argv[i]);
    } else if (arg === '--notes-file') {
      if (!argv[++i]) { console.error('error: --notes-file needs a path'); process.stderr.write(USAGE); process.exit(2); }
      notesFile = argv[i];
    } else if (arg === '--help' || arg === '-h') { process.stdout.write(USAGE); return; }
    else { console.error(`unknown argument: ${arg}`); process.stderr.write(USAGE); process.exit(2); }
  }
  if (selfTestFlag) { selfTest(); return; }
  if (!tag && process.env.GITHUB_REF_NAME) tag = process.env.GITHUB_REF_NAME;
  if (!tag) { console.error('error: a tag is required: pass --tag <tag> or set GITHUB_REF_NAME'); process.stderr.write(USAGE); process.exit(2); }
  try {
    if (check && !notesFile && !print) { runCheck(root, tag); return; }
    if (check) runCheck(root, tag);
    if (notesFile) extractNotes(root, tag, notesFile);
    else if (print || !check) extractNotes(root, tag, null);
  } catch (e) {
    if (e instanceof UsageError) { console.error(`error: ${e.message}`); process.stderr.write(USAGE); process.exit(2); }
    console.error(`error: ${e.message}`);
    process.exit(1);
  }
}

main(process.argv.slice(2));
