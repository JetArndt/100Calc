#!/usr/bin/env node
// Launches the built desktop app (used by `npm start` after `npm run build`).
import { spawn } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const exe = path.join(ROOT, '100calc.exe');
const child = spawn(exe, [], { detached: true, stdio: 'ignore' });
child.on('error', (err) => { console.error('Could not start 100calc.exe:', err.message); process.exit(1); });
child.unref();
console.log('100Calc is starting.');
