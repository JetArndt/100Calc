package main

import "fmt"
import "math"
import "regexp"
import "strconv"

var numberPattern = regexp.MustCompile(`^[+-]?(\d+\.?\d*|\.\d+)$`)

func number(text string) float64 {
	value, err := strconv.ParseFloat(text, 64)
	if err != nil || !numberPattern.MatchString(text) {
		return math.NaN()
	}
	return value
}

func calc(a float64, op string, b float64) float64 {
	switch {
	case op == "+":
		return a + b
	case op == "-":
		return a - b
	case op == "*":
		return a * b
	case op == "/" && b != 0:
		return a / b
	case op == "^" && !math.IsNaN(a) && !math.IsNaN(b) && (a >= 0 || math.Trunc(b) == b):
		return math.Pow(a, b)
	}
	return math.NaN()
}

func main() {
	var lhs, op, rhs string
	if _, err := fmt.Scanln(&lhs, &op, &rhs); err != nil {
		fmt.Println("ERR")
		return
	}
	if value := calc(number(lhs), op, number(rhs)); math.IsNaN(value) || math.IsInf(value, 0) {
		fmt.Println("ERR")
	} else {
		fmt.Println(value)
	}
}
