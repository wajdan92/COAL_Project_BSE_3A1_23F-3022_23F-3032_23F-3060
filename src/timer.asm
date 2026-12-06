;=====================================================================
; File     : timer.asm
; Contents : Timer handler, vector install / remove, frame wait, game clock
; Author   : Muhammad Uzair (23F-3032)
; Modules  : 8
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;---------------------------------------------------------------------
; TimerISR - our INT 8 handler (hardware timer, 30 times a second)
; Purpose : counts ticks, then jumps to the old BIOS handler, which
;           sends the EOI and does IRET.
; Outputs : tick_count + 1
;---------------------------------------------------------------------
TimerISR:
        inc     word [cs:tick_count]
        jmp     far [cs:old_timer_isr]

;---------------------------------------------------------------------
; InstallHandlers
; Purpose : saves the old INT 8 / INT 9 vectors and writes ours into
;           the interrupt vector table (segment 0, 4 bytes per vector).
;           Sets the timer chip (port 43h/40h) to 30 ticks per second.
; Registers changed: none
;---------------------------------------------------------------------
InstallHandlers:
        push    ax
        push    es

        cli                         ; no interrupts while we change it
        xor     ax, ax
        mov     es, ax              ; ES = 0 = interrupt vector table

        ; keyboard: vector 9 is at 9*4
        mov     ax, [es:9*4]
        mov     [old_kb_isr], ax
        mov     ax, [es:9*4+2]
        mov     [old_kb_isr+2], ax
        mov     word [es:9*4], KeyboardISR
        mov     [es:9*4+2], cs

        ; timer: vector 8 is at 8*4
        mov     ax, [es:8*4]
        mov     [old_timer_isr], ax
        mov     ax, [es:8*4+2]
        mov     [old_timer_isr+2], ax
        mov     word [es:8*4], TimerISR
        mov     [es:8*4+2], cs

        ; timer chip channel 0, mode 3, new divisor (low byte, high byte)
        mov     al, 0x36
        out     0x43, al
        mov     ax, TIMER_DIVISOR
        out     0x40, al
        mov     al, ah
        out     0x40, al
        sti

        pop     es
        pop     ax
        ret

;---------------------------------------------------------------------
; RemoveHandlers
; Purpose : puts back the old INT 8 / INT 9 vectors and the normal
;           timer speed (divisor 0 = 65536 = 18.2 ticks per second).
; Registers changed: none
;---------------------------------------------------------------------
RemoveHandlers:
        push    ax
        push    es

        cli
        xor     ax, ax
        mov     es, ax

        mov     ax, [old_kb_isr]
        mov     [es:9*4], ax
        mov     ax, [old_kb_isr+2]
        mov     [es:9*4+2], ax

        mov     ax, [old_timer_isr]
        mov     [es:8*4], ax
        mov     ax, [old_timer_isr+2]
        mov     [es:8*4+2], ax

        mov     al, 0x36
        out     0x43, al
        xor     al, al
        out     0x40, al
        out     0x40, al
        sti

        pop     es
        pop     ax
        ret

;---------------------------------------------------------------------
; WaitForTick
; Purpose : waits until the timer handler changes tick_count, so the
;           game runs at the same speed on every computer.
; Registers changed: none
;---------------------------------------------------------------------
WaitForTick:
        push    ax
        mov     ax, [tick_count]
.wait:
        cmp     ax, [tick_count]
        je      .wait
        pop     ax
        ret

;---------------------------------------------------------------------
; UpdateClock
; Purpose : counts frames; every 30 frames (1 second) time - 1.
;           Time 0 kills the hero. Also counts down invulnerability.
; Registers changed: none
;---------------------------------------------------------------------
UpdateClock:
        inc     word [second_frames]
        cmp     word [second_frames], FPS
        jb      .invulnerable
        mov     word [second_frames], 0
        cmp     word [time_left], 0
        je      .invulnerable
        dec     word [time_left]
        jnz     .invulnerable
        push    0
        call    StartDying
.invulnerable:
        cmp     word [hero_invuln], 0
        je      .done
        dec     word [hero_invuln]
.done:
        ret
