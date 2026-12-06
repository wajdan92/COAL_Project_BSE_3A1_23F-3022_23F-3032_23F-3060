;=====================================================================
; File     : collision.asm
; Contents : Rectangle overlap, coin pickup, flag pole
; Author   : Muhammad Uzair (23F-3032)
; Modules  : 10
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;---------------------------------------------------------------------
; RectOverlap(x1, y1, w1, h1, x2, y2, w2, h2)
; Purpose : do two rectangles overlap?
;           x1 < x2+w2  and  x2 < x1+w1  and
;           y1 < y2+h2  and  y2 < y1+h1
; Inputs  : [bp+18] x1, [bp+16] y1, [bp+14] w1, [bp+12] h1,
;           [bp+10] x2, [bp+8]  y2, [bp+6]  w2, [bp+4]  h2
; Outputs : AX = 1 overlap, 0 no overlap
; Registers changed: AX
;---------------------------------------------------------------------
RectOverlap:
        push    bp
        mov     bp, sp
        push    bx

        xor     ax, ax

        mov     bx, [bp+10]
        add     bx, [bp+6]
        cmp     [bp+18], bx
        jge     .done
        mov     bx, [bp+18]
        add     bx, [bp+14]
        cmp     [bp+10], bx
        jge     .done
        mov     bx, [bp+8]
        add     bx, [bp+4]
        cmp     [bp+16], bx
        jge     .done
        mov     bx, [bp+16]
        add     bx, [bp+12]
        cmp     [bp+8], bx
        jge     .done
        mov     ax, 1
.done:
        pop     bx
        pop     bp
        ret     16

;---------------------------------------------------------------------
; TakeCoinAt(px, py)
; Purpose : if the tile at (px, py) is a coin, removes it and adds it.
; Inputs  : [bp+6] px, [bp+4] py
; Registers changed: none
;---------------------------------------------------------------------
TakeCoinAt:
        push    bp
        mov     bp, sp
        push    ax

        push    word [bp+6]
        push    word [bp+4]
        call    GetTile
        cmp     ax, T_COIN
        jne     .done
        push    word [bp+6]
        push    word [bp+4]
        push    T_SKY
        call    SetTile
        call    AddCoin
.done:
        pop     ax
        pop     bp
        ret     4

;---------------------------------------------------------------------
; CollectCoins
; Purpose : checks two points in the middle of the hero (near the
;           head and near the feet) for map coins.
; Registers changed: none
;---------------------------------------------------------------------
CollectCoins:
        push    ax
        push    bx
        push    dx

        call    GetHeroHeight
        mov     dx, ax
        mov     bx, [hero_x]
        add     bx, 8               ; centre column of the hero

        mov     ax, [hero_y]
        add     ax, 4
        push    bx
        push    ax
        call    TakeCoinAt

        mov     ax, [hero_y]
        add     ax, dx
        sub     ax, 5
        push    bx
        push    ax
        call    TakeCoinAt

        pop     dx
        pop     bx
        pop     ax
        ret

;---------------------------------------------------------------------
; CheckFlagPole
; Purpose : if the hero's centre touches the pole, gives points by the
;           map row of his feet (table flag_points) and starts the
;           win sequence.
; Registers changed: none
;---------------------------------------------------------------------
CheckFlagPole:
        push    ax
        push    bx
        push    dx

        call    GetHeroHeight
        mov     dx, ax
        mov     bx, [hero_x]
        add     bx, 8

        push    bx
        push    word [hero_y]
        call    GetTile             ; top
        cmp     ax, T_POLE
        je      .touched

        mov     ax, dx
        shr     ax, 1
        add     ax, [hero_y]
        push    bx
        push    ax
        call    GetTile             ; middle
        cmp     ax, T_POLE
        je      .touched

        mov     ax, [hero_y]
        add     ax, dx
        dec     ax
        push    bx
        push    ax
        call    GetTile             ; bottom
        cmp     ax, T_POLE
        jne     .done

.touched:
        mov     ax, [hero_y]        ; row of the feet = (y+h-1) / 16
        add     ax, dx
        dec     ax
        sar     ax, 4
        cmp     ax, 0
        jge     .row_not_negative
        xor     ax, ax
.row_not_negative:
        cmp     ax, 9
        jle     .row_ok
        mov     ax, 9
.row_ok:
        mov     bx, ax
        shl     bx, 1               ; word table
        push    word [flag_points+bx]
        call    AddScore
        call    StartWin
.done:
        pop     dx
        pop     bx
        pop     ax
        ret
