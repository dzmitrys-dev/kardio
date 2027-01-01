// Records real `kardio` output from the demo app in site/demo/shop.
//   KARDIO_BIN=./kardio-bin node scripts/record.mjs          write src/recorded/*.json
//   KARDIO_BIN=./kardio-bin node scripts/record.mjs --check  fail if a recording is stale
//   ... --only <name>  restrict to one recording (write or check)
import { execFile, spawn } from 'node:child_process';
import { createServer } from 'node:net';
import { cp, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const site = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const bin = resolve(process.env.KARDIO_BIN ?? join(site, '..', 'kardio-bin'));
const bloodBin = process.env.BLOOD_BIN ?? 'blood';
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

function bloodRun(args, cwd, okCodes = [0]) {
  return new Promise((done, reject) => {
    execFile(bloodBin, args, { cwd, maxBuffer: 1 << 26 }, (error, stdout, stderr) => {
      const code = error ? error.code : 0;
      if (okCodes.includes(code)) done(stdout);
      else reject(new Error(`blood ${args.join(' ')} exited ${code}\n${stdout}\n${stderr}`));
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

function cleanValue(v) {
  if (Array.isArray(v)) return v.map(cleanValue);
  if (v && typeof v === 'object') {
    const out = {};
    for (const [k, val] of Object.entries(v)) {
      const lk = k.toLowerCase();
      if (lk === 'date' || lk === 'request_id' || lk === 'requestid' || lk === 'duration_ms' ||
          lk === 'duration' || lk === 'duration_ns' || lk.includes('nonce')) continue;
      out[k] = cleanValue(val);
    }
    return out;
  }
  return v;
}

function normalizeHeaders(headers) {
  const out = {};
  for (const [k, v] of headers.entries()) {
    const key = k.toLowerCase();
    if (key === 'date' || key === 'content-security-policy' || key === 'x-request-id' ||
        key.includes('nonce') || key.includes('request_id') || key.includes('request-id')) continue;
    out[key] = v;
  }
  return out;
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
  async dev() {
    const app = join(work, 'dev');
    await cp(demo, app, { recursive: true });
    await rm(join(app, 'var'), { recursive: true, force: true });
    if (process.env.KARDIO_URL) {
      // Bump the rev to HEAD like the proof scripts: the pinned commit
      // predates the seed/console generated entries.
      const rev = await new Promise((resolve, reject) =>
        execFile('git', ['-C', join(site, '..'), 'rev-parse', 'HEAD'], (e, out) => (e ? reject(e) : resolve(out.trim()))));
      for (const f of ['package.blood', 'package.lock']) {
        const p = join(app, f);
        const s = await readFile(p, 'utf8').catch(() => null);
        if (s !== null) {
          await writeFile(p, s
            .replace(/https:\/\/github\.com\/dzmitrys-dev\/kardio\.git/g, process.env.KARDIO_URL)
            .replace(/rev: "[0-9a-f]+"/g, `rev: "${rev}"`));
        }
      }
    }
    await bloodRun(['pkg', 'lock'], app);
    await bloodRun(['pkg', 'fetch'], app);

    const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
    const devProc = spawn(bin, ['dev'], { cwd: app, stdio: ['ignore', 'pipe', 'pipe'] });
    let out = '';
    devProc.stdout.on('data', (d) => { out += d; });
    devProc.stderr.on('data', (d) => { out += d; });
    const readPort = async () => {
      try {
        const m = (await readFile(join(app, '.kardio/dev/state'), 'utf8')).match(/^app_port=(\d+)/m);
        return m ? Number(m[1]) : null;
      } catch { return null; }
    };
    const fetchHealth = async (port) => {
      try {
        const r = await fetch(`http://127.0.0.1:${port}/health`);
        return { status: r.status, body: await r.text() };
      } catch { return null; }
    };
    const wait = async (cond, timeoutMs) => {
      const start = Date.now();
      while (Date.now() - start < timeoutMs) {
        const v = await cond();
        if (v) return v;
        await sleep(200);
      }
      return null;
    };
    try {
      const port = await wait(readPort, 60000);
      if (!port) throw new Error(`dev: no app_port in .kardio/dev/state\n--- output ---\n${out}`);
      // The first start builds the whole app: 97 s with an empty cache on 4 cores.
      const before = await wait(async () => {
        const h = await fetchHealth(port);
        return h && h.status === 200 && h.body.includes('"status":"ok"') ? h : null;
      }, 300000);
      if (!before) throw new Error(`dev: initial /health did not answer ok\n--- output ---\n${out}`);
      // Green save: change the health answer, wait for the restart.
      const healthFile = join(app, 'app/actions/health.blood');
      let restarted = false;
      for (let attempt = 0; attempt < 5 && !restarted; attempt++) {
        const src = await readFile(healthFile, 'utf8');
        await writeFile(healthFile, src.replace('status: "ok"', 'status: "watch-green"'));
        restarted = !!(await wait(async () => (out.includes('server: restarting') ? true : null), 30000));
      }
      if (!restarted) throw new Error(`dev: green save never restarted\n--- output ---\n${out}`);
      const after = await wait(async () => {
        const h = await fetchHealth(port);
        return h && h.status === 200 && h.body.includes('watch-green') ? h : null;
      }, 60000);
      if (!after) throw new Error(`dev: /health did not answer watch-green after restart\n--- output ---\n${out}`);
      devProc.kill('SIGTERM');
      await new Promise((resolve) => {
        const t = setTimeout(resolve, 5000);
        devProc.on('exit', () => { clearTimeout(t); resolve(); });
      });
      return { before, after, restarting: (out.match(/server: restarting/g) || []).length };
    } finally {
      try { devProc.kill('SIGTERM'); } catch {}
    }
  },
  async help() {
    const names = ['new', 'gen', 'check', 'map', 'routes', 'sync', 'test', 'db', 'upgrade'];
    const texts = await Promise.all([run(['--help'], work), ...names.map((n) => run([n, '--help'], work))]);
    return { main: texts[0], commands: Object.fromEntries(names.map((n, i) => [n, texts[i + 1]])) };
  },
  async orders() {
    const app = join(work, 'orders');
    await cp(demo, app, { recursive: true });
    await rm(join(app, 'var'), { recursive: true, force: true });
    if (process.env.KARDIO_URL) {
      for (const f of ['package.blood', 'package.lock']) {
        const p = join(app, f);
        const s = await readFile(p, 'utf8').catch(() => null);
        if (s !== null) {
          await writeFile(p, s.replace(/https:\/\/github\.com\/dzmitrys-dev\/kardio\.git/g, process.env.KARDIO_URL));
        }
      }
    }
    await bloodRun(['pkg', 'lock'], app);
    await bloodRun(['pkg', 'fetch'], app);
    await bloodRun(['build', '-o', './shop-server'], app);

    // A free port: another program on 4000 would answer in place of the demo.
    const port = await new Promise((done, reject) => {
      const probe = createServer().on('error', reject);
      probe.listen(0, '127.0.0.1', () => { const p = probe.address().port; probe.close(() => done(p)); });
    });
    const env = { ...process.env, KARDIO_SERVER_BIND: `127.0.0.1:${port}` };
    const server = spawn('./shop-server', [], { cwd: app, env, stdio: ['ignore', 'pipe', 'pipe'] });
    let serverOutput = '';
    server.stdout.on('data', (d) => { serverOutput += d; });
    server.stderr.on('data', (d) => { serverOutput += d; });

    const base = `http://127.0.0.1:${port}`;
    const stop = () => { try { server.kill('SIGTERM'); } catch {} };

    try {
      let ready = false;
      for (let i = 0; i < 100 && !ready; i++) {
        ready = await fetch(`${base}/health/ready`).then((r) => r.ok, () => false);
        if (!ready) await new Promise((r) => setTimeout(r, 100));
      }
      if (!ready) throw new Error('orders: the demo did not become ready');

      const postReqBody = { id: 0, title: 'Tea', total: 4 };
      const postRes = await fetch(`${base}/orders`, {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify(postReqBody),
      });
      const postStatus = postRes.status;
      const postHeaders = normalizeHeaders(postRes.headers);
      const postText = await postRes.text();
      let postBody;
      try { postBody = cleanValue(JSON.parse(postText)); } catch { postBody = postText; }

      const orderId = (postBody && typeof postBody === 'object') ? postBody.id : null;

      const getRes = await fetch(`${base}/orders/${orderId}`);
      const getStatus = getRes.status;
      const getHeaders = normalizeHeaders(getRes.headers);
      const getText = await getRes.text();
      let getBody;
      try { getBody = cleanValue(JSON.parse(getText)); } catch { getBody = getText; }

      return {
        post: {
          method: 'POST',
          path: '/orders',
          request: {
            headers: { 'content-type': 'application/json' },
            body: postReqBody,
          },
          response: {
            status: postStatus,
            headers: postHeaders,
            body: postBody,
          },
        },
        get: {
          method: 'GET',
          path: `/orders/${orderId}`,
          response: {
            status: getStatus,
            headers: getHeaders,
            body: getBody,
          },
        },
      };
    } catch (err) {
      throw new Error(`${err.message}\n--- server output ---\n${serverOutput}`);
    } finally {
      stop();
      await new Promise((resolve) => {
        const t = setTimeout(resolve, 2000);
        server.on('exit', () => { clearTimeout(t); resolve(); });
      });
    }
  },
};

// Parse --only
const onlyIdx = process.argv.indexOf('--only');
const only = onlyIdx >= 0 ? process.argv[onlyIdx + 1] : null;

const stale = [];
try {
  const entries = Object.entries(recordings).filter(([name]) => !only || name === only);
  for (const [name, record] of entries) {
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
