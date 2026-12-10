;
; Default __argv_mem: returns NULL so argc/argv are silently skipped.
; Override by providing storage for argv, e.g.
; void *__fastcall__ __argv_mem(size_t size) { return malloc(size); }
; or link rp6502-argv-malloc.o, which does that.
;

.export ___argv_mem
.import return0

___argv_mem = return0
