def number = ~/^[+-]?(\d+\.?\d*|\.\d+)$/

def parseNumber = { String text ->
    if (!(text ==~ number)) {
        return null
    }
    double value = Double.parseDouble(text)
    return Double.isFinite(value) ? value : null
}

def applyOp = { double a, String op, double b ->
    double value
    switch (op) {
        case '+': value = a + b; break
        case '-': value = a - b; break
        case '*': value = a * b; break
        case '/':
            if (b == 0.0d) return null
            value = a / b
            break
        case '^':
            if (a < 0.0d && b != Math.rint(b)) return null
            value = Math.pow(a, b)
            break
        default: return null
    }
    return Double.isFinite(value) ? value : null
}

def line = System.in.newReader().readLine() ?: ''
def parts = line.trim().split(/\s+/)
if (parts.length != 3) {
    println 'ERR'
    return
}
def a = parseNumber(parts[0])
def b = parseNumber(parts[2])
if (a == null || b == null) {
    println 'ERR'
    return
}
def result = applyOp(a, parts[1], b)
println(result == null ? 'ERR' : result)
