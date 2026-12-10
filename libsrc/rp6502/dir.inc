;
; Internal include file, do not use directly.
;

; f_stat_t, the directory entry of the OS. struct dirent is d_ino, then this.
.struct F_STAT
        FSIZE           .dword
        FDATE           .word
        FTIME           .word
        CRDATE          .word
        CRTIME          .word
        FATTRIB         .byte
        ALTNAME         .byte 12 + 1
        FNAME           .byte 255 + 1
.endstruct

.struct DIR
        DES             .word           ; Directory descriptor of the OS
        INO             .dword          ; d_ino of the entry, always 1
        ENTRY           .tag F_STAT     ; The rest of the entry, from READDIR
.endstruct
