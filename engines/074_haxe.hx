// 100Calc — Haxe library cell.
// class Calc exposes compute("a op b") -> numeric text or "ERR".

class Calc {
    static final NUMBER = ~/^[+-]?([0-9]+\.?[0-9]*|\.[0-9]+)$/;
    static final SPACES = ~/[ \t]+/;

    static function parse(text:String):Null<Float> {
        if (!NUMBER.match(text)) return null;
        var value = Std.parseFloat(text);
        if (Math.isNaN(value) || !Math.isFinite(value)) return null;
        return value;
    }

    static function apply(a:Float, op:String, b:Float):Null<Float> {
        if (op == "+") return a + b;
        if (op == "-") return a - b;
        if (op == "*") return a * b;
        if (op == "/") {
            if (b == 0) return null;
            return a / b;
        }
        if (op == "^") {
            if (a == 0 && b < 0) return null;
            if (a < 0 && b != Math.floor(b)) return null;
            var value = Math.pow(a, b);
            return Math.isFinite(value) ? value : null;
        }
        return null;
    }

    public static function compute(line:String):String {
        if (line == null) return "ERR";
        var parts = SPACES.split(StringTools.trim(line));
        if (parts.length != 3) {
            return "ERR";
        }
        var a = parse(parts[0]);
        var b = parse(parts[2]);
        if (a == null || b == null) return "ERR";
        var op = parts[1];
        var result = apply(a, op, b);
        if (result == null || !Math.isFinite(result)) return "ERR";
        return Std.string(result);
    }
}
