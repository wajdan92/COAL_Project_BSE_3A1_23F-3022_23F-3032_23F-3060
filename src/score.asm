;=====================================================================
; File     : score.asm
; Contents : Score, coins, lives and HUD
; Author   : Aimee (23F-3060)
; Modules  : 13
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;---------------------------------------------------------------------
; AddScore(points)
; Purpose : 32-bit score = score + points (ADD then ADC for the
;           carry into the high word). Never more than 999999.
; Inputs  : [bp+4] points
; Registers changed: none
;---------------------------------------------------------------------
AddScore:
        push    bp
        mov     bp, sp
        push    ax

        mov     ax, [bp+4]
        add     [score_lo], ax
        adc     word [score_hi], 0

        cmp     word [score_hi], MAX_SCORE_HI
        jb      .done
        ja      .clamp
        cmp     word [score_lo], MAX_SCORE_LO
        jbe     .done
.clamp:
        mov     word [score_hi], MAX_SCORE_HI
        mov     word [score_lo], MAX_SCORE_LO
.done:
        pop     ax
        pop     bp
        ret     2

;---------------------------------------------------------------------
; AddLife
; Purpose : lives + 1, never more than 99.
; Registers changed: none
;---------------------------------------------------------------------
AddLife:
        cmp     word [lives], MAX_LIVES
        jae     .done
        inc     word [lives]
.done:
        ret

;---------------------------------------------------------------------
; AddCoin
; Purpose : +200 points and coins + 1. At 100 coins: +1 life and the
;           counter goes back to 0.
; Registers changed: none
;---------------------------------------------------------------------
AddCoin:
        push    200
        call    AddScore
        inc     word [coins]
        cmp     word [coins], 100
        jb      .done
        mov     word [coins], 0
        call    AddLife
.done:
        ret

;---------------------------------------------------------------------
; AddStompPoints
; Purpose : chain + 1, then points from the stomp_points word table
;           (100, 200, 400 ...). From the 11th stomp: +1 life.
; Registers changed: none
;---------------------------------------------------------------------
AddStompPoints:
        push    bx

        inc     word [stomp_chain]
        mov     bx, [stomp_chain]
        cmp     bx, 11
        jb      .points
        call    AddLife
        jmp     .done
.points:
        dec     bx                  ; chain 1 -> entry 0
        shl     bx, 1               ; word table
        push    word [stomp_points+bx]
        call    AddScore
.done:
        pop     bx
        ret

;---------------------------------------------------------------------
; DrawScore(x, y, colour)
; Purpose : draws the 32-bit score as 6 digits. DX:AX / 1000 gives the
;           first 3 digits in AX and the last 3 digits in DX (the
;           score is at most 999999, so AX is at most 999).
; Inputs  : [bp+8] x, [bp+6] y, [bp+4] colour
; Registers changed: none
;---------------------------------------------------------------------
DrawScore:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    dx

        mov     ax, [score_lo]
        mov     dx, [score_hi]
        mov     bx, 1000
        div     bx                  ; AX = high part, DX = low part

        push    word [bp+8]
        push    word [bp+6]
        push    ax
        push    3
        push    word [bp+4]
        call    DrawNumber

        mov     ax, [bp+8]
        add     ax, 24              ; 3 characters to the right
        push    ax
        push    word [bp+6]
        push    dx
        push    3
        push    word [bp+4]
        call    DrawNumber

        pop     dx
        pop     bx
        pop     ax
        pop     bp
        ret     6

;---------------------------------------------------------------------
; DrawHud
; Purpose : draws the top 16-pixel strip: score, coins, world, time,
;           lives and health hearts. Time blinks red below 100.
; Registers changed: none
;---------------------------------------------------------------------
DrawHud:
        push    ax
        push    bx

        push    0
        push    0
        push    SCREEN_W
        push    16
        push    C_BLACK
        call    FillRect

        ; ---- labels (top line)
        push    8
        push    0
        push    txt_score
        push    C_WHITE
        call    DrawString

        push    72
        push    0
        push    txt_coins
        push    C_WHITE
        call    DrawString

        push    128
        push    0
        push    txt_world
        push    C_WHITE
        call    DrawString

        push    184
        push    0
        push    txt_time
        push    C_WHITE
        call    DrawString

        push    232
        push    0
        push    txt_lives
        push    C_WHITE
        call    DrawString

        push    280
        push    0
        push    txt_hp
        push    C_WHITE
        call    DrawString

        ; ---- values (bottom line)
        push    8
        push    8
        push    C_YELLOW
        call    DrawScore

        push    72
        push    8
        push    txt_x
        push    C_YELLOW
        call    DrawString
        push    80
        push    8
        push    word [coins]
        push    2
        push    C_YELLOW
        call    DrawNumber

        push    136
        push    8
        push    txt_world_number
        push    C_YELLOW
        call    DrawString

        ; time colour: yellow, or blinking red when below 100
        mov     ax, C_YELLOW
        cmp     word [time_left], 100
        jae     .time_colour_ok
        test    word [anim_frame], 8
        jz      .time_colour_ok
        mov     ax, C_RED
.time_colour_ok:
        push    184
        push    8
        push    word [time_left]
        push    3
        push    ax
        call    DrawNumber

        push    232
        push    8
        push    txt_x
        push    C_YELLOW
        call    DrawString
        push    240
        push    8
        push    word [lives]
        push    2
        push    C_YELLOW
        call    DrawNumber

        ; ---- hearts: first always full, second full only when HP = 2
        push    280
        push    8
        push    heart_full_sprite
        push    8
        push    0
        call    DrawSprite

        mov     bx, heart_empty_sprite
        cmp     byte [hero_hp], 2
        jne     .second_heart
        mov     bx, heart_full_sprite
.second_heart:
        push    292
        push    8
        push    bx
        push    8
        push    0
        call    DrawSprite

        pop     bx
        pop     ax
        ret
