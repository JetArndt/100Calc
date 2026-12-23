-- 100Calc — MoonScript arithmetic engine.
-- Reads one line "a op b" from stdin and prints the result or ERR.

parse = (text) ->
  if text\match "^[+-]?%d+%.?%d*$" or text\match "^[+-]?%.%d+$"
    tonumber(text)
  else
    nil

finite = (x) -> x == x and x != math.huge and x != -math.huge

apply = (a, op, b) ->
  switch op
    when "+"
      a + b
    when "-"
      a - b
    when "*"
      a * b
    when "/"
      if b == 0 then nil else a / b
    when "^"
      if a == 0 and b < 0 then nil
      elseif a < 0 and b != math.floor(b) then nil
      else a ^ b
    else
      nil

main = ->
  line = io.read "*l"
  if line == nil then line = ""
  tokens = [tok for tok in line\gmatch "%S+"]
  if #tokens != 3
    print "ERR"
    return
  a = parse(tokens[1])
  b = parse(tokens[3])
  if a == nil or b == nil
    print "ERR"
    return
  result = apply(a, tokens[2], b)
  if result == nil or not finite(result)
    print "ERR"
  else
    print result

main!
