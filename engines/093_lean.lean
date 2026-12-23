-- 093_lean.lean — Lean 4 arithmetic cell for 100Calc.
-- Run: lean --run 093_lean.lean   (reads "a op b" from stdin, prints the result or ERR)
-- Uses only the Lean 4 core library (Init); no Mathlib, no Std, no dependencies.
-- Note: the entry function is called `calculate` because `calc` is a Lean keyword.

-- Digit value of an ASCII digit ('0' .. '9').
def digitVal (c : Char) : Float :=
  if c == '0' then 0.0 else if c == '1' then 1.0 else if c == '2' then 2.0 else if c == '3' then 3.0 else if c == '4' then 4.0 else if c == '5' then 5.0 else if c == '6' then 6.0 else if c == '7' then 7.0 else if c == '8' then 8.0 else 9.0

-- Scan a number body: optional dot, digits only, at least one digit.
-- mantissa m and scale 10^fractionalDigits are accumulated in Float.
def parseBody (neg dot ok : Bool) (m scale : Float) : List Char → Option Float
  | [] => if ok then some ((if neg then -1.0 else 1.0) * (m / scale)) else none
  | c :: cs => if c == '.' then (if dot then none else parseBody neg true ok m scale cs) else if c.isDigit then parseBody neg dot true (m * 10.0 + digitVal c) (if dot then scale * 10.0 else scale) cs else none

-- Optional leading + or -, then the validated body.
def parseNumber (s : String) : Option Float :=
  let cs := s.toList
  let neg := cs.head? == some '-'
  parseBody neg false false 0.0 1.0 (cs.drop (if cs.head? == some '+' || neg then 1 else 0))

-- Keep only finite values (rejects NaN and +/-infinity).
def finite (x : Float) : Option Float :=
  if Float.isFinite x then some x else none

-- a op b with domain guards: /0, negative base with fractional exponent, overflow.
def apply (op : String) (a b : Float) : Option Float :=
  if op == "+" then finite (a + b) else if op == "-" then finite (a - b) else if op == "*" then finite (a * b) else if op == "/" then (if b == 0.0 then none else finite (a / b)) else if op == "^" then (if a < 0.0 && b != Float.floor b then none else finite (Float.pow a b)) else none

-- Split a character list on whitespace into at most three tokens; any further
-- non-space input makes the result list non-empty in `r3` and calculate rejects it.
def splitTokens (cs : List Char) : List String :=
  let (a, r1) := (cs.dropWhile Char.isWhitespace).span (fun c => !c.isWhitespace)
  let (op, r2) := (r1.dropWhile Char.isWhitespace).span (fun c => !c.isWhitespace)
  let (b, r3) := (r2.dropWhile Char.isWhitespace).span (fun c => !c.isWhitespace)
  if (r3.dropWhile Char.isWhitespace).isEmpty then [String.mk a, String.mk op, String.mk b] else []

-- Bring |x| into [1, 10) by powers of ten (fuel 400 covers all finite doubles).
def normalize : Nat → Float → Int → Float × Int
  | 0, m, e => (m, e)
  | n + 1, m, e => if m >= 10.0 then normalize n (m / 10.0) (e + 1) else if m < 1.0 then normalize n (m * 10.0) (e - 1) else (m, e)

-- Turn a Float in [0, 9] (a floor value) into a decimal digit character.
def digitChar (d : Float) : Char :=
  if d == 0.0 then '0' else if d == 1.0 then '1' else if d == 2.0 then '2' else if d == 3.0 then '3' else if d == 4.0 then '4' else if d == 5.0 then '5' else if d == 6.0 then '6' else if d == 7.0 then '7' else if d == 8.0 then '8' else '9'

-- 15 significant decimal digits of a normalized mantissa m.
def sciDigits : Nat → Float → List Char
  | 0, _ => []
  | n + 1, m => let d := Float.floor m; digitChar d :: sciDigits n ((m - d) * 10.0)

-- Format a finite Float as d.dddddddddddddde±e with 15 significant digits.
-- (Core Float.toString only prints 6 fractional digits, which loses precision.)
def formatFloat (x : Float) : String :=
  if x == 0.0 then "0" else
    let (m, e) := normalize 400 (if x < 0.0 then -x else x) 0
    match sciDigits 15 m with
    | d :: rest => String.mk ((if x < 0.0 then ['-'] else []) ++ (d :: '.' :: rest) ++ ('e' :: (toString e).toList))
    | [] => "0"

-- Public entry point for "a op b": Option monad plumbing, then formatFloat.
def calculate (line : String) : String :=
  match splitTokens line.toList with
  | [a, op, b] => (parseNumber a >>= fun x => parseNumber b >>= fun y => (formatFloat <$> apply op x y)).getD "ERR"
  | _ => "ERR"

def main : IO Unit := do
  let stdin ← IO.getStdin
  let line ← stdin.getLine
  IO.println (calculate line)
