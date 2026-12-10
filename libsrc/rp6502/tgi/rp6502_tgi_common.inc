;
; 2026, Rumbledethumps
;
; The body of the graphics drivers. A driver sets x_res, y_res, colors, and
; pages, then includes this file.
;

        .include        "zeropage.inc"

        .include        "tgi-kernel.inc"
        .include        "tgi-error.inc"
        .include        "rp6502.inc"
        .include        "../xram_layout.inc"

        .macpack        module


; ------------------------------------------------------------------------
; Constants

; The pixels of mode 3. The leftmost pixel of a byte is in its high bits.

.if colors = 2
        bpp             = 1
        MODE3_BPP       = MODE3_1BPP
.elseif colors = 4
        bpp             = 2
        MODE3_BPP       = MODE3_2BPP
.elseif colors = 16
        bpp             = 4
        MODE3_BPP       = MODE3_4BPP
.elseif colors = 256
        bpp             = 8
        MODE3_BPP       = MODE3_8BPP
.else
        .error  "colors must be 2, 4, 16, or 256"
.endif

ppb             = 8 / bpp               ; Pixels in a byte
rowbytes        = x_res / ppb           ; Bytes in a row of the bitmap
pagesize        = rowbytes * y_res      ; Bytes in a bitmap

; A row is 80, 160, or 320 bytes, which is 5 shifted left

.if rowbytes = 80
        rowshift        = 4
.elseif rowbytes = 160
        rowshift        = 5
.elseif rowbytes = 320
        rowshift        = 6
.else
        .error  "x_res does not suit the row arithmetic"
.endif

.if x_res = 320 .and y_res = 240
        CANVAS          = CANVAS_320X240
.elseif x_res = 320 .and y_res = 180
        CANVAS          = CANVAS_320X180
.elseif x_res = 640 .and y_res = 480
        CANVAS          = CANVAS_640X480
.elseif x_res = 320 .and y_res = 200
        CANVAS          = CANVAS_320X200
.elseif x_res = 640 .and y_res = 360
        CANVAS          = CANVAS_640X360
.elseif x_res = 640 .and y_res = 400
        CANVAS          = CANVAS_640X400
.else
        .error  "No canvas has this size"
.endif

        .assert pages * pagesize <= .sizeof(xram_layout_t::tgi_bitmap), error

; The VGA system reads the configuration and the palette as 16-bit values

        .assert (XRAM_TGI_CONFIG & 1) = 0, error
        .assert (XRAM_TGI_PALETTE & 1) = 0, error

; The bit of a color that makes it opaque

OPAQUE          = $20

; The ANSI colors after the first 16: a 6x6x6 color cube, then 24 grays

ANSI_CUBE       = 16
ANSI_GRAYS      = 232

FONT_GLYPHS     = 128


; ------------------------------------------------------------------------
; Header. Includes jump table and constants.

.if pages = 2
        .define LABEL_P2 "p2"
.else
        .define LABEL_P2 ""
.endif

        .define NAME .sprintf ("%d_%d_%d%s", x_res, y_res, colors, LABEL_P2)

        module_header   .ident (.concat ("_rp6502_", NAME, "_tgi"))

; First part of the header is a structure that has a magic and defines the
; capabilities of the driver

        .byte   $74, $67, $69           ; "tgi"
        .byte   TGI_API_VERSION         ; TGI API version number
        .addr   $0000                   ; Library reference
        .word   x_res                   ; X resolution
        .word   y_res                   ; Y resolution
        .byte   <colors                 ; Number of drawing colors
        .byte   pages                   ; Number of screens available
        .byte   8                       ; System font X size
        .byte   8                       ; System font Y size
        .word   $0100                   ; Aspect ratio (pixels are square)
        .byte   0                       ; TGI driver flags

