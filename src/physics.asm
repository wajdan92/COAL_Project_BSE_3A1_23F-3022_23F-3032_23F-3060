;=====================================================================
; File     : physics.asm
; Contents : Hero movement, jump, gravity and drawing
; Author   : Muhammad Uzair (23F-3032)
; Modules  : 9
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;---------------------------------------------------------------------
; GetHeroHeight
; Purpose : returns the hero height: 16 when small, 32 when HP = 2.
; Outputs : AX = height
; Registers changed: AX
;---------------------------------------------------------------------
GetHeroHeight:
        mov     ax, 16
        cmp     byte [hero_hp], 2
        jne     .done
        mov     ax, 32
.done:
        ret

;---------------------------------------------------------------------
; HeroWallAt(px)
; Purpose : checks for a solid tile at column px, at the hero's top,
;           middle and bottom.
; Inputs  : [bp+4] px
; Outputs : AX = 1 wall, 0 free
; Registers changed: AX
;---------------------------------------------------------------------
HeroWallAt:
        push    bp
        mov     bp, sp
        push    bx
        push    dx

        call    GetHeroHeight
        mov     dx, ax              ; DX = height
        mov     bx, [hero_y]        ; BX = top

        push    word [bp+4]
        push    bx
        call    IsSolidAt           ; top
        cmp     ax, 1
        je      .done

        mov     ax, dx
        shr     ax, 1
        add     ax, bx
        push    word [bp+4]
        push    ax
        call    IsSolidAt           ; middle
        cmp     ax, 1
        je      .done

        mov     ax, bx
        add     ax, dx
        dec     ax
        push    word [bp+4]
        push    ax
        call    IsSolidAt           ; bottom
.done:
        pop     dx
        pop     bx
        pop     bp
        ret     2

;---------------------------------------------------------------------
; UpdateHeroHorizontal
; Purpose : walk / run / friction, then move in x and stop at walls.
;           Hitbox is 12 pixels wide: from x+2 to x+13.
; Registers changed: none
;---------------------------------------------------------------------
UpdateHeroHorizontal:
        push    ax
        push    bx
        push    dx

        ; ---- speed limit: walk, or run while Left Shift is held
        mov     bx, WALK_MAX
        cmp     byte [key_state+SC_LSHIFT], 1
        jne     .limit_ready
        mov     bx, RUN_MAX
.limit_ready:

        ; ---- right arrow: speed up to the right
        cmp     byte [key_state+SC_RIGHT], 1
        jne     .try_left
        add     word [hero_vx], ACCEL
        mov     byte [hero_facing], FACE_RIGHT
        cmp     [hero_vx], bx
        jle     .move
        mov     [hero_vx], bx
        jmp     .move

        ; ---- left arrow: speed up to the left
.try_left:
        cmp     byte [key_state+SC_LEFT], 1
        jne     .friction
        sub     word [hero_vx], ACCEL
        mov     byte [hero_facing], FACE_LEFT
        neg     bx                  ; limit is negative to the left
        cmp     [hero_vx], bx
        jge     .move
        mov     [hero_vx], bx
        jmp     .move

        ; ---- no arrow: friction brings the speed to 0
.friction:
        mov     ax, [hero_vx]
        cmp     ax, 0
        je      .move
        jg      .slow_right
        add     ax, FRICTION        ; moving left
        cmp     ax, 0
        jle     .store_speed
        xor     ax, ax
        jmp     .store_speed
.slow_right:
        sub     ax, FRICTION        ; moving right
        cmp     ax, 0
        jge     .store_speed
        xor     ax, ax
.store_speed:
        mov     [hero_vx], ax

        ; ---- x = x + vx
.move:
        mov     ax, [hero_vx]
        add     [hero_xfrac], al
        mov     al, ah
        cbw                         ; AX = whole pixels with sign
        adc     [hero_x], ax

        ; ---- right end of the level
        cmp     word [hero_x], HERO_MAX_X
        jle     .walls
        mov     word [hero_x], HERO_MAX_X
        mov     word [hero_vx], 0

        ; ---- walls
.walls:
        cmp     word [hero_vx], 0
        je      .done
        jl      .left_wall

        mov     dx, [hero_x]
        add     dx, 13              ; right side of the hitbox
        push    dx
        call    HeroWallAt
        cmp     ax, 1
        jne     .done
        and     dx, 0xFFF0          ; left edge of the wall tile
        sub     dx, 14
        jmp     .stop

.left_wall:
        mov     dx, [hero_x]
        add     dx, 2               ; left side of the hitbox
        push    dx
        call    HeroWallAt
        cmp     ax, 1
        jne     .done
        and     dx, 0xFFF0          ; wall tile start; its right edge
        add     dx, 14              ; is +16, minus the 2-pixel gap

.stop:
        mov     [hero_x], dx
        mov     byte [hero_xfrac], 0
        mov     word [hero_vx], 0
.done:
        pop     dx
        pop     bx
        pop     ax
        ret

