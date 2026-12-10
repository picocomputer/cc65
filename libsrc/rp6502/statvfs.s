;
; int __fastcall__ statvfs (const char* pathname, struct statvfs* buf);
;
; The OS counts the space of a drive in blocks of 512 bytes.
;

        .export         _statvfs

        .import         _f_getfree
        .import         pushax

        .importzp       ptr4

        .include        "statvfs.inc"

_statvfs:
        sta     ptr4
        stx     ptr4+1          ; buf, f_getfree leaves ptr4 alone
        lda     #0
        ldy     #.sizeof(statvfs)-1
@clear: sta     (ptr4),y
        dey
        bpl     @clear

; pathname is on the stack already, as the drive of f_getfree.
        lda     ptr4
        clc
        adc     #statvfs::f_bfree
        bcc     @free
        inx
@free:  jsr     pushax          ; free
        lda     ptr4
        ldx     ptr4+1
        clc
        adc     #statvfs::f_blocks
        bcc     @total
        inx
@total: jsr     _f_getfree
        cpx     #$FF
        beq     @done           ; errno set by OS

        .assert statvfs::f_bavail = statvfs::f_bfree + 4, error
        ldy     #statvfs::f_bfree
        ldx     #4
@avail: lda     (ptr4),y        ; f_bavail = f_bfree
        iny
        iny
        iny
        iny
        sta     (ptr4),y
        dey
        dey
        dey
        dex
        bne     @avail
        lda     #>512
        ldy     #statvfs::f_bsize+1
        sta     (ptr4),y
        ldy     #statvfs::f_frsize+1
        sta     (ptr4),y
        lda     #255            ; Longest name
        ldy     #statvfs::f_namemax
        sta     (ptr4),y
        lda     #ST_NOSUID      ; FAT has no set-user-ID bits
        ldy     #statvfs::f_flag
        sta     (ptr4),y
        txa                     ; success is 0
@done:  rts
