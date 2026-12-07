;
; int __fastcall__ stat (const char* pathname, struct stat* statbuf);
;
; The OS returns a FAT directory entry. Its dates are local time, which
; mktime() of the OS turns into seconds. FAT keeps no time of last status
; change and the OS gives no time of last access, so st_ctim and st_atim are
; st_mtim. The fields that FAT has nothing for stay zero, except st_ino and
; st_nlink, which are always 1.
;

        .export         _stat

        .import         __ria_push_path, __ria_call_time
        .import         popax

        .importzp       ptr2, ptr3, ptr4, sreg

        .include        "errno.inc"
        .include        "rp6502.inc"
        .include        "stat.inc"

_stat:
        sta     ptr2
        stx     ptr2+1          ; statbuf
        lda     #0
        ldy     #.sizeof(stat)-1
@clear: sta     (ptr2),y
        dey
        bpl     @clear
        jsr     popax
        jsr     __ria_push_path
        bmi     @done
        lda     #RIA_OP_STAT
        sta     RIA_OP
        jsr     RIA_SPIN
        bmi     @done

; fsize lands in st_size. The four date and time words that follow it are
; held in st_atim, which is next, until they are converted.
        .assert stat::st_atim = stat::st_size + 4, error
        ldy     #stat::st_size
@pull:  lda     RIA_XSTACK
        sta     (ptr2),y
        iny
        cpy     #stat::st_atim + .sizeof(timespec)
        bne     @pull
        lda     RIA_XSTACK      ; fattrib
        stz     RIA_OP          ; RIA_OP_DROP_XSTACK, the names
        tax
        ldy     #stat::st_size+3
        lda     (ptr2),y
        bmi     @erange         ; Over LONG_MAX
        txa

        and     #$10            ; Directory
        beq     @reg
        lda     #S_IFDIR
        bra     @mode
@reg:   lda     #S_IFREG
@mode:  ldy     #stat::st_mode
        sta     (ptr2),y
        lda     #1              ; st_ino, FAT has no inode numbers
        ldy     #stat::st_ino
        sta     (ptr2),y
        ldy     #stat::st_nlink ; One link, FAT has no hard links
        sta     (ptr2),y

        ldy     #stat::st_atim  ; fdate, ftime
        ldx     #stat::st_mtim
        jsr     fattime
        bcs     @done

; Copy st_mtim down into st_ctim, then st_ctim into st_atim.
        .assert stat::st_ctim = stat::st_atim + .sizeof(timespec), error
        .assert stat::st_mtim = stat::st_ctim + .sizeof(timespec), error
        clc
        lda     ptr2
        adc     #.sizeof(timespec)
        sta     ptr3
        lda     ptr2+1
        adc     #0
        sta     ptr3+1
        ldy     #stat::st_ctim + .sizeof(timespec) - 1
@copy:  lda     (ptr3),y        ; The timespec above
        sta     (ptr2),y
        dey
        cpy     #stat::st_atim - 1
        bne     @copy
        lda     #0
        tax                     ; success is 0
@done:  rts
@erange:
        lda     #ERANGE         ; POSIX wants EOVERFLOW, which cc65 lacks
        jmp     ___directerrno

;--------------------------------------------------------------------------
; Convert the FAT date and time at offset Y of statbuf into the tv_sec at
; offset X of statbuf. A date of zero is no date, and leaves tv_sec zero.
; Failure:  A/X = -1, carry SET, errno set.

fattime:
        phx
        ldx     #0
@load:  lda     (ptr2),y
        sta     ptr3,x          ; ptr3 = date, ptr4 = time
        iny
        inx
        cpx     #4
        bne     @load
        lda     ptr3
        ora     ptr3+1
        beq     @none

; Push a struct tm, last member first, each high byte before its low byte.
        lda     #$FF            ; tm_isdst = -1, the OS decides
        sta     RIA_XSTACK
        sta     RIA_XSTACK
        ldx     #5              ; tm_yday, tm_wday, high byte of tm_year
@zero:  stz     RIA_XSTACK
        dex
        bne     @zero
        lda     ptr3+1          ; tm_year = (date >> 9) + 80
        lsr     a
        clc
        adc     #80
        sta     RIA_XSTACK
        lda     ptr3+1          ; tm_mon = ((date >> 5) & 15) - 1
        lsr     a
        lda     ptr3
        ror     a
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        sec
        sbc     #1
        tay
        lda     #0
        sbc     #0              ; -1 for the month 0 of a bad date
        sta     RIA_XSTACK
        sty     RIA_XSTACK
        stz     RIA_XSTACK      ; tm_mday = date & 31
        lda     ptr3
        and     #$1F
        sta     RIA_XSTACK
        stz     RIA_XSTACK      ; tm_hour = time >> 11
        lda     ptr4+1
        lsr     a
        lsr     a
        lsr     a
        sta     RIA_XSTACK
        ldx     #3              ; time <<= 3
@shift: asl     ptr4
        rol     ptr4+1
        dex
        bne     @shift
        stz     RIA_XSTACK      ; tm_min = (time >> 5) & 63
        lda     ptr4+1
        and     #$3F
        sta     RIA_XSTACK
        stz     RIA_XSTACK      ; tm_sec = (time & 31) * 2
        lda     ptr4
        lsr     a
        lsr     a
        sta     RIA_XSTACK

        lda     #RIA_OP_MKTIME
        jsr     __ria_call_time ; A:X:sreg = time_t, carry set on failure
        ply
        bcs     @ret
        sta     (ptr2),y
        iny
        txa
        sta     (ptr2),y
        iny
        lda     sreg
        sta     (ptr2),y
        iny
        lda     sreg+1
        sta     (ptr2),y
@ret:   rts
@none:  pla
        clc
        rts
