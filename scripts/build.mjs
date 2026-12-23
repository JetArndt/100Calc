#!/usr/bin/env node
// Builds the native Windows desktop app (100calc.exe in the repo root).
//   node scripts/build.mjs
// Needs a MinGW-w64 gcc (on PATH or in one of the portable toolchain folders
// that scripts/lib/runtimes.mjs knows about, e.g. %LOCALAPPDATA%\100calc-toolchains).

import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { findBin, toolchainEnv, ROOT } from './lib/runtimes.mjs';

const gen = spawnSync(process.execPath, [path.join(ROOT, 'scripts', 'gen-registry.mjs')], { stdio: 'inherit' });
if (gen.status !== 0) process.exit(1);

const gcc = findBin('gcc');
if (!gcc) {
  console.error('gcc not found. Put MinGW-w64 gcc on PATH or in %LOCALAPPDATA%\\100calc-toolchains\\w64devkit\\bin.');
  process.exit(1);
}

const out = path.join(ROOT, '100calc.exe');
const args = [
  '-O2', '-std=c99', '-mwindows', '-static', '-s',
  '-DUNICODE', '-D_UNICODE',
  '-finput-charset=UTF-8', '-fexec-charset=UTF-8',
  '-o', out,
  path.join(ROOT, 'desktop', '100calc.c'),
  '-lgdi32', '-luser32', '-ldwmapi'
];
console.log(`gcc: ${gcc}`);
const res = spawnSync(gcc, args, { stdio: 'inherit', env: toolchainEnv() });
if (res.status !== 0) {
  console.error('build failed');
  process.exit(res.status || 1);
}
const size = fs.statSync(out).size;
console.log(`built ${path.relative(ROOT, out)} (${(size / 1024).toFixed(0)} KB)`);
