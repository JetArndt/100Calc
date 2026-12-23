#!/usr/bin/env node
// Backend bridge for the native desktop app (desktop/100calc.c).
//
//   node scripts/engine-bridge.mjs state
//   node scripts/engine-bridge.mjs messages
//   node scripts/engine-bridge.mjs calc <engineSlug> <a> <op> <b>
//
// Output is deliberately tab-separated plain text (one record per line) so the
// C side can parse it without a JSON library.

import { ENGINES, BY_SLUG } from '../engines/registry.mjs';
import { detectRuntime } from './lib/runtimes.mjs';
import { runCell } from './lib/runner.mjs';

const clean = (s) => String(s ?? '').replace(/[\t\r\n]+/g, ' ').trim();
const OPS = new Set(['+', '-', '*', '/', '^']);
const NUMBER_RE = /^[+-]?(\d+\.?\d*|\.\d+)$/;
const ROLE_ORDER = ['div0', 'overflow', 'invalid', 'error', 'ready', 'cleared', 'copied', 'goodbye', 'keyboard', 'welcome', 'made', 'pressac', 'brand', 'tagline', 'hello'];

function formatNumber(n) {
  if (!Number.isFinite(n)) return null;
  if (n === 0) return '0';
  const abs = Math.abs(n);
  if (abs >= 1e12 || abs < 1e-9) {
    const [mantissa, exp] = n.toExponential(9).split('e');
    return mantissa.replace(/\.?0+$/, '') + 'e' + exp;
  }
  return String(Number(n.toPrecision(12)));
}

async function resolveMessages() {
  const roles = new Map();
  for (const engine of ENGINES.filter((e) => e.kind === 'message')) {
    const det = detectRuntime(engine.runtime);
    let live = false;
    if (det.ok) {
      try {
        const res = await runCell(engine, '', { timeout: 8000 });
        const first = String(res.stdout).replace(/\r/g, '').split('\n')[0].trim();
        live = first === engine.message;
      } catch { live = false; }
    }
    if (!roles.has(engine.role)) roles.set(engine.role, { text: engine.message, engines: [] });
    roles.get(engine.role).engines.push({ name: engine.name, live });
  }
  return roles;
}

async function cmdState() {
  for (const e of ENGINES) {
    const st = engineState(e);
    console.log([e.slug, st.live ? '1' : '0', clean(st.live ? (st.label || 'live') : (st.reason || 'dormant'))].join('\t'));
  }
}

function engineState(engine) {
  const det = detectRuntime(engine.runtime);
  return { live: det.ok, label: det.label, reason: det.reason };
}

async function cmdMessages() {
  const roles = await resolveMessages();
  for (const role of ROLE_ORDER) {
    const r = roles.get(role);
    if (!r) continue;
    const from = role === 'hello'
      ? r.engines.map((e) => e.name).join(' & ')
      : r.engines.filter((e) => e.live).map((e) => e.name).join(' / ');
    console.log([role, clean(r.text), clean(from)].join('\t'));
  }
}

async function cmdCalc(args) {
  const [slug, a, op, b] = args;
  if (!NUMBER_RE.test(a || '') || !NUMBER_RE.test(b || '') || !OPS.has(op)) {
    console.log(['ERR', 'invalid', 'Invalid input', ''].join('\t'));
    return;
  }
  const engine = BY_SLUG.get(slug);
  if (!engine || engine.kind !== 'engine') {
    console.log(['ERR', 'invalid', 'Invalid input', ''].join('\t'));
    return;
  }
  const messages = await resolveMessages();
  const errLine = (code, fromFallback = '') => {
    const role = messages.get(code) || messages.get('error');
    const from = role.engines.filter((e) => e.live).map((e) => e.name).join(' / ') || fromFallback;
    console.log(['ERR', code, clean(role.text), clean(from)].join('\t'));
  };
  const det = detectRuntime(engine.runtime);
  if (!det.ok) {
    errLine('error', engine.name);
    return;
  }
  let res;
  try {
    res = await runCell(engine, `${a} ${op} ${b}\n`, { timeout: 12000 });
  } catch (err) {
    const role = messages.get('error');
    console.log(['ERR', 'error', clean(role.text), clean(engine.name + ': ' + err.message)].join('\t'));
    return;
  }
  const raw = String(res.stdout).replace(/\r/g, '').split('\n').map((s) => s.trim()).find((s) => s.length > 0) ?? '';
  if (raw === 'ERR' || raw === '') {
    if (op === '/' && Number(b) === 0) errLine('div0', engine.name);
    else errLine('overflow', engine.name);
    return;
  }
  if (!/^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$/.test(raw)) {
    errLine('overflow', engine.name);
    return;
  }
  const value = Number(raw);
  const display = formatNumber(value);
  if (!Number.isFinite(value) || display === null) {
    errLine('overflow', engine.name);
    return;
  }
  console.log(['OK', display, clean(engine.name)].join('\t'));
}

const [cmd, ...rest] = process.argv.slice(2);
try {
  if (cmd === 'state') await cmdState();
  else if (cmd === 'messages') await cmdMessages();
  else if (cmd === 'calc') await cmdCalc(rest);
  else {
    console.error('usage: engine-bridge.mjs state|messages|calc <engine> <a> <op> <b>');
    process.exit(2);
  }
} catch (err) {
  console.log(['ERR', 'error', clean('Error'), clean(err.message)].join('\t'));
  process.exit(1);
}
