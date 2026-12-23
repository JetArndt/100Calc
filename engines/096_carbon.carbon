// 096_carbon.carbon — Carbon (trunk, 2026) arithmetic library cell for 100Calc.
// Library cell: current Carbon Core has no stdin/stdout float I/O and no Math
// library, so this file provides pure functions over f64 instead of a CLI:
//   ParseNumber(text: String) -> f64   decimal literal, or NaN (Bad) when malformed
//   Apply(a: f64, op: String, b: f64) -> f64   a op b, or NaN on any domain error
//   Run() prints a small self-check (0..2) using Core.Print (i32-only I/O).
// Semantics follow the Kind 1 contract: optional sign, optional dot (".5", "5."),
// + - * / ^, ERR-equivalent = NaN for /0, non-real powers and non-finite results.
// NaN is produced as 0.0/0.0 via Bad(x) = (x - x) / (x - x).
// `^` is real exponentiation: Exp(b * Ln(a)) for a > 0, integer powers for a < 0.
// Ln uses atanh-series after binary range reduction; Exp uses a degree-18 Taylor
// series after reduction by ln 2. Both reach roughly double precision for the
// representable range.

import Core library "io";

fn Bad(x: f64) -> f64 { return (x - x) / (x - x); }
fn Finite(x: f64) -> bool { return x == x and (x - x) == 0.0; }
fn Trunc(x: f64) -> f64 { return (x as i64) as f64; }

fn ParseNumber(text: String) -> f64 {
  let n: i32 = text.Size() as i32; if (n == 0) { return Bad(1.0); }
  var i: i32 = 0; var neg: bool = false; let first: Char = text[0];
  if (first == '+' or first == '-') { neg = first == '-'; i = 1; } if (i == n) { return Bad(1.0); }
  var value: f64 = 0.0; var scale: f64 = 1.0; var dot: bool = false; var digits: i32 = 0;
  while (i < n) { let c: Char = text[i]; if (c == '.') { if (dot) { return Bad(1.0); } dot = true; } else if (c >= '0' and c <= '9') { digits += 1; value = value * 10.0 + ((c - '0') as f64); if (dot) { scale *= 10.0; } } else { return Bad(1.0); } ++i; }
  if (digits == 0) { return Bad(1.0); } let result: f64 = value / scale; if (not Finite(result)) { return Bad(1.0); }
  return if neg then -result else result;
}

fn Ln(x: f64) -> f64 {
  var k: i32 = 0; var m: f64 = x;
  while (m > 1.5) { m /= 2.0; ++k; } while (m < 0.75) { m *= 2.0; --k; }
  let z: f64 = (m - 1.0) / (m + 1.0); let z2: f64 = z * z; var term: f64 = z; var sum: f64 = z; var d: f64 = 1.0;
  for (_: i32 in Core.InclusiveRange(1, 15)) { term *= z2; d += 2.0; sum += term / d; }
  return 2.0 * sum + (k as f64) * 0.6931471805599453;
}

fn Exp(x: f64) -> f64 {
  if (x > 709.78) { return 1.0 / (x - x); } if (x < -745.0) { return 0.0; }
  var k: i32 = (x / 0.6931471805599453) as i32; let r: f64 = x - (k as f64) * 0.6931471805599453; var term: f64 = 1.0; var s: f64 = 1.0;
  for (n: i32 in Core.InclusiveRange(1, 18)) { term *= r / (n as f64); s += term; } while (k > 0) { s *= 2.0; --k; } while (k < 0) { s /= 2.0; ++k; }
  return s;
}

fn Pow(a: f64, b: f64) -> f64 {
  if (a > 0.0) { return Exp(b * Ln(a)); } if (a == 0.0) { if (b < 0.0) { return Bad(a); } if (b == 0.0) { return 1.0; } return 0.0; }
  if (not (b > -9000000000000000000.0 and b < 9000000000000000000.0 and b == Trunc(b))) { return Bad(a); }
  let mag: f64 = Exp(b * Ln(-a));
  return if b - 2.0 * Trunc(b / 2.0) != 0.0 then -mag else mag;
}

fn Apply(a: f64, op: String, b: f64) -> f64 {
  if (not Finite(a) or not Finite(b)) { return Bad(a); }
  if (op.Size() != 1) { return Bad(a); }
  let k: Char = op[0]; var r: f64 = Bad(a);
  if (k == '+') { r = a + b; } else if (k == '-') { r = a - b; } else if (k == '*') { r = a * b; } else if (k == '/') { if (b == 0.0) { return Bad(a); } r = a / b; } else if (k == '^') { r = Pow(a, b); }
  if (not Finite(r)) { return Bad(a); } return r;
}

fn Run() { var ok: i32 = 0; if (Apply(12.0, "+", 5.0) == 17.0) { ok += 1; } if (not Finite(Apply(7.0, "/", 0.0))) { ok += 1; } Core.Print(ok); }
