;=====================================================================
; File     : states.asm
; Contents : Title, playing, paused, level complete and game over states
; Author   : Aimee (23F-3060)
; Modules  : 14
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;---------------------------------------------------------------------
; TitleState
; Purpose : Up / Down move the highlight, Enter selects, Esc exits.
; Registers changed: none
;---------------------------------------------------------------------
TitleState:
        push    ax

        xor     al, al
        xchg    al, [last_key]      ; read and clear the last key

        cmp     al, SC_UP
        je      .toggle
        cmp     al, SC_DOWN
        je      .toggle
        cmp     al, SC_ESC
        je      .exit
        cmp     al, SC_ENTER
        jne     .draw
        cmp     byte [menu_choice], 0
        jne     .exit
        call    NewGame
        mov     byte [game_state], ST_PLAYING
        call    DrawGame
        jmp     .done

.toggle:
        xor     byte [menu_choice], 1
        jmp     .draw
.exit:
        mov     byte [game_state], ST_EXIT
        jmp     .done
.draw:
        call    DrawTitleScreen
.done:
        pop     ax
        ret

;---------------------------------------------------------------------
; DrawTitleScreen
; Purpose : game name, START GAME / EXIT menu, team roll numbers.
; Registers changed: none
;---------------------------------------------------------------------
DrawTitleScreen:
        push    ax
        push    bx

        push    C_SKY
        call    ClearScreen
        push    C_YELLOW
        call    DrawBorder

        ; title box
        push    40
        push    20
        push    240
        push    44
        push    C_DARK
        call    FillRect
        push    44
        push    24
        push    232
        push    36
        push    C_GROUND
        call    FillRect

        push    116
        push    30
        push    txt_game_name
        push    C_YELLOW
        call    DrawString
        push    76
        push    44
        push    txt_subtitle
        push    C_WHITE
        call    DrawString

        ; menu: the chosen line is yellow with an arrow
        mov     ax, C_YELLOW
        mov     bx, C_WHITE
        cmp     byte [menu_choice], 0
        je      .colours_ready
        xchg    ax, bx
.colours_ready:
        push    128
        push    88
        push    txt_start
        push    ax
        call    DrawString
        push    128
        push    104
        push    txt_exit
        push    bx
        call    DrawString

        mov     ax, 88              ; arrow y
        cmp     byte [menu_choice], 0
        je      .arrow
        mov     ax, 104
.arrow:
        push    112
        push    ax
        push    '>'
        push    C_YELLOW
        call    DrawChar

        ; pictures
        push    56
        push    88
        push    hero_stand_sprite
        push    16
        push    FLAG_TALL
        call    DrawSprite
        push    248
        push    104
        push    walker_sprite
        push    16
        push    0
        call    DrawSprite

        ; team
        push    112
        push    130
        push    txt_team
        push    C_WHITE
        call    DrawString
        push    128
        push    142
        push    txt_roll1
        push    C_YELLOW
        call    DrawString
        push    128
        push    152
        push    txt_roll2
        push    C_YELLOW
        call    DrawString
        push    128
        push    162
        push    txt_roll3
        push    C_YELLOW
        call    DrawString

        push    32
        push    180
        push    txt_controls
        push    C_WHITE
        call    DrawString

        pop     bx
        pop     ax
        ret

;---------------------------------------------------------------------
; PlayingState
; Purpose : one frame of the game, in the order of the manual:
;           keys, hero, enemies, contacts, clock, death / flag,
;           camera, drawing.
; Registers changed: none
;---------------------------------------------------------------------
PlayingState:
        push    ax

        xor     al, al
        xchg    al, [last_key]
        cmp     al, SC_P
        jne     .not_pause
        mov     byte [game_state], ST_PAUSED
        call    DrawPausedScreen
        jmp     .done
.not_pause:
        cmp     al, SC_ESC
        jne     .not_escape
        mov     byte [game_state], ST_TITLE
        jmp     .done
.not_escape:
        cmp     al, SC_T            ; debug key: 5 seconds left
        jne     .not_t
        mov     word [time_left], 5
.not_t:
        cmp     al, SC_C            ; debug key: 99 coins
        jne     .update
        mov     word [coins], 99

.update:
        inc     word [anim_frame]
        call    UpdateHeroHorizontal
        call    UpdateHeroVertical
        call    CollectCoins
        call    UpdateEnemies
        call    CheckHeroEnemies
        cmp     byte [game_state], ST_PLAYING
        jne     .camera
        call    UpdateClock
        cmp     byte [game_state], ST_PLAYING
        jne     .camera

        cmp     word [hero_y], MAP_BOTTOM   ; fell into a pit?
        jl      .flag
        push    1
        call    StartDying
        jmp     .camera
