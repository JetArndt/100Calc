// 100Calc — Harbour (xBase) arithmetic engine.
// Reads one line "a op b" from stdin (silently, via ACCEPT) and prints the
// numeric result or ERR.

PROCEDURE Main()
   LOCAL cLine, aTok, a, b, r
   SET CONSOLE OFF
   ACCEPT TO cLine
   SET CONSOLE ON
   aTok := hb_ATokens( AllTrim( cLine ), " " )
   IF Len( aTok ) != 3
      ? "ERR"
      RETURN
   ENDIF
   a := ValidNum( aTok[1] )
   b := ValidNum( aTok[3] )
   IF a == nil .OR. b == nil
      ? "ERR"
      RETURN
   ENDIF
   r := Apply( a, aTok[2], b )
   IF r == nil .OR. r != r .OR. r > 1.0e308 .OR. r < -1.0e308
      ? "ERR"
   ELSE
      ? AllTrim( Str( r, 40, 15 ) )
   ENDIF
   RETURN

STATIC FUNCTION ValidNum( cText )
   LOCAL hRe := hb_RegExComp( "^[+-]?([0-9]+[.]?[0-9]*|[.][0-9]+)$" )
   RETURN iif( hb_RegExMatch( hRe, cText ), Val( cText ), nil )

STATIC FUNCTION Apply( a, cOp, b )
   DO CASE
   CASE cOp == "+"
      RETURN a + b
   CASE cOp == "-"
      RETURN a - b
   CASE cOp == "*"
      RETURN a * b
   CASE cOp == "/"
      RETURN iif( b == 0, nil, a / b )
   CASE cOp == "^"
      RETURN iif( a == 0 .AND. b < 0, nil, iif( a < 0 .AND. b != Int( b ), nil, a ^ b ) )
   ENDCASE
   RETURN nil
