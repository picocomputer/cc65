;
; struct dirent* __fastcall__ readdir (DIR* dir);
;
; struct dirent has the layout of f_stat_t, so the OS fills the entry of the
; DIR and nothing is converted.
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
        lda     ptr2
        ldx     ptr2+1
        rts
@null:  lda     #0
        tax
        rts
