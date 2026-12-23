! 100Calc — Factor library cell (vocabulary calc).
! Run inside the listener with:  "12 + 5" calc
! Same three steps as the CLI cells: validate, apply, format.

USING: combinators kernel locals math math.functions math.parser regexp sequences splitting ;
IN: calc

: num-token? ( str -- ? )
    R/ ^([+]|[-])?([0-9]+[.]?[0-9]*|[.][0-9]+)$/ matches? ;

: parse-number ( str -- n/f )
    dup num-token?
    [ string>number >float ]
    [ drop f ]
    if ;

: power ( a b -- x/f )
    2dup [ 0 < ] [ integer? not ] bi* and
    [ 2drop f ]
    [ ^ ]
    if ;

: apply-op ( a op b -- x/f )
    {
        { [ over "+" = ] [ nip + ] }
        { [ over "-" = ] [ nip - ] }
        { [ over "*" = ] [ nip * ] }
        { [ over "/" = ] [ nip / ] }
        { [ over "^" = ] [ nip power ] }
        [ drop drop drop f ]
    } cond ;

: format-result ( x/f -- str )
    dup real? [ fp-special? not ] [ drop f ] if
    [ number>string ]
    [ drop "ERR" ]
    if ;

:: calc ( line -- str )
    line split-words :> parts
    parts length 3 = [
        parts first num-token? parts third num-token? and
        [
            parts first parse-number
            parts second
            parts third parse-number
            apply-op format-result
        ]
        [ "ERR" ] if
    ] [ "ERR" ] if ;
