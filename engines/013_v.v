import os
import strconv
import math

fn parse_number(text string) ?f64 {
	body := text.trim_left("+-")
	if body.len == 0 || body.count(".") > 1 {
		return none
	}
	for ch in body {
		if ch != `.` && (ch < `0` || ch > `9`) { return none }
	}
	value := strconv.atof64(text) or { return none }
	if math.is_nan(value) || math.is_inf(value, 0) { return none }
	return value
}

fn calculate(a f64, op string, b f64) ?f64 {
	value := match op {
		"+" { a + b }
		"-" { a - b }
		"*" { a * b }
		"/" { if b != 0 { a / b } else { return none } }
		"^" { if a >= 0 || math.floor(b) == b { math.pow(a, b) } else { return none } }
		else { return none }
	}
	if math.is_nan(value) || math.is_inf(value, 0) { return none }
	return value
}

fn evaluate(line string) string {
	parts := line.split_whitespace()
	if parts.len != 3 { return "ERR" }
	a := parse_number(parts[0]) or { return "ERR" }
	b := parse_number(parts[2]) or { return "ERR" }
	value := calculate(a, parts[1], b) or { return "ERR" }
	if math.is_nan(value) || math.is_inf(value, 0) { return "ERR" }
	return value.str()
}

fn main() {
	line := os.get_line()
	println(evaluate(line))
}