; Next comes the jump table. Currently all entries must be valid and may point
; to an RTS for test versions (function not implemented).

        .addr   INSTALL
        .addr   UNINSTALL
        .addr   INIT
        .addr   DONE
        .addr   GETERROR
        .addr   CONTROL
        .addr   CLEAR
        .addr   SETVIEWPAGE
        .addr   SETDRAWPAGE
        .addr   SETCOLOR
        .addr   SETPALETTE
        .addr   GETPALETTE
        .addr   GETDEFPALETTE
        .addr   SETPIXEL
        .addr   GETPIXEL
        .addr   DRAWLINE
        .addr   BAR
        .addr   TEXTSTYLE
        .addr   OUTTEXT


; ------------------------------------------------------------------------
; Data.

; Variables mapped to the zero page segment variables. Some of these are
; used for passing parameters to the driver.

X1              := ptr1
Y1              := ptr2
X2              := ptr3
Y2              := ptr4

TEXT            := regsave              ; The string of OUTTEXT
GLYPH           := regsave+2            ; The glyph of its character

; Absolute variables used in the code

.bss

drawpage:       .res    2               ; Bitmap of the page that is drawn to

palette:        .res    colors          ; The current palette
fill:           .res    1               ; A byte of pixels in the drawing color

; BAR

rowaddr:        .res    2               ; First byte of the bar in this row
rows:           .res    2               ; Rows after this one
count:          .res    2               ; Whole bytes of the bar in a row
.if bpp < 8
headmask:       .res    1               ; Pixels of the bar in its first byte
tailmask:       .res    1               ; The same in its last, 0 for none
.endif

; LINE

endx:           .res    2               ; X2
endy:           .res    2               ; Y2

; SETPALETTE

red:            .res    1
green:          .res    1
blue:           .res    1

; TEXTSTYLE and OUTTEXT. A character goes along the text by its width and
; across the text by its height.

textdir:        .res    1               ; Text direction
scalex:         .res    1               ; Size of a glyph pixel along the text
scaley:         .res    1               ; Size of a glyph pixel across the text
spanx:          .res    1               ; scalex less one
spany:          .res    1               ; scaley less one
height:         .res    2               ; Pixels across the text, less one
along:          .res    2               ; The glyph column, along the text
top:            .res    2               ; The top glyph row, across the text
across:         .res    2               ; The glyph row, across the text
colmask:        .res    1               ; Glyph column

.data

error:          .byte   TGI_ERR_OK      ; Error code

.rodata

ansi16: COLOR_FROM_RGBA   0,   0,   0, 255 ; Black
        COLOR_FROM_RGBA 205,   0,   0, 255 ; Red
        COLOR_FROM_RGBA   0, 205,   0, 255 ; Green
        COLOR_FROM_RGBA 205, 205,   0, 255 ; Yellow
        COLOR_FROM_RGBA   0,   0, 238, 255 ; Blue
        COLOR_FROM_RGBA 205,   0, 205, 255 ; Magenta
        COLOR_FROM_RGBA   0, 205, 205, 255 ; Cyan
        COLOR_FROM_RGBA 229, 229, 229, 255 ; White
        COLOR_FROM_RGBA 127, 127, 127, 255 ; Bright black
        COLOR_FROM_RGBA 255,   0,   0, 255 ; Bright red
        COLOR_FROM_RGBA   0, 255,   0, 255 ; Bright green
        COLOR_FROM_RGBA 255, 255,   0, 255 ; Bright yellow
        COLOR_FROM_RGBA  92,  92, 255, 255 ; Bright blue
        COLOR_FROM_RGBA 255,   0, 255, 255 ; Bright magenta
        COLOR_FROM_RGBA   0, 255, 255, 255 ; Bright cyan
        COLOR_FROM_RGBA 255, 255, 255, 255 ; Bright white

; The six levels of red, green, and blue in the color cube

cube:   .byte   0 >> 3, 95 >> 3, 135 >> 3, 175 >> 3, 215 >> 3, 255 >> 3

defpalette:
        .byte   0, 15
.if colors = 4
        .byte   2, 3
.elseif colors > 4
        .repeat 13, i
        .byte   i + 2
        .endrepeat
        .byte   1
