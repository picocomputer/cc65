;
; int __fastcall__ clock_getres (clockid_t clk_id, struct timespec *res);
;

        .import         incsp1

        .importzp       c_sp, ptr1

        .include        "errno.inc"
        .include        "time.inc"

_clock_getres:
        sta     ptr1
        stx     ptr1+1          ; Save res
        lda     (c_sp)          ; clk_id
        jsr     incsp1          ; Drop clk_id
        cmp     #CLOCK_REALTIME
        bne     @inval
        lda     #0
        tax                     ; success is 0
        ldy     ptr1
        bne     @set
        ldy     ptr1+1
        beq     @done           ; res may be NULL
@set:   ldy     #.sizeof(timespec)-1
@loop:  sta     (ptr1),y
        dey
        bne     @loop
        .assert timespec::tv_sec = 0, error
        inc     a               ; The clock counts whole seconds
        sta     (ptr1),y
        txa
@done:  rts
@inval: lda     #EINVAL
        jmp     ___directerrno
