.section .rodata
fmt:    .string "%7ld %7ld %7ld\n"

        .section .bss
lLineCount: .skip 8
lWordCount: .skip 8
lCharCount: .skip 8
iInWord:    .skip 4
iChar:      .skip 4

        .section .text
        .global main

main:
        stp     x29, x30, [sp, -16]!
        mov     x29, sp

loop1:
        // iChar = getchar()
        bl      getchar
        adr     x1, iChar
        str     w0, [x1]

        // if (iChar == EOF) goto endloop1
        cmp     w0, -1
        beq     endloop1

        // lCharCount++
        adr     x0, lCharCount
        ldr     x1, [x0]
        add     x1, x1, 1
        str     x1, [x0]

        // if (isspace(iChar) == 0) goto else1
        adr     x0, iChar
        ldr     w0, [x0]
        bl      isspace
        cmp     w0, 0
        beq     else1

        // if (iInWord == 0) goto endif2
        adr     x0, iInWord
        ldr     w1, [x0]
        cmp     w1, 0
        beq     endif2

        // lWordCount++
        adr     x2, lWordCount
        ldr     x1, [x2]
        add     x1, x1, 1
        str     x1, [x2]

        // iInWord = FALSE
        mov     w3, 0
        str     w3, [x0]

endif2:
        b       endif1

else1:
        // if (iInWord != 0) goto endif3
        adr     x1, iInWord
        ldr     w2, [x1]
        cmp     w2, 0
        bne     endif3

        // iInWord = TRUE
        mov     w2, 1
        str     w2, [x1]

endif3:
endif1:
        // if (iChar != '\n') goto endif4
        adr     x3, iChar
        ldr     w4, [x3]
        cmp     w4, 10
        bne     endif4

        // lLineCount++
        adr     x5, lLineCount
        ldr     x6, [x5]
        add     x6, x6, 1
        str     x6, [x5]

endif4:
        // loop back
        b       loop1

endloop1:
        // if (iInWord == 0) goto endif5
        adr     x1, iInWord
        ldr     w2, [x1]
        cmp     w2, 0
        beq     endif5

        // lWordCount++
        adr     x0, lWordCount
        ldr     x1, [x0]
        add     x1, x1, 1
        str     x1, [x0]

endif5:
        // printf(fmt, lLineCount, lWordCount, lCharCount)
        adr     x0, fmt
        adr     x7, lLineCount
        ldr     x1, [x7]
        adr     x7, lWordCount
        ldr     x2, [x7]
        adr     x7, lCharCount
        ldr     x3, [x7]
        bl      printf

        mov     w0, 0
        ldp     x29, x30, [sp], 16
        ret