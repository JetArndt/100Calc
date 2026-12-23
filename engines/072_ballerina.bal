// 100Calc — Ballerina arithmetic engine.
// Reads one line "a op b" from stdin and prints the result or ERR.

import ballerina/io;

final regexp:RegExp NUMBER = re `^[+-]?([0-9]+\.?[0-9]*|\.[0-9]+)$`;

function parseNumber(string text) returns float? {
    if !NUMBER.isFullMatch(text) { return (); }
    float|error value = float:fromString(text);
    if value is error { return (); }
    return float:isFinite(value) ? value : ();
}

function apply(float a, string op, float b) returns float? {
    if op == "+" { return a + b; }
    if op == "-" { return a - b; }
    if op == "*" { return a * b; }
    if op == "/" {
        if b == 0.0 { return (); }
        return a / b;
    }
    if op == "^" {
        if a == 0.0 && b < 0.0 {
            return ();
        }
        if a < 0.0 && b != float:floor(b) { return (); }
        float value = float:pow(a, b);
        return float:isFinite(value) ? value : ();
    }
    return ();
}

public function main() {
    regexp:RegExp spaces = re `\s+`;
    string[] parts = spaces.split(io:readln().trim());
    if parts.length() != 3 { io:println("ERR"); return; }
    float? a = parseNumber(parts[0]);
    float? b = parseNumber(parts[2]);
    if a is float && b is float {
        float? result = apply(a, parts[1], b);
        if result is float && float:isFinite(result) {
            io:println(result); return;
        }
    }
    io:println("ERR");
}
