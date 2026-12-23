// Library cell: parse "a op b", apply the operator, guard non-finite results.
// Entry points: evaluate(line), calc(a, op, b), parse_number(text).

import gleam/float
import gleam/list
import gleam/string

fn choose(c: Bool, yes: a, no: a) -> a { case c { True -> yes False -> no } }

fn guard(value: Float) -> Result(Float, String) { choose(value == value && (value -. value) == 0.0, Ok(value), Error("non-finite result")) }

pub fn evaluate(line: String) -> Result(Float, String) {
  let tokens = line |> string.replace("\t", " ") |> string.trim |> string.split(" ") |> list.filter(fn(t) { t != "" })
  case tokens {
    [sa, op, sb] ->
      case parse_number(sa), parse_number(sb) {
        Ok(a), Ok(b) -> calc(a, op, b)
        _, _ -> Error("invalid number")
      }
    _ -> Error("invalid input")
  }
}

pub fn parse_number(text: String) -> Result(Float, String) {
  let sign = choose(string.starts_with(text, "-"), "-", "")
  let body = choose(string.starts_with(text, "-") || string.starts_with(text, "+"), string.drop_start(text, 1), text)
  let valid = list.all(string.to_graphemes(body), fn(c) { c == "." || string.contains("0123456789", c) }) && list.any(string.to_graphemes(body), fn(c) { string.contains("0123456789", c) })
  let clean = sign <> choose(string.contains(body, "."), choose(string.starts_with(body, "."), "0", "") <> body <> choose(string.ends_with(body, "."), "0", ""), body <> ".0")
  let parsed = choose(valid, float.parse(clean), Error(Nil))
  case parsed {
    Ok(value) -> guard(value)
    Error(_) -> Error("invalid number")
  }
}

pub fn calc(a: Float, op: String, b: Float) -> Result(Float, String) {
  case op {
    "+" -> guard(a +. b)
    "-" -> guard(a -. b)
    "*" -> guard(a *. b)
    "/" -> case b == 0.0 { True -> Error("division by zero") False -> guard(a /. b) }
    "^" -> case float.power(a, b) {
      Ok(value) -> guard(value)
      Error(_) -> Error("non-real power")
    }
    _ -> Error("unknown operator")
  }
}
