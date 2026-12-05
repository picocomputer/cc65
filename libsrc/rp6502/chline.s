;
; 2026, Rumbledethumps
;
; void __fastcall__ chlinexy (unsigned char x, unsigned char y, unsigned char length);
; void __fastcall__ chline (unsigned char length);
;

        .export         _chlinexy, _chline, conio_repeat

        .import         gotoxy, _cputc
        .importzp       tmp1

        .include        "rp6502_cc65.inc"

_chlinexy:
        pha
        jsr     gotoxy
        pla

_chline:
        ldx     #CH_HLINE

; Write the character in X, A times.

conio_repeat:
        sta     tmp1
        cmp     #0
        beq     @done
@next:  phx
        txa
        jsr     _cputc
        plx
        dec     tmp1
        bne     @next
@done:  rts
