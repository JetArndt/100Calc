REBOL []
; 100Calc cell 63 -- Rebol 3  (run: rebol 063_rebol.reb or r3 063_rebol.reb)
; Reads one line "<number> <op> <number>" from stdin and prints the result
; or ERR.  parse splits the line on whitespace (ws = space or tab); valid-num?
; checks the decimal syntax (optional sign, digits, at most one dot, at least
; one digit); to-num normalises ".5", "5." and "-.5" and converts with
; to float!; finite? is x - x = 0 (false for NaN and infinity); attempt and
; switch guard division by zero and negative bases with non-integer exponents.
; form renders the resulting float.

ws: charset " ^-"
valid-num?: func [s /local body digits dots c] [
    if empty? s [return false]
    body: s if find "+-" body/1 [body: next body] if empty? body [return false]
    digits: 0 dots: 0
    foreach c body [
        either find "0123456789" c [digits: digits + 1] [either c = #"." [dots: dots + 1] [return false]]
    ]
    all [digits > 0 dots <= 1]
]
to-num: func [s /local t] [
    t: s
    if t/1 = #"+" [t: next t]
    either t/1 = #"." [t: rejoin ["0" t]] [if all [t/1 = #"-" 2 <= length? t t/2 = #"."] [t: rejoin ["-0" next t]]]
    if t/(length? t) = #"." [t: rejoin [t "0"]]
    to float! t
]
finite?: func [x] [x - x = 0.0]
calc: func [line /local toks t op a b r] [
    toks: copy []
    parse line [any [some ws | copy t to [ws | end] (append toks t)]]
    if 3 <> length? toks [return "ERR"]
    if not all [valid-num? toks/1 valid-num? toks/3 1 = length? toks/2] [return "ERR"]
    op: toks/2/1
    if not find "+-*/^" op [return "ERR"]
    a: attempt [to-num toks/1]
    b: attempt [to-num toks/3]
    if any [none? a none? b] [return "ERR"]
    if not all [finite? a finite? b] [return "ERR"]
    if all [op = #"/" b = 0.0] [return "ERR"]
    if all [op = #"^" a < 0.0 b <> round/to b 1.0] [return "ERR"]
    r: attempt [switch op [
        #"+" [a + b] #"-" [a - b] #"*" [a * b]
        #"/" [a / b] #"^" [a ** b]
    ]]
    if none? r [return "ERR"] if not finite? r [return "ERR"]
    form r
]
print calc trim any [input ""]
