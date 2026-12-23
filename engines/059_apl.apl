⍝ 100Calc cell 59 -- APL (GNU APL / Dyalog APL compatible)
⍝ Run: apl -f 059_apl.apl   (or load into a Dyalog session)
⍝ Reads one line "<number> <op> <number>" from stdin with ⍞ and prints the
⍝ result or ERR.  All arithmetic is total: invalid cases are filtered by
⍝ validity flags before printing, so no DOMAIN ERROR can escape.
⍝
⍝ numok: 1 iff the token is an optional sign followed by digits/dot with at
⍝        most one dot and at least one digit.
⍝ val  : numeric value of a token (total for every character vector).
⍝ fmt  : formats a number and maps APL's high minus (¯) to ASCII '-'.
⍝ run  : tokenises the line, validates, computes and formats.

⎕IO←0
⎕ML←1
⎕PP←15
numok←{t←'x',⍵ ⋄ s←((1↓t),' ')[0] ⋄ b←(1+s∊'+-')↓t ⋄ (0<⍴b)∧(∧/b∊'0123456789.')∧(1≥+/'.'=b)∧(0<+/b∊'0123456789')}
val←{t←'x',⍵ ⋄ s←((1↓t),' ')[0] ⋄ b←(1+s∊'+-')↓t ⋄ d←'.'=b ⋄ k←d⍳1 ⋄ dg←(b∊'0123456789')×'0123456789'⍳b ⋄ (1-2×s='-')×+/dg×10*(k-1+((⍳⍴b)>k))-⍳⍴b}
fmt←{s←⍕⍵ ⋄ ⎕UCS(⎕UCS s)-130×s='¯'}
    ∇ r←run line;t;op;op0;a;b;v;z;aa;t0;tc;m;sg;p
[1] r←'ERR'
[2] t←(~' '=line)⊆line
[3] v←3=⍴t
[4] t←3↑t,(3⍴⊂'')
[5] op←t[1]
[6] op0←(op,' ')[0]
[7] v←v∧(1=⍴op)∧op0∊'+-*/^'
[8] v←v∧numok t[0]
[9] v←v∧numok t[2]
[10] a←val t[0]
[11] b←val t[2]
[12] z←a÷b+b=0
[13] aa←|a+(a=0)
[14] t0←b×⍟aa
[15] tc←t0×t0≥-700
[16] tc←tc×t0≤709.78
[17] m←(*tc)×t0≥-700
[18] sg←b≠2×⌊b÷2
[19] sg←sg∧a<0
[20] p←1-2×sg
[21] p←p×m
[22] p←(a=0)⌷p ((b=0)⌷0 1)
[23] r←a+b
[24] r←(op0='-')⌷r (a-b)
[25] r←(op0='×')⌷r (a×b)
[26] r←(op0='÷')⌷r z
[27] r←(op0='*')⌷r p
[28] v←v∧(op0≠'÷')∨b≠0
[29] v←v∧(op0≠'*')∨(t0≤709.78)∧((a≥0)∨b=⌊b)
[30] v←v∧(op0≠'*')∨((a≠0)∨b≥0)
[31] r←v⌷'ERR' (fmt r)
    ∇
⎕←run ⍞
