;
; 2026, Rumbledethumps
;
; void waitvsync (void);

.include "rp6502.inc"

.export _waitvsync

.code

_waitvsync:
        lda     RIA_VSYNC
@wait:  cmp     RIA_VSYNC
        beq     @wait
        rts
