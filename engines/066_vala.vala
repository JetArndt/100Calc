// 100Calc — Vala arithmetic engine.
// Reads one line "a op b" from stdin and prints the result or ERR.

bool finite (double x) {
    return x == x && x.abs() <= double.MAX;
}

double parse_number (string text, out bool ok) {
    if (text.length == 0) { ok = false; return 0.0; }
    bool digits = false, dot = false;
    int start = (text[0] == '+' || text[0] == '-') ? 1 : 0;
    for (int i = start; i < text.length; i++) {
        char c = text[i];
        if (c >= '0' && c <= '9') digits = true;
        else if (c == '.' && !dot) dot = true;
        else { ok = false; return 0.0; }
    }
    ok = digits;
    double value = double.parse (text);
    if (!finite (value)) ok = false;
    return value;
}

double apply (double a, string op, double b) {
    if (op == "+") return a + b;
    if (op == "-") return a - b;
    if (op == "*") return a * b;
    if (op == "/") return b == 0.0 ? double.NAN : a / b;
    if (op != "^") return double.NAN;
    if ((a == 0.0 && b < 0.0) || (a < 0.0 && b != Math.floor (b))) return double.NAN;
    double value = Math.pow (a, b);
    return finite (value) ? value : double.NAN;
}

int main (string[] args) {
    string line = stdin.read_line () ?? "";
    string[] parts = line.strip ().split (" ");
    if (parts.length != 3) { stdout.printf ("ERR\n"); return 0; }
    bool ok_a, ok_b;
    double a = parse_number (parts[0], out ok_a);
    double b = parse_number (parts[2], out ok_b);
    double result = (ok_a && ok_b) ? apply (a, parts[1], b) : double.NAN;
    if (result == result && result.abs() <= double.MAX) stdout.printf ("%.15g\n", result);
    else stdout.printf ("ERR\n");
    return 0;
}
