;
; 2026, Rumbledethumps
;
; The XRAM memory map of the cc65 drivers. A program that uses them gives
; XRAM to the library. The device blocks are from the Picocomputer manual,
; with only what the drivers use.
;

.ifndef XRAM_LAYOUT_INC
XRAM_LAYOUT_INC = 1

; Gamepads, for the joystick driver

GAMEPAD_PLAYERS = 4

GAMEPAD_DPAD_UP    = $01
GAMEPAD_DPAD_DOWN  = $02
GAMEPAD_DPAD_LEFT  = $04
GAMEPAD_DPAD_RIGHT = $08

GAMEPAD_LSTICK_UP    = $01
GAMEPAD_LSTICK_DOWN  = $02
GAMEPAD_LSTICK_LEFT  = $04
GAMEPAD_LSTICK_RIGHT = $08

GAMEPAD_BTN0_A  = $01
GAMEPAD_BTN0_B  = $02
GAMEPAD_BTN0_X  = $08
GAMEPAD_BTN0_Y  = $10

.macro xreg_ria_gamepad addr
    xreg $0, $0, $02, addr
.endmacro

.struct gamepad_t
    player .struct
        dpad   .byte
        sticks .byte
        btn0   .byte
        btn1   .byte
        lx     .byte
        ly     .byte
        rx     .byte
        ry     .byte
        l2     .byte
        r2     .byte
    .endstruct
    .res (::GAMEPAD_PLAYERS - 1) * .sizeof(player)
.endstruct

; Tablet, for the mouse driver

TABLET_CONTACTS = 8

TABLET_FLAG_LEFT  = $01
TABLET_FLAG_RIGHT = $02

TABLET_CURSOR_OFF   = 0
TABLET_CURSOR_ARROW = 1

.macro xreg_ria_tablet addr
    xreg $0, $0, $03, addr
.endmacro

.struct tablet_t
    control .byte
    status  .byte
    wheel   .byte
    pan     .byte
    contact .struct
        flags .byte
        y_lo  .byte
        x_lo  .byte
        yx_hi .byte
    .endstruct
    .res (::TABLET_CONTACTS - 1) * .sizeof(contact)
.endstruct

; The layout

.struct xram_layout_t
    gamepad .tag gamepad_t
    tablet  .tag tablet_t
.endstruct

XRAM_GAMEPAD = xram_layout_t::gamepad
XRAM_TABLET  = xram_layout_t::tablet

.endif
