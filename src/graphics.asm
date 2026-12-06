;=====================================================================
; File     : graphics.asm
; Contents : Palette, font, pixel / rectangle / text / number / sprite / tile drawing, frame buffer
; Author   : Wajdan Ali Zikria (23F-3022)
; Modules  : 2, 4, 5
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;---------------------------------------------------------------------
; SetPalette
; Purpose : writes our 15 colours into the VGA palette through ports
;           3C8h (colour index) and 3C9h (red, green, blue, 0..63).
; Registers changed: none
;---------------------------------------------------------------------
SetPalette:
        push    ax
        push    cx
        push    dx
        push    si

        mov     si, palette_data
        mov     cx, PALETTE_COUNT
.next_colour:
        mov     dx, 0x03C8
        mov     al, [si]            ; colour index
        out     dx, al
        inc     dx                  ; port 3C9h
        mov     al, [si+1]          ; red
        out     dx, al
        mov     al, [si+2]          ; green
        out     dx, al
        mov     al, [si+3]          ; blue
        out     dx, al
        add     si, 4
        loop    .next_colour

        pop     si
        pop     dx
        pop     cx
        pop     ax
        ret

;---------------------------------------------------------------------
; CopyFont
; Purpose : copies the 8x8 character pictures (128 chars x 8 bytes)
;           from the BIOS ROM at F000:FA6E into font_data (REP MOVSB).
; Registers changed: none
;---------------------------------------------------------------------
CopyFont:
        push    ax
        push    cx
        push    si
        push    di
        push    ds
        push    es

        push    ds
        pop     es                  ; ES:DI = our font_data
        mov     di, font_data
        mov     ax, 0xF000
        mov     ds, ax              ; DS:SI = BIOS font
        mov     si, 0xFA6E
        mov     cx, 1024
        cld
        rep     movsb

        pop     es
        pop     ds
        pop     di
        pop     si
        pop     cx
        pop     ax
        ret

;---------------------------------------------------------------------
; BuildCharTables
; Purpose : fills two 128-byte lookup tables used by TranslateBytes:
;           sprite letters -> colours, and map letters -> tile codes.
;           Every other entry stays 0.
; Registers changed: none
;---------------------------------------------------------------------
BuildCharTables:
        ; sprite letters
        mov     byte [sprite_color_table+'K'], C_BLACK
        mov     byte [sprite_color_table+'R'], C_RED
        mov     byte [sprite_color_table+'S'], C_SKIN
        mov     byte [sprite_color_table+'H'], C_BROWN
        mov     byte [sprite_color_table+'B'], C_BLUE
        mov     byte [sprite_color_table+'Y'], C_YELLOW
        mov     byte [sprite_color_table+'W'], C_WHITE
        mov     byte [sprite_color_table+'N'], C_WALKER
        mov     byte [sprite_color_table+'G'], C_GREEN
        mov     byte [sprite_color_table+'L'], C_PIPE_LIGHT
        mov     byte [sprite_color_table+'D'], C_DARK

        ; map letters
        mov     byte [tile_char_table+'#'], T_GROUND
        mov     byte [tile_char_table+'B'], T_BRICK
        mov     byte [tile_char_table+'C'], T_QCOIN
        mov     byte [tile_char_table+'M'], T_QMUSH
        mov     byte [tile_char_table+'E'], T_EMPTY
        mov     byte [tile_char_table+'['], T_PIPE_TL
        mov     byte [tile_char_table+']'], T_PIPE_TR
        mov     byte [tile_char_table+'{'], T_PIPE_BL
        mov     byte [tile_char_table+'}'], T_PIPE_BR
        mov     byte [tile_char_table+'S'], T_STAIR
        mov     byte [tile_char_table+'o'], T_COIN
        mov     byte [tile_char_table+'|'], T_POLE
        ret

;---------------------------------------------------------------------
; TranslateBytes(start, count, table)
; Purpose : replaces every byte in a memory block by table[byte]
;           using the XLAT instruction.
; Inputs  : [bp+8] start address, [bp+6] byte count,
;           [bp+4] address of a 128-byte table
; Registers changed: none
;---------------------------------------------------------------------
TranslateBytes:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    si

        mov     si, [bp+8]
        mov     cx, [bp+6]
        mov     bx, [bp+4]          ; XLAT uses BX as the table address
.next_byte:
        mov     al, [si]
        and     al, 0x7F            ; keep the index inside the table
        xlat                        ; AL = [BX + AL]
        mov     [si], al
        inc     si
        loop    .next_byte

        pop     si
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     6

