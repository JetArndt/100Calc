import std.algorithm : count;
import std.conv;
import std.math;
import std.stdio;
import std.string;

bool parseNumber(string text, out double value) {
    auto body = text.stripLeft("+-");
    if (body.length == 0 || body.count('.') > 1) return false;
    foreach (ch; body)
        if (ch != '.' && (ch < '0' || ch > '9')) return false;
    try {
        value = text.to!double;
    } catch (ConvException) {
        return false;
    }
    return isFinite(value);
}

bool calculate(double a, string op, double b, out double value) {
    if (op == "+") value = a + b;
    else if (op == "-") value = a - b;
    else if (op == "*") value = a * b;
    else if (op == "/" && b != 0) value = a / b;
    else if (op == "^" && (a >= 0 || floor(b) == b)) value = pow(a, b);
    else return false;
    return isFinite(value);
}

void main() {
    string line;
    if (!readln(line)) {
        writeln("ERR");
        return;
    }
    auto parts = line.split();
    double a, b, result;
    if (parts.length != 3 || !parseNumber(parts[0], a) || !parseNumber(parts[2], b) || !calculate(a, parts[1], b, result)) {
        writeln("ERR");
        return;
    }
    writeln(result);
}
