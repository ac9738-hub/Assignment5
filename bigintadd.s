/* bigintadd.s */

.section .text
.global BigInt_larger
.global BigInt_add

/* Constants */
.equ TRUE, 1
.equ FALSE, 0
.equ MAX_DIGITS, 32768

/* BigInt struct field offsets */
.equ LLENGTH, 0
.equ AULDIGITS, 8

/* BigInt_larger stack offsets */
.equ OLARGER_SIZE, 32
.equ OUILEFT_LARGER, 16
.equ OUIRIGHT_LARGER, 24

/* BigInt_add stack offsets */
.equ OADD_SIZE, 80
.equ ULCARRY, 16
.equ ULSUMDIGIT, 24
.equ ULINDEX, 32
.equ ULLARGER, 40
.equ OADDEND1, 48
.equ OADDEND2, 56
.equ OSUM, 64

BigInt_larger:
    sub sp, sp, OLARGER_SIZE
    str x30, [sp, 0]
    str x29, [sp, 8]
    mov x29, sp

    str x0, [sp, OUILEFT_LARGER]
    str x1, [sp, OUIRIGHT_LARGER]

    ldr x0, [sp, OUILEFT_LARGER]
    ldr x1, [sp, OUIRIGHT_LARGER]
    cmp x0, x1
    blt larger_else

    ldr x0, [sp, OUILEFT_LARGER]
    b larger_end

larger_else:
    ldr x0, [sp, OUIRIGHT_LARGER]

larger_end:
    ldr x30, [sp, 0]
    ldr x29, [sp, 8]
    add sp, sp, OLARGER_SIZE
    ret

BigInt_add:
    sub sp, sp, OADD_SIZE
    str x30, [sp, 0]
    str x29, [sp, 8]
    mov x29, sp

    str x0, [sp, OADDEND1]
    str x1, [sp, OADDEND2]
    str x2, [sp, OSUM]

    /* ulLarger = BigInt_larger(addend1->lLength, addend2->lLength) */
    ldr x0, [sp, OADDEND1]
    ldr x0, [x0, LLENGTH]
    ldr x1, [sp, OADDEND2]
    ldr x1, [x1, LLENGTH]
    bl BigInt_larger
    str x0, [sp, ULLARGER]

    /* sum->lLength = ulLarger */
    ldr x0, [sp, OSUM]
    ldr x1, [sp, ULLARGER]
    str x1, [x0, LLENGTH]

    /* ulCarry = 0, ulIndex = 0 */
    mov x0, 0
    str x0, [sp, ULCARRY]
    str x0, [sp, ULINDEX]

loop:
    ldr x0, [sp, ULINDEX]
    ldr x1, [sp, ULLARGER]
    cmp x0, x1
    bhs end_loop

    /* ulSumDigit = ulCarry */
    ldr x0, [sp, ULCARRY]
    str x0, [sp, ULSUMDIGIT]

    /* ulCarry = 0 */
    mov x0, 0
    str x0, [sp, ULCARRY]

    /* ulSumDigit += addend1->aulDigits[ulIndex] */
    ldr x0, [sp, OADDEND1]
    add x0, x0, AULDIGITS
    ldr x1, [sp, ULINDEX]
    ldr x0, [x0, x1, lsl 3]
    ldr x1, [sp, ULSUMDIGIT]
    adds x1, x1, x0         /* adds sets carry flag */
    str x1, [sp, ULSUMDIGIT]
    bcc no_carry1
    mov x0, 1
    str x0, [sp, ULCARRY]
no_carry1:

    /* ulSumDigit += addend2->aulDigits[ulIndex] */
    ldr x0, [sp, OADDEND2]
    add x0, x0, AULDIGITS
    ldr x1, [sp, ULINDEX]
    ldr x0, [x0, x1, lsl 3]
    ldr x1, [sp, ULSUMDIGIT]
    adds x1, x1, x0         /* adds sets carry flag */
    str x1, [sp, ULSUMDIGIT]
    bcc no_carry2
    mov x0, 1
    str x0, [sp, ULCARRY]
no_carry2:

    /* sum->aulDigits[ulIndex] = ulSumDigit */
    ldr x0, [sp, OSUM]
    add x0, x0, AULDIGITS
    ldr x1, [sp, ULINDEX]
    ldr x2, [sp, ULSUMDIGIT]
    str x2, [x0, x1, lsl 3]

    /* ulIndex++ */
    ldr x0, [sp, ULINDEX]
    add x0, x0, 1
    str x0, [sp, ULINDEX]
    b loop

end_loop:
    /* if ulCarry, sum->lLength++ */
    ldr x0, [sp, ULCARRY]
    cbz x0, no_final_carry
    ldr x0, [sp, OSUM]
    ldr x1, [x0, LLENGTH]
    add x1, x1, 1
    str x1, [x0, LLENGTH]
no_final_carry:

    mov x0, TRUE
    ldr x30, [sp, 0]
    ldr x29, [sp, 8]
    add sp, sp, OADD_SIZE
    ret