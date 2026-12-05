;
; Internal include file, do not use directly.
;

; f_stat_t, the directory entry of the OS. It is the same as struct dirent.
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
        ENTRY           .tag F_STAT     ; The entry that readdir returns
.endstruct
