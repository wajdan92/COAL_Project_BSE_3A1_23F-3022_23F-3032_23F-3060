;=====================================================================
; File     : mario.asm
; Project  : EL2003 COAL Semester Project - 16-bit platform game
; Team     : 23F-3022, 23F-3032, 23F-3060
; Build    : nasm -f bin mario.asm -o MARIO.COM
; Run      : MARIO.COM inside DOSBox (set cycles=max)
;
; Files (each one holds a group of modules):
;   constants.inc graphics.asm map.asm data.asm      - 23F-3022
;   keyboard.asm timer.asm camera.asm physics.asm
;   collision.asm                                    - 23F-3032
;   enemies.asm blocks.asm score.asm states.asm
;   lifecycle.asm                                    - 23F-3060
;
; Sections inside the files (original order):
;   1. Constants (EQU)
;   2. Main program and main loop (state machine with jump table)
;   3. Interrupt handlers (keyboard INT 9, timer INT 8) and setup
;   4. Drawing procedures (pixel, rectangle, text, numbers, sprites)
;   5. Level map procedures (get / set tile, solid test, reset)
;   6. Hero (player) movement and collision
;   7. Enemies, shells and mushrooms
;   8. Score, coins and lives
;   9. Game states (title, playing, paused, dying, ...)
;  10. Data (tables, map, sprites, strings, variables)
;
; Calling rule used everywhere:
;   - Inputs are PUSHed on the stack before CALL (first input pushed
;     first). Inside the procedure they are read with [bp+n].
;   - The procedure removes its own inputs with "ret n".
;   - Every procedure saves and restores every register it changes,
;     except AX when AX is used to return a value.
;   - ES always holds the frame buffer segment during the game.
;
; Interrupts used: INT 10h (video mode, 2 calls) and INT 21h (exit,
; 1 call). Everything else is done with direct memory and port access.
;=====================================================================

[org 0x0100]

        jmp     main

%include "constants.inc"

;=====================================================================
; 2. MAIN PROGRAM
;=====================================================================

main:
        ; The frame buffer is the 64 KB segment right after our program.
        ; A .COM program owns all free memory, so this space is ours.
        mov     ax, cs
        add     ax, 0x1000
        mov     [fb_seg], ax

        call    CopyFont            ; copy the 8x8 font from the BIOS ROM
        call    BuildCharTables     ; fill the character -> colour tables

        ; turn the sprite pictures (letters) into colour numbers
        push    sprite_data_start
        push    sprite_data_end - sprite_data_start
        push    sprite_color_table
        call    TranslateBytes

        ; turn the level picture (letters) into tile codes
        push    level_original
        push    MAP_SIZE
        push    tile_char_table
        call    TranslateBytes

        mov     ax, 0x0013          ; VGA mode 13h: 320x200, 256 colours
        int     0x10

        call    SetPalette
        call    InstallHandlers     ; our keyboard and timer routines

        mov     es, [fb_seg]        ; ES = frame buffer from now on
        mov     byte [game_state], ST_TITLE
        mov     byte [menu_choice], 0

main_loop:
        call    WaitForTick         ; one frame per timer tick

        ; jump table: call the procedure of the current state
        mov     bl, [game_state]
        xor     bh, bh
        shl     bx, 1               ; each table entry is a word
        call    [state_table+bx]

        cmp     byte [game_state], ST_EXIT
        je      quit_game

        call    ShowFrame           ; frame buffer -> video memory
        jmp     main_loop

quit_game:
        call    RemoveHandlers      ; give INT 8 / INT 9 back to BIOS
        mov     ax, 0x0003          ; back to 80x25 text mode
        int     0x10
        mov     ax, 0x4C00          ; return to DOS
        int     0x21

;=====================================================================
; Program parts (one file per group of modules)
;=====================================================================
%include "graphics.asm"
%include "map.asm"
%include "keyboard.asm"
%include "timer.asm"
%include "camera.asm"
%include "physics.asm"
%include "collision.asm"
%include "enemies.asm"
%include "blocks.asm"
%include "score.asm"
%include "states.asm"
%include "lifecycle.asm"

; data must come last
%include "data.asm"
