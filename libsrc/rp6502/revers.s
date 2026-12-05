;
; 2026, Rumbledethumps
;
; unsigned char __fastcall__ revers (unsigned char onoff);
;

        .export         _revers

        .import         conio_out, conio_csi, conio_dec

_revers:
        ldx     #27             ; SGR 27, reverse off
        cmp     #0
        beq     @set
        ldx     #7              ; SGR 7, reverse on
        lda     #1
@set:   ldy     on
        sta     on
        phy                     ; The old setting
        phx
        jsr     conio_csi
        pla
        jsr     conio_dec
        lda     #'m'
        jsr     conio_out
        pla
        ldx     #0
        rts

.bss

on:     .res    1
