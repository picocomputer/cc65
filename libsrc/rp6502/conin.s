;
; 2026, Rumbledethumps
;
; Input from the terminal for conio.
;

        .export         conio_in, conio_num

        .importzp       tmp1, tmp2

        .include        "rp6502.inc"

; The bytes of an escape sequence arrive together. A wait this long for the
; next one, in 1/100 seconds, means that it is not coming.

TIMEOUT = 10

; Wait for a byte. Returns it in A with carry clear, or carry set when none
; came in time.

conio_in:
        jsr     clock
        sta     tmp2
@wait:  bit     RIA_READY
        bvs     @ready
        jsr     clock
        sec
        sbc     tmp2
        cmp     #TIMEOUT
        bcc     @wait
        rts
@ready: lda     RIA_RX
        clc
        rts

clock:  lda     #RIA_ATTR_CLK_RUN_CS
        sta     RIA_A
        lda     #RIA_OP_ATTR_GET
        sta     RIA_OP
        jmp     RIA_SPIN

; Read a decimal number. Returns it in X, and the byte that ended it in A
; with carry clear. Carry set when the bytes stopped coming.

conio_num:
        stz     tmp1
@next:  jsr     conio_in
        bcs     @done
        ldx     tmp1
        cmp     #'0'
        bcc     @end
        cmp     #'9'+1
        bcs     @end
        and     #$0F
        pha
        txa                     ; Times ten
        asl     a
        asl     a
        clc
        adc     tmp1
        asl     a
        sta     tmp1
        pla
        clc
        adc     tmp1
        sta     tmp1
        bra     @next
@end:   clc
@done:  rts
