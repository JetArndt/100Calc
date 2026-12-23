// Toolchain discovery, one-time compilation and execution for the cells.
//
// Every runtime entry knows:
//   probes : command names looked up on PATH (first hit wins)
//   detect : optional custom detector returning a binary path
//   before : optional hook (src, dir) run before compiling (e.g. copy/rename)
//   build  : optional (bin, src, dir, env) => [{ cmd, args }] compile steps
//   run    : (bin, src, dir, artifact) => { cmd, args } how to execute
//   artifact : optional (dir) => path of the built file (default: dir/cell[.exe])
//
// Compiled cells are cached in .cache/cells/<slug>/ and rebuilt when the source
// is newer than the build marker.

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

export const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const CACHE = path.join(ROOT, '.cache', 'cells');
const IS_WIN = process.platform === 'win32';
const exe = (dir) => path.join(dir, IS_WIN ? 'cell.exe' : 'cell');

// Optional extra toolchain folders (portable Go/Zig/GCC/... installs).
// Anything found here is treated as if it were on PATH.
const EXTRA_TOOLCHAIN_DIRS = [
  process.env.CALC_TOOLCHAINS,
  path.join(os.homedir(), '.100calc', 'toolchains'),
  process.env.LOCALAPPDATA ? path.join(process.env.LOCALAPPDATA, '100calc-toolchains') : null,
  // Git for Windows ships perl/awk/bash in these folders without putting them on PATH.
  IS_WIN ? path.join(process.env.ProgramFiles || 'C:/Program Files', 'Git', 'usr', 'bin') : null,
  IS_WIN ? path.join(process.env.ProgramFiles || 'C:/Program Files', 'Git', 'bin') : null,
].filter(Boolean);

let searchDirs = null;
function getSearchDirs() {
  if (searchDirs) return searchDirs;
  const dirs = [];
  for (const base of EXTRA_TOOLCHAIN_DIRS) {
    if (!fs.existsSync(base)) continue;
    dirs.push(base);
    try {
      for (const ent of fs.readdirSync(base, { withFileTypes: true })) {
        if (!ent.isDirectory()) continue;
        const p = path.join(base, ent.name);
        dirs.push(p, path.join(p, 'bin'));
      }
    } catch { /* ignore */ }
  }
  const pathVar = process.env.PATH || process.env.Path || '';
  for (const d of pathVar.split(path.delimiter)) {
    const clean = d.trim().replace(/^"|"$/g, '');
    if (clean) dirs.push(clean);
  }
  searchDirs = [...new Set(dirs)];
  return searchDirs;
}

// Process environment with the portable toolchain folders on PATH.
export function toolchainEnv(extra) {
  const pathValue = getSearchDirs().join(path.delimiter);
  return { ...process.env, PATH: pathValue, Path: pathValue, ...(extra || {}) };
}

export function findBin(cmd) {
  if (!cmd) return null;
  if (cmd.includes('/') || cmd.includes('\\')) return fs.existsSync(cmd) ? cmd : null;
  const exts = IS_WIN ? ['', '.exe', '.cmd', '.bat', '.com'] : [''];
  for (const dir of getSearchDirs()) {
    for (const ext of exts) {
      const p = path.join(dir, cmd + ext);
      try {
        if (fs.statSync(p).isFile()) return p;
      } catch { /* keep looking */ }
    }
  }
  return null;
}

const bashPath = () => findBin('bash');

