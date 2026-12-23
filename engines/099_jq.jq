# 100Calc — jq arithmetic engine.
# Run as: jq -R -r -f 099_jq.jq   (raw input, one line "a op b").
# The filter reads one line, validates the tokens, applies the operator
# and prints a number or "ERR".

def isnum:
  test("^[+-]?([0-9]+\\.?[0-9]*|\\.[0-9]+)$");

def finite:
  (type == "number")
  and (isnan | not)
  and (. != infinite)
  and (. != -infinite);

def trim: gsub("^\\s+|\\s+$"; "");

def tokens:
  trim | [splits("\\s+")];

def parse($text):
  if ($text | isnum)
  then ($text | tonumber)
  else null end;

def power($a; $b):
  if ($a == 0 and $b < 0) then null
  elif ($a < 0 and $b != ($b | floor)) then null
  else pow($a; $b) end;

def calc($a; $op; $b):
  if $op == "+" then $a + $b
  elif $op == "-" then $a - $b
  elif $op == "*" then $a * $b
  elif $op == "/" then
    (if $b == 0 then null else $a / $b end)
  elif $op == "^" then power($a; $b)
  else null end;

def render($result):
  if ($result | finite) then $result
  else "ERR" end;

def solve:
  tokens as $t
  | if ($t | length) != 3 then "ERR"
    else
      parse($t[0]) as $a
      | parse($t[2]) as $b
      | if ($a == null or $b == null)
        then "ERR"
        else render(calc($a; $t[1]; $b)) end
    end;

solve
