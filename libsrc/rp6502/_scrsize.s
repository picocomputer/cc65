;
; 2026, Rumbledethumps
;
; Screen size in X and Y, for screensize().
;

        .export         screensize

        .import         conio_w, conio_h

screensize:
        ldx     conio_w
        ldy     conio_h
        rts
