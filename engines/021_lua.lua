local function parse(text)
  local valid = text:match("^[+-]?%d+%.?%d*$") or text:match("^[+-]?%.%d+$")
  if not valid then
    return nil
  end
  local value = tonumber(text)
  if value == nil or value ~= value or math.abs(value) == math.huge then
    return nil
  end
  return value
end

local function apply(a, op, b)
  if op == "+" then return a + b end
  if op == "-" then return a - b end
  if op == "*" then return a * b end
  if op == "/" then
    if b == 0 then return nil end
    return a / b
  end
  if op == "^" then
    if a < 0 and b ~= math.floor(b) then return nil end
    local ok, value = pcall(function() return a ^ b end)
    if not ok then return nil end
    return value
  end
  return nil
end

local parts = {}
for token in (io.read("*l") or ""):gmatch("%S+") do
  parts[#parts + 1] = token
end
if #parts ~= 3 then print("ERR") return end
local a, b = parse(parts[1]), parse(parts[3])
if a == nil or b == nil then print("ERR") return end
local result = apply(a, parts[2], b)
if result == nil or result ~= result or math.abs(result) == math.huge then
  print("ERR")
else
  print(result)
end