;---------------------------------------------------------------------
; ShowFrame
; Purpose : copies the whole frame buffer (64000 bytes) to video
;           memory A000:0000 with one REP MOVSW. No flicker.
; Registers changed: none
;---------------------------------------------------------------------
ShowFrame:
        push    ax
        push    cx
        push    si
        push    di
        push    ds
        push    es

        mov     ax, 0xA000
        mov     es, ax              ; destination = video memory
        mov     ax, [fb_seg]
        mov     ds, ax              ; source = frame buffer
        xor     si, si
        xor     di, di
        mov     cx, 32000           ; 32000 words = 64000 bytes
        cld
        rep     movsw

        pop     es
        pop     ds
        pop     di
        pop     si
        pop     cx
        pop     ax
        ret

;---------------------------------------------------------------------
; ClearScreen(colour)
; Purpose : fills the whole frame buffer with one colour (REP STOSW).
; Inputs  : [bp+4] colour
; Registers changed: none
;---------------------------------------------------------------------
ClearScreen:
        push    bp
        mov     bp, sp
        push    ax
        push    cx
        push    di

        mov     al, [bp+4]
        mov     ah, al              ; two pixels per word
        xor     di, di
        mov     cx, 32000
        cld
        rep     stosw

        pop     di
        pop     cx
        pop     ax
        pop     bp
        ret     2

;---------------------------------------------------------------------
; PutPixel(x, y, colour)
; Purpose : draws one pixel. Pixels outside the screen are skipped,
;           so no memory outside the buffer is ever changed.
; Inputs  : [bp+8] x, [bp+6] y, [bp+4] colour
; Offset  : y*320 + x  =  y*256 + y*64 + x  (done with shifts)
; Registers changed: none
;---------------------------------------------------------------------
PutPixel:
        push    bp
        mov     bp, sp
        push    ax
        push    di

        mov     ax, [bp+8]          ; x inside 0..319 ?
        cmp     ax, 0
        jl      .done
        cmp     ax, SCREEN_W
        jge     .done
        mov     di, [bp+6]          ; y inside 0..199 ?
        cmp     di, 0
        jl      .done
        cmp     di, SCREEN_H
        jge     .done

        mov     ax, di
        shl     ax, 8               ; y*256
        shl     di, 6               ; y*64
        add     di, ax
        add     di, [bp+8]          ; + x

        mov     al, [bp+4]
        mov     [es:di], al
.done:
        pop     di
        pop     ax
        pop     bp
        ret     6

;---------------------------------------------------------------------
; FillRect(x, y, width, height, colour)
; Purpose : draws a filled rectangle, cut to the screen edges.
;           Each row is drawn with REP STOSB.
; Inputs  : [bp+12] x, [bp+10] y, [bp+8] width, [bp+6] height,
;           [bp+4] colour
; Registers changed: none
;---------------------------------------------------------------------
FillRect:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di

        ; ---- left edge BX and right edge DX, cut to 0..320
        mov     bx, [bp+12]
        mov     dx, bx
        add     dx, [bp+8]
        cmp     bx, 0
        jge     .left_ok
        xor     bx, bx
.left_ok:
        cmp     dx, SCREEN_W
        jle     .right_ok
        mov     dx, SCREEN_W
.right_ok:
        cmp     bx, dx
        jge     .done               ; nothing visible
        sub     dx, bx              ; DX = visible width

        ; ---- top edge SI and bottom edge CX, cut to 0..200
        mov     si, [bp+10]
        mov     cx, si
        add     cx, [bp+6]
        cmp     si, 0
        jge     .top_ok
        xor     si, si
.top_ok:
        cmp     cx, SCREEN_H
        jle     .bottom_ok
        mov     cx, SCREEN_H
.bottom_ok:
        cmp     si, cx
        jge     .done
        sub     cx, si              ; CX = visible rows

        ; ---- DI = top * 320 + left
        mov     di, si
        shl     di, 6
        mov     ax, si
        shl     ax, 8
        add     di, ax
        add     di, bx

        mov     si, cx              ; SI = rows left to draw
        mov     al, [bp+4]
        cld
.next_row:
        mov     cx, dx
        rep     stosb               ; one row
        add     di, SCREEN_W        ; go down one line ...
        sub     di, dx              ; ... back to the left edge
        dec     si
        jnz     .next_row
.done:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     10

