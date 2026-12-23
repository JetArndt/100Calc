' 100Calc BASIC engine (FreeBASIC): reads "a op b", prints the result or ERR.
Dim line1 As String, tok(1 To 128) As String
Dim n As Integer, i As Integer, st As Integer, a As Double, b As Double, r As Double, c As String
Function ValidNumber(ByRef s As String) As Boolean
    Dim i As Integer, digits As Integer, dots As Integer, c As String
    If Len(s) = 0 Then Return False
    For i = 1 To Len(s)
        c = Mid(s, i, 1)
        If c >= "0" And c <= "9" Then digits += 1
        If c = "." Then dots += 1
        If Not ((c >= "0" And c <= "9") Or c = "." Or ((c = "+" Or c = "-") And i = 1)) Then Return False
    Next i
    Return digits > 0 And dots <= 1
End Function
Function ApplyOp(ByVal x As Double, ByRef o As String, ByVal y As Double, ByRef res As Double) As Boolean
    If o = "+" Then res = x + y
    If o = "-" Then res = x - y
    If o = "*" Then res = x * y
    If o = "/" And y <> 0 Then res = x / y
    If o = "/" And y = 0 Then Return False
    If o = "^" And ((x < 0 And Fix(y) <> y) Or (x = 0 And y < 0)) Then Return False
    If o = "^" And Not ((x < 0 And Fix(y) <> y) Or (x = 0 And y < 0)) Then res = x ^ y
    If InStr("+-*/^", o) = 0 Or Len(o) <> 1 Then Return False
    If res <> res Or Abs(res) > 1.0E+308 Then Return False
    Return True
End Function
Line Input line1
n = 0: i = 1: st = 0
Do While i <= Len(line1)
    c = Mid(line1, i, 1)
    If c = " " Or c = Chr(9) Then
        If st > 0 Then n += 1: tok(n) = Mid(line1, st, i - st): st = 0
    ElseIf st = 0 Then st = i
    End If
    i += 1
Loop
If st > 0 Then n += 1: tok(n) = Mid(line1, st, Len(line1) - st + 1)
If n <> 3 Or Not ValidNumber(tok(1)) Or Not ValidNumber(tok(3)) Then Print "ERR": End
a = Val(tok(1)): b = Val(tok(3))
If ApplyOp(a, tok(2), b, r) Then Print r Else Print "ERR"
End
