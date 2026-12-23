-- Library cell: parse "a op b", apply the operator, reject non-finite results.
-- Entry points: evaluate(line), calc(a, op, b), parseNumber(text).
module Calc (calc, evaluate, parseNumber) where

import Prelude
import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Number as Number
import Data.String (Pattern(..), Replacement(..), null, replaceAll, split, trim)
import Data.String.CodeUnits as CU

guard :: Number -> Either String Number
guard value = if Number.isFinite value then Right value else Left "non-finite result"

parseNumber :: String -> Maybe Number
parseNumber text =
  let
    chars = CU.toCharArray text
    sign = if Array.head chars == Just '-' then "-" else ""
    body = if Array.head chars == Just '+' || Array.head chars == Just '-' then Array.drop 1 chars else chars
    ok = Array.all (\c -> c == '.' || (c >= '0' && c <= '9')) body && Array.any (\c -> c >= '0' && c <= '9') body && Array.length (Array.filter (_ == '.') body) <= 1
    clean = sign <> (if Array.head body == Just '.' then "0" else "") <> CU.fromCharArray body <> (if Array.last body == Just '.' then "0" else "")
  in if ok then case Number.fromString clean of
    Just value | Number.isFinite value -> Just value
    _ -> Nothing
  else Nothing

calc :: Number -> String -> Number -> Either String Number
calc a op b = case op of
  "+" -> guard (a + b)
  "-" -> guard (a - b)
  "*" -> guard (a * b)
  "/" -> if b == 0.0 then Left "division by zero" else guard (a / b)
  "^" -> if a < 0.0 && b /= Number.floor b then Left "non-real power" else guard (Number.pow a b)
  _ -> Left "unknown operator"

evaluate :: String -> Either String Number
evaluate line =
  let
    cleaned = replaceAll (Pattern "\t") (Replacement " ") (trim line)
    tokens = Array.filter (not <<< null) (split (Pattern " ") cleaned)
  in case tokens of
    [ sa, op, sb ] -> case parseNumber sa, parseNumber sb of
      Just a, Just b -> calc a op b
      _, _ -> Left "invalid number"
    _ -> Left "invalid input"
