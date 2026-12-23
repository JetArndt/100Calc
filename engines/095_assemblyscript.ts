// 095_assemblyscript.ts — AssemblyScript 0.27 arithmetic cell for 100Calc.
// Library cell: compiled to WebAssembly with `asc`; a pure Wasm library has no
// stdin, so the exported entry point is `compute(line: string): string`.
// Host usage (after `asc 095_assemblyscript.ts --outFile calc.wasm ...`):
//   compute("12 + 5")   // "17.0"
// Exports:
//   parseNumber(text) -> f64   (NaN when malformed or non-finite)
//   apply(a, op, b)   -> f64   (NaN on division by zero, non-real power, overflow,
//                               non-finite result or unknown operator)
//   compute(line)     -> string (result, or "ERR")
// Semantics follow the Kind 1 contract: ASCII decimal literals with optional sign
// and optional dot (".5", "5."), operators + - * / ^, IEEE-754 f64 arithmetic.

// Validate the literal syntax first: parseFloat alone would also accept things
// like "12abc" or " 12", so we scan for [+-]? digits [. digits] with at least one digit.
export function parseNumber(text: string): f64 {
  const n = text.length;
  if (n == 0) return NaN;
  const first = text.charCodeAt(0);
  const start = first == 43 || first == 45 ? 1 : 0;
  if (start == n) return NaN;
  let dots = 0;
  let digits = 0;
  for (let i = start; i < n; i++) {
    const c = text.charCodeAt(i);
    if (c >= 48 && c <= 57) digits++;
    else if (c == 46) dots++;
    else return NaN;
  }
  if (digits == 0 || dots > 1) return NaN;
  const value = parseFloat(text);
  return isFinite(value) ? value : NaN;
}

// Apply one operator; every failure path yields NaN so compute prints ERR.
export function apply(a: f64, op: string, b: f64): f64 {
  if (isNaN(a) || isNaN(b)) return NaN;
  let value: f64 = NaN;
  if (op == "+") value = a + b;
  else if (op == "-") value = a - b;
  else if (op == "*") value = a * b;
  else if (op == "/") { if (b == 0.0) return NaN; value = a / b; }
  else if (op == "^") { if (a < 0.0 && b != Math.floor(b)) return NaN; value = Math.pow(a, b); }
  return isFinite(value) ? value : NaN;
}

// Entry point: split on spaces, ignore runs of spaces, require exactly 3 tokens.
export function compute(line: string): string {
  const raw = line.trim().split(" ");
  const parts = new Array<string>();
  for (let i = 0; i < raw.length; i++) if (raw[i].length > 0) parts.push(raw[i]);
  if (parts.length != 3) return "ERR";
  const lhs = parseNumber(parts[0]);
  const rhs = parseNumber(parts[2]);
  if (isNaN(lhs) || isNaN(rhs)) return "ERR";
  const op = parts[1];
  const value = apply(lhs, op, rhs);
  return isFinite(value) ? value.toString() : "ERR";
}
