NUMBER = /\A[+-]?(\d+\.?\d*|\.\d+)\z/

def parse(text)
  return nil unless NUMBER.match?(text)
  value = Float(text)
  return nil unless value.finite?
  value
rescue ArgumentError, RangeError
  nil
end

def apply(a, op, b)
  case op
  when '+' then a + b
  when '-' then a - b
  when '*' then a * b
  when '/' then b == 0 ? nil : a / b
  when '^'
    return nil if a < 0 && b != b.to_i
    return nil if a == 0 && b < 0
    value = a ** b
    return nil if value.is_a?(Complex)
    value.finite? ? value : nil
  else
    nil
  end
rescue ZeroDivisionError, FloatDomainError
  nil
end

parts = $stdin.read.split
if parts.length != 3
  puts 'ERR'
  exit
end
a = parse(parts[0])
b = parse(parts[2])
if a.nil? || b.nil?
  puts 'ERR'
  exit
end
result = apply(a, parts[1], b)
puts result.nil? ? 'ERR' : result
