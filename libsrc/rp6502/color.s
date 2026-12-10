;
; 2026, Rumbledethumps
;
; unsigned char __fastcall__ textcolor (unsigned char color);
; unsigned char __fastcall__ bgcolor (unsigned char color);
; unsigned char __fastcall__ bordercolor (unsigned char color);
;

        .export         _textcolor, _bgcolor, _bordercolor

        .import         return0
        .import         conio_out, conio_csi, conio_dec

        .include        "rp6502_cc65.inc"

_bordercolor    := return0      ; The terminal has no border

_textcolor:
        ldx     #0
        .byte   $2C             ; BIT abs, skips the next instruction

_bgcolor:
        ldx     #1
        ldy     colors,x
        sta     colors,x
        phy                     ; The old color
        pha
        txa
        clc
        adc     #'3'            ; SGR 38;5;n or 48;5;n
        pha
        jsr     conio_csi
        pla
        jsr     conio_out
        lda     #'8'
        jsr     conio_out
        lda     #';'
        jsr     conio_out
        lda     #'5'
        jsr     conio_out
        lda     #';'
        jsr     conio_out
        pla
        jsr     conio_dec
        lda     #'m'
        jsr     conio_out
        pla
        ldx     #0
        rts

.data

colors: .byte   COLOR_WHITE, COLOR_BLACK   ; What the terminal starts with
