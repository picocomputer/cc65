;
; 2026, Rumbledethumps
;
; Address of the static standard tgi driver
;
; const void tgi_static_stddrv[];
;

        .import         _rp6502_320_240_16_tgi

        .export         _tgi_static_stddrv := _rp6502_320_240_16_tgi
