NB. 100Calc cell 60 -- J (J 9.x, jconsole script)
NB. Load/run:  jconsole 060_j.ijs
NB. Reads one line "<number> <op> <number>" from stdin and prints the result
NB. or ERR.
NB.
NB. numok validates the decimal syntax of a token (optional sign, digits, at
NB. most one dot, at least one digit); val normalises it, converts it with
NB. ". and applies the sign; calc splits the line on spaces, checks the
NB. three tokens, evaluates the operator with float arithmetic (guarding
NB. division by zero and negative bases with non-integer exponents) and
NB. replaces J's '_' minus sign with ASCII '-' in the formatted result.
NB. File number 3 is stdin on Unix; 1 is the keyboard and does not work in
NB. scripts.

9!:11 (15)
MAX =: 1.7976931348623157e308
numok =: 3 : 0
  s =. 1 { 'x',y,' '
  b =. (1 + s e. '+-') }. 'x',y
  (*./ b e. '0123456789.') *. (1 >: +/ '.' = b) *. +./ b e. '0123456789'
)
val =: 3 : 0
  s =. 1 { 'x',y,' '
  b =. (1 + s e. '+-') }. 'x',y
  b =. (('.' = 0 { b) # '0'), b
  b =. b , (('.' = _1 { b) # '0')
  n =. 0.0 + ". b
  n * (1 - 2 * '-' = s)
)
calc =: 3 : 0
  line =. y -. CRLF
  if. 0 = # line do. 'ERR' return. end.
  toks =. (0 < #&>) # ' ' <;._1 line
  if. 3 ~: # toks do. 'ERR' return. end.
  if. -. (numok 0 { toks) *. numok 2 { toks do. 'ERR' return. end.
  op =. ; 1 { toks
  if. (1 ~: # op) +. -. op e. '+-*/^' do. 'ERR' return. end.
  a =. val 0 { toks
  b =. val 2 { toks
  if. -. (a = a) *. MAX >: | a do. 'ERR' return. end.
  if. -. (b = b) *. MAX >: | b do. 'ERR' return. end.
  if. op = '+' do. r =. a + b
  elseif. op = '-' do. r =. a - b
  elseif. op = '*' do. r =. a * b
  elseif. op = '/' do. if. b = 0 do. 'ERR' return. end. r =. a % b
  elseif. op = '^' do.
    if. (a < 0) *. b ~: <. b do. 'ERR' return. end.
    r =. a ^ b
  end.
  if. -. (r = r) *. MAX >: | r do. 'ERR' return. end.
  s =. ": r
  '-' (I. '_' = s) } s
)
echo calc 1!:1 <3
