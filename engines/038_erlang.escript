#!/usr/bin/env escript
%% Kind 1 arithmetic engine: reads "a op b" from stdin, prints the result or ERR.

main(_Args) ->
    Line = case io:get_line("") of eof -> ""; Data -> Data end,
    case string:tokens(Line, " \t\r\n") of
        [SA, Op, SB] ->
            print(case {number(SA), number(SB)} of
                {{ok, A}, {ok, B}} -> calc(A, Op, B);
                _ -> error
            end);
        _ -> print(error)
    end.

print({ok, R}) -> io:format("~p~n", [R]);
print(error) -> io:format("ERR~n").

calc(A, Op, B) ->
    try
        R = case Op of
            "+" -> A + B;
            "-" -> A - B;
            "*" -> A * B;
            "/" when B == 0.0 -> throw(div0);
            "/" -> A / B;
            "^" when A < 0.0, B =/= trunc(B) -> throw(nonreal);
            "^" -> math:pow(A, B);
            _ -> throw(unknown)
        end,
        if R == R, abs(R) =< 1.7976931348623157e308 -> {ok, R}; true -> error end
    catch _:_ -> error
    end.

number(S) ->
    case re:run(S, "^[+-]?(?:[0-9]+\\.?[0-9]*|\\.[0-9]+)$", [{capture, none}]) of
        match ->
            try
                T0 = re:replace(S, "^\\+", "", [{return, list}]), T1 = re:replace(T0, "^(-?)\\.", "\\g{1}0.", [{return, list}]),
                T2 = re:replace(T1, "\\.$", ".0", [{return, list}]), T3 = re:replace(T2, "^(-?[0-9]+)$", "\\g{1}.0", [{return, list}]),
                X = list_to_float(lists:flatten(T3)),
                case abs(X) =< 1.7976931348623157e308 of true -> {ok, X}; false -> error end
            catch _:_ -> error
            end;
        nomatch -> error
    end.
