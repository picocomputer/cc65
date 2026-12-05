;
; 2026, Rumbledethumps
;
; void* __fastcall__ __argv_mem (size_t size);
;
; Linking this object gives main() its arguments, in memory from malloc().
;

        .export         ___argv_mem

        .import         _malloc

___argv_mem     := _malloc
