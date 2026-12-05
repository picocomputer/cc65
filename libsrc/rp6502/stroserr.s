;
; const char* __fastcall__ __stroserror (unsigned char errcode);
; /* Map an operating system error number to an error message. */
;
; An OS error code is an errno value, so its message is the one that
; strerror has. This target has no table of OS error messages.
;

        .export         ___stroserror
        .import         _strerror

___stroserror:
        ldx     #$00
        jmp     _strerror
