module Main

import Data.String
import System.File

-- 091_idris.idr — Idris 2 arithmetic cell for 100Calc.
-- Run: idris2 --exec main 091_idris.idr   (reads "a op b" from stdin, prints result or ERR)
-- Semantics (Kind 1): optional sign, decimal literals (".5", "5."), operators + - * / ^,
-- double-precision results, and ERR for malformed input, division by zero, non-real
-- powers (negative base with fractional exponent) or non-finite results.

-- Convert an already validated unsigned decimal body into a Double.
-- A leading or trailing dot is padded with '0' so that Data.String.parseDouble
-- (which wants digits on both sides) accepts forms like ".5" and "5.".
convert : Bool -> List Char -> Maybe Double
convert neg body =
  let padded = (if take 1 body == ['.'] then "0" else "") ++ pack body ++ (if take 1 (reverse body) == ['.'] then "0" else "")
      clean = length (filter (\c => isDigit c || c == '.') body) == length body
      digits = length (filter isDigit body)
  in if clean && length (filter (== '.') body) <= 1 && digits > 0
       then map (\v => if neg then negate v else v) (parseDouble (pack padded))
       else Nothing

parseNumber : String -> Maybe Double
parseNumber text = case unpack text of
  ('-' :: cs) => convert True cs
  ('+' :: cs) => convert False cs
  cs => convert False cs

-- a op b, guarded for division by zero, non-real powers and non-finite results.
-- `finite` rejects NaN (x == x fails) and +/-Infinity ((x - x) is NaN, not 0.0).
apply : String -> Double -> Double -> Maybe Double
apply op a b =
  let finite : Double -> Maybe Double
      finite x = if x == x && (x - x) == 0.0 then Just x else Nothing
  in case op of
    "+" => finite (a + b)
    "-" => finite (a - b)
    "*" => finite (a * b)
    "/" => if b == 0.0 then Nothing else finite (a / b)
    "^" => if a < 0.0 && b /= floor b then Nothing else finite (pow a b)
    _ => Nothing

calc : String -> String
calc line = case words line of
  [a, op, b] => case (parseNumber a, parseNumber b) of
    (Just x, Just y) => case apply op x y of
      Just v => show v
      Nothing => "ERR"
    _ => "ERR"
  _ => "ERR"

main : IO ()
main = do
  Right line <- fGetLine stdin
    | Left _ => putStrLn "ERR"
  putStrLn (calc line)
