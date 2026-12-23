// 100Calc cell 052 - AArch64 GNU assembly (Linux).
// Library cell: double calc_cell(double a, char op, double b)
//   a in d0, op in w0, b in d1  ->  result in d0 (NaN marks failure).

    .text
    .global calc_cell
    .type calc_cell, %function
calc_cell:
    cmp w0, #'+'
    beq .Ladd
    cmp w0, #'-'
    beq .Lsub
    cmp w0, #'*'
    beq .Lmul
    cmp w0, #'/'
    beq .Ldiv
    cmp w0, #'^'
    beq .Lpower
    b .Lbad
.Ladd:
    fadd d0, d0, d1
    b .Lcheck
.Lsub:
    fsub d0, d0, d1
    b .Lcheck
.Lmul:
    fmul d0, d0, d1
    b .Lcheck
.Ldiv:
    fdiv d0, d0, d1
    b .Lcheck
.Lpower:
    str x30, [sp, #-16]!
    bl pow
    ldr x30, [sp], #16
.Lcheck:
    fsub d2, d0, d0
    fcmp d2, #0.0
    bne .Lbad
    ret
.Lbad:
    fmov d0, xzr
    fdiv d0, d0, d0
    ret
