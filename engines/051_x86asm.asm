; 100Calc cell 051 - x86-64 System V assembly (NASM syntax, Linux).
; Library cell: double calc_cell(double a, char op, double b)
;   a in xmm0, op in dil, b in xmm1  ->  result in xmm0 (NaN marks failure).

default rel
extern pow
global calc_cell

section .text

%macro TRY 2
    cmp dil, %1
    je %2
%endmacro

%macro BIN 2
%1:
    %2 xmm0, xmm1
    jmp .check
%endmacro

calc_cell:
    TRY '+', .add
    TRY '-', .sub
    TRY '*', .mul
    TRY '/', .div
    TRY '^', .power
    jmp .bad
    BIN .add, addsd
    BIN .sub, subsd
    BIN .mul, mulsd
    BIN .div, divsd
.power:
    sub rsp, 8
    call pow
    add rsp, 8
.check:
    movsd xmm1, xmm0
    subsd xmm1, xmm0
    xorpd xmm2, xmm2
    ucomisd xmm1, xmm2
    jp .bad
    jne .bad
    ret
.bad:
    xorpd xmm0, xmm0
    divsd xmm0, xmm0
    ret