.endif
.if colors > 16
        .repeat colors - 16, i
        .byte   i + 16
        .endrepeat
.endif

.if bpp < 8

; For each place of a pixel in a byte: the pixel, the pixels from it to the
; right, and the pixels from it to the left

pixmask:
        .repeat ppb, i
        .byte   (($FF << (8 - bpp)) & $FF) >> (i * bpp)
        .endrepeat
headmasks:
        .repeat ppb, i
        .byte   $FF >> (i * bpp)
        .endrepeat
tailmasks:
        .repeat ppb, i
        .byte   ($FF << (8 - (i + 1) * bpp)) & $FF
        .endrepeat

.endif

.if bpp < 4

; The byte of a pixel in its row, from the high byte of X

xhigh:  .byte   0, 256 / ppb, 512 / ppb

.endif

font:
        .include        "rp6502_tgi_font.inc"


; ------------------------------------------------------------------------
; Macros

; Point the portal at an XRAM address, or at the one in a variable

.macro  portal  addr
        lda     #<(addr)
        sta     RIA_ADDR1
        lda     #>(addr)
        sta     RIA_ADDR1+1
.endmacro

.macro  portal_var var
        lda     var
        sta     RIA_ADDR1
        lda     var+1
        sta     RIA_ADDR1+1
.endmacro

; The byte of a pixel in its row, to A. Only 256 colors have more than 256
; bytes in a row.

.if bpp < 8
.macro  xbyte   xpos
.if bpp = 4
        lda     xpos+1
        lsr     a
        lda     xpos
        ror     a
.else
        lda     xpos
        .repeat 3 - bpp / 2
        lsr     a
        .endrepeat
        ldy     xpos+1
        ora     xhigh,y
.endif
.endmacro
.endif

; Write the pixels of a mask in the drawing color to the byte at the portal.
; Call with STEP at 0. A second load is still the byte as it was.

.macro  blend   mask
        lda     RIA_RW1
        eor     fill
        and     mask
        eor     RIA_RW1
.endmacro

; Set one side of a box of OUTTEXT, span more pixels from where it starts

.macro  side    low, high, from, span
        clc
        lda     from
        sta     low
        adc     span
        sta     high
        lda     from+1
        sta     low+1
        adc     #0
        sta     high+1
.endmacro

; Keep one side of a box of OUTTEXT on the screen, which is res pixels.
; Branches to skip when no part of it is.

.macro  clip    low, high, res, skip
        .local  inside, fits
        lda     high+1
        bmi     skip
        lda     low+1
        bpl     inside
        stz     low
        stz     low+1
inside: lda     low
        cmp     #<res
        lda     low+1
        sbc     #>res
        bcs     skip
        lda     high
        cmp     #<res
        lda     high+1
        sbc     #>res
        bcc     fits
        lda     #<(res - 1)
        sta     high
        lda     #>(res - 1)
        sta     high+1
fits:
.endmacro


.code

; ------------------------------------------------------------------------
; INSTALL routine. Is called after the driver is loaded into memory. May
; initialize anything that has to be done just once. Is probably empty
; most of the time.
;
; Must set an error code: NO
;

INSTALL:
        lda     #<XRAM_TGI_BITMAP
        sta     drawpage
        lda     #>XRAM_TGI_BITMAP
        sta     drawpage+1

; GETPALETTE has an answer before INIT sets a palette

        ldy     #$00
@L2:    lda     defpalette,y
        sta     palette,y
        iny
        cpy     #<colors
        bne     @L2

; Fall through

; ------------------------------------------------------------------------
; UNINSTALL routine. Is called before the driver is removed from memory. May
; clean up anything done by INSTALL but is probably empty most of the time.
;
; Must set an error code: NO
;

UNINSTALL:
        rts


; ------------------------------------------------------------------------
; INIT: Changes an already installed device from text mode to graphics
; mode.
; Note that INIT/DONE may be called multiple times while the driver
; is loaded, while INSTALL is only called once, so any code that is needed
; to initialize variables and so on must go here.
; The graphics kernel will never call INIT when a graphics mode is already
; active, so there is no need to protect against that.
;
; Must set an error code: YES
;

