;
; int __fastcall__ clock_getres (clockid_t clk_id, struct timespec *res);
;

        .import         incsp1

        .importzp       ptr1

        .include        "time.inc"

_clock_getres:
        sta     ptr1
        stx     ptr1+1          ; Save res
        jsr     incsp1          ; Drop clk_id, there is only one clock
        ldy     #.sizeof(timespec)-1
        lda     #0
        tax                     ; success is 0
@loop:  sta     (ptr1),y
        dey
        bne     @loop
        .assert timespec::tv_sec = 0, error
        inc     a               ; The clock counts whole seconds
        sta     (ptr1),y
        txa
        rts
