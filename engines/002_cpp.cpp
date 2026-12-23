#include <cmath>
#include <cstdlib>
#include <iostream>
#include <sstream>
#include <string>

static bool parse_number(const std::string &text, double &out) {
    std::size_t i = 0;
    int digits = 0, dots = 0;
    if (i < text.size() && (text[i] == '+' || text[i] == '-')) i++;
    for (; i < text.size(); i++) {
        if (text[i] >= '0' && text[i] <= '9') digits++;
        else if (text[i] != '.' || ++dots > 1) return false;
    }
    if (!digits) return false;
    char *end = nullptr;
    out = std::strtod(text.c_str(), &end);
    return end == text.c_str() + text.size() && std::isfinite(out);
}

static bool calculate(double a, const std::string &op, double b, double &out) {
    if (op == "+") out = a + b;
    else if (op == "-") out = a - b;
    else if (op == "*") out = a * b;
    else if (op == "/" && b != 0.0) out = a / b;
    else if (op == "^" && (a >= 0.0 || std::floor(b) == b)) out = std::pow(a, b);
    else return false;
    return std::isfinite(out);
}

int main() {
    std::string line, lhs, op, rhs, extra;
    if (!std::getline(std::cin, line)) return 0;
    std::istringstream in(line);
    double a = 0, b = 0, result = 0;
    if (!(in >> lhs >> op >> rhs) || (in >> extra) ||
        !parse_number(lhs, a) || !parse_number(rhs, b) || !calculate(a, op, b, result)) {
        std::cout << "ERR\n";
        return 0;
    }
    std::cout.precision(15);
    std::cout << result << "\n";
}
