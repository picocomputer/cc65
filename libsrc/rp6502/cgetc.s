;
; 2026, Rumbledethumps
;
; char cgetc (void);
; unsigned char kbhit (void);
;

        .export         _cgetc, _kbhit

        .import         cursor
        .import         conio_in, conio_num, conio_cursor

        .include        "rp6502.inc"
        .include        "rp6502_cc65.inc"

_kbhit: ldx     #0
        lda     held
        bne     @done
        jsr     key
        bcs     @none
        sta     code
        lda     #1
        sta     held
@done:  rts
@none:  txa
        rts

_cgetc: lda     held
        bne     @held
        lda     cursor
        beq     @wait
        lda     #'h'
        jsr     conio_cursor
@wait:  jsr     key
        bcs     @wait
        sta     code
        lda     cursor
        beq     @held
        lda     #'l'
        jsr     conio_cursor
@held:  stz     held
        lda     code
        ldx     #0
        rts

none:   sec
        rts

; Returns a key in A with carry clear, or carry set when there is none.
; Keeps X.

key:    lda     back
        stz     back
        bne     @have
        bit     RIA_READY
        bvc     none
        lda     RIA_RX
@have:  cmp     #$1B
        bne     @key
        phx
        jsr     sequence
        plx
        rts
@key:   clc
        rts

sequence:
        jsr     conio_in
        bcs     @esc            ; The Escape key
        cmp     #'['
        beq     @csi
        cmp     #'O'
        beq     @csi
        sta     back            ; Alt with a key: Escape, then the key
@esc:   lda     #$1B
        clc
        rts

; Only the first number matters. The second is for Shift, Alt and Ctrl.

@csi:   jsr     conio_num
        bcs     none
        stx     number
@skip:  cmp     #$40
        bcs     @final
        jsr     conio_num
        bcs     none
        bra     @skip

@final: ldx     #codes - numbers - 1
        cmp     #'~'
        bne     @find
        lda     number
        ldx     #last - numbers
@find:  cmp     numbers,x
        beq     @found
        dex
        bpl     @find
        sec
        rts
@found: lda     codes,x
        clc
        rts

.rodata

; The number of a sequence that ends in ~, then the final letter of the others.

numbers:
        .byte   2, 3, 5, 6, 15, 17, 18
last:   .byte   19
finals: .byte   "ABCDHFPQRS"

codes:  .byte   CH_INS, CH_DELCHR, CH_PGUP, CH_PGDN
        .byte   CH_F5, CH_F6, CH_F7, CH_F8
        .byte   CH_CURS_UP, CH_CURS_DOWN, CH_CURS_RIGHT, CH_CURS_LEFT
        .byte   CH_HOME, CH_END
        .byte   CH_F1, CH_F2, CH_F3, CH_F4

.bss

held:   .res    1               ; A key waits in code
code:   .res    1
back:   .res    1               ; A byte to read again
number: .res    1
