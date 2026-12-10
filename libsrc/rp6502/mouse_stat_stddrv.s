;
; 2026, Rumbledethumps
;
; Address of the static standard mouse driver
;
; const void mouse_static_stddrv[];
;

        .import         _rp6502_tablet_mou

        .export         _mouse_static_stddrv := _rp6502_tablet_mou
