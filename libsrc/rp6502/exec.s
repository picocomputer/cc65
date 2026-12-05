;
; int __fastcall__ exec (const char* progname, const char* cmdline);
;
; Start another ROM. The command line is split into arguments at spaces. The
; arguments go straight from the command line to the XSTACK, in the layout of
; RIA_OP_ARGV: a table of 16-bit offsets that ends with 0, then the strings.
; The path of the ROM is the first string. The command line is walked forward
; once for the size of the data. Everything is pushed last byte first, so it is
; then walked backward, once for the strings and once for the table.
;
; The OS stops this program before it loads the new ROM, so the ROM is looked
; up first, and a path that names no file returns -1.
;

        .export         _exec

        .import         __ria_push_path
        .import         incsp2

        .importzp       c_sp, sreg, ptr1, ptr2, ptr3, ptr4, tmp1, tmp2, tmp3

        .include        "rp6502.inc"
        .include        "errno.inc"

ARGS_MAX        = 15
DATA_MAX        = 512
FATTRIB_DIR     = $10
FATTRIB_OFFSET  = 12            ; in the result of RIA_OP_STAT

_exec:
        sta     ptr2            ; cmdline
        stx     ptr2+1

; Look up the ROM. The result stays on the XSTACK, where the attributes are
; read and the rest is dropped.

        ldy     #1
        lda     (c_sp),y
        tax
        lda     (c_sp)
        jsr     __ria_push_path ; ptr1 = progname
        bmi     @fail
        lda     #RIA_OP_STAT
        sta     RIA_OP
        jsr     RIA_SPIN
        bmi     @fail
        ldy     #FATTRIB_OFFSET + 1
@attr:  lda     RIA_XSTACK
        dey
        bne     @attr
        stz     RIA_OP          ; RIA_OP_DROP_XSTACK
        and     #FATTRIB_DIR
        beq     @size
        lda     #EACCES
        bra     @error

@inval: lda     #EINVAL
@error: jsr     ___directerrno
@fail:  jmp     incsp2          ; A/X = -1

; ptr3 = size of the data. The path takes its length, its terminator, its
; table entry, and the 0 that ends the table.

@size:  dey                     ; Y = $FF
@plen:  iny
        lda     (ptr1),y
        bne     @plen
        sty     tmp3            ; length of the path
        tya
        stz     ptr3+1
        clc
        adc     #1 + 2 + 2
        sta     ptr3
        bcc     :+
        inc     ptr3+1

; Each argument takes its length, its terminator, and its table entry.

:       stz     tmp1            ; number of arguments
        lda     ptr2
        sta     ptr4
        lda     ptr2+1
        sta     ptr4+1
        ora     ptr2
        beq     @sized          ; no command line
        lda     #' '
@scan:  sta     tmp2            ; the character before this one
        lda     (ptr4)
        beq     @sized
        cmp     #' '
        beq     @next
        ldx     #1
        ldy     tmp2
        cpy     #' '
        bne     @add
        inc     tmp1            ; an argument starts here
        ldx     #1 + 1 + 2
@add:   txa
        clc
        adc     ptr3
        sta     ptr3
        bcc     :+
        inc     ptr3+1
:       lda     ptr3+1
        cmp     #DATA_MAX / 256 + 1
        bcs     @inval          ; far too long, stop counting
        lda     (ptr4)
@next:  inc     ptr4
        bne     @scan
        inc     ptr4+1
        bra     @scan

@sized: lda     tmp1
        cmp     #ARGS_MAX + 1
        bcs     @inval
        lda     ptr3
        cmp     #<(DATA_MAX + 1)
        lda     ptr3+1
        sbc     #>(DATA_MAX + 1)
        bcs     @inval
        lda     ptr4            ; the end of the command line
        sta     sreg
        lda     ptr4+1
        sta     sreg+1

; Push the strings of the arguments, the last one first.

        stz     tmp2            ; not in an argument
@str:   jsr     prev
        bcs     @path
        cmp     #' '
        beq     @gap
        ldx     tmp2
        bne     :+
        stz     RIA_XSTACK      ; the terminator of this argument
        inc     tmp2
:       sta     RIA_XSTACK
        bra     @str
@gap:   stz     tmp2
        bra     @str

; Push the path.

@path:  stz     RIA_XSTACK
        ldy     tmp3
        beq     @table
@pchr:  dey
        lda     (ptr1),y
        sta     RIA_XSTACK
        tya
        bne     @pchr

; Push the table, the 0 that ends it first. ptr3 counts down from the size of
; the data to the offset of each argument.

@table: stz     RIA_XSTACK
        stz     RIA_XSTACK
        lda     sreg
        sta     ptr4
        lda     sreg+1
        sta     ptr4+1
        stz     tmp2
@offs:  jsr     prev
        bcs     @first
        cmp     #' '
        beq     @ogap
        lda     tmp2
        bne     :+
        inc     tmp2
        jsr     count           ; the terminator of this argument
:       jsr     count
        bra     @offs
@ogap:  jsr     entry
        bra     @offs
@first: jsr     entry

; The path follows the table.

        stz     RIA_XSTACK
        lda     tmp1
        inc     a
        inc     a
        asl     a
        sta     RIA_XSTACK
        jsr     incsp2
        lda     #RIA_OP_EXEC
        sta     RIA_OP
        jmp     RIA_SPIN

; Step back one character of the command line. Returns the character in A
; with carry clear, or carry set at the start.

prev:   lda     ptr4
        cmp     ptr2
        bne     @step
        lda     ptr4+1
        cmp     ptr2+1
        bne     @step
        sec
        rts
@step:  lda     ptr4
        bne     :+
        dec     ptr4+1
:       dec     ptr4
        lda     (ptr4)
        clc
        rts

; Count one byte of an argument.

count:  lda     ptr3
        bne     :+
        dec     ptr3+1
:       dec     ptr3
        rts

; Push the table entry of the argument that starts here, if one does.

entry:  lda     tmp2
        beq     @done
        stz     tmp2
        lda     ptr3+1
        sta     RIA_XSTACK
        lda     ptr3
        sta     RIA_XSTACK
@done:  rts
