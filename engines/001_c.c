#include <ctype.h>
#include <math.h>
#include <stdio.h>
#include <string.h>

static int parse_number(const char *text, double *out) {
    const char *p = text;
    int digits = 0, dots = 0;
    if (*p == '+' || *p == '-') p++;
    for (; *p; p++) {
        if (isdigit((unsigned char)*p)) digits++;
        else if (*p != '.' || ++dots > 1) return 0;
    }
    if (!digits) return 0;
    return sscanf(text, "%lf", out) == 1 && isfinite(*out);
}

static int calculate(double a, const char *op, double b, double *out) {
    if (strcmp(op, "+") == 0) *out = a + b;
    else if (strcmp(op, "-") == 0) *out = a - b;
    else if (strcmp(op, "*") == 0) *out = a * b;
    else if (strcmp(op, "/") == 0) {
        if (b == 0.0) return 0;
        *out = a / b;
    } else if (strcmp(op, "^") == 0) {
        if (a < 0.0 && floor(b) != b) return 0;
        *out = pow(a, b);
    } else return 0;
    return isfinite(*out);
}

int main(void) {
    char line[256], lhs[64], op[8], rhs[64], extra[8];
    double a, b, result;
    if (!fgets(line, sizeof line, stdin)) return 0;
    int n = sscanf(line, "%63s %7s %63s %7s", lhs, op, rhs, extra);
    if (n != 3 || !parse_number(lhs, &a) || !parse_number(rhs, &b) || !calculate(a, op, b, &result)) {
        puts("ERR");
        return 0;
    }
    printf("%.15g\n", result);
    return 0;
}
