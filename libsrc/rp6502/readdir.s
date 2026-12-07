;
; struct dirent* __fastcall__ readdir (DIR* dir);
;
; struct dirent is d_ino, then the layout of f_stat_t. The OS fills the
; f_stat_t part of the DIR in place, and readdir returns the address of d_ino.
;

        .export         _readdir

        .import         _f_readdir
        .import         pushax

        .importzp       ptr1, ptr2

        .include        "dir.inc"

_readdir:
        sta     ptr1
        stx     ptr1+1
        clc
        adc     #DIR::ENTRY
        bcc     @entry
        inx
@entry: sta     ptr2            ; f_readdir leaves ptr2 alone
        stx     ptr2+1
        jsr     pushax          ; dirent
        ldy     #DIR::DES
        lda     (ptr1),y
        ldx     #0
        jsr     _f_readdir
        cpx     #$FF
        beq     @null           ; errno set by OS
        ldy     #F_STAT::FNAME
        lda     (ptr2),y
        beq     @null           ; An empty name is the end of the directory
        lda     ptr2            ; The dirent starts at d_ino
        sec
        sbc     #DIR::ENTRY - DIR::INO
        ldx     ptr2+1
        bcs     @ret
        dex
@ret:   rts
@null:  lda     #0
        tax
        rts
