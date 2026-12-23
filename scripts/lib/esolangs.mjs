// Tiny built-in interpreters for the esoteric cells that are runnable live:
//   bf         Brainfuck
//   ook        Ook! (token-for-token Brainfuck encoding)
//   whitespace Whitespace (IMP)
//   befunge    Befunge-93
// Each returns { stdout, stderr, ms } like the external runtimes.

function brainfuck(codeInput, inputText, steps = 5_000_000) {
  const code = [...codeInput].filter((c) => '+-<>[].,'.includes(c));
  const jump = new Map();
  const stack = [];
  for (let i = 0; i < code.length; i++) {
    if (code[i] === '[') stack.push(i);
    else if (code[i] === ']') {
      const j = stack.pop();
      if (j === undefined) throw new Error('bf: unmatched ]');
      jump.set(j, i);
      jump.set(i, j);
    }
  }
  if (stack.length) throw new Error('bf: unmatched [');
  const tape = new Uint8Array(65536);
  let ptr = 0, ip = 0, out = '', inp = 0, n = 0;
  while (ip < code.length) {
    if (++n > steps) throw new Error('bf: step limit exceeded');
    switch (code[ip]) {
      case '+': tape[ptr] = (tape[ptr] + 1) & 255; break;
      case '-': tape[ptr] = (tape[ptr] + 255) & 255; break;
      case '>': ptr = (ptr + 1) & 65535; break;
      case '<': ptr = (ptr + 65535) & 65535; break;
      case '.': out += String.fromCharCode(tape[ptr]); break;
      case ',': tape[ptr] = inp < inputText.length ? inputText.charCodeAt(inp++) & 255 : 0; break;
      case '[': if (tape[ptr] === 0) ip = jump.get(ip); break;
      case ']': if (tape[ptr] !== 0) ip = jump.get(ip); break;
    }
    ip++;
  }
  return out;
}

function ookToBf(source) {
  const tokens = source.match(/Ook[.?!]/g) || [];
  const map = {
    'Ook.Ook?': '>', 'Ook?Ook.': '<', 'Ook.Ook.': '+', 'Ook!Ook!': '-',
    'Ook!Ook.': '.', 'Ook.Ook!': ',', 'Ook!Ook?': '[', 'Ook?Ook!': ']'
  };
  let out = '';
  for (let i = 0; i + 1 < tokens.length; i += 2) {
    const cmd = map[tokens[i] + tokens[i + 1]];
    if (!cmd) throw new Error(`ook: unknown token pair ${tokens[i]} ${tokens[i + 1]}`);
    out += cmd;
  }
  return out;
}

