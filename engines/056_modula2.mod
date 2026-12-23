MODULE Calc;

(* 100Calc cell 056 - ISO Modula-2 library cell: parse and apply arithmetic. *)

FROM RealStr IMPORT StrToReal;
FROM MathLib0 IMPORT exp, log;
FROM Strings IMPORT Length;

VAR
  ok: BOOLEAN;

PROCEDURE ParseNumber(VAR s: ARRAY OF CHAR; VAR value: REAL): BOOLEAN;
VAR fixed: ARRAY [0..79] OF CHAR; n, i, j, digits, dots: CARDINAL;
BEGIN
  n := Length(s); j := 0; digits := 0; dots := 0;
  IF n = 0 THEN RETURN FALSE END;
  IF (s[0] = "+") OR (s[0] = "-") THEN fixed[j] := s[0]; INC(j); i := 1 ELSE i := 0 END;
  IF (i < n) AND (s[i] = ".") THEN fixed[j] := "0"; INC(j) END;
  WHILE i < n DO
    IF (s[i] >= "0") AND (s[i] <= "9") THEN INC(digits)
    ELSIF s[i] = "." THEN INC(dots)
    ELSE RETURN FALSE
    END;
    IF dots > 1 THEN RETURN FALSE END;
    fixed[j] := s[i]; INC(i); INC(j)
  END;
  IF digits = 0 THEN RETURN FALSE END;
  IF fixed[j - 1] = "." THEN fixed[j] := "0"; INC(j) END;
  fixed[j] := 0C;
  StrToReal(fixed, value, ok);
  RETURN ok AND (value = value) AND (ABS(value) <= 1.0E308)
END ParseNumber;

PROCEDURE Apply(a: REAL; op: CHAR; b: REAL; VAR value: REAL): BOOLEAN;
BEGIN
  IF op = "+" THEN value := a + b
  ELSIF op = "-" THEN value := a - b
  ELSIF op = "*" THEN value := a * b
  ELSIF (op = "/") AND (b # 0.0) THEN value := a / b
  ELSIF (op = "^") AND (a > 0.0) THEN value := exp(b * log(a))
  ELSIF (op = "^") AND (a = 0.0) AND (b > 0.0) THEN value := 0.0
  ELSE RETURN FALSE
  END;
  RETURN (value = value) AND (ABS(value) <= 1.0E308)
END Apply;

END Calc.
