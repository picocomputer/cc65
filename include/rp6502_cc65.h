/*****************************************************************************/
/*                                                                           */
/*                              rp6502_cc65.h                                */
/*                                                                           */
/*              Picocomputer 6502 support for the cc65 library               */
/*                                                                           */
/*                                                                           */
/* This software is provided 'as-is', without any expressed or implied       */
/* warranty.  In no event will the authors be held liable for any damages    */
/* arising from the use of this software.                                    */
/*                                                                           */
/* Permission is granted to anyone to use this software for any purpose,     */
/* including commercial applications, and to alter it and redistribute it    */
/* freely, subject to the following restrictions:                            */
/*                                                                           */
/* 1. The origin of this software must not be misrepresented; you must not   */
/*    claim that you wrote the original software. If you use this software   */
/*    in a product, an acknowledgment in the product documentation would be  */
/*    appreciated but is not required.                                       */
/* 2. Altered source versions must be plainly marked as such, and must not   */
/*    be misrepresented as being the original software.                      */
/* 3. This notice may not be removed or altered from any source              */
/*    distribution.                                                          */
/*                                                                           */
/*****************************************************************************/

#ifndef _RP6502_CC65_H
#define _RP6502_CC65_H

/* This file is for the cc65 library. It comes with <target.h>, which the
** headers of the library include. A program that uses only the Picocomputer
** API includes <rp6502.h>.
*/

/* Keys that cgetc() returns as the byte the terminal sends for them */
#define CH_STOP         0x03    /* Ctrl-C */
#define CH_TAB          0x09
#define CH_ENTER        0x0D
#define CH_ESC          0x1B
#define CH_DEL          0x7F    /* Backspace */

/* Keys that the terminal sends as an escape sequence, which cgetc() returns
** as one byte. Every byte from 0x20 to 0xFF is a character that some keyboard
** layout types, so these codes are control codes. The values are our own,
** and are codes that the terminal shows as a character, not ones that it
** acts on. A Ctrl key that sends the same code reads as that key.
*/
#define CH_HOME         0x01
#define CH_END          0x02
#define CH_PGUP         0x04
#define CH_PGDN         0x05
#define CH_INS          0x06
#define CH_DELCHR       0x19    /* The Delete key */
#define CH_F1           0x10
#define CH_F2           0x11
#define CH_F3           0x12
#define CH_F4           0x13
#define CH_F5           0x14
#define CH_F6           0x15
#define CH_F7           0x16
#define CH_F8           0x17
#define CH_CURS_UP      0x1C
#define CH_CURS_DOWN    0x1D
#define CH_CURS_RIGHT   0x1E
#define CH_CURS_LEFT    0x1F

/* Line drawing. cputc() shows these codes as the line drawing characters of
** the VT100, which are the same in every code page and on every terminal.
*/
#define CH_HLINE        0x10
#define CH_VLINE        0x11
#define CH_ULCORNER     0x12
#define CH_URCORNER     0x13
#define CH_LLCORNER     0x14
#define CH_LRCORNER     0x15
#define CH_TTEE         0x16
#define CH_BTEE         0x17
#define CH_LTEE         0x18
#define CH_RTEE         0x19
#define CH_CROSS        0x1A

/* Colors. These are the 16 ANSI colors of the terminal by their numbers.
** textcolor() and bgcolor() also take any of the 256 colors by its number.
*/
#define COLOR_BLACK             0x00
#define COLOR_RED               0x01
#define COLOR_GREEN             0x02
#define COLOR_YELLOW            0x03
#define COLOR_BLUE              0x04
#define COLOR_MAGENTA           0x05
#define COLOR_CYAN              0x06
#define COLOR_WHITE             0x07
#define COLOR_GRAY              0x08
#define COLOR_LIGHTRED          0x09
#define COLOR_LIGHTGREEN        0x0A
#define COLOR_LIGHTYELLOW       0x0B
#define COLOR_LIGHTBLUE         0x0C
#define COLOR_LIGHTMAGENTA      0x0D
#define COLOR_LIGHTCYAN         0x0E
#define COLOR_LIGHTWHITE        0x0F

/* The terminal has no border. This makes bordercolor() in conio.h a macro
** that does nothing.
*/
#define _bordercolor(color)     COLOR_BLACK

/* Masks for joy_read(). The four joysticks are the four gamepads. A direction
** is the d-pad or the left stick. Buttons 1 to 4 are A, B, X, and Y.
*/
#define JOY_UP_MASK             0x01
#define JOY_DOWN_MASK           0x02
#define JOY_LEFT_MASK           0x04
#define JOY_RIGHT_MASK          0x08
#define JOY_BTN_1_MASK          0x10
#define JOY_BTN_2_MASK          0x20
#define JOY_BTN_3_MASK          0x40
#define JOY_BTN_4_MASK          0x80

/* The drivers are linked into the program. There are no driver files. */
#define DYN_DRV                 0

/* The addresses of the static drivers */
extern void rp6502_stdjoy_joy[];        /* Referred to by joy_static_stddrv[] */
extern void rp6502_tablet_mou[];        /* Referred to by mouse_static_stddrv[] */

/* End of rp6502_cc65.h */
#endif
