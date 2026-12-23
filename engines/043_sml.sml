(* 100Calc Standard ML library cell.
   Pure functions: tokenize "a op b", evaluate it, and format the result. *)

fun parseNumber text =
  let
    val start = if size text > 0 andalso (String.sub (text, 0) = #"+" orelse String.sub (text, 0) = #"-") then 1 else 0
    val neg = size text > 0 andalso String.sub (text, 0) = #"-"
    val body = String.extract (text, start, NONE)
    val (v, s, d, p) =
      List.foldl (fn (c, (v, s, d, p)) =>
        if c >= #"0" andalso c <= #"9" then (v * 10.0 + real (ord c - ord #"0"), s * 10.0, d + 1, p)
        else if c = #"." then (v, s, d, p + 1)
        else (v, s, d, 1000))
        (0.0, 1.0, 0, 0) (String.explode body)
  in
    if d = 0 orelse p > 1 then NONE
    else if Real.isFinite (v / s) then SOME (if neg then ~(v / s) else v / s) else NONE
  end

fun apply (a, op, b) =
  let
    val raw = case op of "+" => SOME (a + b)
      | "-" => SOME (a - b)
      | "*" => SOME (a * b)
      | "/" => if b = 0.0 then NONE else SOME (a / b)
      | "^" => if a < 0.0 andalso Real.realFloor b <> b then NONE
               else SOME (Math.pow (a, b))
      | _ => NONE
  in
    case raw of
        SOME v => if Real.isFinite v then SOME v else NONE
      | NONE => NONE
  end

fun evaluate line =
  case String.tokens Char.isSpace line of
      [sa, op, sb] =>
        (case (parseNumber sa, parseNumber sb) of
            (SOME a, SOME b) => apply (a, op, b)
          | _ => NONE)
    | _ => NONE

fun calc line =
  case evaluate line of
      SOME v => Real.toString v
    | NONE => "ERR"
