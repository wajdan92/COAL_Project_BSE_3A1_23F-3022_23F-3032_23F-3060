;=====================================================================
; File     : lifecycle.asm
; Contents : Death, win, restart and new game
; Author   : Aimee (23F-3060)
; Modules  : 15
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;---------------------------------------------------------------------
; StartWin
; Purpose : snaps the hero to the pole and enters the WIN state.
;           The clock and the controls stop because WinState does not
;           read them.
; Registers changed: none
;---------------------------------------------------------------------
StartWin:
        mov     word [hero_x], HERO_POLE_X
        mov     byte [hero_xfrac], 0
        mov     word [hero_vx], 0
        mov     word [hero_vy], 0
        mov     byte [hero_facing], FACE_RIGHT
        mov     byte [win_phase], 0
        mov     byte [game_state], ST_WIN
        ret

;---------------------------------------------------------------------
; StartDying(is_pit)
; Purpose : enters the DYING state. Enemy death: hop up first.
;           Pit death: just keep falling.
; Inputs  : [bp+4] 1 = pit, 0 = other death
; Registers changed: none
;---------------------------------------------------------------------
StartDying:
        push    bp
        mov     bp, sp

        mov     byte [game_state], ST_DYING
        mov     word [state_timer], DEATH_FRAMES
        mov     word [hero_vx], 0
        mov     word [hero_invuln], 0
        mov     word [hero_vy], DEATH_HOP
        cmp     word [bp+4], 0
        je      .done
        mov     word [hero_vy], 0
.done:
        pop     bp
        ret     2

;---------------------------------------------------------------------
; DyingState
; Purpose : the hero moves with gravity only (no collisions) for
;           1.5 s, then lives - 1 and LIFE LOST or GAME OVER.
; Registers changed: none
;---------------------------------------------------------------------
DyingState:
        push    ax

        add     word [hero_vy], GRAVITY
        cmp     word [hero_vy], MAX_FALL
        jle     .move
        mov     word [hero_vy], MAX_FALL
.move:
        mov     ax, [hero_vy]
        add     [hero_yfrac], al
        mov     al, ah
        cbw
        adc     [hero_y], ax

        dec     word [state_timer]
        jnz     .draw
        dec     word [lives]
        cmp     word [lives], 0
        je      .game_over
        mov     byte [game_state], ST_LIFE_LOST
        mov     word [state_timer], LIFE_LOST_FRAMES
        jmp     .draw
.game_over:
        mov     byte [game_state], ST_GAME_OVER
.draw:
        call    DrawGame
        pop     ax
        ret

;---------------------------------------------------------------------
; LifeLostState
; Purpose : black screen with world name, hero and lives for 2 s,
;           then the level restarts.
; Registers changed: none
;---------------------------------------------------------------------
LifeLostState:
        push    C_BLACK
        call    ClearScreen
        push    124
        push    72
        push    txt_world_full
        push    C_WHITE
        call    DrawString
        push    136
        push    96
        push    hero_stand_sprite
        push    16
        push    0
        call    DrawSprite
        push    160
        push    100
        push    txt_x
        push    C_WHITE
        call    DrawString
        push    168
        push    100
        push    word [lives]
        push    2
        push    C_WHITE
        call    DrawNumber

        dec     word [state_timer]
        jnz     .done
        call    ResetLevel
        mov     byte [game_state], ST_PLAYING
.done:
        ret

;---------------------------------------------------------------------
; WinState
; Purpose : phase 0: slide down the pole to its base block.
;           phase 1: hero hidden for 1 s (he went into the castle),
;           then time bonus = time * 50 and LEVEL COMPLETE.
; Registers changed: none
;---------------------------------------------------------------------
WinState:
        push    ax
        push    bx
        push    dx

        cmp     byte [win_phase], 0
        jne     .hidden

        add     word [hero_y], 2    ; slide 2 pixels per frame
        call    GetHeroHeight
        mov     bx, [hero_y]
        add     bx, ax              ; BX = feet
        cmp     bx, POLE_BASE_Y
        jl      .draw
        mov     bx, POLE_BASE_Y
        sub     bx, ax
        mov     [hero_y], bx
        mov     byte [win_phase], 1
        mov     word [state_timer], HIDE_FRAMES
        jmp     .draw

.hidden:
        dec     word [state_timer]
        jnz     .draw
        mov     ax, [time_left]
        mov     bx, 50
        mul     bx                  ; DX:AX = time * 50 (fits in AX)
        mov     [time_bonus], ax
        push    ax
        call    AddScore
        mov     byte [game_state], ST_LEVEL_DONE
.draw:
        call    DrawGame
        pop     dx
        pop     bx
        pop     ax
        ret

;---------------------------------------------------------------------
; ResetLevel
; Purpose : starts the level again: map, enemies, hero (small),
;           camera, clock. Score, coins and lives are kept.
; Registers changed: none
;---------------------------------------------------------------------
ResetLevel:
        call    ResetMap
        call    ResetEnemies
        mov     word [hero_x], HERO_START_X
        mov     byte [hero_xfrac], 0
        mov     word [hero_y], HERO_START_Y
        mov     byte [hero_yfrac], 0
        mov     word [hero_vx], 0
        mov     word [hero_vy], 0
        mov     byte [hero_on_ground], 1
        mov     byte [hero_facing], FACE_RIGHT
        mov     byte [hero_hp], 1
        mov     word [hero_invuln], 0
        mov     word [stomp_chain], 0
        mov     byte [jump_lock], 1
        mov     word [camera_x], 0
        mov     word [time_left], START_TIME
        mov     word [second_frames], 0
        ret

;---------------------------------------------------------------------
; NewGame
; Purpose : score 0, coins 0, lives 3, then ResetLevel.
; Registers changed: none
;---------------------------------------------------------------------
NewGame:
        mov     word [score_lo], 0
        mov     word [score_hi], 0
        mov     word [coins], 0
        mov     word [lives], START_LIVES
        call    ResetLevel
        ret