function whitespace(source, inputText, steps = 2_000_000) {
  // Keep only meaningful characters: space, tab, linefeed.
  const src = source.replace(/[^ \t\n]/g, '');
  let pos = 0;
  const S = ' ', T = '\t', L = '\n';
  const peek = (k = 0) => src[pos + k];
  const readNumber = () => {
    const neg = peek() === T;
    pos++; // sign
    let v = 0n;
    while (pos < src.length && peek() !== L) {
      v = (v << 1n) | (peek() === T ? 1n : 0n);
      pos++;
    }
    pos++; // LF
    return neg ? -v : v;
  };
  const readLabel = () => {
    let s = '';
    while (pos < src.length && peek() !== L) s += peek();
    pos++; // LF
    return s;
  };
  const code = [];
  const labels = new Map();
  while (pos < src.length) {
    const a = peek(); pos++;
    const b = peek(); pos++;
    if (a === S && b === S) code.push({ op: 'push', arg: readNumber() });
    else if (a === S && b === L) {
      const c = peek(); pos++;
      code.push({ op: c === S ? 'dup' : c === T ? 'swap' : 'pop' });
    } else if (a === S && b === T) {
      const c = peek(); pos++; const d = peek(); pos++;
      const ops = { SS: 'add', ST: 'sub', SL: 'mul', TS: 'div', TT: 'mod' };
      code.push({ op: ops[(c === T ? 'T' : c === S ? 'S' : 'L') + (d === T ? 'T' : d === S ? 'S' : 'L')] });
    } else if (a === T && b === T) {
      const c = peek(); pos++;
      code.push({ op: c === S ? 'store' : c === T ? 'retrieve' : '??' });
    } else if (a === L && b === S) {
      const c = peek(); pos++;
      const label = readLabel();
      if (c === S) { labels.set(label, code.length); code.push({ op: 'mark' }); }
      else if (c === T) code.push({ op: 'call', label });
      else code.push({ op: 'jump', label });
    } else if (a === L && b === T) {
      const c = peek(); pos++;
      if (c === S) code.push({ op: 'jz', label: readLabel() });
      else if (c === T) code.push({ op: 'jn', label: readLabel() });
      else if (c === L) code.push({ op: 'ret' });
      else throw new Error('whitespace: bad flow instruction');
    } else if (a === L && b === L) {
      const c = peek(); pos++;
      if (c === L) code.push({ op: 'end' });
      else throw new Error('whitespace: bad flow instruction');
    } else if (a === T && b === L) {
      const c = peek(); pos++; const d = peek(); pos++;
      const key = (c === T ? 'T' : 'S') + (d === T ? 'T' : 'S');
      const ops = { SS: 'outchar', ST: 'outnum', TS: 'readchar', TT: 'readnum' };
      code.push({ op: ops[key] });
    } else {
      throw new Error('whitespace: unknown instruction');
    }
  }
  const stack = [];
  const heap = new Map();
  const callStack = [];
  let out = '', inp = 0, ip = 0, n = 0;
  const pop = () => { if (!stack.length) throw new Error('whitespace: stack underflow'); return stack.pop(); };
  while (ip < code.length) {
    if (++n > steps) throw new Error('whitespace: step limit exceeded');
    const ins = code[ip];
    switch (ins.op) {
      case 'push': stack.push(ins.arg); break;
      case 'dup': stack.push(stack[stack.length - 1]); break;
      case 'swap': { const x = pop(), y = pop(); stack.push(x, y); break; }
      case 'pop': pop(); break;
      case 'add': { const x = pop(), y = pop(); stack.push(y + x); break; }
      case 'sub': { const x = pop(), y = pop(); stack.push(y - x); break; }
      case 'mul': { const x = pop(), y = pop(); stack.push(y * x); break; }
      case 'div': { const x = pop(), y = pop(); stack.push(y / x); break; }
      case 'mod': { const x = pop(), y = pop(); stack.push(y % x); break; }
      case 'store': { const v = pop(), k = pop(); heap.set(k, v); break; }
      case 'retrieve': { const k = pop(); stack.push(heap.get(k) ?? 0n); break; }
      case 'mark': break;
      case 'jump': ip = labels.get(ins.label); break;
      case 'call': callStack.push(ip); ip = labels.get(ins.label); break;
      case 'ret': ip = callStack.pop(); break;
      case 'jz': if (pop() === 0n) { ip = labels.get(ins.label); continue; } break;
      case 'jn': if (pop() < 0n) { ip = labels.get(ins.label); continue; } break;
      case 'end': ip = code.length; continue;
      case 'outchar': out += String.fromCharCode(Number(pop() & 255n)); break;
      case 'outnum': out += pop().toString(); break;
      case 'readchar': stack.push(inp < inputText.length ? BigInt(inputText.charCodeAt(inp++)) : 0n); break;
      case 'readnum': {
        const m = /^\s*(-?\d+)/.exec(inputText.slice(inp));
        if (m) { stack.push(BigInt(m[1])); inp += m[0].length; } else stack.push(0n);
        break;
      }
      default: throw new Error('whitespace: unhandled instruction ' + ins.op);
    }
    ip++;
  }
  return out;
}

