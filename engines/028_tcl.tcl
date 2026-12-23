proc parse_number {text} {
    if {![regexp {^[+-]?([0-9]+\.?[0-9]*|\.[0-9]+)$} $text]} { return "" }
    if {[catch {expr {double($text)}} value] || $value != $value || abs($value) > 1.7976931348623157e308} { return "" }
    return $value
}

proc apply_op {a op b} {
    switch -- $op {
        "+" { set value [expr {$a + $b}] }
        "-" { set value [expr {$a - $b}] }
        "*" { set value [expr {$a * $b}] }
        "/" { if {$b == 0.0} { return "" }; set value [expr {$a / $b}] }
        "^" {
            if {$a < 0.0 && $b != floor($b)} { return "" }
            if {$a == 0.0 && $b < 0.0} { return "" }
            set value [expr {$a ** $b}]
        }
        default { return "" }
    }
    if {$value != $value || abs($value) > 1.7976931348623157e308} { return "" }
    return $value
}

set parts [regexp -all -inline {\S+} [gets stdin]]
if {[llength $parts] != 3} {
    puts "ERR"
    exit 0
}
lassign $parts x op y
set a [parse_number $x]
set b [parse_number $y]
if {$a eq "" || $b eq ""} {
    puts "ERR"; exit 0
}
if {[catch {apply_op $a $op $b} result]} {
    set result ""
}
if {$result eq ""} {
    puts "ERR"
} else {
    puts $result
}
