\ 100Calc cell 58 -- Forth (Forth 2012, gforth 0.7+)
\ Run:  gforth 058_forth.fs
\ Reads one line "<number> <op> <number>" from stdin and prints the result
\ (15 significant digits, scientific) or ERR.  No parentheses are used
\ anywhere in this file, so the whole program is plain Forth 2012 + gforth
\ locals.
\
\ buf/len/pos hold the input line and the scanner position.
\ next-token returns c-addr u of the next blank separated word (u = 0 at end).
\ >num validates and converts a decimal token: optional sign, digits, at most
\ one dot, at least one digit.  It returns r on the FP stack and a flag.
\ fail prints ERR and exits; fdiv/fpow guard division by zero and negative
\ bases with fractional exponents.  Finiteness is tested with  r - r = 0
\ which is true exactly for finite doubles (NaN and infinity fail).

create buf 512 allot variable len variable pos
: ws? bl <= ; : fail ." ERR" cr bye ;
: skip-ws
  begin pos @ len @ < while
    buf pos @ + c@ ws? if 1 pos +! else exit then
  repeat ;
: next-token
  skip-ws
  pos @ len @ >= if 0 0 exit then
  buf pos @ + pos @
  begin pos @ len @ < while
    buf pos @ + c@ ws? 0= while
      1 pos +!
  repeat then
  pos @ swap - ;
: >num {: a u | i c dots digits neg F: acc F: scale :} u 0= if 0e false exit then
  false to neg 0 to i 0 to dots 0 to digits 0e to acc 1e to scale
  a c@ [char] - = if true to neg 1 to i else a c@ [char] + = if 1 to i then then
  begin i u < while a i + c@ to c
    c [char] . = if 1 +to dots dots 1 > if 0e false exit then 0.1e to scale
    else c [char] 0 [char] 9 1+ within 0= if 0e false exit then 1 +to digits
      dots 0= if acc 10e f* c [char] 0 - s>f f+ to acc
      else acc c [char] 0 - s>f scale f* f+ to acc scale 0.1e f* to scale then then
    1 +to i
  repeat
  digits 0= if 0e false exit then
  neg if acc fnegate to acc then acc true ;
: fdiv fdup f0= if fail then f/ ;
: fpow fover f0< if fdup floor f= 0= if fail then then f** ;
: main buf 512 accept len ! next-token 0= if fail then >num 0= if fail then
  next-token dup 1 <> if fail then c@
  next-token 0= if fail then >num 0= if fail then
  next-token nip if fail then
  case
    [char] + of f+ endof [char] - of f- endof [char] * of f* endof
    [char] / of fdiv endof [char] ^ of fpow endof fail
  endcase
  fdup fdup f- f0= if fs. else fdrop fail then
  cr bye ;
main
