#!/usr/bin/env bash
NUMBER='^[+-]?([0-9]+\.?[0-9]*|\.[0-9]+)$'

read -r a op b extra || true
if [ -z "$a" ] || [ -z "$op" ] || [ -z "$b" ]; then
    echo ERR
    exit 0
fi
if [ -n "$extra" ]; then
    echo ERR
    exit 0
fi
if ! [[ $a =~ $NUMBER ]]; then
    echo ERR
    exit 0
fi
if ! [[ $b =~ $NUMBER ]]; then
    echo ERR
    exit 0
fi

result=$(awk -v a="$a" -v o="$op" -v b="$b" '
BEGIN {
    limit = 1.7976931348623157e308
    if (a + 0 > limit || a + 0 < -limit) { print "ERR"; exit }
    if (b + 0 > limit || b + 0 < -limit) { print "ERR"; exit }
    if (o == "+") r = a + b
    else if (o == "-") r = a - b
    else if (o == "*") r = a * b
    else if (o == "/") {
        if (b + 0 == 0) { print "ERR"; exit }
        r = a / b
    } else if (o == "^") {
        if (a + 0 < 0 && b + 0 != int(b + 0)) { print "ERR"; exit }
        if (a + 0 == 0 && b + 0 < 0) { print "ERR"; exit }
        r = a ^ b
    } else { print "ERR"; exit }
    if (r != r || r > limit || r < -limit) {
        print "ERR"; exit
    }
    printf "%.15g\n", r
}')
echo "$result"
