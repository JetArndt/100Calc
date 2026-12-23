set -l parts (head -n 1 | string match -ra '\S+')
set -l count (count $parts)
if test $count -ne 3
    echo ERR
    exit 0
end
set -l a (string replace -r '^\+' '' -- $parts[1])
set -l op $parts[2]
set -l b (string replace -r '^\+' '' -- $parts[3])
set -l number '^[+-]?([0-9]+\.?[0-9]*|\.[0-9]+)$'
if not string match -qr $number -- $a
    echo ERR
    exit 0
end
if not string match -qr $number -- $b
    echo ERR
    exit 0
end
if not contains -- $op + - '*' / '^'
    echo ERR
    exit 0
end
if test "$op" = '^'
    if test (math "0 > $a && $b != floor($b)") -eq 1
        echo ERR
        exit 0
    end
end
set -l expr "($a) $op ($b)"
set -l result (math -s0 $expr 2>/dev/null)
set -l code $status
if test $code -ne 0
    echo ERR
    exit 0
end
if test -z "$result"; or contains -- $result nan -nan inf -inf infinity -infinity
    echo ERR
    exit 0
end
echo $result
