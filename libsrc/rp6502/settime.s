;
; int __fastcall__ clock_settime (clockid_t clk_id, const struct timespec *tp);
;
; The OS refuses with EACCES; POSIX wants EPERM, which cc65 lacks.
;

        .import         _time_set
        .import         incsp1, ldeaxi

        .importzp       c_sp, ptr1

        .include        "errno.inc"
        .include        "time.inc"

NSEC_MAX = 1000000000

_clock_settime:
        sta     ptr1
        stx     ptr1+1          ; Save tp
        lda     (c_sp)          ; clk_id
        jsr     incsp1          ; Drop clk_id
        cmp     #CLOCK_REALTIME
        bne     @inval
        ldy     #timespec::tv_nsec+3
        lda     (ptr1),y
        bmi     @inval          ; tv_nsec < 0
        ldy     #timespec::tv_nsec
        lda     (ptr1),y        ; tv_nsec - NSEC_MAX, carry set if >=
        cmp     #<NSEC_MAX
        iny
        lda     (ptr1),y
        sbc     #>NSEC_MAX
        iny
        lda     (ptr1),y
        sbc     #^NSEC_MAX
        iny
        lda     (ptr1),y
        sbc     #NSEC_MAX >> 24
        bcs     @inval          ; tv_nsec >= NSEC_MAX
        .assert timespec::tv_sec = 0, error
        lda     ptr1
        ldx     ptr1+1
        jsr     ldeaxi          ; A:X:sreg = tp->tv_sec (32-bit load)
        jmp     _time_set       ; The clock counts whole seconds
@inval: lda     #EINVAL
        jmp     ___directerrno
