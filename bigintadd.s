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

    str x0, [sp, OLLENGTH1]   /* save lLength1 */
    str x1, [sp, OLLENGTH2]   /* save lLength2 */

    ldr x0, [sp, OLLENGTH1]
    ldr x1, [sp, OLLENGTH2]
    cmp x0, x1
    ble larger_else

    /* x0 already has lLength1 */
    ldr x0, [sp, OLLENGTH1]
    b larger_end

larger_else:
    ldr x0, [sp, OLLENGTH2]  /* return lLength2 */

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

    /* store the three params */
    str x0, [sp, addend1]
    str x1, [sp, addend2]
    str x2, [sp, oSUM]

    /* call BigInt_larger to find longer of the two */
    ldr x0, [sp, addend1]
    ldr x0, [x0, LLENGTH]
    ldr x1, [sp, addend2]
    ldr x1, [x1, LLENGTH]
    bl BigInt_larger
    str x0, [sp, lSumLen]    /* store result */

    /* check if we need to zero out oSum->aulDigits */
    ldr x0, [sp, oSUM]
    ldr x0, [x0, LLENGTH]
    ldr x1, [sp, lSumLen]
    cmp x0, x1
    ble no_memset             /* skip if oSum isn't longer */

    /* zero it out */
    ldr x0, [sp, oSUM]
    add x0, x0, AULDIGITS
    mov x1, 0
    mov x2, MAX_DIGITS
    lsl x2, x2, 3            /* *8 bytes each */
    bl memset

no_memset:
    /* init carry and loop index */
    mov x0, 0
    str x0, [sp, ulCarry]

    mov x0, 0
    str x0, [sp, lIndex]

loop:
    ldr x0, [sp, lIndex]
    ldr x1, [sp, lSumLen]
    cmp x0, x1
    bge end_loop              /* done if lIndex >= lSumLen */

    /* ulSum = ulCarry to start */
    ldr x0, [sp, ulCarry]
    str x0, [sp, ulSum]

    mov x0, 0
    str x0, [sp, ulCarry]    /* reset carry */

    /* add digit from addend1 */
    ldr x0, [sp, addend1]
    add x0, x0, AULDIGITS
    ldr x1, [sp, lIndex]
    ldr x2, [x0, x1, lsl 3]  /* oAddend1->aulDigits[lIndex] */
    ldr x0, [sp, ulSum]
    add x0, x0, x2
    str x0, [sp, ulSum]

    /* carry check for addend1 */
    cmp x0, x2
    bhs no_carry1
    mov x0, 1
    str x0, [sp, ulCarry]
no_carry1:

    /* now add digit from addend2 */
    ldr x0, [sp, addend2]
    add x0, x0, AULDIGITS
    ldr x1, [sp, lIndex]
    ldr x2, [x0, x1, lsl 3]
    ldr x0, [sp, ulSum]
    add x0, x0, x2
    str x0, [sp, ulSum]

    /* carry check for addend2 */
    cmp x0, x2
    bhs no_carry2
    mov x0, 1
    str x0, [sp, ulCarry]
no_carry2:

    /* write ulSum into oSum->aulDigits[lIndex] */
    ldr x0, [sp, oSUM]
    add x0, x0, AULDIGITS
    ldr x1, [sp, lIndex]
    ldr x2, [sp, ulSum]
    str x2, [x0, x1, lsl 3]

    /* lIndex = lIndex + 1 */
    ldr x0, [sp, lIndex]
    add x0, x0, 1
    str x0, [sp, lIndex]
    b loop

end_loop:
    /* handle leftover carry */
    ldr x0, [sp, ulCarry]
    cbz x0, no_final_carry    /* if carry == 0, skip */

    /* overflow check */
    ldr x0, [sp, lSumLen]
    mov x1, MAX_DIGITS
    cmp x0, x1
    bne not_overflow
    mov x0, FALSE             /* return FALSE if we'd overflow */
    b add_end

not_overflow:
    /* put the carry digit in */
    ldr x0, [sp, oSUM]
    add x0, x0, AULDIGITS
    ldr x1, [sp, lSumLen]
    mov x2, 1
    str x2, [x0, x1, lsl 3]

    ldr x0, [sp, lSumLen]
    add x0, x0, 1
    str x0, [sp, lSumLen]

no_final_carry:
    /* update oSum length field */
    ldr x0, [sp, oSUM]
    ldr x1, [sp, lSumLen]
    str x1, [x0, LLENGTH]

    mov x0, TRUE              /* success */

add_end:
    ldr x30, [sp]
    ldr x29, [sp, 8]
    add sp, sp, OADD_SIZE
    ret
