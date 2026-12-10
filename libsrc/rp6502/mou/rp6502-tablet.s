;
; 2026, Rumbledethumps
;
; Mouse driver for the Picocomputer 6502, on the tablet device.
;
; The tablet reports where the pointer is on the canvas, in canvas pixels,
; with the buttons. The RIA moves it with every mouse, pen, and touchscreen,
; and stops it at the edges of the canvas, so the driver needs no interrupt:
; it reads the device when the program asks.
;
; The machine cannot tell a program which canvas is selected, so the
; bounding box starts as the largest canvas, the 640 by 512 console of an
; SXGA display. A position is held inside the bounding box before it is
; reported.
;
; The default callbacks show and hide the pointer of the VGA system, which
; follows the device by itself. The driver calls the callbacks for a move
; when it reads a new position, which is only inside mouse_buttons(),
; mouse_pos(), mouse_info(), and mouse_move(), never from an interrupt.
;

        .include        "zeropage.inc"
        .include        "mouse-kernel.inc"
        .include        "rp6502.inc"
        .include        "../xram_layout.inc"

        .macpack        module


; ------------------------------------------------------------------------
; Header. Includes jump table

        module_header   _rp6502_tablet_mou

; Driver signature

        .byte   $6d, $6f, $75           ; ASCII "mou"
        .byte   MOUSE_API_VERSION       ; Mouse driver API version number

; Library reference

        .addr   $0000

; Jump table

        .addr   INSTALL
        .addr   UNINSTALL
        .addr   HIDE
        .addr   SHOW
        .addr   SETBOX
        .addr   GETBOX
        .addr   MOVE
        .addr   BUTTONS
        .addr   POS
        .addr   INFO
        .addr   IOCTL
        .addr   IRQ

; Mouse driver flags

        .byte   $00                     ; Don't need interrupts

; Callback table, set by the mouse kernel before INSTALL is called

CHIDE:  jmp     $0000                   ; Hide the cursor
CSHOW:  jmp     $0000                   ; Show the cursor
CPREP:  jmp     $0000                   ; Prepare to move the cursor
CDRAW:  jmp     $0000                   ; Draw the cursor
CMOVEX: jmp     $0000                   ; Move the cursor to X coord
CMOVEY: jmp     $0000                   ; Move the cursor to Y coord


;----------------------------------------------------------------------------
; Constants

CANVAS_WIDTH    = 640                   ; The largest canvas, which is the
CANVAS_HEIGHT   = 512                   ; console of an SXGA display

XRAM_UNMAPPED   = $FFFF

CONTACT         = XRAM_TABLET + tablet_t::contact
CONTACT_SIZE    = .sizeof(tablet_t::contact)

CONTACT_FLAGS   = tablet_t::flags - tablet_t::contact
CONTACT_Y_LO    = tablet_t::y_lo  - tablet_t::contact
CONTACT_X_LO    = tablet_t::x_lo  - tablet_t::contact
CONTACT_YX_HI   = tablet_t::yx_hi - tablet_t::contact

;----------------------------------------------------------------------------
; Global variables.

.bss

Contact:        .res    CONTACT_SIZE    ; The first contact as it was read

Pos:            .tag    MOUSE_POS       ; Position that was last reported
New:            .tag    MOUSE_POS       ; Position to compare it with

Box:            .tag    MOUSE_BOX       ; Bounding box

.rodata

; Default values for the bounding box
; (We use ".proc" because we want to define both a label and a scope.)

.proc   DefBox
        .word   0                       ; MINX
        .word   0                       ; MINY
        .word   CANVAS_WIDTH - 1        ; MAXX
        .word   CANVAS_HEIGHT - 1       ; MAXY
.endproc

; cc65 button masks for the left and right buttons of the first contact

ButtMask:
        .byte   $00                             ; No buttons
        .byte   MOUSE_BTN_LEFT                  ; Left
        .byte   MOUSE_BTN_RIGHT                 ; Right
        .byte   MOUSE_BTN_LEFT | MOUSE_BTN_RIGHT

.code

;----------------------------------------------------------------------------
; INSTALL routine. Is called after the driver is loaded into memory.
; Must return a MOUSE_ERR_xx code in .XA .

INSTALL:

; Initialize variables. Just copy the default stuff over.

        ldx     #.sizeof(DefBox) - 1
@L1:    lda     DefBox,x
        sta     Box,x
        dex
        bpl     @L1

; Map the tablet. That turns on the pointer of the VGA system and leaves the
; tablet shared with the VGA terminal. Turn the pointer off, as the mouse
; kernel starts with the pointer hidden, and take the tablet from the
; terminal.

        xreg_ria_tablet XRAM_TABLET
        lda     #<XRAM_TABLET
        sta     RIA_ADDR1
        lda     #>XRAM_TABLET
        sta     RIA_ADDR1+1
        lda     #$01
        sta     RIA_STEP1
        .assert TABLET_CURSOR_OFF = 0, error
        .assert tablet_t::status = tablet_t::control + 1, error
        stz     RIA_RW1                 ; control
        stz     RIA_RW1                 ; status
        jsr     CHIDE

