/* bigintaddopt.s */
.section .text
.global BigInt_larger
.global BigInt_add

/* constants */
.equ TRUE, 1
.equ FALSE, 0
.equ MAX_DIGITS, 32768

/* offsets for BigInt struct */
.equ LLENGTH, 0
.equ AULDIGITS, 8

/* BigInt_larger registers */
lLength1    .req x19
lLength2    .req x20

/* BigInt_add registers */
oAddend1    .req x19
oAddend2    .req x20
oSum        .req x21
lSumLen     .req x22
myCarry     .req x23
lIndex      .req x24
tempSum     .req x25

/*--------------------------------------------------------------------*/
BigInt_larger:
    sub sp, sp, 32
    str x30, [sp]
    str x29, [sp, 8]
    str x19, [sp, 16]
    str x20, [sp, 24]
    mov x29, sp

    mov lLength1, x0
    mov lLength2, x1

    cmp lLength2, lLength1
    blt done_larger
    mov lLength1, lLength2      /* return len2 if its bigger */
done_larger:
    mov x0, lLength1
    ldr x30, [sp]
    ldr x29, [sp, 8]
    ldr x19, [sp, 16]
    ldr x20, [sp, 24]
    add sp, sp, 32
    ret

/*--------------------------------------------------------------------*/
BigInt_add:
    sub sp, sp, 80
    str x30, [sp]
    str x29, [sp, 8]
    str x19, [sp, 16]
    str x20, [sp, 24]
    str x21, [sp, 32]
    str x22, [sp, 40]
    str x23, [sp, 48]
    str x24, [sp, 56]
    str x25, [sp, 64]
    mov x29, sp

    mov oAddend1, x0
    mov oAddend2, x1
    mov oSum, x2

    /* find bigger length */
    ldr x0, [oAddend1, LLENGTH]
    ldr x1, [oAddend2, LLENGTH]
    bl BigInt_larger
    mov lSumLen, x0

    /* zero out oSum->aulDigits if its longer than sumLen */
    ldr x0, [oSum, LLENGTH]
    cmp x0, lSumLen
    ble skip_zero
    mov x0, oSum
    add x0, x0, AULDIGITS
    mov x1, 0
    mov x2, MAX_DIGITS
    lsl x2, x2, 3
    bl memset

skip_zero:
    mov myCarry, 0
    mov lIndex, 0

addloop:
    cmp lIndex, lSumLen
    bge addloop_end

    mov tempSum, myCarry        /* tempSum = myCarry */
    mov myCarry, 0              /* reset myCarry */

    /* grab digit from addend1 */
    add x0, oAddend1, AULDIGITS
    ldr x2, [x0, lIndex, lsl 3]
    add tempSum, tempSum, x2
    cmp tempSum, x2
    bhs no_carry1
    mov myCarry, 1
no_carry1:

    /* grab digit from addend2 */
    add x0, oAddend2, AULDIGITS
    ldr x2, [x0, lIndex, lsl 3]
    add tempSum, tempSum, x2
    cmp tempSum, x2
    bhs no_carry2
    mov myCarry, 1
no_carry2:

    /* write tempSum into oSum */
    add x0, oSum, AULDIGITS
    str tempSum, [x0, lIndex, lsl 3]
    add lIndex, lIndex, 1
    b addloop

addloop_end:
    cbz myCarry, no_leftover_carry

    /* overflow check */
    mov x0, MAX_DIGITS
    cmp lSumLen, x0
    bne fits
    mov x0, FALSE
    b done_add

fits:
    add x0, oSum, AULDIGITS
    mov x1, 1
    str x1, [x0, lSumLen, lsl 3]   /* aulDigits[lSumLen] = 1 */
    add lSumLen, lSumLen, 1

no_leftover_carry:
    str lSumLen, [oSum, LLENGTH]    /* oSum->lLength = lSumLen */
    mov x0, TRUE

done_add:
    ldr x30, [sp]
    ldr x29, [sp, 8]
    ldr x19, [sp, 16]
    ldr x20, [sp, 24]
    ldr x21, [sp, 32]
    ldr x22, [sp, 40]
    ldr x23, [sp, 48]
    ldr x24, [sp, 56]
    ldr x25, [sp, 64]
    add sp, sp, 80
    ret