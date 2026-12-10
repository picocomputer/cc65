;
; int __fastcall__ closedir (DIR* dir);
;

        .export         _closedir

        .import         _f_closedir
        .import         _free

        .importzp       ptr1

        .include        "dir.inc"

_closedir:
        sta     ptr1
        stx     ptr1+1
        ldy     #DIR::DES
        lda     (ptr1),y
        pha
        lda     ptr1
        ldx     ptr1+1
        jsr     _free
        pla
        ldx     #0
        jmp     _f_closedir
