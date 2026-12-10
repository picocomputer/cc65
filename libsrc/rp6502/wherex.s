;
; 2026, Rumbledethumps
;
; unsigned char wherex (void);
;

        .export         _wherex

        .import         conio_x

_wherex:
        lda     conio_x
        ldx     #0
        rts
