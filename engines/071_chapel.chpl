// 100Calc — Chapel arithmetic engine.
// Reads one line "a op b" from stdin and prints the result or ERR.

use IO;

proc isNumber(s: string): bool {
  if s.size == 0 { return false; }
  var i = 0, digits = 0, dots = 0;
  if s[0] == "+" || s[0] == "-" then i = 1;
  for k in i..<s.size {
    const c = s[k];
    if c >= "0" && c <= "9" then digits += 1;
    else if c == "." then dots += 1;
    else return false;
  }
  return digits > 0 && dots <= 1;
}

proc main() {
  try {
    const parts = readLine().split();
    if parts.size != 3 || !isNumber(parts[0]) || !isNumber(parts[2]) { writeln("ERR"); return; }
    const a = parts[0]: real;
    const b = parts[2]: real;
    var r: real;
    select parts[1] {
      when "+" do r = a + b;
      when "-" do r = a - b;
      when "*" do r = a * b;
      when "/" {
        if b == 0.0 { writeln("ERR"); return; }
        r = a / b;
      }
      when "^" {
        if (a == 0.0 && b < 0.0) || (a < 0.0 && b != floor(b)) { writeln("ERR"); return; }
        r = a ** b;
      }
      otherwise { writeln("ERR"); return; }
    }
    if isFinite(r) then writeln(r);
    else writeln("ERR");
  } catch {
    writeln("ERR");
  }
}
