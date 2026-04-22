/* bigintadd.s */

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

/* stack stuff for BigInt_larger */
.equ OLARGER_SIZE, 32
.equ OLLENGTH1, 16
.equ OLLENGTH2, 24          /* second length param */

/* BigInt_add - stack frame offsets */
.equ OADD_SIZE, 96
.equ ulCarry, 16
.equ ulSum, 24
.equ lIndex, 32
.equ lSumLen, 40            /* was lSumLength, shortened */
.equ addend1, 48
.equ addend2, 56
.equ oSUM, 64               /* pointer to result BigInt */

/*--------------------------------------------------------------------*/

BigInt_larger:
    sub sp, sp, OLARGER_SIZE
    str x30, [sp]
    str x29, [sp, 8]
    mov x29, sp

    str x0, [sp, OLLENGTH1]
    str x1, [sp, OLLENGTH2]

    ldr x0, [sp, OLLENGTH1]
    ldr x1, [sp, OLLENGTH2]

    /* just return whichever is bigger */
    cmp x1, x0              /* flipped comparison */
    blt larger_end           /* if lLength2 < lLength1, x0 already correct */
    ldr x0, [sp, OLLENGTH2]

larger_end:
    ldr x30, [sp]
    ldr x29, [sp, 8]
    add sp, sp, OLARGER_SIZE
    ret

/*--------------------------------------------------------------------*/

BigInt_add:
    sub sp, sp, OADD_SIZE
    str x30, [sp]
    str x29, [sp, 8]
    mov x29, sp

    str x0, [sp, addend1]
    str x1, [sp, addend2]
    str x2, [sp, oSUM]

    /* get the larger length */
    ldr x0, [sp, addend1]
    ldr x0, [x0, LLENGTH]
    ldr x1, [sp, addend2]
    ldr x1, [x1, LLENGTH]
    bl BigInt_larger
    str x0, [sp, lSumLen]

    /* zero out oSum->aulDigits only if needed */
    ldr x1, [sp, lSumLen]
    ldr x0, [sp, oSUM]
    ldr x0, [x0, LLENGTH]
    cmp x0, x1
    ble no_memset

    ldr x0, [sp, oSUM]
    add x0, x0, AULDIGITS
    mov x1, 0
    mov x2, MAX_DIGITS
    lsl x2, x2, 3
    bl memset

no_memset:
    mov x0, 0
    str x0, [sp, ulCarry]
    str x0, [sp, lIndex]     /* init both carry and index together */

loop:
    ldr x0, [sp, lIndex]
    ldr x1, [sp, lSumLen]
    cmp x0, x1
    bge end_loop

    /* ulSum starts as carry, then carry resets */
    ldr x0, [sp, ulCarry]
    str x0, [sp, ulSum]
    mov x0, 0
    str x0, [sp, ulCarry]

    /* addend1 digit */
    ldr x0, [sp, addend1]
    add x0, x0, AULDIGITS
    ldr x1, [sp, lIndex]
    ldr x2, [x0, x1, lsl 3]
    ldr x0, [sp, ulSum]
    add x0, x0, x2
    str x0, [sp, ulSum]
    cmp x0, x2
    bhs no_carry1
    mov x0, 1
    str x0, [sp, ulCarry]
no_carry1:

    /* addend2 digit */
    ldr x0, [sp, addend2]
    add x0, x0, AULDIGITS
    ldr x1, [sp, lIndex]
    ldr x2, [x0, x1, lsl 3]
    ldr x0, [sp, ulSum]
    add x0, x0, x2
    str x0, [sp, ulSum]
    cmp x0, x2
    bhs no_carry2
    mov x0, 1
    str x0, [sp, ulCarry]
no_carry2:

    /* store result digit and advance index */
    ldr x0, [sp, oSUM]
    add x0, x0, AULDIGITS
    ldr x1, [sp, lIndex]
    ldr x2, [sp, ulSum]
    str x2, [x0, x1, lsl 3]

    ldr x0, [sp, lIndex]
    add x0, x0, 1
    str x0, [sp, lIndex]
    b loop

end_loop:
    ldr x0, [sp, ulCarry]
    cbz x0, no_final_carry

    /* check overflow before writing carry digit */
    ldr x0, [sp, lSumLen]
    mov x1, MAX_DIGITS
    cmp x0, x1
    bne not_overflow
    mov x0, FALSE
    b add_end

not_overflow:
    ldr x1, [sp, lSumLen]
    ldr x0, [sp, oSUM]
    add x0, x0, AULDIGITS
    mov x2, 1
    str x2, [x0, x1, lsl 3]  /* oSum->aulDigits[lSumLen] = 1 */

    ldr x0, [sp, lSumLen]
    add x0, x0, 1
    str x0, [sp, lSumLen]

no_final_carry:
    ldr x0, [sp, oSUM]
    ldr x1, [sp, lSumLen]
    str x1, [x0, LLENGTH]

    mov x0, TRUE

add_end:
    ldr x30, [sp]
    ldr x29, [sp, 8]
    add sp, sp, OADD_SIZE
    ret
