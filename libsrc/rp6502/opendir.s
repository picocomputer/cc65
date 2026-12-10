;
; DIR* __fastcall__ opendir (const char* name);
;

        .export         _opendir

        .import         _f_opendir, _f_closedir
        .import         _malloc

        .importzp       ptr1

        .include        "dir.inc"
        .include        "errno.inc"

_opendir:
        jsr     _f_opendir      ; A/X = directory descriptor
        cpx     #$FF
        beq     @fail           ; errno set by OS
        pha
        lda     #<.sizeof(DIR)
        ldx     #>.sizeof(DIR)
        jsr     _malloc
        sta     ptr1
        stx     ptr1+1
        ora     ptr1+1
        beq     @nomem
        ldy     #DIR::DES
        pla
        sta     (ptr1),y
        iny
        lda     #0
        sta     (ptr1),y
        .assert DIR::INO = DIR::DES + 2, error
        iny
        lda     #1              ; d_ino, FAT has no inode numbers
        sta     (ptr1),y
        lda     #0
        iny
        sta     (ptr1),y
        iny
        sta     (ptr1),y
        iny
        sta     (ptr1),y
        lda     ptr1
        ldx     ptr1+1
        rts
@nomem: pla
        ldx     #0
        jsr     _f_closedir
        lda     #ENOMEM
        jsr     ___seterrno     ; A = 0
        tax
        rts
@fail:  inx                     ; NULL
        txa
        rts
