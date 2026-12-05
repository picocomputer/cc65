;
; 2026, Rumbledethumps
;
; void __fastcall__ gotox (unsigned char x);
;

        .export         _gotox

        .import         conio_x, conio_cup

_gotox:
        sta     conio_x
        jmp     conio_cup
