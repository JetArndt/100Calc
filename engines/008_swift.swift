import Foundation

func parseNumber(_ text: String) -> Double? {
    let body = text.drop(while: { $0 == "+" || $0 == "-" })
    guard !body.isEmpty, body.filter({ $0 == "." }).count <= 1,
          body.allSatisfy({ "0123456789.".contains($0) }),
          let value = Double(text), value.isFinite else {
        return nil
    }
    return value
}

func calculate(_ a: Double, _ op: String, _ b: Double) -> Double? {
    let value: Double
    switch op {
    case "+": value = a + b
    case "-": value = a - b
    case "*": value = a * b
    case "/":
        if b == 0 {
            return nil
        }
        value = a / b
    case "^":
        if a < 0 && b.rounded(.towardZero) != b {
            return nil
        }
        value = pow(a, b)
    default:
        return nil
    }
    return value.isFinite ? value : nil
}

let tokens = (readLine() ?? "").split(whereSeparator: { $0.isWhitespace })
if tokens.count == 3,
   let a = parseNumber(String(tokens[0])),
   let b = parseNumber(String(tokens[2])),
   let result = calculate(a, String(tokens[1]), b) {
    print(result)
} else {
    print("ERR")
}
