import math
import sys


def parse(text):
    body = text[1:] if text[:1] in "+-" else text
    if not body or body.count(".") > 1 or body == ".":
        return None
    return float(text) if all(ch.isdigit() or ch == "." for ch in body) else None


def apply(a, op, b):
    if op == "+":
        return a + b
    if op == "-":
        return a - b
    if op == "*":
        return a * b
    if op == "/":
        return None if b == 0 else a / b
    if op == "^":
        if a < 0 and not b.is_integer():
            return None
        try:
            return float(a ** b)
        except (OverflowError, ZeroDivisionError):
            return None
    return None


def main():
    parts = sys.stdin.readline().split()
    if len(parts) != 3:
        print("ERR")
        return
    a = parse(parts[0])
    b = parse(parts[2])
    if a is None or b is None:
        print("ERR")
        return
    result = apply(a, parts[1], b)
    if result is None or not math.isfinite(result):
        print("ERR")
    else:
        print(result)


main()
