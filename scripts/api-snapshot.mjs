#!/usr/bin/env node
// Public API / CLI contract snapshot for REL-07 (D-23).
//
//   node scripts/api-snapshot.mjs --write
//   node scripts/api-snapshot.mjs --check
//   node scripts/api-snapshot.mjs --self-test
//
// Options: --root <dir> (repo root, default cwd), --baseline <dir>
// (directory holding public.txt and cli.txt; used by --check instead of
// the last tag / committed baseline), --kardio-bin <path> (default
// ./kardio-bin under --root, or $KARDIO_BIN).
//
// Policy (also recorded in docs/IMPLEMENTATION-NOTES.md):
// - api/public.txt: sorted `api <kind> <name> | <signature>` lines from
//   `blood map --sig --json src`, keeping only `visibility === "pub"`,
//   excluding paths ending in `_tests.blood` and names starting with
//   `kardio.cli.`. `kardio.cli.*` are CLI-support internals, not the
//   public library API; the CLI contract lives in api/cli.txt. Limitation:
//   many root src/ library modules declare `namespace kardio.cli`
//   (templates, checks, config, parse, lower, errors, ...), so renames
//   or removals of their `pub` names are excluded from api/public.txt
//   and are not caught by the symbol snapshot. `api/cli.txt` covers the
//   command surface; this trade-off is a known gap for the owner.
// - Function kinds use the compiler `sig` (needs/fails included).
//   Non-function kinds (struct, enum, service, layer, trait, refined,
//   impl, const) use batched `blood show NAME... --json` text, with
//   volatile fields (hash, file, line numbers) dropped and whitespace
//   collapsed, so formatting-only changes do not count as a break.
// - api/cli.txt: sorted stable tokens only — command names, accepted
//   `--flag` tokens per command, the documented exit codes 0/1/2/3,
//   and per schema `schema_version` const and `$id`. No raw help prose.
// - --check baseline: if `git describe --tags --abbrev=0` returns a tag,
//   read `<tag>:api/public.txt` / `<tag>:api/cli.txt` via `git show`.
//   A missing baseline at the tag fails with a clear instruction.
//   If no tag exists, read the committed baseline (git show HEAD:api/...,
//   falling back to the file on disk). An empty or missing baseline
//   fails with a baseline-missing error.
// - Added lines are allowed. Removed or changed lines are breaks:
//   every removed/changed item must have its exact name/command/flag/
//   exit/schema token on a `**Changed:**` line or in a
//   `## Changed without a break` bullet in some docs/upgrade/*.md
//   (README.md excluded — it only carries the template). Exact byte
//   match of the token; guide ids alone are not enough. Fail exit 1
//   listing every undeclared change.
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';

const USAGE = `Usage: node scripts/api-snapshot.mjs (--write | --check | --self-test)
  --root <dir>          repo root (default: current directory)
  --baseline <dir>      baseline dir holding public.txt and cli.txt
  --kardio-bin <path>   kardio binary (default: ./kardio-bin, or $KARDIO_BIN)
`;

function run(file, args, opts = {}) {
  return execFileSync(file, args, { encoding: 'utf8', maxBuffer: 64 * 1024 * 1024, stdio: 'pipe', ...opts });
}

function tryRun(file, args, opts = {}) {
  try {
    return { code: 0, out: run(file, args, opts) };
  } catch (e) {
    return { code: e.status ?? 1, out: e.stdout ? String(e.stdout) : '' };
  }
}

export function requireNonEmptyBaseline(baseline) {
  if (!baseline.public.length || !baseline.cli.length) {
    throw new Error('baseline-missing: baseline files are empty; run node scripts/api-snapshot.mjs --write first');
  }
  return baseline;
}

const normalize = (text) => String(text).replace(/\r\n?/g, '\n').trim().replace(/\s+/g, ' ');

