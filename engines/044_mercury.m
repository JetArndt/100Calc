% 100Calc Mercury library cell: pure parsing and evaluation.
:- module calc.
:- interface.
:- import_module string.
:- func calc(string) = string.
:- implementation.
:- import_module char, float, int, list, math, maybe.

calc(Line) = Result :-
    ( if string.words(Line) = [SA, Op, SB], parse_number(SA) = yes(A), parse_number(SB) = yes(B),
         apply_op(Op, A, B, R), float.is_finite(R)
      then Result = string.from_float(R)
      else Result = "ERR"
    ).

:- func parse_number(string) = maybe(float).
parse_number(Text) = Result :-
    Chars = string.to_char_list(Text),
    ( if Chars = ['-' | Rest] then Sign = -1.0
      else if Chars = ['+' | Rest] then Sign = 1.0
      else ( Rest = Chars, Sign = 1.0 ) ),
    Result = parse_chars(Rest, Sign, 0.0, 1.0, 0, 0).

:- func parse_chars(list(char), float, float, float, int, int) = maybe(float).
parse_chars([], Sign, Value, Scale, Digits, Dots) = ( if Digits > 0, Dots =< 1, float.is_finite(Sign * Value / Scale) then yes(Sign * Value / Scale) else no ).
parse_chars([C | Rest], Sign, Value, Scale, Digits, Dots) = Result :-
    ( if C = '.' then Result = parse_chars(Rest, Sign, Value, Scale, Digits, Dots + 1)
      else if C >= '0', C =< '9' then Result = parse_chars(Rest, Sign, Value * 10.0 + float(char.to_int(C) - char.to_int('0')), ( if Dots > 0 then Scale * 10.0 else Scale ), Digits + 1, Dots)
      else Result = no
    ).

:- pred apply_op(string::in, float::in, float::in, float::out) is semidet.
apply_op("+", A, B, A + B).
apply_op("-", A, B, A - B).
apply_op("*", A, B, A * B).
apply_op("/", A, B, R) :- ( if B = 0.0 then fail else R = A / B ).
apply_op("^", A, B, R) :-
    ( if A > 0.0 then
        R = math.pow(A, B)
      else if A = 0.0, B >= 0.0 then
        R = ( if B = 0.0 then 1.0 else 0.0 )
      else if A < 0.0, abs(B) =< 1.0e9, I = float.truncate_to_int(B), float(I) = B then
        R = float.pow(A, I)
      else fail
    ).
