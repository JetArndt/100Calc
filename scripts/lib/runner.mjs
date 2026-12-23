// One door for executing any cell: external toolchain or built-in esolang interpreter.
// Shared by scripts/verify.mjs and scripts/engine-bridge.mjs (the desktop app's backend).

import fs from 'node:fs';
import path from 'node:path';
import { ROOT, detectRuntime, runExternal, ESOLANG_RUNTIME_IDS } from './runtimes.mjs';
import { runEsolang } from './esolangs.mjs';

export function cellState(engine) {
  const det = detectRuntime(engine.runtime);
  return { live: det.ok, runtime: engine.runtime, runtimeLabel: det.label, reason: det.reason };
}

export async function runCell(engine, stdin = '', opts = {}) {
  const det = detectRuntime(engine.runtime);
  if (!det.ok) {
    const err = new Error(det.reason);
    err.code = 'RUNTIME_MISSING';
    throw err;
  }
  if (ESOLANG_RUNTIME_IDS.has(engine.runtime)) {
    const source = fs.readFileSync(path.join(ROOT, 'engines', engine.file), 'utf8');
    return runEsolang(engine.runtime, source, stdin);
  }
  return runExternal(engine, stdin, opts);
}

// Reads a cell's source. Piet is a binary PNG and is returned as a data URL.
export function readCellSource(engine) {
  const file = path.join(ROOT, 'engines', engine.file);
  if (!fs.existsSync(file)) return null;
  if (engine.count === 'image') {
    const b64 = fs.readFileSync(file).toString('base64');
    return { image: `data:image/png;base64,${b64}` };
  }
  return { source: fs.readFileSync(file, 'utf8') };
}
