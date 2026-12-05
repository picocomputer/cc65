;
; 2026, Rumbledethumps
;
; void __fastcall__ cputcxy (unsigned char x, unsigned char y, char c);
; void __fastcall__ cputc (char c);
; void __fastcall__ gotoxy (unsigned char x, unsigned char y);
;
; conio writes to the terminal with escape sequences and keeps the cursor
; position here. A program that uses conio starts with the screen cleared,
; and moves the cursor with conio only.
;

        .constructor    initconio

        .export         _cputcxy, _cputc, gotoxy, _gotoxy
        .export         conio_x, conio_y, conio_w, conio_h
        .export         conio_glyph, conio_cup

        .import         popa, _clrscr
        .import         conio_out, conio_csi, conio_dec, conio_cursor

        .include        "rp6502.inc"
        .include        "rp6502_cc65.inc"

; The constructors run before BSS is cleared.

.segment "INIT"

conio_x:        .res 1
conio_y:        .res 1
conio_w:        .res 1
conio_h:        .res 1

.segment "ONCE"

initconio:
        lda     #'l'            ; conio starts with the cursor off
        jsr     conio_cursor

        lda     #$1B            ; Line drawing into G1
        jsr     conio_out
        lda     #')'
        jsr     conio_out
        lda     #'0'
        jsr     conio_out

        jmp     _clrscr

.code

_cputcxy:
        pha
        jsr     gotoxy
        pla

_cputc: cmp     #$0D
        beq     @cr
        cmp     #$0A
        beq     @lf
        jsr     conio_glyph
        inc     conio_x
        lda     conio_x
        cmp     conio_w
        bcc     done
        stz     conio_x

; The terminal holds the cursor on the last column until the next character.
; On the last row that is left alone, so that a character in the corner of
; the screen does not scroll it; the next character does. On any other row
; the cursor moves now, so that the terminal agrees with wherex().

        lda     conio_y
        inc     a
        cmp     conio_h
        bcs     done
        sta     conio_y
        bra     conio_cup

@cr:    stz     conio_x
        jmp     conio_out

@lf:    jsr     conio_out
        lda     conio_y
        inc     a
        cmp     conio_h
        bcs     conio_cup       ; Scrolled. The column is lost if a wrap was held.
        sta     conio_y
done:   rts

gotoxy: jsr     popa

_gotoxy:
        sta     conio_y
        jsr     popa
        sta     conio_x

; Move the cursor of the terminal to the position kept here.

conio_cup:
        jsr     conio_csi
        lda     conio_y
        inc     a
        jsr     conio_dec
        lda     #';'
        jsr     conio_out
        lda     conio_x
        inc     a
        jsr     conio_dec
        lda     #'H'
        jmp     conio_out

; Show the character in A at the cursor. Every byte but line drawing goes to
; the terminal as it is, so a program can send an escape sequence.

conio_glyph:
        cmp     #CH_HLINE
        bcc     @out
        cmp     #CH_CROSS+1
        bcs     @out
        tax
        lda     #$0E            ; SO, G1
        jsr     conio_out
        lda     lines-CH_HLINE,x
        jsr     conio_out
        lda     #$0F            ; SI, G0
@out:   jmp     conio_out

.rodata

lines:  .byte   "qxlkmjwvtun"
