;
; 2026, Rumbledethumps
;
; void __fastcall__ cvlinexy (unsigned char x, unsigned char y, unsigned char length);
; void __fastcall__ cvline (unsigned char length);
;

        .export         _cvlinexy, _cvline

        .import         gotoxy, conio_glyph, conio_cup
        .import         conio_y, conio_h
        .importzp       tmp1

        .include        "rp6502_cc65.inc"

_cvlinexy:
        pha
        jsr     gotoxy
        pla

_cvline:
        sta     tmp1
        cmp     #0
        beq     @done
@next:  lda     #CH_VLINE
        jsr     conio_glyph
        lda     conio_y
        inc     a
        cmp     conio_h
        bcs     @move           ; The last row: stay on it
        sta     conio_y
@move:  jsr     conio_cup
        dec     tmp1
        bne     @next
@done:  rts
