;
; 2026, Rumbledethumps
;
; unsigned char wherey (void);
;

        .export         _wherey

        .import         conio_y

_wherey:
        lda     conio_y
        ldx     #0
        rts