export function snapshotPublicApi(root) {
  let parsed;
  try {
    parsed = JSON.parse(run('blood', ['map', '--sig', '--json', 'src'], { cwd: root }));
  } catch (e) {
    throw new Error(`blood map --sig --json src failed in ${root}: ${e.message}`);
  }
  const entries = (parsed.sigs ?? []).filter(
    (e) => e.visibility === 'pub' && !String(e.file ?? '').endsWith('_tests.blood') && !String(e.name ?? '').startsWith('kardio.cli.'),
  );
  const fnLines = [];
  const nonFn = [];
  for (const e of entries) {
    if (e.kind === 'fn') fnLines.push(`api ${e.kind} ${e.name} | ${normalize(e.sig ?? '')}`);
    else nonFn.push(e);
  }
  if (nonFn.length) {
    let shown;
    try {
      shown = JSON.parse(run('blood', ['show', ...nonFn.map((e) => e.name), '--json'], { cwd: root }));
    } catch (e) {
      throw new Error(`blood show for non-function kinds failed: ${e.message}`);
    }
    const byName = new Map((shown.items ?? []).map((item) => [item.name, item.text]));
    for (const e of nonFn) {
      const text = byName.get(e.name);
      if (text === undefined) throw new Error(`blood show returned no entry for ${e.name}`);
      fnLines.push(`api ${e.kind} ${e.name} | ${normalize(text)}`);
    }
  }
  return fnLines.sort();
}

export function snapshotCli(root, kardioBin) {
  if (!existsSync(kardioBin)) {
    throw new Error(
      `kardio binary not found at ${kardioBin}; build it first with: blood build kardio_cli.cli.main -o ./kardio-bin`,
    );
  }
  const help = run(kardioBin, ['--help']);
  const commands = [];
  let inCommands = false;
  for (const line of help.split('\n')) {
    if (/^Commands:/.test(line)) { inCommands = true; continue; }
    if (inCommands) {
      const m = line.match(/^\s{4}(\S+)/);
      if (m) commands.push(m[1]);
      else if (line.trim() === '') continue;
      else if (/^Options:/.test(line)) break;
    }
  }
  if (!commands.length) throw new Error('could not parse commands from kardio --help');
  const subcommands = [];
  if (commands.includes('db')) {
    const dbHelp = run(kardioBin, ['db', '--help']);
    let inSubs = false;
    for (const line of dbHelp.split('\n')) {
      if (/^Subcommands:/.test(line)) { inSubs = true; continue; }
      if (inSubs) {
        const m = line.match(/^\s{4}(\S+)/);
        if (m) subcommands.push(m[1]);
        else if (line.trim() === '') continue;
        else if (/^Options:/.test(line)) break;
      }
    }
  }
  const lines = new Set();
  const flagArgs = (text) => [...new Set([...text.matchAll(/(--[a-z][a-z0-9-]*)/g)].map((m) => m[1]))].sort();
  for (const cmd of commands) {
    lines.add(`command ${cmd}`);
    for (const flag of flagArgs(run(kardioBin, [cmd, '--help']))) lines.add(`flag ${cmd} ${flag}`);
  }
  for (const sub of subcommands) {
    lines.add(`command db.${sub}`);
    for (const flag of flagArgs(run(kardioBin, ['db', sub, '--help']))) lines.add(`flag db.${sub} ${flag}`);
  }
  // Documented exit-code contract (docs/CLI.md:34-40). Help text does not
  // state exit codes, so the table is a fixed documented contract here.
  lines.add('exit 0 success');
  lines.add('exit 1 findings or work remains');
  lines.add('exit 2 usage or config error');
  lines.add('exit 3 internal error');
  const schemaDir = join(root, 'schemas');
  if (!existsSync(schemaDir)) throw new Error(`schemas directory not found: ${schemaDir}`);
  for (const file of readdirSync(schemaDir).filter((f) => f.endsWith('.schema.json')).sort()) {
    const doc = JSON.parse(readFileSync(join(schemaDir, file), 'utf8'));
    const version = doc.properties?.schema_version?.const;
    if (typeof version !== 'string' || typeof doc.$id !== 'string') {
      throw new Error(`schema ${file} has no schema_version const or $id`);
    }
    lines.add(`schema ${file} schema_version=${version} $id=${doc.$id}`);
  }
  return [...lines].sort();
}