;---------------------------------------------------------------------
; DrawBorder(colour)
; Purpose : draws a 4-pixel frame around the screen.
; Inputs  : [bp+4] colour
; Registers changed: none
;---------------------------------------------------------------------
DrawBorder:
        push    bp
        mov     bp, sp

        push    0
        push    0
        push    SCREEN_W
        push    4
        push    word [bp+4]
        call    FillRect            ; top

        push    0
        push    SCREEN_H-4
        push    SCREEN_W
        push    4
        push    word [bp+4]
        call    FillRect            ; bottom

        push    0
        push    0
        push    4
        push    SCREEN_H
        push    word [bp+4]
        call    FillRect            ; left

        push    SCREEN_W-4
        push    0
        push    4
        push    SCREEN_H
        push    word [bp+4]
        call    FillRect            ; right

        pop     bp
        ret     2

;---------------------------------------------------------------------
; DrawChar(x, y, char, colour)
; Purpose : draws one 8x8 character from font_data. Each font byte is
;           one row; SHL moves each bit into the carry flag.
; Inputs  : [bp+10] x, [bp+8] y, [bp+6] char code, [bp+4] colour
; Registers changed: none
;---------------------------------------------------------------------
DrawChar:
        push    bp
        mov     bp, sp
        push    ax
        push    cx
        push    dx
        push    si
        push    di

        mov     si, [bp+6]
        and     si, 0x007F
        shl     si, 3               ; 8 bytes per character
        add     si, font_data       ; SI = first row of the character

        mov     dx, [bp+8]          ; DX = current y
        mov     di, 8               ; 8 rows
.next_row:
        mov     al, [si]            ; bits of this row
        mov     cx, [bp+10]         ; CX = current x
        mov     ah, 8               ; 8 bits
.next_bit:
        shl     al, 1               ; leftmost bit -> carry
        jnc     .skip_pixel
        push    cx
        push    dx
        push    word [bp+4]
        call    PutPixel
.skip_pixel:
        inc     cx
        dec     ah
        jnz     .next_bit
        inc     si
        inc     dx
        dec     di
        jnz     .next_row

        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     ax
        pop     bp
        ret     8

;---------------------------------------------------------------------
; DrawString(x, y, address, colour)
; Purpose : draws a 0-terminated string, 8 pixels per character.
; Inputs  : [bp+10] x, [bp+8] y, [bp+6] string address, [bp+4] colour
; Registers changed: none
;---------------------------------------------------------------------
DrawString:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    si

        mov     si, [bp+6]
        mov     ax, [bp+10]         ; AX = x of the next character
.next_char:
        mov     bl, [si]
        cmp     bl, 0
        je      .done
        xor     bh, bh
        push    ax
        push    word [bp+8]
        push    bx
        push    word [bp+4]
        call    DrawChar
        add     ax, 8
        inc     si
        jmp     .next_char
.done:
        pop     si
        pop     bx
        pop     ax
        pop     bp
        ret     8

;---------------------------------------------------------------------
; DrawNumber(x, y, value, digits, colour)
; Purpose : draws an unsigned number with a fixed number of digits
;           (zero padded). Digits are found by dividing by 10; the
;           remainders are PUSHed and then POPped in reverse order.
; Inputs  : [bp+12] x, [bp+10] y, [bp+8] value, [bp+6] digits,
;           [bp+4] colour
; Registers changed: none
;---------------------------------------------------------------------
DrawNumber:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si

        mov     ax, [bp+8]
        mov     bx, 10
        mov     cx, [bp+6]
.split:
        xor     dx, dx
        div     bx                  ; AX = AX / 10, DX = remainder
        push    dx                  ; save the digit
        loop    .split

        mov     cx, [bp+6]
        mov     si, [bp+12]         ; SI = x of the next digit
.print:
        pop     dx                  ; most significant digit first
        add     dx, '0'
        push    si
        push    word [bp+10]
        push    dx
        push    word [bp+4]
        call    DrawChar
        add     si, 8
        loop    .print

        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     10

;---------------------------------------------------------------------
; DrawSprite(x, y, address, rows, flags)
; Purpose : draws a 16-pixel-wide sprite. Colour 0 is transparent.
;           FLAG_MIRROR draws it facing left. FLAG_TALL draws every
;           row twice (16x16 picture becomes 16x32). PutPixel does
;           the clipping at all four screen edges.
; Inputs  : [bp+12] x, [bp+10] y, [bp+8] sprite address,
;           [bp+6] rows in the picture, [bp+4] flags
; Registers changed: none
;---------------------------------------------------------------------
DrawSprite:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di

        mov     cx, [bp+6]          ; CX = rows to draw on screen
        test    word [bp+4], FLAG_TALL
        jz      .start
        shl     cx, 1
