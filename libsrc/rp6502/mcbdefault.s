;
; 2026, Rumbledethumps
;
; Default mouse callbacks for the Picocomputer 6502
;
; The VGA system draws a pointer where the tablet is and moves it without
; the program, so these only turn that pointer on and off.
;

        .export         _mouse_def_callbacks

        .include        "rp6502.inc"
        .include        "xram_layout.inc"

; --------------------------------------------------------------------------
; Hide the mouse pointer.

hide:   ldx     #TABLET_CURSOR_OFF
        bra     shape

; --------------------------------------------------------------------------
; Show the mouse pointer.

show:   ldx     #TABLET_CURSOR_ARROW
shape:  lda     #<(XRAM_TABLET + tablet_t::control)
        sta     RIA_ADDR1
        lda     #>(XRAM_TABLET + tablet_t::control)
        sta     RIA_ADDR1+1
        stx     RIA_RW1
        ; Fall through

; --------------------------------------------------------------------------
; Prepare to move the mouse pointer.

prep:   ; Fall through

; --------------------------------------------------------------------------
; Draw the mouse pointer.

draw:   ; Fall through

; --------------------------------------------------------------------------
; Move the mouse pointer X position to the value in .XA .

movex:                                  ; Already done by the VGA system
        ; Fall through

; --------------------------------------------------------------------------
; Move the mouse pointer Y position to the value in .XA .

movey:  rts                             ; Already done by the VGA system

; --------------------------------------------------------------------------
; Callback structure

.rodata

_mouse_def_callbacks:
        .addr   hide
        .addr   show
        .addr   prep
        .addr   draw
        .addr   movex
        .addr   movey
