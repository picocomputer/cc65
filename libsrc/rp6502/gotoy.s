;
; 2026, Rumbledethumps
;
; void __fastcall__ gotoy (unsigned char y);
;

        .export         _gotoy

        .import         conio_y, conio_cup

_gotoy:
        sta     conio_y
        jmp     conio_cup