function befunge93(source, inputText, steps = 2_000_000) {
  const lines = source.replace(/\r\n/g, '\n').replace(/\n$/, '').split('\n');
  const H = Math.max(25, lines.length);
  const W = Math.max(80, ...lines.map((l) => l.length));
  const grid = Array.from({ length: H }, (_, y) => {
    const row = lines[y] ?? '';
    return [...row.padEnd(W, ' ')];
  });
  let x = 0, y = 0, dx = 1, dy = 0, strMode = false, out = '', inp = 0, n = 0;
  const stack = [];
  const pop = () => stack.pop() ?? 0;
  while (n++ < steps) {
    const ch = grid[y][x];
    if (strMode) {
      if (ch === '"') strMode = false;
      else stack.push(ch.codePointAt(0));
    } else if (ch >= '0' && ch <= '9') stack.push(ch.charCodeAt(0) - 48);
    else switch (ch) {
      case '+': { const a = pop(), b = pop(); stack.push(a + b); break; }
      case '-': { const a = pop(), b = pop(); stack.push(b - a); break; }
      case '*': { const a = pop(), b = pop(); stack.push(a * b); break; }
      case '/': { const a = pop(), b = pop(); if (a === 0) throw new Error('befunge: division by zero'); stack.push(Math.trunc(b / a)); break; }
      case '%': { const a = pop(), b = pop(); if (a === 0) throw new Error('befunge: modulo by zero'); stack.push(b % a); break; }
      case '!': stack.push(pop() === 0 ? 1 : 0); break;
      case '`': { const a = pop(), b = pop(); stack.push(b > a ? 1 : 0); break; }
      case '>': dx = 1; dy = 0; break;
      case '<': dx = -1; dy = 0; break;
      case '^': dx = 0; dy = -1; break;
      case 'v': dx = 0; dy = 1; break;
      case '?': { const d = Math.floor(Math.random() * 4); dx = [1, -1, 0, 0][d]; dy = [0, 0, 1, -1][d]; break; }
      case '_': dx = pop() === 0 ? 1 : -1; dy = 0; break;
      case '|': dy = pop() === 0 ? 1 : -1; dx = 0; break;
      case '"': strMode = true; break;
      case ':': stack.push(stack[stack.length - 1] ?? 0); break;
      case '\\': { const a = pop(), b = pop(); stack.push(a, b); break; }
      case '$': pop(); break;
      case '.': out += String(pop()); break;
      case ',': out += String.fromCharCode(pop() & 0x10ffff); break;
      case '#': x += dx; y += dy; break;
      case '@': return out;
      case '&': {
        const m = /^\s*(-?\d+)/.exec(inputText.slice(inp));
        if (m) { stack.push(parseInt(m[1], 10)); inp += m[0].length; } else stack.push(0);
        break;
      }
      case '~': stack.push(inp < inputText.length ? inputText.charCodeAt(inp++) : -1); break;
      case 'g': { const gy = pop(), gx = pop(); stack.push((grid[gy]?.[gx] ?? ' ').charCodeAt(0)); break; }
      case 'p': { const py = pop(), px = pop(), v = pop(); if (grid[py]) grid[py][px] = String.fromCharCode(v & 255); break; }
      case ';': // Befunge-98 style comment jump, supported by several 93 interpreters
        while (grid[y][x] !== ';') { x = (x + dx + W) % W; y = (y + dy + H) % H; }
        break;
      default: break; // space and unknown instructions are no-ops
    }
    x = (x + dx + W) % W;
    y = (y + dy + H) % H;
  }
  throw new Error('befunge: step limit exceeded');
}

export function runEsolang(runtime, source, stdin = '') {
  const t0 = Date.now();
  try {
    let stdout;
    if (runtime === 'bf') stdout = brainfuck(source, stdin);
    else if (runtime === 'ook') stdout = brainfuck(ookToBf(source), stdin);
    else if (runtime === 'whitespace') stdout = whitespace(source, stdin);
    else if (runtime === 'befunge') stdout = befunge93(source, stdin);
    else throw new Error(`no built-in interpreter for ${runtime}`);
    return { stdout, stderr: '', ms: Date.now() - t0 };
  } catch (err) {
    const e = new Error(err.message);
    e.esolang = true;
    throw e;
  }
}