; Tell the callbacks where the pointer is. No position has the high byte
; that is put here, so the first one read is always new.

        lda     #$FF
        sta     Pos + MOUSE_POS::XCOORD + 1
        jsr     Update

; Done, return zero

        ldx     #MOUSE_ERR_OK
        .assert MOUSE_ERR_OK = 0, error
        txa
        rts

;----------------------------------------------------------------------------
; UNINSTALL routine -- is called before the driver is removed from memory.
; No return code required (the driver is removed from memory on return).
; Unmapping gives the tablet and its pointer back to the VGA terminal.

UNINSTALL:
        jsr     CHIDE
        xreg_ria_tablet XRAM_UNMAPPED
        rts

;----------------------------------------------------------------------------
; HIDE routine -- is called to hide the mouse pointer. The mouse kernel manages
; a counter for calls to show/hide, and the driver entry point is called only
; if the mouse currently is visible, and should get hidden. For most drivers,
; no special action is required besides disabling the mouse cursor.
; No return code required.

HIDE:   jmp     CHIDE

;----------------------------------------------------------------------------
; SHOW routine -- is called to show the mouse pointer. The mouse kernel manages
; a counter for calls to show/hide, and the driver entry point is called only
; if the mouse currently is hidden, and should become visible. For most drivers,
; no special action is required besides enabling the mouse cursor.
; No return code required.

SHOW:   jmp     CSHOW

;----------------------------------------------------------------------------
; SETBOX: Set the mouse bounding box. The parameters are passed as they come
; from the C program, that is, a pointer to a mouse_box struct in .XA .
; No checks are done if the mouse is currently inside the box, that is the job
; of the caller. It is not necessary to validate the parameters, trust the
; caller, and save some code here. No return code required.
;
; The pointer cannot be moved into the new box. The next position that is
; read is held inside it.

SETBOX: sta     ptr1
        stx     ptr1+1                  ; Save data pointer

        ldy     #.sizeof(MOUSE_BOX) - 1
@L1:    lda     (ptr1),y
        sta     Box,y
        dey
        bpl     @L1
        rts

;----------------------------------------------------------------------------
; GETBOX: Return the mouse bounding box. The parameters are passed as they
; come from the C program, that is, a pointer to a mouse_box struct in .XA .

GETBOX: sta     ptr1
        stx     ptr1+1                  ; Save data pointer

        ldy     #.sizeof(MOUSE_BOX) - 1
@L1:    lda     Box,y
        sta     (ptr1),y
        dey
        bpl     @L1
IRQ:    rts                             ; The flags ask for no IRQ

;----------------------------------------------------------------------------
; MOVE: Put the mouse at a new position. That position is passed as it comes
; from the C program, that is: X on the stack and Y in .XA .  The C wrapper
; will remove the parameter from the stack, on return.
; No checks are done to see if the new position is valid (within
; the bounding box or the screen). No return code required.
;
; The tablet is an absolute device: its position is where the user put the
; pointer, and a program cannot change it. The callbacks are told of the new
; position, and it lasts until the device is read again.

MOVE:   sta     New + MOUSE_POS::YCOORD
        stx     New + MOUSE_POS::YCOORD + 1
        ldy     #$01
        lda     (c_sp),y
        sta     New + MOUSE_POS::XCOORD + 1
        lda     (c_sp)
        sta     New + MOUSE_POS::XCOORD
        jmp     Tell

;----------------------------------------------------------------------------
; BUTTONS: Return the button mask in .XA .

BUTTONS:
        jsr     Update
Mask:   lda     Contact + CONTACT_FLAGS
        .assert TABLET_FLAG_LEFT | TABLET_FLAG_RIGHT = $03, error
        and     #TABLET_FLAG_LEFT | TABLET_FLAG_RIGHT
        tax
        lda     ButtMask,x
        ldx     #$00
        rts

;----------------------------------------------------------------------------
; POS: Return the mouse position in the MOUSE_POS struct pointed to by ptr1.
; No return code required.

POS:    jsr     Refresh

POS1:   ldy     #.sizeof(MOUSE_POS) - 1
        .assert MOUSE_POS::XCOORD = 0, error
@L1:    lda     Pos,y
        sta     (ptr1),y
        dey
        bpl     @L1
        rts

;----------------------------------------------------------------------------
; INFO: Returns mouse position and current button mask in the MOUSE_INFO
; struct pointed to by ptr1. No return code required.
;
; The first fields of the mouse_info struct are identical to the mouse_pos
; struct, so POS fills in the position.