INIT:

; A graphics canvas starts blank, so nothing shows of what follows until
; mode 3 is on it.

        xreg_vga_canvas CANVAS
        txa
        bpl     @L2
@L1:    lda     #TGI_ERR_INV_MODE
        sta     error
        rts

; The configuration: no wrap, at the top left of the canvas, the size of the
; bitmap, page 0, the palette.

        .assert mode3_config_t::width_px = 6, error
        .assert mode3_config_t::xram_palette_ptr = 12, error

@L2:    portal  XRAM_TGI_CONFIG
        lda     #1
        sta     RIA_STEP1
        ldx     #6
@L3:    stz     RIA_RW1
        dex
        bne     @L3
        lda     #<x_res
        sta     RIA_RW1
        lda     #>x_res
        sta     RIA_RW1
        lda     #<y_res
        sta     RIA_RW1
        lda     #>y_res
        sta     RIA_RW1
        lda     #<XRAM_TGI_BITMAP
        sta     RIA_RW1
        lda     #>XRAM_TGI_BITMAP
        sta     RIA_RW1
        lda     #<XRAM_TGI_PALETTE
        sta     RIA_RW1
        lda     #>XRAM_TGI_PALETTE
        sta     RIA_RW1

; XRAM holds unknown values until it is written, so the palette and every
; page are written before they can show.

        lda     #<defpalette
        sta     ptr1
        lda     #>defpalette
        sta     ptr1+1
        jsr     SETPALETTE

        portal  XRAM_TGI_BITMAP
        lda     #<(pages * pagesize)
        sta     count
        lda     #>(pages * pagesize)
        sta     count+1
        ldy     #$00
        jsr     FILLRUN

; Mode 3 on plane 0, on every scanline

        xreg_vga_mode3 MODE3_BPP, XRAM_TGI_CONFIG
        txa
        bpl     @L4

; The canvas would stay blank, with the terminal hidden

        jsr     DONE
        jmp     @L1
@L4:    rts

; ------------------------------------------------------------------------
; DONE: Will be called to switch the graphics device back into text mode.
; The graphics kernel will never call DONE when no graphics mode is active,
; so there is no need to protect against that.
;
; Must set an error code: NO
;

DONE:   xreg_vga_canvas CANVAS_CONSOLE
        rts

; ------------------------------------------------------------------------
; GETERROR: Return the error code in A and clear it.

GETERROR:
        lda     error
        stz     error
        rts

; ------------------------------------------------------------------------
; CONTROL: Platform/driver specific entry point.
;
; Must set an error code: YES
;

CONTROL:
        lda     #TGI_ERR_INV_FUNC
        sta     error
        rts

; ------------------------------------------------------------------------
; CLEAR: Clears the screen.
;
; Must set an error code: NO
;

CLEAR:  portal_var drawpage
        lda     #<pagesize
        sta     count
        lda     #>pagesize
        sta     count+1
        ldy     #$00

; Fall through

; ------------------------------------------------------------------------
; Write Y to the next count bytes at the portal. count stays as it is.

FILLRUN:
        lda     #1
        sta     RIA_STEP1
        ldx     count+1
        inx                     ; Runs of 256, and one for the rest
        lda     count
        and     #15
        beq     @L2
@L1:    sty     RIA_RW1
        dec     a
        bne     @L1
@L2:    lda     count
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        beq     @L4
@L3:    .repeat 16
        sty     RIA_RW1
        .endrepeat
        dec     a
        bne     @L3
@L4:    lda     #16
        dex
        bne     @L3
        rts

; ------------------------------------------------------------------------
; SETVIEWPAGE: Set the visible page. Called with the new page in A (0..n).
; The page number is already checked to be valid by the graphics kernel.
;
; Must set an error code: NO (will only be called if page ok)
;

SETVIEWPAGE:
.if pages > 1

