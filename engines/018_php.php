<?php

function parse_number(string $text): ?float {
    if (!preg_match('/^[+-]?(\d+\.?\d*|\.\d+)$/', $text)) {
        return null;
    }
    $value = (float)$text;
    return is_finite($value) ? $value : null;
}

function apply_op(float $a, string $op, float $b): ?float {
    try {
        $value = match ($op) {
            '+' => $a + $b,
            '-' => $a - $b,
            '*' => $a * $b,
            '/' => $b == 0.0 ? throw new DivisionByZeroError() : $a / $b,
            '^' => ($a < 0.0 && floor($b) != $b) ? throw new ArithmeticError() : $a ** $b,
            default => throw new InvalidArgumentException(),
        };
    } catch (Throwable $e) {
        return null;
    }
    return is_finite($value) ? $value : null;
}

$line = fgets(STDIN);
$parts = preg_split('/\s+/', trim((string)$line));
if ($parts === false || count($parts) !== 3) {
    echo "ERR\n";
    exit(0);
}

[$a, $b] = [parse_number($parts[0]), parse_number($parts[2])];
if ($a === null || $b === null) {
    echo "ERR\n";
    exit(0);
}

$result = apply_op($a, $parts[1], $b);
if ($result === null) {
    echo "ERR\n";
} else {
    echo $result . "\n";
}
