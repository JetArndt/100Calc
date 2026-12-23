import 'dart:io';
import 'dart:math' as math;

final RegExp numberPattern = RegExp(r'^[+-]?(\d+\.?\d*|\.\d+)$');

double? parseNumber(String text) {
  if (!numberPattern.hasMatch(text)) return null;
  final double? value = double.tryParse(text);
  if (value == null || !value.isFinite) return null;
  return value;
}

double? applyOp(double a, String op, double b) {
  final double? value = switch (op) {
    '+' => a + b,
    '-' => a - b,
    '*' => a * b,
    '/' => b == 0 ? null : a / b,
    '^' => (a < 0 && b != b.truncateToDouble()) ? null : math.pow(a, b).toDouble(),
    _ => null,
  };
  return value != null && value.isFinite ? value : null;
}

void main() {
  final String line = (stdin.readLineSync() ?? '').trim();
  final List<String> parts = line.split(RegExp(r'\s+'));
  if (parts.length != 3) {
    print('ERR');
    return;
  }
  final double? a = parseNumber(parts[0]);
  final double? b = parseNumber(parts[2]);
  if (a == null || b == null) {
    print('ERR');
    return;
  }
  final double? result = applyOp(a, parts[1], b);
  if (result == null) {
    print('ERR');
  } else {
    print(result);
  }
}
