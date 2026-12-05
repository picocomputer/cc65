;
; 2026, Rumbledethumps
;
; Output to the terminal for conio.
;

        .export         conio_out, conio_csi, conio_dec, conio_cursor

        .include        "rp6502.inc"

; Send A. Keeps A, X and Y.

conio_out:
        bit     RIA_READY
        bpl     conio_out
        sta     RIA_TX
        rts

; Send CSI. Keeps X and Y.

conio_csi:
        lda     #$1B
        jsr     conio_out
        lda     #'['
        bra     conio_out

; Show the cursor of the terminal with 'h' in A, or hide it with 'l'.

conio_cursor:
        pha
        jsr     conio_csi
        lda     #'?'
        jsr     conio_out
        lda     #25
        jsr     conio_dec
        pla
        bra     conio_out

; Send A as a decimal number.

conio_dec:
        ldy     #0              ; Counts the digits sent
        ldx     #'0'-1
        sec
@100:   inx
        sbc     #100
        bcs     @100
        adc     #100
        jsr     @digit
        ldx     #'0'-1
        sec
@10:    inx
        sbc     #10
        bcs     @10
        adc     #10+'0'
        jsr     @digit
        bra     conio_out

@digit: cpx     #'0'
        bne     @send
        cpy     #0
        beq     @done           ; A leading zero
@send:  iny
        pha
        txa
        jsr     conio_out
        pla
@done:  rts
