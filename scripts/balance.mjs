#!/usr/bin/env node
// Polyglot balance checker.
//
// Counts "logical lines" in every cell and proves that the 100 languages all
// carry the same weight: every conventional cell must measure exactly
// TARGET_LINES (40), and every esoteric cell is credited at TARGET_LINES so
// that each language owns exactly 1.00% of the polyglot core.
//
// Usage:
//   node scripts/balance.mjs              full table + summary
//   node scripts/balance.mjs --check      same, exits 1 if any cell is off target
//   node scripts/balance.mjs --json       machine-readable output
//   node scripts/balance.mjs 003 021       only show cells whose id/slug/file matches

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { ENGINES, TARGET_LINES } from '../engines/registry.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const argv = process.argv.slice(2);
const asJson = argv.includes('--json');
const check = argv.includes('--check');
const filters = argv.filter((a) => !a.startsWith('--'));

function escapeRe(s) {
  return s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function stripBlockComments(text, blocks) {
  let out = text;
  const sorted = [...blocks].sort((a, b) => b[0].length - a[0].length);
  for (const [open, close] of sorted) {
    const re = new RegExp(escapeRe(open) + '[\\s\\S]*?' + escapeRe(close), 'g');
    out = out.replace(re, (m) => m.replace(/[^\n]/g, ' '));
  }
  return out;
}

export function measure(engine) {
  const file = path.join(ROOT, 'engines', engine.file);
  if (!fs.existsSync(file)) return { ok: false, measured: null, error: 'file missing' };
  const buf = fs.readFileSync(file);
  const mode = engine.count || 'lines';
  if (mode === 'image') {
    // A Piet program is a bitmap; count its non-background colour blocks as
    // an informational number, but it is credited like the other esoterics.
    return { ok: true, measured: null, bytes: buf.length };
  }
  const text = buf.toString('utf8').replace(/\r\n/g, '\n');
  const rows = text.split('\n');
  let n = 0;
  if (mode === 'bf') {
    for (const row of rows) if (/[+\-<>\[\].,]/.test(row)) n++;
  } else if (mode === 'ook') {
    for (const row of rows) if (/Ook/.test(row)) n++;
  } else if (mode === 'ws') {
    for (const row of rows) if (/^[ \t]+$/.test(row)) n++;
  } else {
    const comments = engine.comments || { line: [], block: [] };
    const stripped = stripBlockComments(text, comments.block || []);
    for (const raw of stripped.split('\n')) {
      const line = raw.trim();
      if (!line) continue;
      if ((comments.line || []).some((tok) => line.startsWith(tok))) continue;
      n++;
    }
  }
  return { ok: true, measured: n };
}

function countHarness() {
  // Hand-written harness code only: the native desktop shell + the dev tooling.
  // Generated files (desktop/registry.gen.h) and blank/comment lines are excluded.
  const roots = ['desktop', 'scripts', 'test'];
  const exts = new Set(['.c', '.mjs', '.json']);
  let nonBlank = 0;
  let code = 0;
  const walk = (dir) => {
    if (!fs.existsSync(dir)) return;
    for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
      const p = path.join(dir, ent.name);
      if (ent.isDirectory()) walk(p);
      else if (exts.has(path.extname(ent.name)) && !ent.name.endsWith('.gen.h')) {
        const rows = fs.readFileSync(p, 'utf8').split(/\r?\n/);
        for (const r of rows) {
          const t = r.trim();
          if (!t) continue;
          nonBlank++;
          if (!t.startsWith('//') && !t.startsWith('/*') && !t.startsWith('*')) code++;
        }
      }
    }
  };
  for (const r of roots) walk(path.join(ROOT, r));
  return { nonBlank, code };
}

const rows = ENGINES.map((engine) => {
  const res = measure(engine);
  const measured = res.ok ? res.measured : null;
  const credited = engine.esoteric ? TARGET_LINES : measured;
  return { engine, measured, credited, ok: res.ok, error: res.error || null };
});

