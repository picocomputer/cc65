;
; extern unsigned char __oserror;
; /* Operating system specific errors from the low level functions */
;
; The OS reports its errors as errno values, so the OS error is the low byte
; of errno. No errno value needs the high byte.
;

        .include        "rp6502.inc"
        .export         ___oserror

___oserror      := RIA_ERRNO
