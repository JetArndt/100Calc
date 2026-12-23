import std/[math, strutils]

proc parseNumber(text: string): float =
  var body = text
  if body.len > 0 and body[0] in {'+', '-'}: body = body[1 .. ^1]
  if body.len == 0 or body.count('.') > 1:
    return NaN
  for ch in body:
    if ch != '.' and ch notin {'0'..'9'}: return NaN
  try:
    result = parseFloat(text)
  except ValueError:
    result = NaN
  if result.classify in {fcInf, fcNegInf, fcNan}: result = NaN

proc calculate(a: float, op: string, b: float): float =
  case op
  of "+": result = a + b
  of "-": result = a - b
  of "*": result = a * b
  of "/":
    if b == 0.0:
      return NaN
    result = a / b
  of "^":
    if a < 0.0 and floor(b) != b:
      return NaN
    result = pow(a, b)
  else:
    return NaN
  if result.classify in {fcInf, fcNegInf, fcNan}: result = NaN

let parts = stdin.readLine().splitWhitespace()
if parts.len != 3:
  echo "ERR"
  quit(0)
let a = parseNumber(parts[0])
let b = parseNumber(parts[2])
let value = calculate(a, parts[1], b)
if value.classify in {fcInf, fcNegInf, fcNan}:
  echo "ERR"
else:
  echo value
