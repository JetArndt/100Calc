module Calc exposing (calc, evaluate, parseNumber)

{-| Pure library cell for the Kind 1 arithmetic contract.

Entry points:
  evaluate : String -> Result String Float       -- whole input line "a op b"
  parseNumber : String -> Maybe Float            -- validated decimal literal
  calc : Float -> String -> Float -> Result String Float  -- operator + guards

Elm has no exceptions or NaN literals; errors are modelled with Result and
every arithmetic result is checked with isNaN / isInfinite.
-}

import Char


finite : Float -> Bool
finite value = not (isNaN value) && not (isInfinite value)


parseNumber : String -> Maybe Float
parseNumber raw =
    let
        body = if String.startsWith "+" raw || String.startsWith "-" raw then String.dropLeft 1 raw else raw
        sign = if String.startsWith "-" raw then "-" else ""
        digits = String.length (String.filter Char.isDigit body)
        dots = String.length (String.filter (\c -> c == '.') body)
        charsOk = digits > 0 && dots <= 1 && digits + dots == String.length body
        text = sign ++ (if String.startsWith "." body then "0" else "") ++ (if dots == 0 then body ++ ".0" else body) ++ (if String.endsWith "." body then "0" else "")
    in
    if not charsOk then
        Nothing
    else
        case String.toFloat text of
            Just value -> if finite value then Just value else Nothing
            Nothing -> Nothing


calc : Float -> String -> Float -> Result String Float
calc a op b =
    case op of
        "+" -> guard (a + b)
        "-" -> guard (a - b)
        "*" -> guard (a * b)
        "/" -> if b == 0 then Err "division by zero" else guard (a / b)
        "^" -> if a < 0 && b /= toFloat (round b) then Err "non-real power" else guard (a ^ b)
        _ -> Err "unknown operator"


guard : Float -> Result String Float
guard value =
    if isNaN value || isInfinite value then Err "non-finite result"
    else Ok value


evaluate : String -> Result String Float
evaluate line =
    case String.words line of
        [ sa, op, sb ] -> case ( parseNumber sa, parseNumber sb ) of
            ( Just a, Just b ) -> calc a op b
            _ -> Err "invalid number"
        _ -> Err "invalid input"