.flag:
        call    CheckFlagPole
.camera:
        call    UpdateCamera
        call    DrawGame
.done:
        pop     ax
        ret

;---------------------------------------------------------------------
; PausedState
; Purpose : nothing moves. P continues, Esc goes to the title.
; Registers changed: none
;---------------------------------------------------------------------
PausedState:
        push    ax

        xor     al, al
        xchg    al, [last_key]
        cmp     al, SC_P
        jne     .not_p
        mov     byte [game_state], ST_PLAYING
        jmp     .done
.not_p:
        cmp     al, SC_ESC
        jne     .draw
        mov     byte [game_state], ST_TITLE
        jmp     .done
.draw:
        call    DrawPausedScreen
.done:
        pop     ax
        ret

;---------------------------------------------------------------------
; DrawPausedScreen
; Purpose : the frozen game picture with a PAUSED box on it.
; Registers changed: none
;---------------------------------------------------------------------
DrawPausedScreen:
        call    DrawGame
        push    104
        push    84
        push    112
        push    32
        push    C_YELLOW
        call    FillRect
        push    106
        push    86
        push    108
        push    28
        push    C_BLACK
        call    FillRect
        push    136
        push    96
        push    txt_paused
        push    C_YELLOW
        call    DrawString
        ret

;---------------------------------------------------------------------
; LevelDoneState
; Purpose : shows score, coins, time left and time bonus. Enter goes
;           back to the title.
; Registers changed: none
;---------------------------------------------------------------------
LevelDoneState:
        push    ax

        xor     al, al
        xchg    al, [last_key]
        cmp     al, SC_ENTER
        jne     .draw
        mov     byte [game_state], ST_TITLE
.draw:
        push    C_BLACK
        call    ClearScreen
        push    C_YELLOW
        call    DrawBorder

        push    100
        push    36
        push    txt_level_done
        push    C_YELLOW
        call    DrawString

        push    72
        push    72
        push    txt_score
        push    C_WHITE
        call    DrawString
        push    176
        push    72
        push    C_WHITE
        call    DrawScore

        push    72
        push    88
        push    txt_coins
        push    C_WHITE
        call    DrawString
        push    176
        push    88
        push    word [coins]
        push    2
        push    C_WHITE
        call    DrawNumber

        push    72
        push    104
        push    txt_time_left
        push    C_WHITE
        call    DrawString
        push    176
        push    104
        push    word [time_left]
        push    3
        push    C_WHITE
        call    DrawNumber

        push    72
        push    120
        push    txt_bonus
        push    C_WHITE
        call    DrawString
        push    176
        push    120
        push    word [time_bonus]
        push    5
        push    C_YELLOW
        call    DrawNumber

        push    116
        push    160
        push    txt_press_enter
        push    C_WHITE
        call    DrawString

        pop     ax
        ret

;---------------------------------------------------------------------
; GameOverState
; Purpose : GAME OVER with the final score. Enter goes to the title.
; Registers changed: none
;---------------------------------------------------------------------
GameOverState:
        push    ax

        xor     al, al
        xchg    al, [last_key]
        cmp     al, SC_ENTER
        jne     .draw
        mov     byte [game_state], ST_TITLE
.draw:
        push    C_BLACK
        call    ClearScreen
        push    C_RED
        call    DrawBorder

        push    124
        push    60
        push    txt_game_over
        push    C_RED
        call    DrawString
        push    116
        push    90
        push    txt_final_score
        push    C_WHITE
        call    DrawString
        push    136
        push    104
        push    C_YELLOW
        call    DrawScore
        push    116
        push    150
        push    txt_press_enter
        push    C_WHITE
        call    DrawString

        pop     ax
        ret

;---------------------------------------------------------------------
; DrawGame
; Purpose : draws one complete game picture into the frame buffer:
;           sky, tiles, flag, enemies, hero, HUD, black bottom strip.
; Registers changed: none
;---------------------------------------------------------------------
DrawGame:
        push    C_SKY
        call    ClearScreen
        call    DrawMap
        call    DrawFlag
        call    DrawEnemies
        call    DrawHero
        call    DrawHud

        push    0
        push    MAP_BOTTOM
        push    SCREEN_W
        push    SCREEN_H-MAP_BOTTOM
        push    C_BLACK
        call    FillRect
        ret
