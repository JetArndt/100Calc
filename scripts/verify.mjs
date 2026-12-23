#!/usr/bin/env node
// Conformance runner: executes every cell whose runtime is installed on this
// machine against the test vectors (engines) or its assigned phrase (messages).
//
//   node scripts/verify.mjs                 run everything runnable
//   node scripts/verify.mjs --only rust,java
//   node scripts/verify.mjs --engines       skip message cells
//   node scripts/verify.mjs --messages      skip engine cells
//   node scripts/verify.mjs --verbose       show failures in full
//   node scripts/verify.mjs --json          machine-readable report

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { ENGINES, TARGET_LINES } from '../engines/registry.mjs';
import { detectRuntime } from './lib/runtimes.mjs';
import { runCell } from './lib/runner.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const argv = process.argv.slice(2);
const flag = (name) => argv.includes(name);
const opt = (name, fallback = null) => {
  const i = argv.indexOf(name);
  return i >= 0 && i + 1 < argv.length ? argv[i + 1] : fallback;
};
const only = (opt('--only') || '').split(',').map((s) => s.trim()).filter(Boolean);
const wantEngines = !flag('--messages');
const wantMessages = !flag('--engines');
const verbose = flag('--verbose');
const asJson = flag('--json');
const timeout = Number(opt('--timeout', '15000'));

const vectors = JSON.parse(fs.readFileSync(path.join(ROOT, 'test', 'vectors.json'), 'utf8'));

function firstLine(text) {
  return String(text).replace(/\r/g, '').split('\n')[0].trim();
}

function checkVector(vec, stdout) {
  const got = firstLine(stdout);
  if (vec.out === 'ERR') {
    return got === 'ERR' ? { ok: true, got } : { ok: false, got, why: `expected ERR, got "${got}"` };
  }
  const expected = Number(vec.out);
  if (got === '' || !/^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$/.test(got)) {
    return { ok: false, got, why: `expected ${vec.out}, got non-numeric "${got}"` };
  }
  const num = Number(got);
  const tolerance = 1e-9 * Math.max(1, Math.abs(expected));
  if (!Number.isFinite(num) || Math.abs(num - expected) > tolerance) {
    return { ok: false, got, why: `expected ${vec.out}, got ${got}` };
  }
  return { ok: true, got };
}

async function testCell(engine) {
  const det = detectRuntime(engine.runtime);
  if (!det.ok) return { engine, live: false, reason: det.reason, passed: 0, total: 0, failures: [] };
  if (engine.kind === 'engine') {
    const failures = [];
    let passed = 0;
    const t0 = Date.now();
    for (const vec of vectors) {
      try {
        const res = await runCell(engine, vec.in + '\n', { timeout });
        const chk = checkVector(vec, res.stdout);
        if (chk.ok) passed++;
        else failures.push({ input: vec.in, expected: vec.out, got: chk.got, stderr: res.stderr, why: chk.why });
      } catch (err) {
        failures.push({ input: vec.in, expected: vec.out, got: null, error: err.message });
      }
    }
    return { engine, live: true, runtimeLabel: det.label, passed, total: vectors.length, failures, ms: Date.now() - t0 };
  }
  // message cell
  const t0 = Date.now();
  try {
    const res = await runCell(engine, '', { timeout });
    const got = firstLine(res.stdout);
    const ok = got === engine.message && res.stdout.replace(/\r/g, '').trimEnd().split('\n').length === 1;
    return {
      engine, live: true, runtimeLabel: det.label, passed: ok ? 1 : 0, total: 1, ms: Date.now() - t0,
      failures: ok ? [] : [{ input: '(none)', expected: engine.message, got, why: `expected message "${engine.message}", got "${got}"` }]
    };
  } catch (err) {
    return { engine, live: true, runtimeLabel: det.label, passed: 0, total: 1, ms: Date.now() - t0, failures: [{ input: '(none)', expected: engine.message, error: err.message }] };
  }
}

const selected = ENGINES.filter((e) => {
  if (only.length && !only.some((f) => e.slug === f || String(e.id) === f || String(e.id).padStart(3, '0') === f || e.file === f)) return false;
  if (e.kind === 'engine' && !wantEngines) return false;
  if (e.kind === 'message' && !wantMessages) return false;
  return true;
});

const results = [];
for (const engine of selected) {
  const r = await testCell(engine);
  results.push(r);
  if (!asJson) {
    const id = String(engine.id).padStart(3, '0');
    const name = engine.name.padEnd(17);
    if (!r.live) {
      console.log(`  ·  ${id}  ${name} dormant   ${r.reason}`);
    } else if (r.failures.length === 0) {
      console.log(`  ✓  ${id}  ${name} ${String(r.passed).padStart(2)}/${String(r.total).padEnd(2)} pass  ${String(r.ms).padStart(5)} ms  [${r.runtimeLabel}]`);
    } else {
      console.log(`  ✗  ${id}  ${name} ${String(r.passed).padStart(2)}/${String(r.total).padEnd(2)} pass  ${String(r.ms).padStart(5)} ms  [${r.runtimeLabel}]`);
      for (const f of (verbose ? r.failures : r.failures.slice(0, 3))) {
        console.log(`       input "${f.input}": ${f.error || f.why}${f.stderr && verbose ? '\n       stderr: ' + f.stderr.trim().split('\n').slice(-3).join(' | ') : ''}`);
      }
      if (!verbose && r.failures.length > 3) console.log(`       … ${r.failures.length - 3} more (use --verbose)`);
    }
  }
}

const liveEng = results.filter((r) => r.live && r.engine.kind === 'engine');
const liveMsg = results.filter((r) => r.live && r.engine.kind === 'message');
const dormant = results.filter((r) => !r.live);
const failures = results.filter((r) => r.live && r.failures.length > 0);
const engPass = liveEng.filter((r) => !r.failures.length).length;
const msgPass = liveMsg.filter((r) => !r.failures.length).length;
const summary = {
  target: TARGET_LINES,
  tested: results.length,
  engines: { live: liveEng.length, passing: engPass },
  messages: { live: liveMsg.length, passing: msgPass },
  dormant: dormant.length,
  failures: failures.map((r) => ({ id: r.engine.id, slug: r.engine.slug, name: r.engine.name, details: r.failures }))
};

if (asJson) {
  console.log(JSON.stringify({ summary, results }, null, 2));
} else {
  console.log('');
  console.log(`Engines  : ${engPass}/${liveEng.length} live cells pass all ${vectors.length} vectors`);
  console.log(`Messages : ${msgPass}/${liveMsg.length} live cells print their phrase exactly`);
  console.log(`Dormant  : ${dormant.length} cell(s) — toolchain not installed or no standalone runner configured`);
  if (failures.length) {
    console.log(`\n✗ ${failures.length} live cell(s) failing: ${failures.map((r) => r.engine.slug).join(', ')}`);
  } else {
    console.log('\n✓ Every runnable cell passes.');
  }
}
process.exit(failures.length ? 1 : 0);
