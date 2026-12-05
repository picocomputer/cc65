;
; int __fastcall__ clock_gettime (clockid_t clk_id, struct timespec *tp);
;

        .import         __ria_call_time
        .import         incsp1

        .importzp       ptr1, sreg

        .include        "rp6502.inc"
        .include        "time.inc"

_clock_gettime:
        sta     ptr1
        stx     ptr1+1          ; Save tp
        jsr     incsp1          ; Drop clk_id, there is only one clock
        lda     #RIA_OP_TIME_GET
        jsr     __ria_call_time ; A:X:sreg = time_t (or -1)
        bcs     @done           ; error/overflow -> return -1, errno set
        .assert timespec::tv_sec = 0, error
        ldy     #0
        sta     (ptr1),y
        iny
        txa
        sta     (ptr1),y
        iny
        lda     sreg
        sta     (ptr1),y
        iny
        lda     sreg+1
        sta     (ptr1),y
        lda     #0              ; The clock counts whole seconds
        tax                     ; success is 0
@nsec:  iny
        sta     (ptr1),y
        cpy     #.sizeof(timespec)-1
        bne     @nsec
@done:  rts
