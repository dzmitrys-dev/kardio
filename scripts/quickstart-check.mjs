// Runs the printed quickstart commands, or checks that the texts agree.
// The command source is only the fenced sh blocks in quickstart.mdx.
//   node scripts/quickstart-check.mjs --check-docs   check docs drift, no build
//   node scripts/quickstart-check.mjs --list         list extracted blocks
//   node scripts/quickstart-check.mjs                run the blocks in an empty HOME
//   node scripts/quickstart-check.mjs --root <dir>   use another repo layout
//   KARDIO_URL=file://<repo> node scripts/quickstart-check.mjs
//     clones the local repo instead of GitHub; app manifests are rewritten
//     to that URL before blood pkg fetch, so a local tree is tested.
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptDir = resolve(fileURLToPath(new URL('.', import.meta.url)));
const defaultRoot = resolve(scriptDir, '..');
const quickstartPath = (root) => join(root, 'site/src/content/docs/docs/quickstart.mdx');
const readmePath = (root) => join(root, 'README.md');
const homePath = (root) => join(root, 'site/src/pages/index.astro');
const cloneUrl = 'https://github.com/dzmitrys-dev/kardio';
const expectedInstallBlock = [
  'curl -fsSLO https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh',
  'sh install.sh --version 0.0.26',
  'export PATH="$HOME/.blood/bin:$PATH"',
];

function usage() {
  console.error('usage: node scripts/quickstart-check.mjs [--check-docs | --list] [--root <dir>]');
  process.exit(2);
}

const args = process.argv.slice(2);
let mode = 'run';
let root = defaultRoot;
for (let i = 0; i < args.length; i++) {
  if (args[i] === '--check-docs') mode = 'check-docs';
  else if (args[i] === '--list') mode = 'list';
  else if (args[i] === '--root') {
    if (!args[i + 1]) usage();
    root = resolve(args[++i]);
  } else if (args[i] === '--help' || args[i] === '-h') {
    console.log('usage: node scripts/quickstart-check.mjs [--check-docs | --list] [--root <dir>]');
    process.exit(0);
  } else usage();
}

const read = (file) => readFileSync(file, 'utf8');

function extractShBlocks(text) {
  const blocks = [];
  for (const [, code] of text.matchAll(/```sh\n([\s\S]*?)```/g)) {
    blocks.push({ index: blocks.length + 1, code, lines: code.split('\n') });
  }
  return blocks;
}

const firstLine = (block) => block.lines.find((l) => l.trim()) ?? '';

function checkDocs(root) {
  const errors = [];
  if (!existsSync(quickstartPath(root))) {
    errors.push(`quickstart.mdx: not found at ${quickstartPath(root)}`);
    return { blocks: [], errors };
  }
  const blocks = extractShBlocks(read(quickstartPath(root)));
  if (blocks.length === 0) errors.push('quickstart.mdx: no fenced sh blocks found');

  const hasBlock = (test) => blocks.some((b) => test(b.code));
  if (!hasBlock((c) => c.includes(`git clone ${cloneUrl}`) && c.includes('blood build kardio_cli.cli.main'))) {
    errors.push('quickstart.mdx: missing new-app build block (git clone + blood build kardio_cli.cli.main)');
  }
  if (!hasBlock((c) => c.includes('./kardio-bin new shop'))) {
    errors.push('quickstart.mdx: missing new-app create block (./kardio-bin new shop)');
  }
  if (!hasBlock((c) => c.includes('blood build -o ./shop-server'))) {
    errors.push('quickstart.mdx: missing new-app start block (blood build -o ./shop-server)');
  }
  const demoBlock = blocks.find((b) => b.code.includes('site/demo/shop') && b.code.includes('blood build -o ./demo-server'));
  if (!demoBlock) errors.push('quickstart.mdx: missing demo block (site/demo/shop + blood build -o ./demo-server)');
  const demoCurl = blocks.find((b) => b.index > (demoBlock?.index ?? 0) && b.code.includes('curl') && b.code.includes('/orders'));
  if (!demoCurl) errors.push('quickstart.mdx: missing demo curl block (curl /orders after the demo block)');

  if (blocks[0]) {
    const installLines = blocks[0].code.trimEnd().split('\n').map((l) => l.trimEnd());
    if (installLines.join('\n') !== expectedInstallBlock.join('\n')) {
      errors.push(`quickstart.mdx: install block drift: expected:\n  ${expectedInstallBlock.join('\n  ')}\nfound:\n  ${installLines.join('\n  ')}`);
    }
  }

  const expectedAppFlow = blocks.slice(1, 4).map((b) => b.code.trimEnd()).join('\n');
  if (blocks.length >= 4) {
    if (!existsSync(readmePath(root))) {
      errors.push(`README.md: not found at ${readmePath(root)}`);
    } else {
      const readmeBlocks = extractShBlocks(read(readmePath(root)));
      if (readmeBlocks[0] && readmeBlocks[0].code.trimEnd() !== expectedAppFlow) {
        errors.push('README.md: first sh block differs from quickstart blocks 2-4 (build, create, start)');
      } else if (!readmeBlocks[0]) {
        errors.push('README.md: no fenced sh blocks found');
      }
    }
    if (!existsSync(homePath(root))) {
      errors.push(`site/src/pages/index.astro: not found at ${homePath(root)}`);
    } else {
      const homeText = read(homePath(root));
      const repo = homeText.match(/const repo = '([^']+)'/)?.[1] ?? cloneUrl;
      const install = homeText.match(/const install = `([\s\S]*?)`;/);
      if (!install) {
        errors.push('site/src/pages/index.astro: const install not found');
      } else if (install[1].replaceAll('${repo}', repo).trimEnd() !== expectedAppFlow) {
        errors.push('site/src/pages/index.astro: install differs from quickstart blocks 2-4 (build, create, start)');
      }
    }
  }

  return { blocks, errors };
}

