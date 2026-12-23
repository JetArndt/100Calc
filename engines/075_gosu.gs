// 100Calc — Gosu library cell.
// class Calc exposes compute("a op b") : String -> numeric text or "ERR".

uses java.lang.Double
uses java.lang.Math
uses java.util.regex.Pattern

class Calc {
  static var NUMBER : Pattern = Pattern.compile("^[+-]?([0-9]+\\.?[0-9]*|\\.[0-9]+)$")

  static function parse(text : String) : Double {
    if (not NUMBER.matcher(text).matches()) { return null }
    var value = Double.parseDouble(text)
    return Double.isFinite(value) ? value : null
  }

  static function apply(a : double, op : String, b : double) : Double {
    if (op == "+") { return a + b }
    if (op == "-") { return a - b }
    if (op == "*") { return a * b }
    if (op == "/") {
      if (b == 0) { return null }
      return a / b
    }
    if (op == "^") {
      if (a == 0 and b < 0) { return null }
      if (a < 0 and b != Math.floor(b)) { return null }
      var value = Math.pow(a, b)
      return Double.isFinite(value) ? value : null
    }
    return null
  }

  static function compute(line : String) : String {
    if (line == null) { return "ERR" }
    var parts = line.trim().split("\\s+")
    if (parts.length != 3) {
      return "ERR"
    }
    var a = parse(parts[0])
    var b = parse(parts[2])
    if (a == null or b == null) { return "ERR" }
    var result = apply(a, parts[1], b)
    if (result == null or not Double.isFinite(result)) { return "ERR" }
    return result.toString()
  }
}
