;
; void __fastcall__ rewinddir (DIR* dir);
;

        .export         _rewinddir

        .import         _f_rewinddir

        .importzp       ptr1

        .include        "dir.inc"

_rewinddir:
        sta     ptr1
        stx     ptr1+1
        ldy     #DIR::DES
        lda     (ptr1),y
        ldx     #0
        jmp     _f_rewinddir