; The configuration is two bytes from showing the other bitmap. A program
; that must not show a torn frame calls waitvsync() first.

        jsr     PAGE
        tay
        portal  XRAM_TGI_CONFIG + mode3_config_t::xram_data_ptr
        lda     #1
        sta     RIA_STEP1
        sty     RIA_RW1
        stx     RIA_RW1
.endif
        rts

; ------------------------------------------------------------------------
; SETDRAWPAGE: Set the drawable page. Called with the new page in A (0..n).
; The page number is already checked to be valid by the graphics kernel.
;
; Must set an error code: NO (will only be called if page ok)
;

SETDRAWPAGE:
.if pages > 1
        jsr     PAGE
        sta     drawpage
        stx     drawpage+1
.endif
        rts

.if pages > 1

; ------------------------------------------------------------------------
; The XRAM address of the bitmap of page A, to A/X

PAGE:   tay
        lda     #<XRAM_TGI_BITMAP
        ldx     #>XRAM_TGI_BITMAP
        cpy     #0
        beq     @L1
        clc
        adc     #<pagesize
        tay
        txa
        adc     #>pagesize
        tax
        tya
@L1:    rts

.endif

; ------------------------------------------------------------------------
; SETCOLOR: Set the drawing color (in A). The new color is already checked
; to be in a valid range (0..maxcolor-1).
;
; Must set an error code: NO (will only be called if color ok)
;

SETCOLOR:
.if bpp = 1
        lsr     a
        lda     #$00
        sbc     #$00
        eor     #$FF
.elseif bpp = 2
        sta     fill
        asl     a
        asl     a
        ora     fill
        sta     fill
        asl     a
        asl     a
        asl     a
        asl     a
        ora     fill
.elseif bpp = 4
        sta     fill
        asl     a
        asl     a
        asl     a
        asl     a
        ora     fill
.endif
        sta     fill
        rts

; ------------------------------------------------------------------------
; SETPALETTE: Set the palette (not available with all drivers/hardware).
; A pointer to the palette is passed in ptr1. Must set an error if palettes
; are not supported
;
; Must set an error code: YES
;

SETPALETTE:
        stz     error           ; #TGI_ERR_OK
        portal  XRAM_TGI_PALETTE
        lda     #1
        sta     RIA_STEP1
        ldy     #$00
@L1:    lda     (ptr1),y
        sta     palette,y
        jsr     ANSICOLOR
        sta     RIA_RW1
        stx     RIA_RW1
        iny
        cpy     #<colors
        bne     @L1
        rts

; ------------------------------------------------------------------------
; The color of the VGA system for ANSI color A, to A/X. Y stays as it is.

ANSICOLOR:
        cmp     #ANSI_CUBE
        bcs     @L1
        asl     a
        tax
        lda     ansi16,x
        pha
        lda     ansi16+1,x
        tax
        pla
        rts

@L1:    cmp     #ANSI_GRAYS
        bcs     @L6

; The cube is red * 36 + green * 6 + blue, each 0 to 5

        sbc     #ANSI_CUBE-1    ; carry is clear
        ldx     #0
@L2:    cmp     #36
        bcc     @L3
        sbc     #36
        inx
        bra     @L2
@L3:    pha
        lda     cube,x
        sta     red
        pla
        ldx     #0
@L4:    cmp     #6
        bcc     @L5
        sbc     #6
        inx
        bra     @L4
@L5:    phx
        tax
        lda     cube,x
        sta     blue
        plx
        lda     cube,x
        bra     @L7

; A gray is 8 bits of 8 + 10 * step, and the VGA system has the high 5

@L6:    sbc     #ANSI_GRAYS     ; carry is set
        sta     red
        asl     a
        asl     a
        adc     red
        asl     a
        adc     #8
        lsr     a
        lsr     a
        lsr     a
        sta     red
        sta     blue

; Green straddles the two bytes of a color

@L7:    sta     green
        lda     blue
        asl     a
        asl     a
        asl     a
        sta     blue
        lda     green
        lsr     a
        lsr     a
        ora     blue
        tax
        lda     green
        lsr     a
        ror     a
        ror     a
        and     #$C0
        ora     #OPAQUE
        ora     red
        rts

