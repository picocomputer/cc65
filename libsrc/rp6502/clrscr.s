;
; 2026, Rumbledethumps
;
; void clrscr (void);
;

        .export         _clrscr

        .import         conio_x, conio_y, conio_w, conio_h
        .import         conio_out, conio_csi

        .include        "rp6502.inc"

_clrscr:
        lda     #RIA_ATTR_RLN_WIDTH
        jsr     attr
        sta     conio_w
        lda     #RIA_ATTR_RLN_HEIGHT
        jsr     attr
        sta     conio_h
        stz     conio_x
        stz     conio_y
        jsr     conio_csi
        lda     #'H'
        jsr     conio_out
        jsr     conio_csi
        lda     #'2'
        jsr     conio_out
        lda     #'J'
        jmp     conio_out

attr:   sta     RIA_A
        lda     #RIA_OP_ATTR_GET
        sta     RIA_OP
        jmp     RIA_SPIN
