;
; int __fastcall__ __mappederrno (unsigned char code);
; /* If the given OS error code is a real error code (not zero), set errno to
; ** it and return -1. Otherwise, return zero. Used by the library.
; */
;
; An OS error code is an errno value, and __oserror is errno. Unlike the
; common version, success stores nothing, so that it leaves errno alone.
;

        .include        "errno.inc"

___mappederrno:
        tax                             ; Did we have an error?
        beq     ok                      ; Branch if no
        jmp     ___directerrno
ok:     rts
