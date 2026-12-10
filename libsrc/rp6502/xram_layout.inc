;
; 2026, Rumbledethumps
;
; The XRAM layout of the built-in drivers. A program that uses the
; built-in drivers can't use XRAM.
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

; Canvas, colors, and mode 3, for the graphics drivers

.macro xreg_vga_canvas canvas
    xreg $1, $0, $00, canvas
.endmacro

CANVAS_CONSOLE = 0
CANVAS_320X240 = 1
CANVAS_320X180 = 2
CANVAS_640X480 = 3
CANVAS_640X360 = 4
CANVAS_320X200 = 5
CANVAS_640X400 = 6

.macro COLOR_FROM_RGBA r, g, b, alpha
    .word (((b) >> 3) << 11) | (((g) >> 3) << 6) | (((alpha) >> 7) << 5) | ((r) >> 3)
.endmacro

.macro xreg_vga_mode3 options, config, plane, begin, end
    xreg $1, $0, $01, 3, options, config, plane, begin, end
.endmacro

MODE3_1BPP  = $00
MODE3_2BPP  = $01
MODE3_4BPP  = $02
MODE3_8BPP  = $03

.struct mode3_config_t
    x_wrap           .byte
    y_wrap           .byte
    x_pos_px         .word
    y_pos_px         .word
    width_px         .word
    height_px        .word
    xram_data_ptr    .word
    xram_palette_ptr .word
.endstruct

; The layout. The bitmap has room for the largest graphics mode.

.struct xram_layout_t
    gamepad     .tag gamepad_t
    tablet      .tag tablet_t
    tgi_config  .tag mode3_config_t
    tgi_palette .res 256 * 2
    tgi_bitmap  .res 64000
.endstruct

XRAM_GAMEPAD     = xram_layout_t::gamepad
XRAM_TABLET      = xram_layout_t::tablet
XRAM_TGI_CONFIG  = xram_layout_t::tgi_config
XRAM_TGI_PALETTE = xram_layout_t::tgi_palette
XRAM_TGI_BITMAP  = xram_layout_t::tgi_bitmap

.endif