.start:
        xor     si, si              ; SI = screen row 0, 1, 2 ...
.next_row:
        cmp     si, cx
        jge     .done

        ; BX = address of the picture row to use
        mov     bx, si
        test    word [bp+4], FLAG_TALL
        jz      .same_row
        shr     bx, 1               ; tall: row / 2
.same_row:
        shl     bx, 4               ; 16 bytes per row
        add     bx, [bp+8]

        xor     di, di              ; DI = column 0..15
.next_col:
        mov     al, [bx+di]         ; based-indexed addressing
        cmp     al, C_TRANSP
        je      .skip_pixel

        mov     dx, di              ; screen x = x + column
        test    word [bp+4], FLAG_MIRROR
        jz      .no_mirror
        mov     dx, 15              ; mirrored: x + (15 - column)
        sub     dx, di
.no_mirror:
        add     dx, [bp+12]
        push    dx
        mov     dx, [bp+10]
        add     dx, si
        push    dx
        xor     ah, ah
        push    ax
        call    PutPixel
.skip_pixel:
        inc     di
        cmp     di, 16
        jb      .next_col

        inc     si
        jmp     .next_row
.done:
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     10

;---------------------------------------------------------------------
; DrawTile(screen_x, screen_y, code)
; Purpose : draws one 16x16 tile from rectangles. Uses a jump table
;           indexed by the tile code.
; Inputs  : [bp+8] screen x, [bp+6] screen y, [bp+4] tile code
; Registers changed: none
;---------------------------------------------------------------------
DrawTile:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    dx

        mov     ax, [bp+8]          ; AX = tile x (used by TILE_RECT)
        mov     dx, [bp+6]          ; DX = tile y
        mov     bx, [bp+4]
        shl     bx, 1
        jmp     [tile_draw_table+bx]

.ground:
        TILE_RECT 0, 0, 16, 16, C_GROUND
        TILE_RECT 0, 0, 16, 1, C_DARK
        TILE_RECT 0, 0, 1, 16, C_DARK
        TILE_RECT 8, 8, 6, 1, C_DARK
        jmp     .done

.brick:
        TILE_RECT 0, 0, 16, 16, C_GROUND
        TILE_RECT 0, 0, 16, 1, C_DARK
        TILE_RECT 0, 8, 16, 1, C_DARK
        TILE_RECT 8, 0, 1, 8, C_DARK
        TILE_RECT 3, 8, 1, 8, C_DARK
        TILE_RECT 12, 8, 1, 8, C_DARK
        jmp     .done

.question:                          ; same picture for coin / mushroom
        TILE_RECT 0, 0, 16, 16, C_DARK
        TILE_RECT 1, 1, 14, 14, C_YELLOW
        mov     bx, ax
        add     bx, 4
        push    bx
        mov     bx, dx
        add     bx, 4
        push    bx
        push    '?'
        push    C_DARK
        call    DrawChar
        jmp     .done

.empty:
        TILE_RECT 0, 0, 16, 16, C_DARK
        TILE_RECT 2, 2, 12, 12, C_BROWN
        jmp     .done

.pipe_top_left:
        TILE_RECT 0, 0, 16, 16, C_BLACK
        TILE_RECT 1, 1, 15, 14, C_PIPE
        TILE_RECT 3, 1, 3, 14, C_PIPE_LIGHT
        jmp     .done

.pipe_top_right:
        TILE_RECT 0, 0, 16, 16, C_BLACK
        TILE_RECT 0, 1, 15, 14, C_PIPE
        jmp     .done

.pipe_body_left:
        TILE_RECT 2, 0, 14, 16, C_PIPE
        TILE_RECT 2, 0, 1, 16, C_BLACK
        TILE_RECT 5, 0, 3, 16, C_PIPE_LIGHT
        jmp     .done

.pipe_body_right:
        TILE_RECT 0, 0, 14, 16, C_PIPE
        TILE_RECT 13, 0, 1, 16, C_BLACK
        jmp     .done

.stair:
        TILE_RECT 0, 0, 16, 16, C_DARK
        TILE_RECT 1, 1, 14, 14, C_GROUND
        TILE_RECT 4, 4, 8, 8, C_BROWN
        jmp     .done

.coin:
        TILE_RECT 5, 2, 6, 12, C_YELLOW
        TILE_RECT 7, 4, 2, 8, C_BROWN
        jmp     .done

.pole:
        TILE_RECT 7, 0, 2, 16, C_POLE

.done:
        pop     dx
        pop     bx
        pop     ax
        pop     bp
        ret     6