; ------------------------------------------------------------------------
; GETPALETTE: Return the current palette in A/X. Even drivers that cannot
; set the palette should return the default palette here, so there's no
; way for this function to fail.
;
; Must set an error code: NO
;

GETPALETTE:
        lda     #<palette
        ldx     #>palette
        rts

; ------------------------------------------------------------------------
; GETDEFPALETTE: Return the default palette for the driver in A/X. All
; drivers should return something reasonable here, even drivers that don't
; support palettes, otherwise the caller has no way to determine the colors
; of the (not changeable) palette.
;
; Must set an error code: NO (all drivers must have a default palette)
;

GETDEFPALETTE:
        lda     #<defpalette
        ldx     #>defpalette
        rts

; ------------------------------------------------------------------------
; SETPIXEL: Draw one pixel at X1/Y1 = ptr1/ptr2 with the current drawing
; color. The coordinates passed to this function are never outside the
; visible screen area, so there is no need for clipping inside this function.
;
; Must set an error code: NO
;

SETPIXEL:
        jsr     CALC
.if bpp = 8
        lda     fill
.else
        stz     RIA_STEP1
        blend   {pixmask,x}
.endif
        sta     RIA_RW1
        rts

; ------------------------------------------------------------------------
; GETPIXEL: Read the color value of a pixel and return it in A/X. The
; coordinates passed to this function are never outside the visible screen
; area, so there is no need for clipping inside this function.

GETPIXEL:
        jsr     CALC
        lda     RIA_RW1
.if bpp = 1
        and     pixmask,x
        beq     @L1
        lda     #$01
@L1:
.elseif bpp = 2
        and     pixmask,x
@L1:    cpx     #ppb-1          ; Shift the pixel down to the low bits
        beq     @L2
        lsr     a
        lsr     a
        inx
        bra     @L1
@L2:
.elseif bpp = 4
        cpx     #0
        bne     @L1
        lsr     a
        lsr     a
        lsr     a
        lsr     a
@L1:    and     #$0F
.endif
        ldx     #$00
        rts

; ------------------------------------------------------------------------
; Point the portal at the byte of the pixel at X1/Y1 in the page that is
; drawn to. Returns the place of the pixel in its byte in X. Uses tmp1 and
; tmp2 and nothing else of the zero page, because LINE has the rest in use.

CALC:   lda     Y1
        asl     a
        sta     tmp1
        lda     Y1+1
        rol     a
        asl     tmp1
        rol     a
        tax
        clc
        lda     tmp1
        adc     Y1
        sta     tmp1
        txa
        adc     Y1+1            ; Y1 * 5
        .repeat rowshift
        asl     tmp1
        rol     a
        .endrepeat
        sta     tmp2            ; Y1 * rowbytes
.if bpp = 8
        clc
        lda     X1
        adc     tmp1
        tax
        lda     X1+1
.else
        xbyte   X1
        clc
        adc     tmp1
        tax
        lda     #$00
.endif
        adc     tmp2
        tay
        clc
        txa
        adc     drawpage
        sta     RIA_ADDR1
        tya
        adc     drawpage+1
        sta     RIA_ADDR1+1
.if bpp < 8
        lda     X1
        and     #ppb-1
        tax
.endif
        rts

; ------------------------------------------------------------------------
; LINE: Draw a line from X1/Y1 to X2/Y2, where X1/Y1 = ptr1/ptr2 and
; X2/Y2 = ptr3/ptr4 using the current drawing color.
;
; Must set an error code: NO
;

; A line along a row or a column is a bar, which writes whole bytes. BAR
; takes its corners in order. LINE is the line of the graphics kernel.

DRAWLINE:
        lda     Y1
        cmp     Y2
        bne     @L2
        lda     Y1+1
        cmp     Y2+1
        bne     @L2
        lda     X2
        cmp     X1
        lda     X2+1
        sbc     X1+1
        bcs     BAR
        ldx     X1
        ldy     X2
        stx     X2
        sty     X1
        ldx     X1+1
        ldy     X2+1
        stx     X2+1
        sty     X1+1
        bra     BAR

