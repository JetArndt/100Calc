using System;
using System.Globalization;
using System.Text.RegularExpressions;

class Calc {
    static readonly Regex Number = new Regex(@"^[+-]?(\d+\.?\d*|\.\d+)$");

    static double Parse(string text) {
        double value;
        if (!Number.IsMatch(text) || !double.TryParse(text, NumberStyles.Float, CultureInfo.InvariantCulture, out value)) {
            return double.NaN;
        }
        if (double.IsNaN(value) || double.IsInfinity(value)) return double.NaN;
        return value;
    }

    static double Apply(double a, string op, double b) {
        switch (op) {
            case "+": return a + b;
            case "-": return a - b;
            case "*": return a * b;
            case "/":
                return b == 0 ? double.NaN : a / b;
            case "^": return (a < 0 && Math.Floor(b) != b) ? double.NaN : Math.Pow(a, b);
            default: return double.NaN;
        }
    }

    static void Main() {
        string line = Console.ReadLine();
        if (line == null) {
            Console.WriteLine("ERR");
            return;
        }
        string[] parts = Regex.Split(line.Trim(), @"\s+");
        if (parts.Length != 3) {
            Console.WriteLine("ERR");
            return;
        }
        double result = Apply(Parse(parts[0]), parts[1], Parse(parts[2]));
        if (double.IsNaN(result) || double.IsInfinity(result)) Console.WriteLine("ERR");
        else Console.WriteLine(result.ToString(CultureInfo.InvariantCulture));
    }
}
