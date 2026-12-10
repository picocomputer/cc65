;
; 2026, Rumbledethumps
;
; void __fastcall__ cclearxy (unsigned char x, unsigned char y, unsigned char length);
; void __fastcall__ cclear (unsigned char length);
;

        .export         _cclearxy, _cclear

        .import         gotoxy, conio_repeat

_cclearxy:
        pha
        jsr     gotoxy
        pla

_cclear:
        ldx     #' '
        jmp     conio_repeat
