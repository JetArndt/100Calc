with Ada.Text_IO; use Ada.Text_IO;
with Ada.Long_Float_Text_IO; use Ada.Long_Float_Text_IO;

procedure Calc is Line : String (1 .. 256); Last : Natural := 0; N, I : Natural := 0; A, B, R : Long_Float := 0.0; Op : Character := ' ';
   S, E : array (1 .. 4) of Natural := (others => 0);
   function Blank (C : Character) return Boolean is (C = ' ' or else C = ASCII.HT or else C = ASCII.CR);
   function Parse (T : String) return Long_Float is V : Long_Float := 0.0; Scale : Long_Float := 1.0; Sign : Long_Float := 1.0; Dots, Digits : Natural := 0; K : Positive := T'First;
   begin
      if T (K) = '+' or else T (K) = '-' then if T (K) = '-' then Sign := -1.0; end if; K := K + 1; end if;
      while K <= T'Last loop
         if T (K) in '0' .. '9' then
            Digits := Digits + 1; V := V * 10.0 + Long_Float (Character'Pos (T (K)) - 48); if Dots > 0 then Scale := Scale * 10.0; end if;
         elsif T (K) = '.' then Dots := Dots + 1;
         else raise Constraint_Error;
         end if; K := K + 1;
      end loop;
      if Digits = 0 or else Dots > 1 then raise Constraint_Error; end if;
      return Sign * V / Scale;
   end Parse;
   function Finite (X : Long_Float) return Boolean is (X = X and then abs X <= Long_Float'Last);
begin
   if not End_Of_File then Get_Line (Line, Last); end if;
   I := 1; while I <= Last loop
      while I <= Last and then Blank (Line (I)) loop I := I + 1; end loop; if I > Last then exit; end if;
      if N < 4 then N := N + 1; S (N) := I; while I <= Last and then not Blank (Line (I)) loop I := I + 1; end loop; E (N) := I - 1;
      else N := 4; I := Last + 1; end if;
   end loop;
   if N /= 3 or else E (2) /= S (2) then raise Constraint_Error; end if;
   Op := Line (S (2));
   A := Parse (Line (S (1) .. E (1))); B := Parse (Line (S (3) .. E (3)));
   case Op is
      when '+' => R := A + B; when '-' => R := A - B; when '*' => R := A * B;
      when '/' => if B = 0.0 then raise Constraint_Error; else R := A / B; end if;
      when '^' => if A < 0.0 and then B /= Long_Float'Truncation (B) then raise Constraint_Error; end if; if A = 0.0 and then B < 0.0 then raise Constraint_Error; end if; R := A ** B;
      when others => raise Constraint_Error;
   end case;
   if not Finite (R) then raise Constraint_Error; end if;
   Put (R, Fore => 1, Aft => 15, Exp => 3); New_Line;
exception
   when others => Put_Line ("ERR");
end Calc;
