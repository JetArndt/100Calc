// 100Calc cell 64 -- Pony 0.5x (library form; no one-file runner here)
// Build with ponyc as part of a project; drive it from a Main actor or tests:
//   Calc.apply("12 + 5", env.out)
//
// Calc.apply is the actor entry point: it prints run(line) on the given
// StdStream.  run splits the line on spaces, requires exactly three tokens
// and a one-byte operator, then parses both numbers and evaluates them.
// parse is a hand-written decimal parser (optional sign, digits, at most one
// dot, at least one digit) returning a partial F64.  apply_op guards division
// by zero and negative bases with non-integer exponents (b.floor() != b).
// A result is accepted only when (r - r) == 0.0, which is true exactly for
// finite doubles (NaN and infinity fail), so nan/inf are never printed.
// The String.f64() method of the standard library is not used, because the
// contract's syntax (".5", "5.", "+2") is simpler to normalise by hand.

actor Calc
  be apply(line: String, out: StdStream) =>
    out.print(run(line))
  fun run(line: String): String =>
    let toks = Array[String].create()
    for t in line.split(" ") do if t.size() > 0 then toks.push(t) end end
    if (toks.size() != 3) or (toks(1).size() != 1) then return "ERR" end
    try
      let a = parse(toks(0)); let b = parse(toks(2))
      let r = apply_op(a, toks(1)(0), b)
      if not ((r - r) == 0.0) then return "ERR" end
      r.string()
    else
      "ERR"
    end
  fun parse(s: String): F64 ? =>
    if s.size() == 0 then error end
    var i: USize = 0; var neg = false
    if s(0) == '-' then neg = true; i = 1 elseif s(0) == '+' then i = 1 end
    var v: F64 = 0.0; var scale: F64 = 1.0
    var digits: USize = 0; var dots: USize = 0
    while i < s.size() do
      let c = s(i)
      if (c >= '0') and (c <= '9') then
        let d = (c - '0').f64()
        if dots == 0 then v = (v * 10.0) + d else scale = scale / 10.0; v = v + (d * scale) end
        digits = digits + 1
      elseif c == '.' then dots = dots + 1; if dots > 1 then error end
      else error end
      i = i + 1
    end
    if digits == 0 then error end
    if neg then v = -v end; v
  fun apply_op(a: F64, oc: U8, b: F64): F64 ? =>
    if oc == '+' then return a + b end
    if oc == '-' then return a - b end
    if oc == '*' then return a * b end
    if oc == '/' then if b == 0.0 then error end; return a / b end
    if oc == '^' then if (a < 0.0) and (b != b.floor()) then error end; return a.pow(b) end
    error
