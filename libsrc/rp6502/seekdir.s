;
; void __fastcall__ seekdir (DIR* dir, long offs);
;

        .export         _seekdir

        .import         _f_seekdir
        .import         pusheax, incsp2

        .importzp       c_sp, ptr1

        .include        "dir.inc"

_seekdir:
        jsr     pusheax         ; loc for f_seekdir, on top of dir
        ldy     #4
        lda     (c_sp),y
        sta     ptr1
        iny
        lda     (c_sp),y
        sta     ptr1+1
        ldy     #DIR::DES
        lda     (ptr1),y
        ldx     #0
        jsr     _f_seekdir
        jmp     incsp2          ; Drop dir
