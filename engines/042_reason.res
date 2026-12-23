// 100Calc ReScript library cell: pure parsing and evaluation.
// calc("15 / 4") == "3.75", calc("7 / 0") == "ERR".

let numberPattern = /^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$/

let parseNumber = (text: string): option<float> =>
  switch String.match(text, numberPattern) {
  | None => None
  | Some(_) =>
    switch Float.fromString(text) {
    | Some(value) if Float.isFinite(value) => Some(value)
    | _ => None
    }
  }

let tokenize = (line: string): option<(string, string, string)> =>
  switch String.splitByRegExp(String.trim(line), /[ \t]+/) {
  | [Some(sa), Some(op), Some(sb)] => Some((sa, op, sb))
  | _ => None
  }

let finite = (value: float): option<float> =>
  if Float.isFinite(value) { Some(value) } else { None }

let apply = (a: float, op: string, b: float): option<float> =>
  switch op {
  | "+" => finite(a + b)
  | "-" => finite(a - b)
  | "*" => finite(a * b)
  | "/" => if b == 0.0 { None } else { finite(a / b) }
  | "^" => if a < 0.0 && Float.mod(b, 1.0) != 0.0 { None } else { finite(a ** b) }
  | _ => None
  }

let evaluate = (line: string): option<float> =>
  switch tokenize(line) {
  | Some((sa, op, sb)) =>
    switch (parseNumber(sa), parseNumber(sb)) {
    | (Some(a), Some(b)) => apply(a, op, b)
    | _ => None
    }
  | None => None
  }

let calc = (line: string): string =>
  switch evaluate(line) {
  | Some(value) => Float.toString(value)
  | None => "ERR"
  }
