;
; int __fastcall__ __osmaperrno (unsigned char oserror);
; /* Map a system specific error into a system independent code */
;
; The OS reports its errors as errno values, so there is nothing to map.
;

        .include        "errno.inc"

___osmaperrno:
        ldx     #$00
        rts
