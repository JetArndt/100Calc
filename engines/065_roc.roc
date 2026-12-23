# 100Calc cell 65 -- Roc 0.0.x (basic-cli platform, pure `calc` core)
# Run: roc run 065_roc.roc
#
# The pure function `calc : Str -> Str` implements the whole contract:
#   calc splits the trimmed line on spaces, requires exactly three tokens,
#   parses both numbers with parse_num (a fold over the UTF-8 bytes: optional
#   sign, digits, at most one dot, at least one digit), parses the single-byte
#   operator with parse_op, and evaluates it with apply_op (division by zero
#   and negative bases with non-integer exponents are rejected).  A result is
#   printed only when (r - r) == 0.0, which is true exactly for finite F64s.
#   Num.to_str renders the double.
# `main` uses the basic-cli platform's Stdin.line! / Stdout.line! idioms.
# The platform URL below is the conventional "latest" asset location; if a
# pinned basic-cli release with its content hash is preferred, swap the URL.

app [main] { pf: platform "https://github.com/roc-lang/basic-cli/releases/latest/download/basic-cli.roc" }
import pf.Stdin
import pf.Stdout
main =
    line = Stdin.line!
    Stdout.line! (calc line)
calc = \line ->
    when (line |> Str.trim |> Str.split " " |> List.dropIf Str.is_empty) is
        [sa, op, sb] -> calc3 (parse_num sa) (parse_op op) (parse_num sb)
        _ -> "ERR"
calc3 : { ok : Bool, v : F64 }, { ok : Bool, c : U8 }, { ok : Bool, v : F64 } -> Str
calc3 = \pa, po, pb ->
    r = apply_op pa.v po.c pb.v
    if pa.ok && po.ok && pb.ok && r.ok && (r.v - r.v) == 0.0 then Num.to_str r.v else "ERR"
parse_op : Str -> { ok : Bool, c : U8 }
parse_op = \s ->
    c = when List.first (Str.to_utf8 s) is
        Ok c -> c
        Err _ -> 0
    { ok: List.len (Str.to_utf8 s) == 1 && (c == '+' || c == '-' || c == '*' || c == '/' || c == '^'), c: c }
apply_op : F64, U8, F64 -> { ok : Bool, v : F64 }
apply_op = \a, op, b ->
    if op == '+' then { ok: Bool.true, v: a + b }
    else if op == '-' then { ok: Bool.true, v: a - b }
    else if op == '*' then { ok: Bool.true, v: a * b }
    else if op == '/' then if b == 0.0 then { ok: Bool.false, v: 0.0 } else { ok: Bool.true, v: a / b }
    else if op == '^' then if a < 0.0 && Num.rem b 1.0 != 0.0 then { ok: Bool.false, v: 0.0 } else { ok: Bool.true, v: Num.pow a b }
    else { ok: Bool.false, v: 0.0 }
parse_num : Str -> { ok : Bool, v : F64 }
parse_num = \s ->
    step = \st, c ->
        if Bool.not st.ok then st
        else if c >= '0' && c <= '9' then
            if st.dots == 0 then { st & pos: st.pos + 1, v: st.v * 10.0 + Num.to_f64 (c - '0'), digits: st.digits + 1 }
            else { st & pos: st.pos + 1, v: st.v + Num.to_f64 (c - '0') * st.scale / 10.0, scale: st.scale / 10.0, digits: st.digits + 1 }
        else if c == '.' then { st & pos: st.pos + 1, dots: st.dots + 1, ok: st.dots == 0 }
        else if (c == '-' || c == '+') && st.pos == 0 then { st & pos: 1, neg: c == '-' }
        else { st & ok: Bool.false }
    st = List.walk (Str.to_utf8 s) { pos: 0, neg: Bool.false, v: 0.0, scale: 1.0, digits: 0, dots: 0, ok: Bool.true } step
    if st.ok && st.digits > 0 then { ok: Bool.true, v: if st.neg then 0.0 - st.v else st.v } else { ok: Bool.false, v: 0.0 }