@L2:    lda     X1
        cmp     X2
        bne     @L3
        lda     X1+1
        cmp     X2+1
        bne     @L3
        lda     Y2
        cmp     Y1
        lda     Y2+1
        sbc     Y1+1
        bcs     BAR
        ldx     Y1
        ldy     Y2
        stx     Y2
        sty     Y1
        ldx     Y1+1
        ldy     Y2+1
        stx     Y2+1
        sty     Y1+1
        bra     BAR

; The line of the graphics kernel leaves out its last pixel, X2/Y2, and has
; ptr3 and ptr4 for its own use.

@L3:    lda     X2
        sta     endx
        lda     X2+1
        sta     endx+1
        lda     Y2
        sta     endy
        lda     Y2+1
        sta     endy+1
        jsr     LINE
        lda     endx
        sta     X1
        lda     endx+1
        sta     X1+1
        lda     endy
        sta     Y1
        lda     endy+1
        sta     Y1+1
        jmp     SETPIXEL

; ------------------------------------------------------------------------
; BAR: Draw a filled rectangle with the corners X1/Y1, X2/Y2, where
; X1/Y1 = ptr1/ptr2 and X2/Y2 = ptr3/ptr4 using the current drawing color.
; Contrary to most other functions, the graphics kernel will sort and clip
; the coordinates before calling the driver, so on entry the following
; conditions are valid:
;       X1 <= X2
;       Y1 <= Y2
;       (X1 >= 0) && (X1 < XRES)
;       (X2 >= 0) && (X2 < XRES)
;       (Y1 >= 0) && (Y1 < YRES)
;       (Y2 >= 0) && (Y2 < YRES)
;
; Must set an error code: NO
;

BAR:    jsr     CALC
        lda     RIA_ADDR1
        sta     rowaddr
        lda     RIA_ADDR1+1
        sta     rowaddr+1

        sec
        lda     Y2
        sbc     Y1
        sta     rows
        lda     Y2+1
        sbc     Y1+1
        sta     rows+1

.if bpp = 8

        sec
        lda     X2
        sbc     X1
        tax
        lda     X2+1
        sbc     X1+1
        inx
        bne     @L1
        inc     a
@L1:    stx     count
        sta     count+1

.else

; The bar starts part of the way into its first byte and ends part of the
; way into its last, and those two keep their other pixels. Every byte
; between them is written whole. A bar within one byte has both ends in it.

        lda     headmasks,x
        sta     headmask
        lda     X2
        and     #ppb-1
        tax
        lda     tailmasks,x
        sta     tailmask
        xbyte   X1
        sta     tmp1
        xbyte   X2
        sec
        sbc     tmp1
        bne     @L1
        lda     headmask
        and     tailmask
        sta     headmask
        stz     tailmask
        lda     #1
@L1:    dec     a
        sta     count
        stz     count+1

.endif

@L2:    portal_var rowaddr
.if bpp < 8
        stz     RIA_STEP1
        blend   headmask
        ldx     #1
        stx     RIA_STEP1
        sta     RIA_RW1
.endif
        ldy     fill
        jsr     FILLRUN
.if bpp < 8
        lda     tailmask
        beq     @L3
        stz     RIA_STEP1
        blend   tailmask
        sta     RIA_RW1
@L3:
.endif
        lda     rows
        bne     @L4
        lda     rows+1
        beq     @L5
        dec     rows+1
@L4:    dec     rows
        clc
        lda     rowaddr
        adc     #<rowbytes
        sta     rowaddr
        lda     rowaddr+1
        adc     #>rowbytes
        sta     rowaddr+1
        bra     @L2
@L5:    rts

; ------------------------------------------------------------------------
; TEXTSTYLE: Set the style used when calling OUTTEXT. Text scaling in X and Y
; direction is passed in X/Y, the text direction is passed in A.
;
; Must set an error code: NO
;