// Key for a snapshot line: everything before ` | ` for public.txt;
// the first two tokens for `command`/`exit`/`schema` lines and the
// first three tokens for `flag` lines in cli.txt.
function lineKey(line) {
  const bar = line.indexOf(' | ');
  if (bar !== -1) return line.slice(0, bar);
  const parts = line.split(' ');
  return parts[0] === 'flag' ? parts.slice(0, 3).join(' ') : parts.slice(0, 2).join(' ');
}

function tokenForKey(key) {
  const parts = key.split(' ');
  if (parts[0] === 'api') return parts[2]; // name
  if (parts[0] === 'flag') return parts[2]; // --flag
  if (parts[0] === 'command') return parts[1];
  if (parts[0] === 'exit') return `${parts[0]} ${parts[1]}`;
  if (parts[0] === 'schema') return parts[1];
  return key;
}

// Returns { added, removed, changed } where changed entries are
// { key, baseline, current } and removed entries are { key, baseline }.
export function diffLines(baseline, current) {
  const baseMap = new Map();
  for (const line of baseline) baseMap.set(lineKey(line), line);
  const curMap = new Map();
  for (const line of current) curMap.set(lineKey(line), line);
  const added = [];
  const removed = [];
  const changed = [];
  for (const [key, line] of curMap) {
    if (!baseMap.has(key)) added.push(line);
    else if (baseMap.get(key) !== line) changed.push({ key, baseline: baseMap.get(key), current: line });
  }
  for (const [key, line] of baseMap) {
    if (!curMap.has(key)) removed.push({ key, baseline: line });
  }
  return { added, removed, changed };
}