;---------------------------------------------------------------------
; UpdateHeroVertical
; Purpose : jump (only on the ground), variable jump height, gravity,
;           move in y, land on floors, bump heads on blocks.
; Registers changed: none
;---------------------------------------------------------------------
UpdateHeroVertical:
        push    ax
        push    bx
        push    dx

        ; ---- jump: Space held, on the ground, and a new press
        cmp     byte [key_state+SC_SPACE], 1
        jne     .space_up
        cmp     byte [jump_lock], 1
        je      .gravity
        cmp     byte [hero_on_ground], 1
        jne     .gravity
        mov     word [hero_vy], JUMP_SPEED
        mov     byte [hero_on_ground], 0
        mov     byte [jump_lock], 1
        jmp     .gravity

        ; ---- Space released: short jump (cut the upward speed)
.space_up:
        mov     byte [jump_lock], 0
        cmp     word [hero_vy], JUMP_CUT
        jge     .gravity
        mov     word [hero_vy], JUMP_CUT

        ; ---- gravity with a speed limit
.gravity:
        add     word [hero_vy], GRAVITY
        cmp     word [hero_vy], MAX_FALL
        jle     .move
        mov     word [hero_vy], MAX_FALL

        ; ---- remember the feet before moving (for the stomp test)
.move:
        call    GetHeroHeight
        mov     dx, ax              ; DX = height
        mov     ax, [hero_y]
        add     ax, dx
        mov     [hero_prev_bottom], ax

        ; ---- y = y + vy
        mov     ax, [hero_vy]
        add     [hero_yfrac], al
        mov     al, ah
        cbw
        adc     [hero_y], ax

        cmp     word [hero_vy], 0
        jl      .rising

        ; ---- falling: is there a floor just below the feet?
        mov     bx, [hero_y]
        add     bx, dx              ; BX = first pixel under the feet
        mov     ax, [hero_x]
        add     ax, 2
        push    ax
        push    bx
        call    IsSolidAt
        cmp     ax, 1
        je      .land
        mov     ax, [hero_x]
        add     ax, 13
        push    ax
        push    bx
        call    IsSolidAt
        cmp     ax, 1
        je      .land
        mov     byte [hero_on_ground], 0
        jmp     .done

.land:
        and     bx, 0xFFF0          ; top of the floor tile
        sub     bx, dx
        mov     [hero_y], bx
        mov     byte [hero_yfrac], 0
        mov     word [hero_vy], 0
        mov     byte [hero_on_ground], 1
        mov     word [stomp_chain], 0
        jmp     .done

        ; ---- rising: is there a block at the head?
.rising:
        mov     byte [hero_on_ground], 0
        mov     bx, [hero_y]        ; BX = head
        mov     ax, [hero_x]
        add     ax, 2
        push    ax
        push    bx
        call    IsSolidAt
        cmp     ax, 1
        je      .bump
        mov     ax, [hero_x]
        add     ax, 13
        push    ax
        push    bx
        call    IsSolidAt
        cmp     ax, 1
        jne     .done

.bump:
        mov     ax, [hero_x]        ; the block over the head centre
        add     ax, 8
        push    ax
        push    bx
        call    HitBlock
        and     bx, 0xFFF0          ; put the head under the block
        add     bx, TILE
        mov     [hero_y], bx
        mov     byte [hero_yfrac], 0
        mov     word [hero_vy], 0
.done:
        pop     dx
        pop     bx
        pop     ax
        ret

;---------------------------------------------------------------------
; DrawHero
; Purpose : draws the hero with the right pose (stand / run / jump),
;           mirrored when facing left and tall when HP = 2. While
;           invulnerable he is drawn only on alternate frames (blink).
; Registers changed: none
;---------------------------------------------------------------------
DrawHero:
        push    ax
        push    bx
        push    dx

        ; hidden after sliding down the pole
        cmp     byte [game_state], ST_WIN
        jne     .blink_test
        cmp     byte [win_phase], 1
        je      .done
.blink_test:
        cmp     word [hero_invuln], 0
        je      .choose_pose
        test    word [anim_frame], 2
        jnz     .done

.choose_pose:
        mov     bx, hero_jump_sprite
        cmp     byte [game_state], ST_DYING
        je      .flags
        cmp     byte [hero_on_ground], 1
        jne     .flags
        mov     bx, hero_stand_sprite
        cmp     word [hero_vx], 0
        je      .flags
        test    word [anim_frame], 4    ; switch pose every 4 frames
        jz      .flags
        mov     bx, hero_run_sprite

.flags:
        xor     dx, dx
        cmp     byte [hero_facing], FACE_LEFT
        jne     .size
        or      dx, FLAG_MIRROR
.size:
        cmp     byte [hero_hp], 2
        jne     .draw
        or      dx, FLAG_TALL

.draw:
        mov     ax, [hero_x]
        sub     ax, [camera_x]
        push    ax
        push    word [hero_y]
        push    bx
        push    16
        push    dx
        call    DrawSprite
.done:
        pop     dx
        pop     bx
        pop     ax
        ret
