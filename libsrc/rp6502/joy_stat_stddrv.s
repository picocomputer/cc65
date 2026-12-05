;
; 2026, Rumbledethumps
;
; Address of the static standard joystick driver
;
; const void joy_static_stddrv[];
;

        .import         _rp6502_stdjoy_joy

        .export         _joy_static_stddrv := _rp6502_stdjoy_joy
