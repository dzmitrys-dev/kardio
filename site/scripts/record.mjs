// Records real `kardio` output from the demo app in site/demo/shop.
//   KARDIO_BIN=./kardio-bin node scripts/record.mjs          write src/recorded/*.json
//   KARDIO_BIN=./kardio-bin node scripts/record.mjs --check  fail if a recording is stale
import { execFile } from 'node:child_process';
import { cp, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const site = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const bin = resolve(process.env.KARDIO_BIN ?? join(site, '..', 'kardio-bin'));
const demo = join(site, 'demo', 'shop');
const ACTION = 'app/actions/create_order.blood';

// Bit order of the contract states: must match NAMES in src/data/contract.ts.
const NAMES = [
  ['needs', 'app.Orders'],
  ['needs', 'app.Receipts'],
  ['fails', 'app.MailError'],
  ['fails', 'app.StoreError'],
];

const work = await mkdtemp(join(tmpdir(), 'kardio-record-'));

function run(args, cwd, okCodes = [0]) {
  return new Promise((done, reject) => {
    execFile(bin, args, { cwd, maxBuffer: 1 << 26 }, (error, stdout, stderr) => {
      const code = error ? error.code : 0;
      if (okCodes.includes(code)) done(stdout);
      else reject(new Error(`kardio ${args.join(' ')} exited ${code}\n${stdout}\n${stderr}`));
    });
  });
}

const json = async (args, cwd, okCodes) => {
  const out = JSON.parse(await run(args, cwd, okCodes));
  if ('duration_ms' in out) out.duration_ms = 0; // the only value that changes between runs
  return out;
};

const row = (kind, mask) => {
  const names = NAMES.filter(([k], i) => k === kind && mask & (1 << i)).map(([, n]) => n);
  return names.length ? `    ${kind} { ${names.join(', ')} }\n` : '';
};

async function contractState(mask, source) {
  const app = join(work, `state-${mask}`);
  await cp(demo, app, { recursive: true });
  const edited = source
    .replace(/^ {4}needs \{.*\}\n/m, () => row('needs', mask))
    .replace(/^ {4}fails \{.*\}\n/m, () => row('fails', mask));
  await writeFile(join(app, ACTION), edited);
  const result = await json(['check', '--json'], app, [0, 1]);
  return [mask, result];
}

const recordings = {
  async contract() {
    const source = await readFile(join(demo, ACTION), 'utf8');
    const states = {};
    const masks = [...Array(1 << NAMES.length).keys()];
    // A few at a time: each check starts the Blood compiler.
    while (masks.length) {
      const batch = await Promise.all(masks.splice(0, 4).map((m) => contractState(m, source)));
      for (const [mask, result] of batch) states[mask] = result;
    }
    return { names: NAMES, states };
  },
  map: () => json(['map', '--json'], demo),
  routes: () => json(['routes', '--json'], demo),
  test: () => json(['test', '--json'], demo),
  gen: () => json(['gen', 'resource', 'Invoice', '--fields', 'title:str,total:u64', '--dry-run', '--json'], demo),
  async new() {
    const out = await json(['new', 'shop', '--dry-run', '--json'], work);
    return { ...out, files: out.files.map(({ diff, ...file }) => file) };
  },
  async db() {
    const app = join(work, 'db');
    await cp(demo, app, { recursive: true });
    await rm(join(app, 'var'), { recursive: true, force: true });
    const steps = {};
    const step = async (name, args, codes) => { steps[name] = await run(args, app, codes); };
    await step('migrate', ['db', 'migrate']);
    const model = join(app, 'app/models/order.blood');
    const source = await readFile(model, 'utf8');
    await writeFile(model, source.replace('    pub total: u64,\n', '    pub total: u64,\n    pub note: Option<str>,\n'));
    await step('changed', ['db', 'status'], [1]);
    const result = JSON.parse(await run(['check', '--json'], app, [1]));
    steps.patch = result.diagnostics.find((d) => d.code === 'kardio::db::drift').patch.diff;
    return steps;
  },
  async help() {
    const names = ['new', 'gen', 'check', 'map', 'routes', 'sync', 'test', 'db'];
    const texts = await Promise.all([run(['--help'], work), ...names.map((n) => run([n, '--help'], work))]);
    return { main: texts[0], commands: Object.fromEntries(names.map((n, i) => [n, texts[i + 1]])) };
  },
};

const stale = [];
try {
  for (const [name, record] of Object.entries(recordings)) {
    const text = JSON.stringify(await record(), null, 1).replaceAll(work, '.').replaceAll(demo, '.') + '\n';
    const file = join(site, 'src', 'recorded', `${name}.json`);
    if (process.argv.includes('--check')) {
      if ((await readFile(file, 'utf8').catch(() => '')) !== text) stale.push(name);
    } else {
      await writeFile(file, text);
      console.log(`recorded ${name}`);
    }
  }
} finally {
  await rm(work, { recursive: true, force: true });
}
if (stale.length) {
  console.error(`stale recordings: ${stale.join(', ')}. Run \`npm run record\` in site/ and commit the result.`);
  process.exit(1);
}
