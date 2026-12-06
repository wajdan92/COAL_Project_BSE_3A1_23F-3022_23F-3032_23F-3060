;=====================================================================
; File     : keyboard.asm
; Contents : Keyboard interrupt handler (INT 9)
; Author   : Muhammad Uzair (23F-3032)
; Modules  : 7
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;---------------------------------------------------------------------
; KeyboardISR - our INT 9 handler (hardware keyboard interrupt)
; Purpose : reads the scan code from port 60h and keeps key_state
;           (1 = held, 0 = released) so many keys work together.
;           Also remembers the last pressed key in last_key.
; Inputs  : port 60h      Outputs: key_state, last_key
; Registers changed: none (AX, BX saved)
;---------------------------------------------------------------------
KeyboardISR:
        push    ax
        push    bx

        in      al, 0x60            ; read the scan code
        cmp     al, 0xE0            ; arrow keys send E0h first: ignore it
        je      .send_eoi

        mov     bl, al
        and     bx, 0x007F          ; BX = key number without bit 7
        test    al, 0x80            ; bit 7 set means key released
        jnz     .released

        mov     byte [cs:key_state+bx], 1
        mov     [cs:last_key], al
        jmp     .send_eoi

.released:
        mov     byte [cs:key_state+bx], 0

.send_eoi:
        mov     al, 0x20            ; end of interrupt to the PIC
        out     0x20, al
        pop     bx
        pop     ax
        iret
