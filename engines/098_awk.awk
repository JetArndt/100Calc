# 100Calc — Awk arithmetic engine.
# Portable POSIX awk (runs unchanged under gawk and BusyBox awk).
# Reads one line "a op b" from stdin and prints the result or ERR.

function isnum(s) {
    return s ~ /^[+-]?([0-9]+\.?[0-9]*|\.[0-9]+)$/
}

function finite(x) {
    # False for NaN (x != x) and for +/-inf (inf - inf is NaN).
    return x == x && x - x == 0
}

function calc(a, op, b) {
    if (op == "+") return a + b
    if (op == "-") return a - b
    if (op == "*") return a * b
    if (op == "/") return b == 0 ? "ERR" : a / b
    if (op == "^") {
        if (a == 0 && b < 0) return "ERR"
        if (a < 0 && b != int(b)) return "ERR"
        return a ^ b
    }
    return "ERR"
}

{
    if (NF != 3) {
        print "ERR"
        next
    }
    if (!isnum($1) || !isnum($3)) {
        print "ERR"
        next
    }
    a = $1 + 0
    b = $3 + 0
    if (!finite(a) || !finite(b)) {
        print "ERR"
        next
    }
    r = calc(a, $2, b)
    if (r == "ERR" || !finite(r + 0)) {
        print "ERR"
    } else {
        printf "%.15g\n", r + 0
    }
}
