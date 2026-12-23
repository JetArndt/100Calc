// 100Calc — P# library cell: a Calc request/response state machine.
// P# has no stdin/stdout and no string lexer, so eInput carries the operator
// token plus the two operands already lexed to float. Calc validates the
// operator and domain, then answers with the formatted result or "ERR".
// Power handles integer and half-integer exponents (integer loop + Newton sqrt).

type tReq = (client: machine, a: float, op: string, b: float);
event eInput: tReq;
event eResult: string;

fun Power(base: float, exponent: float): float {
    var result: float;
    var n: float;
    var g: float;
    var i: int;
    result = 1.0;
    n = exponent;
    if (n < 0.0) { n = 0.0 - n; }
    g = base;
    i = 0;
    while (i < 60) {
        if (g != 0.0) { g = 0.5 * (g + base / g); }
        i = i + 1;
    }
    while (n >= 1.0) { result = result * base; n = n - 1.0; }
    if (n == 0.5) { result = result * g; }
    if (exponent < 0.0) { return 1.0 / result; }
    return result;
}

fun Apply(a: float, op: string, b: float): string {
    var r: float;
    if (op == "+") { r = a + b; }
    else if (op == "-") { r = a - b; }
    else if (op == "*") { r = a * b; }
    else if (op == "/" && b != 0.0) { r = a / b; }
    else if (op == "^" && (b * 2.0) % 1.0 == 0.0 && !(a == 0.0 && b < 0.0) && !(a < 0.0 && b % 1.0 != 0.0)) {
        r = Power(a, b);
    }
    else { return "ERR"; }
    if (r - r != 0.0) { return "ERR"; }
    return format("{0}", r);
}

machine Calc {
    start state Idle {
        on eInput do (req: tReq) { send req.client, eResult, Apply(req.a, req.op, req.b); }
    }
}