TEXTSTYLE:
        sta     textdir
        stx     scalex
        sty     scaley
        dex
        stx     spanx
        dey
        sty     spany

; A character is 8 glyph rows across the text

        lda     scaley
        stz     height+1
        asl     a
        rol     height+1
        asl     a
        rol     height+1
        asl     a
        rol     height+1
        sec
        sbc     #1
        sta     height
        bcs     @L1
        dec     height+1
@L1:    rts

; ------------------------------------------------------------------------
; OUTTEXT: Output text at X/Y = ptr1/ptr2 using the current color and the
; current text style. The text to output is given as a zero terminated
; string with address in ptr3.
;
; Must set an error code: NO
;

OUTTEXT:
        lda     scalex
        beq     @L1
        lda     scaley
        bne     @L2
@L1:    rts

; BAR takes its corners in ptr3 and ptr4

@L2:    lda     ptr3
        sta     TEXT
        lda     ptr3+1
        sta     TEXT+1

; Horizontal text goes along X from X1, and its bottom row is Y1. Vertical
; text goes along Y, upward from Y1, and its bottom row is X1. A glyph column
; of vertical text covers the rows from Y1 up, so it starts above Y1.

        lda     textdir
        bne     @L3
        lda     X1
        sta     along
        lda     X1+1
        sta     along+1
        lda     Y1
        ldx     Y1+1
        bra     @L4
@L3:    sec
        lda     Y1
        sbc     spanx
        sta     along
        lda     Y1+1
        sbc     #0
        sta     along+1
        lda     X1
        ldx     X1+1
@L4:    sec
        sbc     height
        sta     top
        txa
        sbc     height+1
        sta     top+1

; Next character

@L5:    lda     (TEXT)
        beq     @L1
        inc     TEXT
        bne     @L6
        inc     TEXT+1
@L6:    cmp     #FONT_GLYPHS
        bcs     @L11
        stz     GLYPH+1
        asl     a
        asl     a
        rol     GLYPH+1
        asl     a
        rol     GLYPH+1
        clc
        adc     #<font
        sta     GLYPH
        lda     GLYPH+1
        adc     #>font
        sta     GLYPH+1
        lda     #$80
        sta     colmask

; Next glyph column, from its top row down

@L7:    lda     top
        sta     across
        lda     top+1
        sta     across+1
        ldy     #0
@L8:    lda     (GLYPH),y
        and     colmask
        beq     @L9
        phy
        jsr     BOX
        ply
@L9:    clc
        lda     across
        adc     scaley
        sta     across
        bcc     @L10
        inc     across+1
@L10:   iny
        cpy     #8
        bne     @L8
        jsr     ADVANCE
        lsr     colmask
        bcc     @L7
        bra     @L5

; The font has no glyph for the character, so it is a space

@L11:   ldy     #8
@L12:   jsr     ADVANCE
        dey
        bne     @L12
        bra     @L5

; ------------------------------------------------------------------------
; Move along the text by one glyph column. Y stays as it is.

ADVANCE:
        lda     textdir
        bne     @L1
        clc
        lda     along
        adc     scalex
        sta     along
        bcc     @L2
        inc     along+1
        rts
@L1:    sec
        lda     along
        sbc     scalex
        sta     along
        bcs     @L2
        dec     along+1
@L2:    rts

; ------------------------------------------------------------------------
; Draw one glyph pixel of OUTTEXT: the box of scalex along the text from
; along and scaley across the text from across, as much of it as is on the
; screen.

BOX:    lda     textdir
        bne     @L1
        side    X1, X2, along, spanx
        side    Y1, Y2, across, spany
        bra     @L2
@L1:    side    Y1, Y2, along, spanx
        side    X1, X2, across, spany
@L2:    clip    X1, X2, x_res, NOBOX
        clip    Y1, Y2, y_res, NOBOX
        jmp     BAR
NOBOX:  rts

        .include        "../../tgi/tgidrv_line.inc"
