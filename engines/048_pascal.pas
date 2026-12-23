program Calc;
{$mode objfpc}{$H+}
uses SysUtils, Math;
var Line: string; Tok: array[1..4] of string; A, B, R: Double; N, I, Start: Integer;
function ValidNumber(const T: string): Boolean; var I, Dots, Digits: Integer; C: Char;
begin
  Result := False; if T = '' then Exit;
  Dots := 0; Digits := 0;
  for I := 1 to Length(T) do begin
    C := T[I];
    if (C >= '0') and (C <= '9') then Inc(Digits)
    else if C = '.' then Inc(Dots)
    else if not (((C = '+') or (C = '-')) and (I = 1)) then Exit;
  end;
  Result := (Digits > 0) and (Dots <= 1);
end;
function Apply(A: Double; const Op: string; B: Double; var R: Double): Boolean;
begin
  Result := True;
  case Op of
    '+': R := A + B;
    '-': R := A - B;
    '*': R := A * B;
    '/': if B = 0 then Result := False else R := A / B;
    '^': if (A < 0) and (Frac(B) <> 0) then Result := False else if (A = 0) and (B < 0) then Result := False else R := Power(A, B);
  else Result := False;
  end; if Result and (IsNan(R) or IsInfinite(R)) then Result := False;
end;
begin
  DefaultFormatSettings.DecimalSeparator := '.';
  ReadLn(Line); N := 0; I := 1;
  while I <= Length(Line) do begin
    while (I <= Length(Line)) and (Line[I] <= ' ') do Inc(I);
    Start := I;
    while (I <= Length(Line)) and (Line[I] > ' ') do Inc(I);
    if I > Start then begin Inc(N); if N <= 4 then Tok[N] := Copy(Line, Start, I - Start); end;
  end;
  if (N <> 3) or not ValidNumber(Tok[1]) or not ValidNumber(Tok[3]) then begin WriteLn('ERR'); Halt; end;
  if not TryStrToFloat(Tok[1], A) or not TryStrToFloat(Tok[3], B) then begin WriteLn('ERR'); Halt; end;
  if Apply(A, Tok[2], B, R) then WriteLn(FloatToStr(R)) else WriteLn('ERR');
end.