// Collect exact tokens named on `**Changed:**` lines and in
// `## Changed without a break` bullets across guide texts.
export function guideDeclaredTexts(guideTexts) {
  const declared = [];
  for (const text of guideTexts) {
    let inChangedWithoutBreak = false;
    for (const line of text.split('\n')) {
      if (/^##\s+Changed without a break/.test(line)) { inChangedWithoutBreak = true; continue; }
      if (/^##\s+/.test(line)) inChangedWithoutBreak = false;
      if (line.includes('**Changed:**')) declared.push(line);
      if (inChangedWithoutBreak && /^\s*-\s+/.test(line)) declared.push(line);
    }
  }
  return declared;
}

export function undeclaredChanges(baselinePublic, currentPublic, baselineCli, currentCli, guideTexts) {
  const declared = guideDeclaredTexts(guideTexts);
  const undeclared = [];
  const check = (label, diff) => {
    for (const entry of diff.removed) {
      const token = tokenForKey(entry.key);
      if (!declared.some((line) => line.includes(token))) {
        undeclared.push(`${label} removed: ${entry.baseline} (token: ${token})`);
      }
    }
    for (const entry of diff.changed) {
      const token = tokenForKey(entry.key);
      if (!declared.some((line) => line.includes(token))) {
        undeclared.push(`${label} changed: ${entry.baseline} -> ${entry.current} (token: ${token})`);
      }
    }
  };
  check('public', diffLines(baselinePublic, currentPublic));
  check('cli', diffLines(baselineCli, currentCli));
  return undeclared;
}

function git(root, ...args) {
  return tryRun('git', args, { cwd: root });
}

function loadBaseline(root, baselineDir) {
  if (baselineDir) {
    const pub = join(baselineDir, 'public.txt');
    const cli = join(baselineDir, 'cli.txt');
    if (!existsSync(pub) || !existsSync(cli)) {
      throw new Error(`baseline-missing: --baseline ${baselineDir} does not contain public.txt and cli.txt; run --write into that directory first`);
    }
    return { public: readFileSync(pub, 'utf8').split('\n').filter(Boolean), cli: readFileSync(cli, 'utf8').split('\n').filter(Boolean) };
  }
  const tag = git(root, 'describe', '--tags', '--abbrev=0');
  if (tag.code === 0 && tag.out.trim()) {
    const ref = tag.out.trim();
    const pub = git(root, 'show', `${ref}:api/public.txt`);
    const cli = git(root, 'show', `${ref}:api/cli.txt`);
    if (pub.code !== 0 || cli.code !== 0) {
      throw new Error(
        `baseline-missing: tag ${ref} has no api/public.txt or api/cli.txt; refresh the baselines with node scripts/api-snapshot.mjs --write before cutting the release`,
      );
    }
    return { public: pub.out.split('\n').filter(Boolean), cli: cli.out.split('\n').filter(Boolean) };
  }
  // No tag yet: committed baseline at HEAD, falling back to the file on disk.
  const headPub = git(root, 'show', 'HEAD:api/public.txt');
  const headCli = git(root, 'show', 'HEAD:api/cli.txt');
  if (headPub.code === 0 && headCli.code === 0) {
    return { public: headPub.out.split('\n').filter(Boolean), cli: headCli.out.split('\n').filter(Boolean) };
  }
  const pubPath = join(root, 'api', 'public.txt');
  const cliPath = join(root, 'api', 'cli.txt');
  if (existsSync(pubPath) && existsSync(cliPath)) {
    return { public: readFileSync(pubPath, 'utf8').split('\n').filter(Boolean), cli: readFileSync(cliPath, 'utf8').split('\n').filter(Boolean) };
  }
  throw new Error('baseline-missing: no release tag and no committed api/public.txt / api/cli.txt; run node scripts/api-snapshot.mjs --write first');
}

function guideTexts(root) {
  const dir = join(root, 'docs', 'upgrade');
  if (!existsSync(dir)) return [];
  return readdirSync(dir)
    .filter((f) => f.endsWith('.md') && f !== 'README.md')
    .sort()
    .map((f) => readFileSync(join(dir, f), 'utf8'));
}

function selfTest() {
  const failures = [];
  const assert = (cond, msg) => { if (!cond) failures.push(msg); };
  const basePublic = ['api fn kardio.foo | pub fn kardio.foo() -> ()', 'api fn kardio.bar | pub fn kardio.bar() -> ()'];
  const baseCli = ['command check', 'flag check --deploy', 'exit 1 findings or work remains'];

  // 1. Removed symbol without a guide entry fails.
  let undeclared = undeclaredChanges(basePublic, [basePublic[1]], baseCli, baseCli, []);
  assert(undeclared.length === 1 && undeclared[0].includes('kardio.foo'), `removed symbol should be undeclared: ${JSON.stringify(undeclared)}`);
  // 2. A **Changed:** entry naming it passes.
  undeclared = undeclaredChanges(basePublic, [basePublic[1]], baseCli, baseCli, ['**Changed:** `kardio.foo` is removed.']);
  assert(undeclared.length === 0, `guide-covered removal should pass: ${JSON.stringify(undeclared)}`);
  // 3. Added symbol passes.
  undeclared = undeclaredChanges(basePublic, [...basePublic, 'api fn kardio.baz | pub fn kardio.baz() -> ()'], baseCli, baseCli, []);
  assert(undeclared.length === 0, `added symbol should pass: ${JSON.stringify(undeclared)}`);
  // 4. Changed signature without a guide entry fails; with a guide entry passes.
  const changedPublic = ['api fn kardio.foo | pub fn kardio.foo(x: u64) -> ()', basePublic[1]];
  undeclared = undeclaredChanges(basePublic, changedPublic, baseCli, baseCli, []);
  assert(undeclared.length === 1, `changed signature should be undeclared: ${JSON.stringify(undeclared)}`);
  undeclared = undeclaredChanges(basePublic, changedPublic, baseCli, baseCli, ['## Changed without a break\n- `kardio.foo`: signature updated.']);
  assert(undeclared.length === 0, `changed-without-break entry should pass: ${JSON.stringify(undeclared)}`);
  // 5. Changed CLI flag fails without a guide entry, passes with one naming --flag.
  const changedCli = ['command check', 'flag check --deploy --force', 'exit 1 findings or work remains'];
  undeclared = undeclaredChanges(basePublic, basePublic, baseCli, changedCli, []);
  assert(undeclared.length === 1 && undeclared[0].includes('--deploy'), `changed flag should be undeclared: ${JSON.stringify(undeclared)}`);
  undeclared = undeclaredChanges(basePublic, basePublic, baseCli, changedCli, ['**Changed:** --deploy now accepts --force.']);
  assert(undeclared.length === 0, `guide-covered flag change should pass: ${JSON.stringify(undeclared)}`);
  // 6. Empty baseline fails clearly (diff against an empty baseline
  //    would allow everything, so the loader must reject emptiness).
  let threw = false;
  try {
    requireNonEmptyBaseline({ public: [], cli: baseCli });
  } catch (e) { threw = /baseline-missing/.test(e.message); }
  assert(threw, 'empty baseline must fail with baseline-missing');
  if (failures.length) {
    console.error('api-snapshot --self-test failed:');
    for (const f of failures) console.error(`- ${f}`);
    process.exit(1);
  }
  console.log('api-snapshot --self-test: ok');
}

function main(argv) {
  let mode = null;
  let root = process.cwd();
  let baselineDir = null;
  let kardioBin = process.env.KARDIO_BIN ?? null;
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--write') mode = 'write';
    else if (arg === '--check') mode = 'check';
    else if (arg === '--self-test') mode = 'self-test';
    else if (arg === '--root') root = resolve(argv[++i]);
    else if (arg === '--baseline') baselineDir = resolve(argv[++i]);
    else if (arg === '--kardio-bin') kardioBin = resolve(argv[++i]);
    else if (arg === '--help' || arg === '-h') { process.stdout.write(USAGE); return; }
    else { console.error(`unknown argument: ${arg}`); process.stderr.write(USAGE); process.exit(2); }
  }
  if (mode === 'self-test') { selfTest(); return; }
  if (!mode) { console.error('one of --write, --check, --self-test is required'); process.stderr.write(USAGE); process.exit(2); }
  if (!kardioBin) kardioBin = join(root, 'kardio-bin');
  else if (!kardioBin.startsWith('/')) kardioBin = resolve(kardioBin);
  try {
    if (mode === 'write') {
      const publicLines = snapshotPublicApi(root);
      const cliLines = snapshotCli(root, kardioBin);
      if (!publicLines.length || !cliLines.length) throw new Error('snapshot produced an empty baseline');
      mkdirSync(join(root, 'api'), { recursive: true });
      writeFileSync(join(root, 'api', 'public.txt'), publicLines.join('\n') + '\n');
      writeFileSync(join(root, 'api', 'cli.txt'), cliLines.join('\n') + '\n');
      console.log(`wrote api/public.txt (${publicLines.length} lines) and api/cli.txt (${cliLines.length} lines)`);
      return;
    }
    const baseline = requireNonEmptyBaseline(loadBaseline(root, baselineDir));
    const current = { public: snapshotPublicApi(root), cli: snapshotCli(root, kardioBin) };
    const undeclared = undeclaredChanges(baseline.public, current.public, baseline.cli, current.cli, guideTexts(root));
    if (undeclared.length) {
      console.error('undeclared public/CLI changes since the last release baseline:');
      for (const line of undeclared) console.error(`- ${line}`);
      console.error('Fix: add a `**Changed:**` entry naming each change in docs/upgrade/*.md, or in a `## Changed without a break` bullet.');
      process.exit(1);
    }
    console.log(`ok: ${current.public.length} public lines and ${current.cli.length} cli lines match the baseline`);
  } catch (e) {
    console.error(`error: ${e.message}`);
    process.exit(1);
  }
}

main(process.argv.slice(2));