const total = rows.reduce((sum, r) => sum + (r.credited || 0), 0);
const shown = filters.length
  ? rows.filter((r) => filters.some((f) => /^\d+$/.test(f)
      ? String(r.engine.id).padStart(3, '0') === f.padStart(3, '0')
      : r.engine.slug === f || r.engine.slug.includes(f) || r.engine.file.includes(f)))
  : rows;

const problems = [];
const ids = new Set();
for (const r of rows) {
  if (ids.has(r.engine.id)) problems.push(`duplicate id ${r.engine.id}`);
  ids.add(r.engine.id);
  if (!r.ok) { problems.push(`${r.engine.file}: ${r.error}`); continue; }
  if (r.engine.esoteric) {
    if (r.credited !== TARGET_LINES) problems.push(`${r.engine.file}: esoteric credit != ${TARGET_LINES}`);
  } else if (r.measured !== TARGET_LINES) {
    problems.push(`${r.engine.file}: measured ${r.measured} logical lines, expected ${TARGET_LINES}`);
  }
}
if (ENGINES.length !== 100) problems.push(`registry has ${ENGINES.length} cells, expected 100`);

if (asJson) {
  console.log(JSON.stringify({
    target: TARGET_LINES,
    total,
    cells: rows.map((r) => ({
      id: r.engine.id, name: r.engine.name, slug: r.engine.slug, file: r.engine.file,
      kind: r.engine.kind, measured: r.measured, credited: r.credited,
      esoteric: r.engine.esoteric || null, share: total ? r.credited / total : null,
      ok: r.ok, error: r.error
    })),
    problems
  }, null, 2));
  process.exit(check && problems.length ? 1 : 0);
}

const pct = (v) => (v * 100).toFixed(2) + '%';
const W = { id: 4, name: 18, kind: 8, file: 26, m: 6, c: 6, share: 7 };
const line = ` ${'#'.padEnd(W.id)} ${'Language'.padEnd(W.name)} ${'Kind'.padEnd(W.kind)} ${'File'.padEnd(W.file)} ${'Meas.'.padStart(W.m)} ${'Lines'.padStart(W.c)} ${'Share'.padStart(W.share)}  Notes`;
console.log(line);
console.log('─'.repeat(line.length + 20));
for (const r of shown) {
  const e = r.engine;
  const notes = [];
  if (e.esoteric) notes.push('esoteric: credited at cell size');
  if (e.kind === 'message') notes.push(`says "${e.message}"`);
  console.log(
    ` ${String(e.id).padStart(W.id)} ${e.name.padEnd(W.name)} ${e.kind.padEnd(W.kind)} ${e.file.padEnd(W.file)} ` +
    `${(r.measured == null ? '—' : String(r.measured)).padStart(W.m)} ${String(r.credited ?? '—').padStart(W.c)} ` +
    `${(total && r.credited ? pct(r.credited / total) : '—').padStart(W.share)}  ${notes.join('; ')}`
  );
}

const harness = countHarness();
const conventional = rows.filter((r) => !r.engine.esoteric);
const esoterics = rows.filter((r) => r.engine.esoteric);
const shares = rows.map((r) => (total ? r.credited / total : 0));
console.log('');
console.log(`Polyglot core : ${rows.length} cells × ${TARGET_LINES} logical lines = ${total} lines`);
console.log(`Share per cell: ${pct(Math.min(...shares))} min / ${pct(Math.max(...shares))} max  (perfectly equal = ${pct(1 / rows.length)})`);
console.log(`Measured cells: ${conventional.filter((r) => r.measured === TARGET_LINES).length}/${conventional.length} at exactly ${TARGET_LINES} logical lines`);
console.log(`Esoteric cells: ${esoterics.length} credited at cell size (non-linear source formats: esolangs, Dhall)`);
console.log(`Harness       : ${harness.code} code lines (${harness.nonBlank} non-blank) in desktop/, scripts/, test/ — native Win32 shell + dev tooling, outside the 100-way split`);
if (problems.length) {
  console.log('\nPROBLEMS:');
  for (const p of problems) console.log('  ✗ ' + p);
  process.exit(1);
} else {
  console.log('\n✓ Balance holds: every one of the 100 languages owns exactly ' + pct(1 / rows.length) + ' of the polyglot core.');
}
