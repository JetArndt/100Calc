(* 094_coq.v — 100Calc specification cell in Gallina.
   A precise mathematical model of the calculator's decimal core, with computable
   Examples. Coq proof assistants do not read stdin, so the cell exposes:
     parseNumber : string -> option R   (validated decimal literal, exact in R)
     apply       : string -> R -> R -> option R
   Semantics mirror the Kind 1 contract: + - * / ^, None for malformed numbers,
   division by zero, unknown operators, and non-real powers (negative base with a
   non-integer exponent). Reals have no NaN/Infinity, so overflow is out of scope.
   parseNumber builds the same Q2R/Qmake shape that Coq's own R decimal literals
   use, so concrete parses are convertible (checked by reflexivity below).
   The only non-computable piece is deciding whether a real exponent is an integer
   for a negative base; that uses classical indefinite description on Z. *)

Require Import Coq.Strings.String Coq.Strings.Ascii Coq.Reals.Reals Coq.Reals.Rpower Coq.Reals.Rpow_def Coq.QArith.QArith_base Coq.micromega.Lra Coq.Logic.ClassicalEpsilon.
Local Open Scope string_scope.
Local Open Scope bool_scope.

(* scan acc frac dot seen s:
   acc  = mantissa so far, frac = count of digits after the dot,
   dot  = a dot has been seen, seen = at least one digit has been seen.
   Characters: '0'..'9' = 48..57, '.' = 46. *)
Fixpoint scan (acc frac : nat) (dot seen : bool) (s : string) : option (nat * nat) :=
  match s with EmptyString => if seen then Some (acc, frac) else None
  | String c rest => let n := nat_of_ascii c in if Nat.eqb n 46 then (if dot then None else scan acc frac true seen rest) else if Nat.leb 48 n && Nat.leb n 57 then scan (acc * 10 + (n - 48)) (if dot then S frac else frac) dot true rest else None end.

(* Embed a parsed decimal into R: exact rational with denominator 10^frac. *)
Definition mkR (neg : bool) (m f : nat) : R :=
  let z := if neg then Z.opp (Z.of_nat m) else Z.of_nat m in
  match f with O => IZR z | S _ => Q2R (Qmake z (Nat.iter f (Pos.mul 10%positive) 1%positive)) end.

Definition finish (neg : bool) (o : option (nat * nat)) : option R :=
  match o with Some (m, f) => Some (mkR neg m f) | None => None end.
Definition parseNumber (s : string) : option R :=
  match s with EmptyString => None
  | String c rest => let n := nat_of_ascii c in if Nat.eqb n 45 then finish true (scan 0 0 false false rest) else if Nat.eqb n 43 then finish false (scan 0 0 false false rest) else finish false (scan 0 0 false false s) end.

(* From here on, standard R arithmetic notations are in scope. *)
Local Open Scope R_scope.

(* Integer powers including negative exponents (x must be non-zero for z < 0). *)
Definition powInt (x : R) (z : Z) : R :=
  match z with Z0 => 1 | Zpos p => pow x (Pos.to_nat p) | Zneg p => / pow x (Pos.to_nat p) end.

(* Classically decide whether a real is an integer, and extract that integer. *)
Definition isIntR (b : R) : option Z :=
  match excluded_middle_informative (exists z : Z, b = IZR z) with left H => Some (proj1_sig (@constructive_indefinite_description Z (fun z => b = IZR z) H)) | right _ => None end.

(* Real exponentiation:
   a > 0             -> Rpower a b (exp (b * ln a))
   a = 0             -> None for b < 0, 1 for b = 0, 0 for b > 0
   a < 0             -> only integer b, via powInt; fractional b is non-real *)
Definition powR (a b : R) : option R :=
  match total_order_T a 0 with inleft (left _) => match isIntR b with Some z => Some (powInt a z) | None => None end | inleft (right _) => match total_order_T b 0 with inleft (left _) => None | inleft (right _) => Some 1 | inright _ => Some 0 end | inright _ => Some (Rpower a b) end.

(* Operator dispatch. Division by zero is tested with total_order_T (informative). *)
Definition apply (op : string) (a b : R) : option R :=
  match op with
  | "+" => Some (a + b) | "-" => Some (a - b) | "*" => Some (a * b)
  | "/" => match total_order_T b 0 with inleft (right _) => None | _ => Some (a / b) end
  | "^" => powR a b | _ => None
  end.

(* ---- Computable checks of the parser (definitional equalities) ---- *)
Example parse_12 : parseNumber "12" = Some 12. Proof. reflexivity. Qed.
Example parse_neg_frac : parseNumber "-2.5" = Some (-2.5). Proof. reflexivity. Qed.
Example parse_leading_dot : parseNumber ".5" = Some 0.5. Proof. reflexivity. Qed.
Example parse_trailing_dot : parseNumber "5." = Some 5. Proof. reflexivity. Qed.
Example parse_junk : parseNumber "banana" = None. Proof. reflexivity. Qed.
Example parse_empty : parseNumber "" = None. Proof. reflexivity. Qed.

(* ---- Checks of the operator semantics ---- *)
Example add_12_5 : apply "+" 12 5 = Some 17. Proof. cbn [apply]. f_equal. lra. Qed.
Example sub_9_14 : apply "-" 9 14 = Some (-5). Proof. cbn [apply]. f_equal. lra. Qed.
Example mul_6_7 : apply "*" 6 7 = Some 42. Proof. cbn [apply]. f_equal. lra. Qed.
Example div_15_4 : apply "/" 15 4 = Some (15 / 4). Proof. cbn [apply]. destruct (total_order_T 4 0) as [[H|H]|H]; try reflexivity; exfalso; lra. Qed.
Example div_7_0 : apply "/" 7 0 = None. Proof. cbn [apply]. destruct (total_order_T 0 0) as [[H|H]|H]; try reflexivity; exfalso; exact (Rlt_irrefl 0 H). Qed.
Example pow_0_neg : apply "^" 0 (-1) = None. Proof. unfold apply. unfold powR. destruct (total_order_T 0 0) as [[H|H]|H]; [exfalso; exact (Rlt_irrefl 0 H) | destruct (total_order_T (-1) 0) as [[H'|H']|H']; try reflexivity; exfalso; lra | exfalso; exact (Rlt_irrefl 0 H)]. Qed.
Example unknown_op : apply "%" 4 2 = None. Proof. reflexivity. Qed.
