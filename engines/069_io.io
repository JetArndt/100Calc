// 100Calc — Io arithmetic engine.
// Reads one line "a op b" from stdin and prints the result or ERR.

parse := method(text,
    if(text size == 0, return(nil))
    c := text at(0)
    start := if(c == 43 or c == 45, 1, 0)
    digits := 0
    dots := 0
    k := start
    while(k < text size,
        c = text at(k)
        if(c == 46, dots = dots + 1, if(c >= 48 and c <= 57, digits = digits + 1, return(nil)))
        if(dots > 1, return(nil))
        k = k + 1
    )
    if(digits == 0, return(nil))
    value := text asNumber
    if(value != value or value abs > 1.0e308, return(nil))
    value
)

apply := method(a, op, b,
    if(op == "+", return(a + b))
    if(op == "-", return(a - b))
    if(op == "*", return(a * b))
    if((op == "/") and (b != 0), return(a / b))
    if((op == "^") and ((a > 0) or ((a == 0) and (b > 0)) or ((a < 0) and (b == (b floor)))),
        r := a pow(b)
        if(r != r or r abs > 1.0e308, return(nil))
        return(r)
    )
    nil
)

main := method(
    line := File standardInput readLine
    if(line == nil, line = "")
    tokens := line split(" ")
    a := if(tokens size == 3, parse(tokens at(0)), nil)
    b := if(tokens size == 3, parse(tokens at(2)), nil)
    r := if(a != nil and b != nil, apply(a, tokens at(1), b), nil)
    if(r == nil, writeln("ERR"), writeln(r))
)

main
