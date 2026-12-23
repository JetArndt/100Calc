module Calc where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Char using (Char; primCharEquality; primCharToNat; primIsDigit; primIsSpace)
open import Agda.Builtin.Float using (Float; primFloatDiv; primFloatEquality; primFloatFloor; primFloatIsInfinite; primFloatIsNaN; primFloatLess; primFloatMinus; primFloatNegate; primFloatPlus; primFloatPow; primFloatTimes; primIntToFloat; primNatToFloat; primShowFloat)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.String using (String; primStringEquality; primStringFromList; primStringToList)

-- 092_agda.agda — Agda arithmetic cell for 100Calc.
-- Library-form cell: a pure, total-ish module using only Agda's built-in primitives
-- (no agda-stdlib, no FFI). The registry note suggests running a main function, but
-- Agda.Builtin.IO exposes neither stdin nor stdout without postulates, so this cell is
-- the pure library requested for the assignment: parseNumber, apply and calc.
-- To typecheck/evaluate, save as Calc.agda (Agda wants file name = module name) and
-- use the REPL, e.g.  C-c C-n  calc "12 + 5"  ==>  "17.0"  (or "17").
-- Numbers are parsed as Float mantissa / power-of-ten scale, matching IEEE double
-- behavior closely enough for the calculator contract.

{- Tiny helpers: Agda.Builtin does not provide if-then-else or a Maybe eliminator. -}
ite : {A : Set} → Bool → A → A → A
ite true  x y = x
ite false x y = y

maybe : {A B : Set} → B → (A → B) → Maybe A → B
maybe d f nothing = d
maybe d f (just x) = f x

{- Decimal scanner: sign, seen-dot flag, seen-digit flag, integer mantissa m,
   scale = 10^(number of fractional digits). Digits are folded into m. -}
mag : Float → Bool → Bool → Float → Float → List Char → Maybe Float
mag sign dot ok m sc [] = ite ok (just (primFloatTimes sign (primFloatDiv m sc))) nothing
mag sign dot ok m sc (c ∷ cs) = ite (primCharEquality c '.') (ite dot nothing (mag sign true ok m sc cs)) (ite (primIsDigit c) (mag sign dot true (primFloatPlus (primFloatTimes m 10.0) (primFloatMinus (primNatToFloat (primCharToNat c)) (primNatToFloat (primCharToNat '0')))) (ite dot (primFloatTimes sc 10.0) sc) cs) nothing)

parseNumber : String → Maybe Float
parseNumber s with primStringToList s
... | ('+' ∷ cs) = mag 1.0 false false 0.0 1.0 cs
... | ('-' ∷ cs) = mag (primFloatNegate 1.0) false false 0.0 1.0 cs
... | cs = mag 1.0 false false 0.0 1.0 cs

{- Reject NaN and infinities: a value is finite iff it equals itself and x - x is 0. -}
guard : Float → Maybe Float
guard x = ite (primFloatIsNaN x) nothing (ite (primFloatIsInfinite x) nothing (just x))

apply : String → Float → Float → Maybe Float
apply op a b = ite (primStringEquality op "+") (guard (primFloatPlus a b)) (ite (primStringEquality op "-") (guard (primFloatMinus a b)) (ite (primStringEquality op "*") (guard (primFloatTimes a b)) (ite (primStringEquality op "/") (ite (primFloatEquality b 0.0) nothing (guard (primFloatDiv a b))) (ite (primStringEquality op "^") (ite (primFloatLess a 0.0) (ite (maybe (ite (primFloatIsNaN b) false (ite (primFloatIsInfinite b) false true)) (λ i → primFloatEquality b (primIntToFloat i)) (primFloatFloor b)) (guard (primFloatPow a b)) nothing) (guard (primFloatPow a b))) nothing))))

{- Whitespace tokenizer on List Char (structural recursion). -}
dropSp : List Char → List Char
dropSp (c ∷ cs) = ite (primIsSpace c) (dropSp cs) (c ∷ cs)
dropSp [] = []
takeW : List Char → List Char
takeW (c ∷ cs) = ite (primIsSpace c) [] (c ∷ takeW cs)
takeW [] = []
dropW : List Char → List Char
dropW (c ∷ cs) = ite (primIsSpace c) (c ∷ cs) (dropW cs)
dropW [] = []

{- calc "a op b" → printed value or "ERR".  Splits on whitespace with a with-chain
   and requires exactly three tokens (nothing but spaces may follow the third). -}
calc : String → String
calc s with dropSp (primStringToList s)
... | cs with takeW cs | dropSp (dropW cs)
...   | a | r1 with takeW r1 | dropSp (dropW r1)
...     | op | r2 with takeW r2 | dropSp (dropW r2)
...       | b | rest = ite (primStringEquality (primStringFromList rest) "") (maybe "ERR" (λ x → maybe "ERR" (λ y → maybe "ERR" primShowFloat (apply (primStringFromList op) x y)) (parseNumber (primStringFromList b))) (parseNumber (primStringFromList a))) "ERR"
