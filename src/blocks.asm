;=====================================================================
; File     : blocks.asm
; Contents : Block hits and mushroom
; Author   : Aimee (23F-3060)
; Modules  : 12
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;---------------------------------------------------------------------
; HitBlock(px, py)
; Purpose : the hero's head hit the tile at (px, py) from below.
;           Brick  : broken by big hero (+50), nothing when small.
;           ? coin : becomes empty, coin +200.
;           ? mush : becomes empty, a mushroom appears on top.
; Inputs  : [bp+6] px, [bp+4] py
; Registers changed: none
;---------------------------------------------------------------------
HitBlock:
        push    bp
        mov     bp, sp
        push    ax

        push    word [bp+6]
        push    word [bp+4]
        call    GetTile

        cmp     ax, T_BRICK
        je      .brick
        cmp     ax, T_QCOIN
        je      .coin_block
        cmp     ax, T_QMUSH
        je      .mushroom_block
        jmp     .done

.brick:
        cmp     byte [hero_hp], 2
        jne     .done               ; small hero: nothing happens
        push    word [bp+6]
        push    word [bp+4]
        push    T_SKY
        call    SetTile
        push    50
        call    AddScore
        jmp     .done

.coin_block:
        push    word [bp+6]
        push    word [bp+4]
        push    T_EMPTY
        call    SetTile
        call    AddCoin
        jmp     .done

.mushroom_block:
        push    word [bp+6]
        push    word [bp+4]
        push    T_EMPTY
        call    SetTile
        mov     ax, [bp+6]
        and     ax, 0xFFF0          ; x of the block
        push    ax
        mov     ax, [bp+4]
        and     ax, 0xFFF0
        sub     ax, TILE            ; one tile above the block
        push    ax
        call    SpawnMushroom
.done:
        pop     ax
        pop     bp
        ret     4

;---------------------------------------------------------------------
; SpawnMushroom(x, y)
; Purpose : puts a mushroom into the first free record.
; Inputs  : [bp+6] world x, [bp+4] world y
; Registers changed: none
;---------------------------------------------------------------------
SpawnMushroom:
        push    bp
        mov     bp, sp
        push    ax
        push    cx
        push    si

        mov     si, enemy_table
        mov     cx, MAX_ENTITIES
.find_free:
        cmp     byte [si+E_TYPE], TYPE_NONE
        je      .found
        add     si, E_SIZE
        loop    .find_free
        jmp     .done               ; table full

.found:
        mov     byte [si+E_TYPE], TYPE_MUSHROOM
        mov     byte [si+E_STATE], 0
        mov     ax, [bp+6]
        mov     [si+E_X], ax
        mov     byte [si+E_XFRAC], 0
        mov     byte [si+E_DIR], DIR_RIGHT
        mov     ax, [bp+4]
        mov     [si+E_Y], ax
        mov     byte [si+E_YFRAC], 0
        mov     byte [si+E_ACTIVE], 1
        mov     word [si+E_VY], 0
        mov     word [si+E_TIMER], 0
.done:
        pop     si
        pop     cx
        pop     ax
        pop     bp
        ret     4
