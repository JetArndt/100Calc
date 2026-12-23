% 100Calc Prolog engine (SWI-Prolog): reads "a op b", prints the result or ERR.
main :-
    read_line_to_string(user_input, Line),
    ( catch(calc(Line, Out), _, fail) -> true ; Out = "ERR" ),
    format("~s~n", [Out]).
calc(Line, Out) :-
    split_string(Line, " \t", " \t", [SA, Op, SB]),
    parse_number(SA, A), parse_number(SB, B),
    apply_op(Op, A, B, R),
    R =:= R, abs(R) =< 1.0e308,
    format(string(Out), "~w", [R]).
parse_number(S, F) :-
    string_codes(S, Cs),
    ( Cs = [Sgn | Rest], (Sgn =:= 43 ; Sgn =:= 45) ->
        Body = Rest, ( Sgn =:= 45 -> Sign = -1.0 ; Sign = 1.0 )
    ;   Body = Cs, Sign = 1.0
    ),
    digits_dots(Body, 0, 0),
    normalize(Body, Clean),
    number_codes(N, Clean),
    F is Sign * float(N),
    F =:= F,
    abs(F) =< 1.0e308.
digits_dots([], D, P) :- D > 0, P =< 1.
digits_dots([C | Rest], D, P) :- C >= 48, C =< 57, D1 is D + 1, digits_dots(Rest, D1, P).
digits_dots([46 | Rest], D, P) :- P < 2, P1 is P + 1, digits_dots(Rest, D, P1).
normalize([46 | Rest], [48, 46 | Rest]) :- !.
normalize(Cs, Clean) :- append(Prefix, [46], Cs), !, append(Prefix, [46, 48], Clean).
normalize(Cs, Cs).
apply_op("+", A, B, R) :- R is A + B.
apply_op("-", A, B, R) :- R is A - B.
apply_op("*", A, B, R) :- R is A * B.
apply_op("/", A, B, R) :- B =\= 0, R is A / B.
apply_op("^", A, B, R) :-
    ( A < 0 ->
        I is truncate(B), B =:= I,
        ( I mod 2 =\= 0 -> S = -1.0 ; S = 1.0 ),
        R is S * (abs(A) ** B)
    ; A =:= 0, B < 0 -> fail
    ; R is A ** B
    ).
