def parse_number(text : String) : Float64?
  body = text.lstrip("+-")
  return nil if body.empty? || body.count('.') > 1
  return nil unless body.each_char.all? { |ch| ch == '.' || ch.ascii_number? }
  value = text.to_f64?
  return nil if value.nil? || !value.finite?
  value
end

def calculate(a : Float64, op : String, b : Float64) : Float64?
  value = case op
          when "+" then a + b
          when "-" then a - b
          when "*" then a * b
          when "/"
            return nil if b == 0
            a / b
          when "^"
            if a < 0 && b != b.trunc
              return nil
            end
            a ** b
          else
            return nil
          end
  value.finite? ? value : nil
end

line = gets
parts = (line || "").split
if parts.size != 3
  puts "ERR"
  exit
end
a = parse_number(parts[0])
b = parse_number(parts[2])
if a && b
  result = calculate(a, parts[1], b)
  puts result.nil? ? "ERR" : result
else
  puts "ERR"
end
