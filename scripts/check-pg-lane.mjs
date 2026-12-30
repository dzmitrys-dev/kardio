#!/usr/bin/env node
// Checks a `blood test --json` report from the live PostgreSQL lane.
// The lane must not pass green when every PG test was skipped:
//   node scripts/check-pg-lane.mjs pg-lane.json
//   node scripts/check-pg-lane.mjs --self-test
//   node scripts/check-pg-lane.mjs < pg-lane.json
// Asserts ok is true, picked > 0, skipped == 0, failed == 0 and
// passed == picked. Exit 0 pass, 1 bad report, 2 usage error.
import { readFileSync } from 'node:fs';

const args = process.argv.slice(2);
if (args.includes('--help') || args.includes('-h')) {
  console.log('usage: node scripts/check-pg-lane.mjs [--self-test] [pg-lane.json]');
  process.exit(0);
}
if (args.length > 1 || args.some((a) => !a.startsWith('-'))) {
  if (!(args.length === 1 && !args[0].startsWith('-'))) {
    console.error('usage: node scripts/check-pg-lane.mjs [--self-test] [pg-lane.json]');
    process.exit(2);
  }
}

function validate(report) {
  const errors = [];
  if (typeof report !== 'object' || report === null || Array.isArray(report)) {
    return ['report is not a JSON object'];
  }
  for (const field of ['picked', 'passed', 'failed', 'skipped']) {
    if (typeof report[field] !== 'number') errors.push(`missing or non-numeric field: ${field}`);
  }
  if (typeof report.ok !== 'boolean') errors.push('missing or non-boolean field: ok');
  if (errors.length === 0) {
    if (report.ok !== true) errors.push('ok is not true');
    if (report.exit_code !== undefined && report.exit_code !== 0) {
      errors.push(`exit_code is ${report.exit_code}, expected 0`);
    }
    if (!(report.picked > 0)) errors.push(`picked is ${report.picked}, expected > 0`);
    if (report.skipped !== 0) errors.push(`skipped is ${report.skipped}, expected 0`);
    if (report.failed !== 0) errors.push(`failed is ${report.failed}, expected 0`);
    if (report.passed !== report.picked) {
      errors.push(`passed is ${report.passed}, expected == picked (${report.picked})`);
    }
  }
  return errors;
}

function checkText(text) {
  let report;
  try {
    report = JSON.parse(text);
  } catch (e) {
    return { errors: [`invalid JSON: ${e.message}`] };
  }
  return { errors: validate(report), report };
}

function selfTest() {
  const cases = [
    { name: 'valid pass', report: { ok: true, exit_code: 0, picked: 5, passed: 5, failed: 0, skipped: 0 }, pass: true },
    { name: 'picked 0', report: { ok: true, exit_code: 0, picked: 0, passed: 0, failed: 0, skipped: 0 }, pass: false },
    { name: 'skipped > 0 (all-skipped green)', report: { ok: true, exit_code: 0, picked: 5, passed: 2, failed: 0, skipped: 3 }, pass: false },
    { name: 'failed > 0', report: { ok: false, exit_code: 1, picked: 5, passed: 4, failed: 1, skipped: 0 }, pass: false },
    { name: 'passed != picked', report: { ok: true, exit_code: 0, picked: 5, passed: 4, failed: 0, skipped: 1 }, pass: false },
    { name: 'missing fields', report: { ok: true, picked: 1 }, pass: false },
  ];
  let failures = 0;
  for (const c of cases) {
    const errors = validate(c.report);
    const passed = errors.length === 0;
    const want = c.pass ? 'pass' : 'fail (as expected)';
    if (passed === c.pass) {
      console.log(`${want}: ${c.name}`);
    } else {
      console.error(`fail: ${c.name} expected ${c.pass ? 'pass' : 'fail'}, got ${passed ? 'pass' : 'fail'} (${errors.join('; ')})`);
      failures++;
    }
  }
  const badJson = checkText('not json');
  if (badJson.errors.length > 0) {
    console.log('fail (as expected): invalid JSON');
  } else {
    console.error('fail: invalid JSON was accepted');
    failures++;
  }
  if (failures > 0) {
    console.error(`check-pg-lane --self-test: ${failures} failure(s)`);
    process.exit(1);
  }
  console.log('check-pg-lane --self-test: ok');
  process.exit(0);
}

if (args.includes('--self-test')) {
  if (args.length !== 1) {
    console.error('usage: node scripts/check-pg-lane.mjs --self-test');
    process.exit(2);
  }
  selfTest();
}

let text;
if (args.length === 1) {
  try {
    text = readFileSync(args[0], 'utf8');
  } catch (e) {
    console.error(`error: cannot read ${args[0]}: ${e.message}`);
    process.exit(2);
  }
} else {
  // stdin: only when piped, not an interactive terminal.
  if (process.stdin.isTTY) {
    console.error('usage: node scripts/check-pg-lane.mjs [--self-test] [pg-lane.json]');
    process.exit(2);
  }
  text = readFileSync(0, 'utf8');
}

const { errors, report } = checkText(text);
if (report) {
  console.log(
    `pg-lane: picked=${report.picked} passed=${report.passed} failed=${report.failed} skipped=${report.skipped} ok=${report.ok}`,
  );
}
if (errors.length > 0) {
  for (const e of errors) console.error(`error: ${e}`);
  process.exit(1);
}
console.log('ok: PostgreSQL lane passed (picked > 0, skipped == 0, failed == 0, passed == picked)');
process.exit(0);
