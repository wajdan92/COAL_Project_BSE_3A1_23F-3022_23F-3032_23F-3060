;=====================================================================
; File     : map.asm
; Contents : Level map lookup, reset and drawing
; Author   : Wajdan Ali Zikria (23F-3022)
; Modules  : 3
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;---------------------------------------------------------------------
; MapOffset(px, py)
; Purpose : converts a world pixel position to an index in the map:
;           row = py / 16, column = px / 16, index = row*60 + column.
; Inputs  : [bp+6] px, [bp+4] py
; Outputs : AX = index, or FFFFh when the point is outside the map
; Registers changed: AX
;---------------------------------------------------------------------
MapOffset:
        push    bp
        mov     bp, sp
        push    bx
        push    dx

        mov     ax, [bp+4]
        cmp     ax, 0
        jl      .outside
        cmp     ax, MAP_BOTTOM
        jge     .outside
        mov     bx, [bp+6]
        cmp     bx, 0
        jl      .outside
        cmp     bx, LEVEL_W_PX
        jge     .outside

        shr     ax, 4               ; row
        mov     dl, MAP_COLS
        mul     dl                  ; AX = row * 60
        shr     bx, 4               ; column
        add     ax, bx
        jmp     .done
.outside:
        mov     ax, 0xFFFF
.done:
        pop     dx
        pop     bx
        pop     bp
        ret     4

;---------------------------------------------------------------------
; GetTile(px, py)
; Purpose : returns the tile code at a world pixel position (working
;           map). Outside the map counts as sky.
; Inputs  : [bp+6] px, [bp+4] py
; Outputs : AX = tile code
; Registers changed: AX
;---------------------------------------------------------------------
GetTile:
        push    bp
        mov     bp, sp
        push    bx

        push    word [bp+6]
        push    word [bp+4]
        call    MapOffset
        cmp     ax, 0xFFFF
        je      .sky
        mov     bx, ax
        mov     al, [level_map+bx]
        xor     ah, ah
        jmp     .done
.sky:
        mov     ax, T_SKY
.done:
        pop     bx
        pop     bp
        ret     4

;---------------------------------------------------------------------
; SetTile(px, py, code)
; Purpose : changes one tile of the working map.
; Inputs  : [bp+8] px, [bp+6] py, [bp+4] new tile code
; Registers changed: none
;---------------------------------------------------------------------
SetTile:
        push    bp
        mov     bp, sp
        push    ax
        push    bx

        push    word [bp+8]
        push    word [bp+6]
        call    MapOffset
        cmp     ax, 0xFFFF
        je      .done
        mov     bx, ax
        mov     al, [bp+4]
        mov     [level_map+bx], al
.done:
        pop     bx
        pop     ax
        pop     bp
        ret     6

;---------------------------------------------------------------------
; IsSolidAt(px, py)
; Purpose : tells whether the tile at a pixel is solid (codes 1..10).
; Inputs  : [bp+6] px, [bp+4] py
; Outputs : AX = 1 solid, 0 not solid
; Registers changed: AX
;---------------------------------------------------------------------
IsSolidAt:
        push    bp
        mov     bp, sp

        push    word [bp+6]
        push    word [bp+4]
        call    GetTile
        cmp     ax, T_GROUND
        jb      .not_solid
        cmp     ax, T_STAIR
        ja      .not_solid
        mov     ax, 1
        jmp     .done
.not_solid:
        xor     ax, ax
.done:
        pop     bp
        ret     4

;---------------------------------------------------------------------
; ResetMap
; Purpose : copies the original map over the working map (REP MOVSB),
;           so used blocks, coins and broken bricks come back.
; Registers changed: none
;---------------------------------------------------------------------
ResetMap:
        push    cx
        push    si
        push    di
        push    es

        push    ds
        pop     es
        mov     si, level_original
        mov     di, level_map
        mov     cx, MAP_SIZE
        cld
        rep     movsb

        pop     es
        pop     di
        pop     si
        pop     cx
        ret

;---------------------------------------------------------------------
; ResetEnemies
; Purpose : copies the starting enemy table over the working table.
; Registers changed: none
;---------------------------------------------------------------------
ResetEnemies:
        push    cx
        push    si
        push    di
        push    es

        push    ds
        pop     es
        mov     si, enemy_start
        mov     di, enemy_table
        mov     cx, ENTITY_TABLE_SIZE
        cld
        rep     movsb

        pop     es
        pop     di
        pop     si
        pop     cx
        ret

;---------------------------------------------------------------------
; DrawMap
; Purpose : draws the visible part of the level. First column =
;           camera_x / 16 (SHR 4), its screen x = -(camera_x AND 15),
;           so the picture scrolls one pixel at a time. 21 columns.
; Registers changed: none
;---------------------------------------------------------------------
DrawMap:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di

        mov     ax, [camera_x]
        mov     si, ax
        shr     si, 4               ; SI = first map column
        and     ax, 15
        neg     ax
        mov     dx, ax              ; DX = screen x of that column
        mov     cx, 21              ; 20 columns + 1 partial column

.next_column:
        cmp     si, MAP_COLS
        jae     .done
        lea     bx, [level_map+MAP_COLS+si]   ; row 1 of this column
        mov     di, TILE                      ; DI = screen y of row 1
.next_row:
        mov     al, [bx]
        cmp     al, T_SKY
        je      .skip_tile
        xor     ah, ah
        push    dx
        push    di
        push    ax
        call    DrawTile
.skip_tile:
        add     bx, MAP_COLS        ; same column, next row
        add     di, TILE
        cmp     di, MAP_BOTTOM
        jb      .next_row

        inc     si
        add     dx, TILE
        loop    .next_column
.done:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

;---------------------------------------------------------------------
; DrawFlag
; Purpose : draws the ball and the cloth at the top of the flag pole.
;           FillRect cuts it if it is off the screen.
; Registers changed: none
;---------------------------------------------------------------------
DrawFlag:
        push    ax
        push    bx

        mov     ax, POLE_COL*TILE
        sub     ax, [camera_x]      ; screen x of the pole tile

        mov     bx, ax
        add     bx, 6
        push    bx
        push    28
        push    4
        push    4
        push    C_WHITE
        call    FillRect            ; ball on top

        mov     bx, ax
        sub     bx, 6
        push    bx
        push    34
        push    13
        push    10
        push    C_PIPE_LIGHT
        call    FillRect            ; flag cloth

        pop     bx
        pop     ax
        ret
