;
; Picocomputer 6502 defines for the cc65 library
;

; conio key codes, from cgetc()
CH_STOP             = $03   ; Ctrl-C
CH_TAB              = $09
CH_ENTER            = $0D
CH_ESC              = $1B
CH_DEL              = $7F   ; Backspace
CH_HOME             = $01
CH_END              = $02
CH_PGUP             = $04
CH_PGDN             = $05
CH_INS              = $06
CH_DELCHR           = $19   ; The Delete key
CH_F1               = $10
CH_F2               = $11
CH_F3               = $12
CH_F4               = $13
CH_F5               = $14
CH_F6               = $15
CH_F7               = $16
CH_F8               = $17
CH_CURS_UP          = $1C
CH_CURS_DOWN        = $1D
CH_CURS_RIGHT       = $1E
CH_CURS_LEFT        = $1F

; conio line drawing characters, for cputc()
CH_HLINE            = $10
CH_VLINE            = $11
CH_ULCORNER         = $12
CH_URCORNER         = $13
CH_LLCORNER         = $14
CH_LRCORNER         = $15
CH_TTEE             = $16
CH_BTEE             = $17
CH_LTEE             = $18
CH_RTEE             = $19
CH_CROSS            = $1A

; conio colors
COLOR_BLACK         = $00
COLOR_RED           = $01
COLOR_GREEN         = $02
COLOR_YELLOW        = $03
COLOR_BLUE          = $04
COLOR_MAGENTA       = $05
COLOR_CYAN          = $06
COLOR_WHITE         = $07
COLOR_GRAY          = $08
COLOR_LIGHTRED      = $09
COLOR_LIGHTGREEN    = $0A
COLOR_LIGHTYELLOW   = $0B
COLOR_LIGHTBLUE     = $0C
COLOR_LIGHTMAGENTA  = $0D
COLOR_LIGHTCYAN     = $0E
COLOR_LIGHTWHITE    = $0F

; Masks for joy_read
JOY_UP_MASK         = $01
JOY_DOWN_MASK       = $02
JOY_LEFT_MASK       = $04
JOY_RIGHT_MASK      = $08
JOY_BTN_1_MASK      = $10
JOY_BTN_2_MASK      = $20
JOY_BTN_3_MASK      = $40
JOY_BTN_4_MASK      = $80

; TGI palette colors
TGI_COLOR_BLACK         = COLOR_BLACK
TGI_COLOR_RED           = COLOR_RED
TGI_COLOR_GREEN         = COLOR_GREEN
TGI_COLOR_YELLOW        = COLOR_YELLOW
TGI_COLOR_BLUE          = COLOR_BLUE
TGI_COLOR_MAGENTA       = COLOR_MAGENTA
TGI_COLOR_CYAN          = COLOR_CYAN
TGI_COLOR_WHITE         = COLOR_WHITE
TGI_COLOR_GRAY          = COLOR_GRAY
TGI_COLOR_LIGHTRED      = COLOR_LIGHTRED
TGI_COLOR_LIGHTGREEN    = COLOR_LIGHTGREEN
TGI_COLOR_LIGHTYELLOW   = COLOR_LIGHTYELLOW
TGI_COLOR_LIGHTBLUE     = COLOR_LIGHTBLUE
TGI_COLOR_LIGHTMAGENTA  = COLOR_LIGHTMAGENTA
TGI_COLOR_LIGHTCYAN     = COLOR_LIGHTCYAN
TGI_COLOR_LIGHTWHITE    = COLOR_LIGHTWHITE