export const RUNTIMES = {
  // ── compiled, general purpose ─────────────────────────────────────────────
  c: {
    probes: ['gcc', 'clang', 'cc', 'tcc'],
    build: (bin, src, dir) => [{
      cmd: bin,
      args: /tcc(\.exe)?$/i.test(bin) ? [src, '-o', exe(dir), '-lm'] : ['-O2', '-std=c11', '-o', exe(dir), src, '-lm']
    }]
  },
  cpp: {
    probes: ['g++', 'clang++', 'c++'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['-O2', '-std=c++17', '-o', exe(dir), src] }]
  },
  rust: {
    probes: ['rustc'],
    detect: () => {
      const first = findBin('rustc');
      // On Windows a rustup-managed rustc (with the GNU std target) can link
      // through a MinGW gcc when the default rustc has no MSVC linker.
      if (IS_WIN && findBin('gcc')) {
        const rustupRustc = path.join(os.homedir(), '.cargo', 'bin', 'rustc.exe');
        if (rustupRustc !== first && fs.existsSync(rustupRustc)) {
          const probe = spawnSync(rustupRustc, ['--print', 'sysroot'], { encoding: 'utf8', windowsHide: true });
          const s = (probe.stdout || '').trim();
          if (s && fs.existsSync(path.join(s, 'lib', 'rustlib', 'x86_64-pc-windows-gnu'))) return rustupRustc;
        }
      }
      return first;
    },
    build: (bin, src, dir) => {
      const args = ['-O', '--edition', '2021', '-o', exe(dir)];
      // A rustc MSVC install without Visual Studio's link.exe can still build
      // through the GNU target, as long as a MinGW gcc (e.g. w64devkit) is around.
      if (IS_WIN) {
        const gcc = findBin('gcc');
        if (gcc) {
          const probe = spawnSync(bin, ['--print', 'sysroot'], { encoding: 'utf8', windowsHide: true });
          const sysroot = (probe.stdout || '').trim();
          if (sysroot && fs.existsSync(path.join(sysroot, 'lib', 'rustlib', 'x86_64-pc-windows-gnu'))) {
            args.push('--target', 'x86_64-pc-windows-gnu', '-C', `linker=${gcc}`);
          }
        }
      }
      args.push(src);
      return [{ cmd: bin, args }];
    }
  },
  zig: {
    probes: ['zig'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['build-exe', src, '-O', 'ReleaseSafe', '-femit-bin=' + exe(dir)] }]
  },
  go: {
    probes: ['go'],
    build: (bin, src, dir) => [{
      cmd: bin, args: ['build', '-o', exe(dir), src],
      env: { GO111MODULE: 'off', GOCACHE: path.join(CACHE, '.gocache'), GOPATH: path.join(CACHE, '.gopath') }
    }]
  },
  java: {
    probes: ['javac'],
    artifact: (dir) => path.join(dir, 'Calc.class'),
    build: (bin, src, dir) => [{ cmd: bin, args: ['-encoding', 'UTF-8', '-d', dir, src] }],
    run: (bin, src, dir) => ({ cmd: findBin('java') || 'java', args: ['-cp', dir, 'Calc'] })
  },
  csharp: {
    probes: ['csc', 'mcs'],
    detect: () => {
      const csc = findBin('csc') || findBin('csc.exe') || [
        'C:/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe',
        'C:/Windows/Microsoft.NET/Framework/v4.0.30319/csc.exe'
      ].find((p) => fs.existsSync(p));
      if (csc) return csc;
      return findBin('mcs');
    },
    build: (bin, src, dir) => {
      if (/mcs(\.exe)?$/i.test(bin)) return [{ cmd: bin, args: ['-optimize+', '-out:' + exe(dir), src] }];
      return [{ cmd: bin, args: ['/nologo', '/optimize+', '/out:' + exe(dir), src] }];
    },
    run: (bin, src, dir) => /mcs(\.exe)?$/i.test(bin)
      ? { cmd: findBin('mono') || 'mono', args: [exe(dir)] }
      : { cmd: exe(dir), args: [] }
  },
  swift: {
    probes: ['swiftc'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['-O', '-o', exe(dir), src] }]
  },
  kotlin: {
    probes: ['kotlinc'],
    artifact: (dir) => path.join(dir, 'cell.jar'),
    build: (bin, src, dir) => [{ cmd: bin, args: [src, '-include-runtime', '-d', path.join(dir, 'cell.jar')] }],
    run: (bin, src, dir) => ({ cmd: findBin('java') || 'java', args: ['-jar', path.join(dir, 'cell.jar')] })
  },
  d: {
    probes: ['dmd', 'ldc2'],
    build: (bin, src, dir) => /ldc2(\.exe)?$/i.test(bin)
      ? [{ cmd: bin, args: ['-O', '-of=' + exe(dir), src] }]
      : [{ cmd: bin, args: ['-O', '-of=' + exe(dir), src] }]
  },
  nim: {
    probes: ['nim'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['c', '-d:release', '--hints:off', '--warnings:off', '--out:' + exe(dir), src] }]
  },
  odin: {
    probes: ['odin'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['build', src, '-out:' + exe(dir), '-o:speed'] }]
  },
  v: {
    probes: ['v'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['-o', exe(dir), src] }]
  },
  crystal: {
    probes: ['crystal'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['build', src, '-o', exe(dir), '--release', '--no-debug'] }]
  },
  objc: {
    probes: ['clang'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['-O2', '-framework', 'Foundation', '-o', exe(dir), src] }]
  },
  cobol: {
    probes: ['cobc'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['-x', '-free', '-O2', '-o', exe(dir), src] }]
  },
  fortran: {
    probes: ['gfortran', 'flang', 'ifx'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['-O2', '-o', exe(dir), src] }]
  },
  pascal: {
    probes: ['fpc'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['-O2', '-o' + exe(dir), src] }]
  },
  ada: {
    probes: ['gnatmake'],
    before: (src, dir) => fs.copyFileSync(src, path.join(dir, 'calc.adb')),
    build: (bin, src, dir) => [{ cmd: bin, args: ['-q', '-O2', '-o', exe(dir), 'calc.adb'] }]
  },
  basic: {
    probes: ['fbc'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['-x', exe(dir), src] }]
  },
  modula2: {
    probes: ['gm2'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['-O2', '-o', exe(dir), src] }]
  },
  vala: {
    probes: ['valac'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['-q', '-o', exe(dir), src] }]
  },
  harbour: {
    probes: ['hbmk2'],
    build: (bin, src, dir) => [{ cmd: bin, args: [src, '-o' + exe(dir)] }]
  },
  chapel: {
    probes: ['chpl'],
    build: (bin, src, dir) => [{ cmd: bin, args: ['-O', '-o', exe(dir), src] }]
  },

  // ── interpreted ───────────────────────────────────────────────────────────
  node: { probes: ['node'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  'node-ts': { probes: ['node'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  php: { probes: ['php'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  ruby: { probes: ['ruby'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  python: { probes: ['python', 'python3'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  lua: { probes: ['lua', 'lua5.4', 'lua5.3', 'luajit'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  perl: { probes: ['perl'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  rscript: { probes: ['Rscript'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  dart: { probes: ['dart'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  pwsh: {
    probes: ['pwsh', 'powershell'],
    run: (bin, src) => /powershell(\.exe)?$/i.test(bin)
      ? { cmd: bin, args: ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', src] }
      : { cmd: bin, args: ['-NoProfile', '-File', src] }
  },
  bash: { probes: ['bash'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  fish: { probes: ['fish'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  tcl: { probes: ['tclsh'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  groovy: { probes: ['groovy'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  elixir: { probes: ['elixir'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  haskell: { probes: ['runghc', 'runhaskell'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  ocaml: { probes: ['ocaml'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  fsharp: {
    probes: ['dotnet'],
    detect: () => {
      const bin = findBin('dotnet');
      if (!bin) return null;
      const r = spawnSync(bin, ['--list-sdks'], { encoding: 'utf8', timeout: 8000, windowsHide: true });
      return r.status === 0 && (r.stdout || '').trim() ? bin : null;
    },
    run: (bin, src) => ({ cmd: bin, args: ['fsi', '--nologo', src] })
  },
  clojure: { probes: ['clojure'], run: (bin, src) => ({ cmd: bin, args: ['-M', src] }) },
  sbcl: { probes: ['sbcl'], run: (bin, src) => ({ cmd: bin, args: ['--script', src] }) },
  guile: { probes: ['guile'], run: (bin, src) => ({ cmd: bin, args: ['-s', src] }) },
  racket: { probes: ['racket'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  escript: { probes: ['escript'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  algol68: { probes: ['a68g'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  smalltalk: { probes: ['gst'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  prolog: { probes: ['swipl'], run: (bin, src) => ({ cmd: bin, args: ['-q', '-s', src, '-g', 'main', '-t', 'halt'] }) },
  pli: { probes: ['pli'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  forth: { probes: ['gforth'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  apl: { probes: ['apl'], run: (bin, src) => ({ cmd: bin, args: ['-f', src] }) },
  janet: { probes: ['janet'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  red: { probes: ['red'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  rebol: { probes: ['rebol', 'r3'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  roc: { probes: ['roc'], run: (bin, src) => ({ cmd: bin, args: ['run', src] }) },
  io: { probes: ['io'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  ballerina: { probes: ['bal'], run: (bin, src) => ({ cmd: bin, args: ['run', src] }) },
  moonscript: { probes: ['moon'], run: (bin, src) => ({ cmd: bin, args: [src] }) },
  lean: { probes: ['lean'], run: (bin, src) => ({ cmd: bin, args: ['--run', src] }) },
  dhall: { probes: ['dhall'], run: (bin, src) => ({ cmd: bin, args: ['text', '--file', src] }) },
  awk: { probes: ['gawk', 'awk'], run: (bin, src) => ({ cmd: bin, args: ['-f', src] }) },
  jq: { probes: ['jq'], run: (bin, src) => ({ cmd: bin, args: ['-R', '-r', '-f', src] }) }
};

// Runtime ids that are executed by the tiny built-in interpreters instead.
export const ESOLANG_RUNTIME_IDS = new Set(['bf', 'ook', 'whitespace', 'befunge']);

const detection = new Map();

export function detectRuntime(id) {
  if (!id) return { id, ok: false, bin: null, label: id, reason: 'no runner configured for this cell' };
  if (ESOLANG_RUNTIME_IDS.has(id)) {
    return { id, ok: true, bin: 'builtin', label: `builtin ${id} interpreter`, reason: null };
  }
  if (detection.has(id)) return detection.get(id);
  const def = RUNTIMES[id];
  let result;
  if (!def) {
    result = { id, ok: false, bin: null, label: id, reason: 'no runner configured for this cell' };
  } else {
    let bin = null;
    try {
      if (def.detect) bin = def.detect();
      else {
        for (const p of def.probes || []) {
          bin = findBin(p);
          if (bin) break;
        }
      }
    } catch { bin = null; }
    result = bin
      ? { id, ok: true, bin, label: (def.probes && def.probes[0]) || path.basename(bin), reason: null }
      : { id, ok: false, bin: null, label: (def.probes || [id]).join(' / '), reason: `runtime not installed (looked for: ${(def.probes || [id]).join(', ')})` };
  }
  detection.set(id, result);
  return result;
}

export function resetRuntimes() {
  detection.clear();
  searchDirs = null;
}

const runningBuilds = new Map();

function spawnCapture(cmd, args, opts = {}) {
  // Toolchains found in the portable folder are put on PATH as well, so that
  // helpers they spawn themselves (gcc -> ld/as, rustc -> gcc -> ld, ...) resolve.
  const pathValue = getSearchDirs().join(path.delimiter);
  const env = { ...process.env, PATH: pathValue, Path: pathValue, ...(opts.env || {}) };
  const res = spawnSync(cmd, args, {
    encoding: 'utf8',
    timeout: opts.timeout ?? 20000,
    cwd: opts.cwd,
    input: opts.input,
    env,
    windowsHide: true,
    maxBuffer: 16 * 1024 * 1024
  });
  if (res.error) throw new Error(`${path.basename(cmd)}: ${res.error.message}`);
  return res;
}

function sleepMs(ms) {
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
}

async function ensureBuilt(engine, det, force = false) {
  const def = RUNTIMES[det.id];
  const src = path.join(ROOT, 'engines', engine.file);
  const dir = path.join(CACHE, engine.slug);
  const artifactOf = (d) => (def.artifact ? def.artifact(d) : exe(d));
  if (!def.build) return { dir, artifact: artifactOf(dir), src };
  const marker = path.join(dir, '.built');
  const fresh = !force && fs.existsSync(marker) && fs.existsSync(artifactOf(dir)) &&
    fs.statSync(marker).mtimeMs >= fs.statSync(src).mtimeMs;
  if (fresh) return { dir, artifact: artifactOf(dir), src };
  if (runningBuilds.has(engine.slug)) return runningBuilds.get(engine.slug);
  const job = (async () => {
    // Compile into a private folder first, then swap it into place. Several
    // bridge processes can ask for the same cell at once (e.g. the app and
    // `npm run verify`); nobody should ever see a half-built cell folder.
    fs.mkdirSync(CACHE, { recursive: true });
    const tmp = `${dir}.build-${process.pid}-${Date.now()}`;
    fs.rmSync(tmp, { recursive: true, force: true });
    fs.mkdirSync(tmp, { recursive: true });
    try {
      if (def.before) def.before(src, tmp);
      for (const step of def.build(det.bin, src, tmp)) {
        const res = spawnCapture(step.cmd, step.args, { cwd: tmp, timeout: 300000, env: step.env });
        if (res.status !== 0) {
          const msg = (res.stderr || res.stdout || '').trim().split(/\r?\n/).slice(-8).join('\n');
          throw new Error(`build failed (${path.basename(step.cmd)} exited ${res.status})\n${msg}`);
        }
      }
      const tmpArtifact = artifactOf(tmp);
      if (!fs.existsSync(tmpArtifact)) throw new Error(`build finished but ${path.basename(tmpArtifact)} was not produced`);
      fs.writeFileSync(path.join(tmp, '.built'), new Date().toISOString());
      for (let attempt = 0; attempt < 4; attempt++) {
        try {
          fs.rmSync(dir, { recursive: true, force: true });
          fs.renameSync(tmp, dir);
          return { dir, artifact: artifactOf(dir), src };
        } catch (err) {
          if (attempt === 3) {
            // Last resort: copy over the old folder in place.
            fs.mkdirSync(dir, { recursive: true });
            fs.cpSync(tmp, dir, { recursive: true, force: true });
            fs.rmSync(tmp, { recursive: true, force: true });
            return { dir, artifact: artifactOf(dir), src };
          }
          sleepMs(150 * (attempt + 1));
        }
      }
    } finally {
      try { if (fs.existsSync(tmp)) fs.rmSync(tmp, { recursive: true, force: true }); } catch { /* ignore */ }
    }
  })();
  runningBuilds.set(engine.slug, job);
  try { return await job; } finally { runningBuilds.delete(engine.slug); }
}

// Run an external-runtime cell. Returns { stdout, stderr, ms } or throws.
// If a compiled cell fails to run (for example because another process
// replaced its build folder at that instant), it is rebuilt once and retried.
export async function runExternal(engine, stdin = '', opts = {}) {
  const det = detectRuntime(engine.runtime);
  if (!det.ok) throw new Error(det.reason);
  const def = RUNTIMES[det.id];
  const t0 = Date.now();
  let lastErr = null;
  for (let attempt = 0; attempt < 2; attempt++) {
    try {
      const { dir, artifact, src } = await ensureBuilt(engine, det, attempt > 0);
      let cmd, args, cwd = dir;
      if (def.build) {
        ({ cmd, args } = def.run ? def.run(det.bin, src, dir, artifact) : { cmd: artifact, args: [] });
      } else {
        ({ cmd, args } = def.run(det.bin, src, dir, artifact));
        cwd = ROOT;
      }
      const res = spawnCapture(cmd, args, { input: stdin, cwd, timeout: opts.timeout ?? 15000 });
      if (res.error) throw new Error(res.error.message);
      if (res.status !== 0) {
        const err = (res.stderr || res.stdout || '').trim().split(/\r?\n/).slice(-4).join(' | ');
        throw new Error(`${engine.name} exited ${res.status}${err ? ': ' + err : ''}`);
      }
      return { stdout: res.stdout ?? '', stderr: res.stderr ?? '', ms: Date.now() - t0 };
    } catch (err) {
      lastErr = err;
      // Only retry compiled cells whose build succeeded but whose run failed.
      if (!def.build || attempt > 0 || /^build failed/.test(err.message)) break;
    }
  }
  throw lastErr;
}

export function clearCache() {
  fs.rmSync(CACHE, { recursive: true, force: true });
}

export { bashPath };