function printBlocks(blocks) {
  console.log(`${blocks.length} sh blocks:`);
  for (const b of blocks) console.log(`  block ${b.index}: ${firstLine(b)}`);
}

if (mode === 'list') {
  const { blocks, errors } = checkDocs(root);
  printBlocks(blocks);
  if (errors.length) {
    for (const e of errors) console.error(`error: ${e}`);
    process.exit(1);
  }
  process.exit(0);
}

if (mode === 'check-docs') {
  const { blocks, errors } = checkDocs(root);
  if (errors.length) {
    for (const e of errors) console.error(`error: ${e}`);
    console.log(`check-docs: ${errors.length} errors`);
    process.exit(1);
  }
  console.log(`ok: ${blocks.length} sh blocks, install block matches README and home page`);
  process.exit(0);
}

// Default run mode: execute the printed blocks verbatim in an empty HOME.
const { blocks, errors } = checkDocs(root);
if (errors.length) {
  for (const e of errors) console.error(`error: ${e}`);
  console.log('check-docs failed; refusing to run');
  process.exit(1);
}

const useLocal = Boolean(process.env.KARDIO_URL);
const temp = mkdtempSync(join(tmpdir(), 'kardio-quickstart-'));
const home = join(temp, 'home');
const runDir = join(temp, 'run');
mkdirSync(home, { recursive: true });
mkdirSync(runDir, { recursive: true });

const scriptLines = [
  '#!/usr/bin/env bash',
  'set -euo pipefail',
  `export HOME=${JSON.stringify(home)}`,
  `cd ${JSON.stringify(runDir)}`,
  'SERVER_PID=',
  'kill_server() {',
  '  if [ -n "${SERVER_PID:-}" ]; then',
  '    kill "$SERVER_PID" 2>/dev/null || true',
  '    wait "$SERVER_PID" 2>/dev/null || true',
  '    SERVER_PID=',
  '  fi',
  '}',
  'trap kill_server EXIT',
  'trap \'echo "error: quickstart block ${CURRENT_BLOCK:-?} failed" >&2\' ERR',
  'CURRENT_BLOCK=0',
];
const serverRe = /^\.\/([A-Za-z0-9_-]+)-server$/;

for (const block of blocks) {
  scriptLines.push(`# block ${block.index}`);
  scriptLines.push(`CURRENT_BLOCK=${block.index}`);
  console.log(`running block ${block.index}: ${firstLine(block)}`);
  for (const line of block.lines) {
    const trimmed = line.trim();
    if (!trimmed) continue;
    if (serverRe.test(trimmed)) {
      const log = join(temp, `server-${block.index}.log`);
      scriptLines.push('kill_server');
      scriptLines.push(`${trimmed} > ${JSON.stringify(log)} 2>&1 &`);
      scriptLines.push('SERVER_PID=$!');
      scriptLines.push('for _ in $(seq 300); do');
      scriptLines.push('  curl -s -o /dev/null -m 1 http://127.0.0.1:4000/health/ready && break');
      scriptLines.push('  sleep 0.1');
      scriptLines.push('done');
      scriptLines.push(
        `curl -s -f -m 5 http://127.0.0.1:4000/health/ready > /dev/null || { echo "error: server ${trimmed} did not become ready on 127.0.0.1:4000" >&2; exit 1; }`,
      );
      continue;
    }
    if (useLocal && trimmed === `git clone ${cloneUrl}`) {
      scriptLines.push('git clone "$KARDIO_URL"');
      continue;
    }
    if (useLocal && trimmed === 'blood pkg fetch') {
      scriptLines.push(
        "if grep -q 'https://github.com/dzmitrys-dev/kardio.git' package.blood 2>/dev/null; then",
      );
      scriptLines.push(
        '  sed -i "s#https://github.com/dzmitrys-dev/kardio.git#$KARDIO_URL#" package.blood package.lock || { echo "error: KARDIO_URL rewrite failed" >&2; exit 1; }',
      );
      scriptLines.push('  blood pkg lock > /dev/null 2>&1 || true');
      scriptLines.push('fi');
    }
    scriptLines.push(line);
  }
}

const scriptPath = join(temp, 'quickstart.sh');
writeFileSync(scriptPath, `${scriptLines.join('\n')}\n`, 'utf8');

try {
  execFileSync('bash', [scriptPath], {
    cwd: runDir,
    env: { ...process.env, HOME: home },
    stdio: 'inherit',
    timeout: 600_000,
  });
  console.log(`ok: ran ${blocks.length} sh blocks from quickstart.mdx in an empty HOME`);
} catch (e) {
  console.error(`error: quickstart run failed (exit ${e.status ?? '?'})`);
  process.exit(1);
} finally {
  rmSync(temp, { recursive: true, force: true });
}
