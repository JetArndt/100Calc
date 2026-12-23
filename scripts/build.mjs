#!/usr/bin/env node
// Builds the native Windows desktop app (100calc.exe in the repo root).
//   node scripts/build.mjs
// Needs a MinGW-w64 gcc (on PATH or in one of the portable toolchain folders
// that scripts/lib/runtimes.mjs knows about, e.g. %LOCALAPPDATA%\100calc-toolchains).
// The application icon (desktop/100calc.ico, made from Icon/100calc-icon.png)
// is compiled in with windres when available.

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

// Compile the icon resource (desktop/100calc.rc + desktop/100calc.ico) to a COFF object.
const rcFile = path.join(ROOT, 'desktop', '100calc.rc');
const icoFile = path.join(ROOT, 'desktop', '100calc.ico');
const windres = findBin('windres');
const resObj = path.join(ROOT, '.cache', '100calc.res.o');
const extraObjs = [];
if (windres && fs.existsSync(rcFile) && fs.existsSync(icoFile)) {
  fs.mkdirSync(path.join(ROOT, '.cache'), { recursive: true });
  const r = spawnSync(windres, ['-O', 'coff', '-o', resObj, rcFile], { stdio: 'inherit', env: toolchainEnv(), cwd: path.join(ROOT, 'desktop') });
  if (r.status !== 0) { console.error('windres failed'); process.exit(r.status || 1); }
  extraObjs.push(resObj);
} else {
  console.warn('windres / desktop/100calc.rc not found - building without the embedded icon resource');
}

const out = path.join(ROOT, '100calc.exe');
const args = [
  '-O2', '-std=c99', '-mwindows', '-static', '-s',
  '-DUNICODE', '-D_UNICODE',
  '-finput-charset=UTF-8', '-fexec-charset=UTF-8',
  '-o', out,
  path.join(ROOT, 'desktop', '100calc.c'),
  ...extraObjs,
  '-lgdi32', '-luser32', '-ldwmapi'
];
console.log(`gcc: ${gcc}`);
const res = spawnSync(gcc, args, { stdio: 'inherit', env: toolchainEnv() });
if (res.status !== 0) {
  console.error('build failed');
  process.exit(res.status || 1);
}
const size = fs.statSync(out).size;
console.log(`built ${path.relative(ROOT, out)} (${(size / 1024).toFixed(0)} KB)${extraObjs.length ? ' with app icon' : ''}`);
