;
; 2026, Rumbledethumps
;
; Standard joystick driver for the Picocomputer 6502. Four joysticks, each
; one of the gamepads of the RIA.
;

        .include        "zeropage.inc"

        .include        "joy-kernel.inc"
        .include        "joy-error.inc"
        .include        "rp6502.inc"
        .include        "rp6502_cc65.inc"
        .include        "../xram_layout.inc"

        .macpack        module


; ------------------------------------------------------------------------
; Header. Includes jump table

        module_header   _rp6502_stdjoy_joy

; Driver signature

        .byte   $6A, $6F, $79           ; "joy"
        .byte   JOY_API_VERSION         ; Driver API version number

; Library reference

        .addr   $0000

; Jump table.

        .addr   INSTALL
        .addr   UNINSTALL
        .addr   COUNT
        .addr   READ

; ------------------------------------------------------------------------
; Constants

JOY_COUNT       = GAMEPAD_PLAYERS
PLAYER_SIZE     = .sizeof(gamepad_t::player)

XRAM_UNMAPPED   = $FFFF

; The d-pad and the left stick have the bits of the joy_read() directions

        .assert GAMEPAD_DPAD_UP = JOY_UP_MASK, error
        .assert GAMEPAD_DPAD_DOWN = JOY_DOWN_MASK, error
        .assert GAMEPAD_DPAD_LEFT = JOY_LEFT_MASK, error
        .assert GAMEPAD_DPAD_RIGHT = JOY_RIGHT_MASK, error
        .assert GAMEPAD_LSTICK_UP = JOY_UP_MASK, error
        .assert GAMEPAD_LSTICK_DOWN = JOY_DOWN_MASK, error
        .assert GAMEPAD_LSTICK_LEFT = JOY_LEFT_MASK, error
        .assert GAMEPAD_LSTICK_RIGHT = JOY_RIGHT_MASK, error

DIRECTIONS      = JOY_UP_MASK | JOY_DOWN_MASK | JOY_LEFT_MASK | JOY_RIGHT_MASK

; A and B move up four bits to buttons 1 and 2, X and Y three to 3 and 4

BTN0_AB         = GAMEPAD_BTN0_A | GAMEPAD_BTN0_B
BTN0_XY         = GAMEPAD_BTN0_X | GAMEPAD_BTN0_Y

        .assert GAMEPAD_BTN0_A << 4 = JOY_BTN_1_MASK, error
        .assert GAMEPAD_BTN0_B << 4 = JOY_BTN_2_MASK, error
        .assert GAMEPAD_BTN0_X << 3 = JOY_BTN_3_MASK, error
        .assert GAMEPAD_BTN0_Y << 3 = JOY_BTN_4_MASK, error

; ------------------------------------------------------------------------
; Data.

.rodata

; The low byte of the XRAM address of btn0 of each gamepad. They share the
; high byte.

        .assert >(XRAM_GAMEPAD + .sizeof(gamepad_t) - 1) = >XRAM_GAMEPAD, error
btn0:   .repeat JOY_COUNT, pad
        .byte   <(XRAM_GAMEPAD + pad * PLAYER_SIZE + gamepad_t::btn0)
        .endrepeat

; The buttons of joy_read() for each value of A, B, X, and Y in btn0

buttons:
        .repeat (BTN0_AB | BTN0_XY) + 1, bits
        .byte   (bits & BTN0_AB) << 4 | (bits & BTN0_XY) << 3
        .endrepeat


.code

; ------------------------------------------------------------------------
; INSTALL routine. Is called after the driver is loaded into memory. If
; possible, check if the hardware is present and determine the amount of
; memory available.
; Must return an JOY_ERR_xx code in a/x.
;

INSTALL:
        xreg_ria_gamepad XRAM_GAMEPAD
        ldx     #$00
        .assert JOY_ERR_OK = 0, error
        txa
        rts

; ------------------------------------------------------------------------
; UNINSTALL routine. Is called before the driver is removed from memory.
; Can do cleanup or whatever. Must not return anything.
;

UNINSTALL:
        xreg_ria_gamepad XRAM_UNMAPPED
        rts

; ------------------------------------------------------------------------
; COUNT: Return the total number of available joysticks in a/x.
;

COUNT:
        lda     #JOY_COUNT
        ldx     #0
        rts

; ------------------------------------------------------------------------
; READ: Read a particular joystick passed in A.
;

READ:
        and     #JOY_COUNT-1    ; Fix joystick number
        tax

; The portal steps back from btn0 to dpad, so that the directions end up
; in A with the buttons still to merge from the table.

        lda     btn0,x
        sta     RIA_ADDR1
        lda     #>XRAM_GAMEPAD
        sta     RIA_ADDR1+1
        lda     #$FF
        sta     RIA_STEP1

        .assert gamepad_t::sticks = gamepad_t::btn0 - 1, error
        .assert gamepad_t::dpad = gamepad_t::sticks - 1, error
        lda     RIA_RW1         ; btn0
        and     #BTN0_AB | BTN0_XY
        tax
        lda     RIA_RW1         ; sticks
        ora     RIA_RW1         ; dpad
        and     #DIRECTIONS
        ora     buttons,x
        ldx     #$00
        rts
