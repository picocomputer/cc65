;
; long __fastcall__ telldir (DIR* dir);
;

        .export         _telldir

        .import         _f_telldir

        .importzp       ptr1

        .include        "dir.inc"

_telldir:
        sta     ptr1
        stx     ptr1+1
        ldy     #DIR::DES
        lda     (ptr1),y
        ldx     #0
        jmp     _f_telldir
