;
; Ullrich von Bassewitz, 2011-07-17
;

        .include        "tgi-kernel.inc"


;-----------------------------------------------------------------------------
; void __fastcall__ tgi_settextdir (unsigned char dir);
; /* Set the direction for text output. dir is one of the TGI_TEXT_XXX
; ** constants.
; */
;

.proc   _tgi_settextdir

        sta     _tgi_textdir            ; Remember the direction
        ldx     _tgi_textscalew+3       ; Bitmap font width scale
        ldy     _tgi_textscaleh+3       ; Bitmap font height scale
        jmp     tgi_textstyle           ; Pass the style to the driver

.endproc

