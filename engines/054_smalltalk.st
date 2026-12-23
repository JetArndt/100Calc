| tokens parse apply a b r out |
parse := [ :text | | n valid neg digits dots value scale c | n := text size. valid := true. neg := false. digits := 0. dots := 0. value := 0. scale := 1.
    1 to: n do: [ :i |
        c := text at: i.
        c isDigit ifTrue: [ digits := digits + 1. value := value * 10 + c digitValue. (dots > 0) ifTrue: [ scale := scale * 10 ] ].
        c = $. ifTrue: [ dots := dots + 1 ].
        (c = $+ or: [ c = $- ]) ifTrue: [ i = 1 ifTrue: [ neg := c = $- ] ifFalse: [ valid := false ] ].
        ((c isDigit) or: [ (c = $.) or: [ ((c = $+) or: [ c = $- ]) and: [ i = 1 ] ] ]) ifFalse: [ valid := false ]
    ].
    (digits = 0 or: [ dots > 1 ]) ifTrue: [ valid := false ].
    valid
        ifTrue: [
            value := (value asFloat / scale asFloat) * (neg ifTrue: [ -1.0 ] ifFalse: [ 1.0 ]).
            value isFinite ifFalse: [ value := nil ]
        ]
        ifFalse: [ value := nil ].
    value
].
apply := [ :x :o :y | | res | res := nil.
    o = '+' ifTrue: [ res := x + y ].
    o = '-' ifTrue: [ res := x - y ].
    o = '*' ifTrue: [ res := x * y ].
    o = '/' ifTrue: [ y = 0 ifFalse: [ res := x / y ] ].
    o = '^' ifTrue: [
        ((x < 0) and: [ y truncated ~= y ]) ifTrue: [ res := nil ] ifFalse: [
            (x = 0 and: [ y < 0 ]) ifTrue: [ res := nil ] ifFalse: [ res := x raisedTo: y ]
        ]
    ].
    res isNil ifFalse: [ res isFinite ifFalse: [ res := nil ] ].
    res
].
tokens := stdin nextLine substrings.
r := nil.
tokens size = 3 ifTrue: [
    a := parse value: (tokens at: 1).
    b := parse value: (tokens at: 3).
    (a notNil and: [ b notNil ]) ifTrue: [ r := apply value: a value: (tokens at: 2) value: b ]
].
out := r isNil ifTrue: [ 'ERR' ] ifFalse: [ r printString ].
Transcript showCr: out
