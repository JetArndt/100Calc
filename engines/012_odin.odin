package main

import "core:fmt"
import "core:math"
import "core:os"
import "core:strconv"
import "core:strings"

parse_number :: proc(text: string) -> (f64, bool) {
	body := strings.trim_left(text, "+-")
	if len(body) == 0 || strings.count(body, ".") > 1 { return 0, false }
	for c in body {
		if c != '.' && (c < '0' || c > '9') { return 0, false }
	}
	value, ok := strconv.parse_f64(text)
	return value, ok && !math.is_nan(value) && !math.is_inf(value)
}

calculate :: proc(a: f64, op: string, b: f64) -> (f64, bool) {
	value: f64
	switch op {
	case "+": value = a + b
	case "-": value = a - b
	case "*": value = a * b
	case "/": if b == 0 { return 0, false } else { value = a / b }
	case "^": if a < 0 && math.floor(b) != b { return 0, false } else { value = math.pow(a, b) }
	case: return 0, false
	}
	if math.is_nan(value) || math.is_inf(value) { return 0, false }
	return value, true
}

main :: proc() {
	data, _ := os.read_entire_file_from_file(os.stdin, context.allocator)
	parts := strings.fields(string(data))
	if len(parts) != 3 {
		fmt.println("ERR")
		return
	}
	a, ok_a := parse_number(parts[0])
	b, ok_b := parse_number(parts[2])
	value, ok := calculate(a, parts[1], b)
	if ok_a && ok_b && ok { fmt.println(value) } else { fmt.println("ERR") }
}