INFO:   jsr     Refresh
        jsr     Mask
        ldy     #MOUSE_INFO::BUTTONS
        sta     (ptr1),y
        bra     POS1

;----------------------------------------------------------------------------
; IOCTL: Driver defined entry point. The wrapper will pass a pointer to ioctl
; specific data in ptr1, and the ioctl code in A.
; Must return an error code in .XA .

IOCTL:  lda     #MOUSE_ERR_INV_IOCTL    ; We don't support ioctls
        ldx     #$00
        rts

;----------------------------------------------------------------------------
; Read the device for a caller that has its struct pointer in ptr1. The
; callbacks run in the main line here, so they may be C functions, which are
; free to use ptr1.

Refresh:
        lda     ptr1
        pha
        lda     ptr1+1
        pha
        jsr     Update
        pla
        sta     ptr1+1
        pla
        sta     ptr1
        rts

;----------------------------------------------------------------------------
; Read the first contact, and tell the callbacks if the pointer moved.
;
; The RIA can write a new position while this reads the old one, which gives
; part of each: a place where the pointer never was. So the contact is read
; twice. If the two differ the RIA wrote in between, and its writes are at
; least a millisecond apart, so a third read is clean.

Update: lda     #$01
        sta     RIA_STEP1
        jsr     Read
        jsr     Read
        beq     @L1
        jsr     Read
@L1:

; Each coordinate is 12 bits. The high four bits of both share a byte, Y in
; its upper half.

        lda     Contact + CONTACT_X_LO
        sta     New + MOUSE_POS::XCOORD
        lda     Contact + CONTACT_Y_LO
        sta     New + MOUSE_POS::YCOORD
        lda     Contact + CONTACT_YX_HI
        tax
        and     #$0F
        sta     New + MOUSE_POS::XCOORD + 1
        txa
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        sta     New + MOUSE_POS::YCOORD + 1

; Hold the position inside the bounding box.

        ldx     #MOUSE_POS::XCOORD
        jsr     Limit
        ldx     #MOUSE_POS::YCOORD
        jsr     Limit
;       jmp     Tell                    ; Fall through

;----------------------------------------------------------------------------
; Make New the position, and tell the callbacks if that moves the pointer.

Tell:   ldx     #.sizeof(MOUSE_POS) - 1
@L1:    lda     New,x
        cmp     Pos,x
        bne     @L2
        dex
        bpl     @L1
        rts                             ; The pointer is where it was

@L2:    ldx     #.sizeof(MOUSE_POS) - 1
@L3:    lda     New,x
        sta     Pos,x
        dex
        bpl     @L3

        jsr     CPREP
        lda     Pos + MOUSE_POS::XCOORD
        ldx     Pos + MOUSE_POS::XCOORD + 1
        jsr     CMOVEX
        lda     Pos + MOUSE_POS::YCOORD
        ldx     Pos + MOUSE_POS::YCOORD + 1
        jsr     CMOVEY
        jmp     CDRAW

;----------------------------------------------------------------------------
; Hold one coordinate of New inside the bounding box. .X is the offset of the
; coordinate in MOUSE_POS. The box is signed, as the C program has it.

        .assert MOUSE_BOX::MINY - MOUSE_BOX::MINX = MOUSE_POS::YCOORD, error
        .assert MOUSE_BOX::MAXY - MOUSE_BOX::MAXX = MOUSE_POS::YCOORD, error

Limit:  lda     New,x
        cmp     Box + MOUSE_BOX::MINX,x
        lda     New+1,x
        sbc     Box + MOUSE_BOX::MINX + 1,x
        bvc     @L1
        eor     #$80
@L1:    bpl     @L2
        lda     Box + MOUSE_BOX::MINX,x
        ldy     Box + MOUSE_BOX::MINX + 1,x
        bra     @L4

@L2:    lda     Box + MOUSE_BOX::MAXX,x
        cmp     New,x
        lda     Box + MOUSE_BOX::MAXX + 1,x
        sbc     New+1,x
        bvc     @L3
        eor     #$80
@L3:    bpl     @L5
        lda     Box + MOUSE_BOX::MAXX,x
        ldy     Box + MOUSE_BOX::MAXX + 1,x

@L4:    sta     New,x
        tya
        sta     New+1,x
@L5:    rts

;----------------------------------------------------------------------------
; Read the first contact through portal 1, which steps by one.
; Returns the number of bytes that differ from the last read in .A, with the
; flags set for it.

Read:   lda     #<CONTACT
        sta     RIA_ADDR1
        lda     #>CONTACT
        sta     RIA_ADDR1+1
        ldx     #$00
        ldy     #$00
@L1:    lda     RIA_RW1
        cmp     Contact,y
        beq     @L2
        inx                             ; A byte changed
@L2:    sta     Contact,y
        iny
        cpy     #CONTACT_SIZE
        bne     @L1
        txa
        rts
