;
; int __fastcall__ clock_settime (clockid_t clk_id, const struct timespec *tp);
;

        .import         _time_set
        .import         incsp1, ldeaxi

        .include        "time.inc"

_clock_settime:
        jsr     incsp1          ; Drop clk_id, there is only one clock
        .assert timespec::tv_sec = 0, error
        jsr     ldeaxi          ; A:X:sreg = tp->tv_sec (32-bit load)
        jmp     _time_set       ; The clock counts whole seconds
