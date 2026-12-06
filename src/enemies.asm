;=====================================================================
; File     : enemies.asm
; Contents : Enemy table update, shells, hero-enemy contact, enemy drawing
; Author   : Aimee (23F-3060)
; Modules  : 11
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;---------------------------------------------------------------------
; UpdateEnemies
; Purpose : calls UpdateOneEnemy for every used record.
; Registers changed: none
;---------------------------------------------------------------------
UpdateEnemies:
        push    cx
        push    si

        mov     si, enemy_table
        mov     cx, MAX_ENTITIES
.next_entity:
        cmp     byte [si+E_TYPE], TYPE_NONE
        je      .skip
        push    si
        call    UpdateOneEnemy
.skip:
        add     si, E_SIZE
        loop    .next_entity

        pop     si
        pop     cx
        ret

;---------------------------------------------------------------------
; UpdateOneEnemy(record)
; Purpose : one frame of one entity:
;           1. wait until within one tile of the screen
;           2. squashed walker: count down, then remove
;           3. kick grace timer
;           4. gravity and landing, removal in a pit
;           5. move sideways (walls, ledges)
;           6. sliding shell hits enemies / walkers turn at enemies
;           7. remove when far left of the camera
; Inputs  : [bp+4] address of the record
; Registers changed: none
;---------------------------------------------------------------------
UpdateOneEnemy:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    si

        mov     si, [bp+4]

        ; ---- 1. wake up
        cmp     byte [si+E_ACTIVE], 1
        je      .awake
        mov     ax, [camera_x]
        add     ax, SCREEN_W+TILE
        cmp     [si+E_X], ax
        jge     .done
        mov     byte [si+E_ACTIVE], 1
.awake:

        ; ---- 2. squashed walker
        cmp     byte [si+E_TYPE], TYPE_WALKER
        jne     .grace
        cmp     byte [si+E_STATE], STATE_FLAT
        jne     .grace
        dec     word [si+E_TIMER]
        jnz     .done
        mov     byte [si+E_TYPE], TYPE_NONE
        jmp     .done

        ; ---- 3. kick grace
.grace:
        cmp     word [si+E_TIMER], 0
        je      .gravity
        dec     word [si+E_TIMER]

        ; ---- 4. gravity, y = y + vy
.gravity:
        add     word [si+E_VY], GRAVITY
        cmp     word [si+E_VY], MAX_FALL
        jle     .move_y
        mov     word [si+E_VY], MAX_FALL
.move_y:
        mov     ax, [si+E_VY]
        add     [si+E_YFRAC], al
        mov     al, ah
        cbw
        adc     [si+E_Y], ax

        mov     bx, [si+E_Y]
        add     bx, 16              ; pixel under the feet
        mov     ax, [si+E_X]
        add     ax, 8               ; centre
        push    ax
        push    bx
        call    IsSolidAt
        cmp     ax, 1
        jne     .pit_test
        and     bx, 0xFFF0          ; stand on the tile
        sub     bx, 16
        mov     [si+E_Y], bx
        mov     byte [si+E_YFRAC], 0
        mov     word [si+E_VY], 0

.pit_test:
        cmp     word [si+E_Y], MAP_BOTTOM
        jl      .sideways
        mov     byte [si+E_TYPE], TYPE_NONE
        jmp     .done

        ; ---- 5. sideways
.sideways:
        push    si
        call    MoveEntitySideways

        ; ---- 6. contacts with other enemies
        cmp     byte [si+E_TYPE], TYPE_SHELL
        jne     .walker_turn
        cmp     byte [si+E_STATE], STATE_SLIDING
        jne     .left_behind
        push    si
        call    ShellHitsEnemies
        jmp     .left_behind
.walker_turn:
        cmp     byte [si+E_TYPE], TYPE_MUSHROOM
        je      .left_behind
        push    si
        call    TurnAtEnemies

        ; ---- 7. far behind the camera
.left_behind:
        mov     ax, [camera_x]
        sub     ax, 32+16
        cmp     [si+E_X], ax
        jge     .done
        mov     byte [si+E_TYPE], TYPE_NONE
.done:
        pop     si
        pop     bx
        pop     ax
        pop     bp
        ret     2

;---------------------------------------------------------------------
; MoveEntitySideways(record)
; Purpose : moves an entity in its direction with its speed (table
;           entity_speed). Turns around at walls, at the level ends,
;           and (turtle only) at the edge of a platform.
; Inputs  : [bp+4] address of the record
; Registers changed: none
;---------------------------------------------------------------------
MoveEntitySideways:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    dx
        push    si

        mov     si, [bp+4]

        ; a still shell does not move
        cmp     byte [si+E_TYPE], TYPE_SHELL
        jne     .get_speed
        cmp     byte [si+E_STATE], STATE_STILL
        je      .done

.get_speed:
        mov     bl, [si+E_TYPE]
        xor     bh, bh
        shl     bx, 1
        mov     ax, [entity_speed+bx]
        cmp     byte [si+E_DIR], DIR_LEFT
        jne     .add_speed
        neg     ax
.add_speed:
        mov     dx, [si+E_X]        ; DX = old x (to go back on a turn)
        add     [si+E_XFRAC], al
        mov     al, ah
        cbw
        adc     [si+E_X], ax

        ; level ends
        cmp     word [si+E_X], 0
        jl      .turn
        cmp     word [si+E_X], LEVEL_W_PX-16
        jg      .turn

        ; BX = front side (left edge, or right edge)
        mov     bx, [si+E_X]
        cmp     byte [si+E_DIR], DIR_LEFT
        je      .front_ready
        add     bx, 15
.front_ready:
        mov     ax, [si+E_Y]
        add     ax, 8
        push    bx
        push    ax
        call    IsSolidAt           ; wall in front?
        cmp     ax, 1
        je      .turn

        ; turtle on the ground: turn when no floor in front
        cmp     byte [si+E_TYPE], TYPE_TURTLE
        jne     .done
        cmp     word [si+E_VY], 0
        jne     .done
        mov     ax, [si+E_Y]
        add     ax, 16
        push    bx
        push    ax
        call    IsSolidAt
        cmp     ax, 1
        je      .done

.turn:
        mov     [si+E_X], dx
        xor     byte [si+E_DIR], 1  ; 0 <-> 1
.done:
        pop     si
        pop     dx
        pop     bx
        pop     ax
        pop     bp
        ret     2

;---------------------------------------------------------------------
; TurnAtEnemies(record)
; Purpose : a walking enemy that touches another walking enemy turns
;           to face away from it.
; Inputs  : [bp+4] address of the record
; Registers changed: none
;---------------------------------------------------------------------
TurnAtEnemies:
        push    bp
        mov     bp, sp
        push    ax
        push    cx
        push    si
        push    di

        mov     si, [bp+4]
        mov     di, enemy_table
        mov     cx, MAX_ENTITIES
.next_other:
        cmp     di, si
        je      .skip
        cmp     byte [di+E_TYPE], TYPE_TURTLE
        je      .check
        cmp     byte [di+E_TYPE], TYPE_WALKER
        jne     .skip
        cmp     byte [di+E_STATE], STATE_FLAT
        je      .skip
.check:
        push    word [si+E_X]
        push    word [si+E_Y]
        push    16
        push    16
        push    word [di+E_X]
        push    word [di+E_Y]
        push    16
        push    16
        call    RectOverlap
        cmp     ax, 1
        jne     .skip

        mov     ax, [si+E_X]
        cmp     ax, [di+E_X]
        jl      .go_left
        mov     byte [si+E_DIR], DIR_RIGHT
        jmp     .skip
.go_left:
        mov     byte [si+E_DIR], DIR_LEFT
.skip:
        add     di, E_SIZE
        loop    .next_other

        pop     di
        pop     si
        pop     cx
        pop     ax
        pop     bp
        ret     2

;---------------------------------------------------------------------
; ShellHitsEnemies(record)
; Purpose : a sliding shell removes every walker / turtle it touches,
;           +500 points for each.
; Inputs  : [bp+4] address of the shell record
; Registers changed: none
;---------------------------------------------------------------------
ShellHitsEnemies:
        push    bp
        mov     bp, sp
        push    ax
        push    cx
        push    si
        push    di

        mov     si, [bp+4]
        mov     di, enemy_table
        mov     cx, MAX_ENTITIES
.next_other:
        cmp     byte [di+E_TYPE], TYPE_TURTLE
        je      .check
        cmp     byte [di+E_TYPE], TYPE_WALKER
        jne     .skip
        cmp     byte [di+E_STATE], STATE_FLAT
        je      .skip
.check:
        push    word [si+E_X]
        push    word [si+E_Y]
        push    16
        push    16
        push    word [di+E_X]
        push    word [di+E_Y]
        push    16
        push    16
        call    RectOverlap
        cmp     ax, 1
        jne     .skip
        mov     byte [di+E_TYPE], TYPE_NONE
        push    500
        call    AddScore
.skip:
        add     di, E_SIZE
        loop    .next_other

        pop     di
        pop     si
        pop     cx
        pop     ax
        pop     bp
        ret     2

;---------------------------------------------------------------------
; CheckHeroEnemies
; Purpose : tests the hero hitbox (x+2, y, 12, height) against every
;           active entity and handles the contact.
; Registers changed: none
;---------------------------------------------------------------------
CheckHeroEnemies:
        push    ax
        push    cx
        push    dx
        push    si

        call    GetHeroHeight
        mov     dx, ax              ; DX = hero height
        mov     si, enemy_table
        mov     cx, MAX_ENTITIES
.next_entity:
        cmp     byte [game_state], ST_PLAYING
        jne     .done               ; hero died: stop testing
        cmp     byte [si+E_TYPE], TYPE_NONE
        je      .skip
        cmp     byte [si+E_ACTIVE], 0
        je      .skip
        cmp     byte [si+E_TYPE], TYPE_WALKER
        jne     .test
        cmp     byte [si+E_STATE], STATE_FLAT
        je      .skip               ; squashed walker is harmless
.test:
        mov     ax, [hero_x]
        add     ax, 2
        push    ax
        push    word [hero_y]
        push    12
        push    dx
        push    word [si+E_X]
        push    word [si+E_Y]
        push    16
        push    16
        call    RectOverlap
        cmp     ax, 1
        jne     .skip
        push    si
        call    HeroTouchesEntity
.skip:
        add     si, E_SIZE
        loop    .next_entity
.done:
        pop     si
        pop     dx
        pop     cx
        pop     ax
        ret

;---------------------------------------------------------------------
; HeroTouchesEntity(record)
; Purpose : decides what a contact means.
;           Mushroom      : +1000, small -> big.
;           Stomp         : hero falling and last frame's feet were
;                           above the upper half of the enemy.
;           Shell in grace: nothing.
;           Still shell   : kick (+400).
;           Anything else : hero is hurt.
; Inputs  : [bp+4] address of the record
; Registers changed: none
;---------------------------------------------------------------------
HeroTouchesEntity:
        push    bp
        mov     bp, sp
        push    ax
        push    si

        mov     si, [bp+4]

        ; ---- mushroom
        cmp     byte [si+E_TYPE], TYPE_MUSHROOM
        jne     .enemy
        mov     byte [si+E_TYPE], TYPE_NONE
        push    1000
        call    AddScore
        cmp     byte [hero_hp], 1
        jne     .done               ; already big: points only
        mov     byte [hero_hp], 2
        sub     word [hero_y], 16   ; height 16 -> 32, feet fixed
        jmp     .done

        ; ---- stomp test
.enemy:
        cmp     word [hero_vy], 0
        jle     .side
        mov     ax, [si+E_Y]
        add     ax, 8               ; middle of the enemy
        cmp     [hero_prev_bottom], ax
        jg      .side
        push    si
        call    StompEntity
        jmp     .done

        ; ---- side or bottom contact
.side:
        cmp     byte [si+E_TYPE], TYPE_SHELL
        jne     .hurt
        cmp     word [si+E_TIMER], 0
        jne     .done               ; shell just changed: no effect
        cmp     byte [si+E_STATE], STATE_STILL
        jne     .hurt               ; sliding shell hurts
        push    si
        call    KickShell
        jmp     .done
.hurt:
        call    HurtHero
.done:
        pop     si
        pop     ax
        pop     bp
        ret     2

;---------------------------------------------------------------------
; StompEntity(record)
; Purpose : the hero landed on an enemy.
;           Walker        : squashed, chain points.
;           Turtle        : becomes a still shell, chain points.
;           Still shell   : kicked (+400).
;           Sliding shell : stops, chain points.
;           Then the hero bounces (higher if Space is held).
; Inputs  : [bp+4] address of the record
; Registers changed: none
;---------------------------------------------------------------------
StompEntity:
        push    bp
        mov     bp, sp
        push    si

        mov     si, [bp+4]

        cmp     byte [si+E_TYPE], TYPE_WALKER
        jne     .turtle
        mov     byte [si+E_STATE], STATE_FLAT
        mov     word [si+E_TIMER], FLAT_FRAMES
        call    AddStompPoints
        jmp     .bounce

.turtle:
        cmp     byte [si+E_TYPE], TYPE_TURTLE
        jne     .shell
        mov     byte [si+E_TYPE], TYPE_SHELL
        mov     byte [si+E_STATE], STATE_STILL
        mov     word [si+E_TIMER], KICK_GRACE
        call    AddStompPoints
        jmp     .bounce

.shell:
        cmp     byte [si+E_STATE], STATE_STILL
        jne     .stop_shell
        push    si
        call    KickShell
        jmp     .bounce
.stop_shell:
        mov     byte [si+E_STATE], STATE_STILL
        mov     word [si+E_TIMER], KICK_GRACE
        call    AddStompPoints

.bounce:
        mov     word [hero_vy], BOUNCE_SPEED
        cmp     byte [key_state+SC_SPACE], 1
        jne     .in_air
        mov     word [hero_vy], JUMP_SPEED
.in_air:
        mov     byte [hero_on_ground], 0

        pop     si
        pop     bp
        ret     2

;---------------------------------------------------------------------
; KickShell(record)
; Purpose : starts a shell sliding away from the hero, +400 points.
;           For KICK_GRACE frames the shell cannot hurt the hero.
; Inputs  : [bp+4] address of the shell record
; Registers changed: none
;---------------------------------------------------------------------
KickShell:
        push    bp
        mov     bp, sp
        push    ax
        push    si

        mov     si, [bp+4]
        mov     byte [si+E_STATE], STATE_SLIDING
        mov     word [si+E_TIMER], KICK_GRACE

        mov     ax, [hero_x]
        cmp     ax, [si+E_X]
        jl      .slide_right        ; hero on the left -> go right
        mov     byte [si+E_DIR], DIR_LEFT
        jmp     .points
.slide_right:
        mov     byte [si+E_DIR], DIR_RIGHT
.points:
        push    400
        call    AddScore

        pop     si
        pop     ax
        pop     bp
        ret     2

;---------------------------------------------------------------------
; HurtHero
; Purpose : the hero touched an enemy without stomping it.
;           Invulnerable: nothing. Big: becomes small (feet stay at the
;           same place) and blinks for 2 s. Small: dies.
; Registers changed: none
;---------------------------------------------------------------------
HurtHero:
        cmp     word [hero_invuln], 0
        jne     .done
        cmp     byte [hero_hp], 2
        jne     .die
        mov     byte [hero_hp], 1
        add     word [hero_y], 16   ; height 32 -> 16, feet fixed
        mov     word [hero_invuln], INVULN_FRAMES
        jmp     .done
.die:
        push    0
        call    StartDying
.done:
        ret

;---------------------------------------------------------------------
; DrawEnemies
; Purpose : draws every entity that is on the screen
;           (-16 < screen_x < 320, screen_x = world_x - camera_x).
; Registers changed: none
;---------------------------------------------------------------------
DrawEnemies:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si

        mov     si, enemy_table
        mov     cx, MAX_ENTITIES
.next_entity:
        cmp     byte [si+E_TYPE], TYPE_NONE
        je      .skip

        mov     ax, [si+E_X]
        sub     ax, [camera_x]      ; AX = screen x
        cmp     ax, -16
        jle     .skip
        cmp     ax, SCREEN_W
        jge     .skip

        xor     dx, dx              ; DX = flags
        mov     bl, [si+E_TYPE]

        cmp     bl, TYPE_WALKER
        jne     .turtle
        mov     bx, walker_sprite
        cmp     byte [si+E_STATE], STATE_FLAT
        jne     .walk_animation
        mov     bx, walker_flat_sprite
        jmp     .draw
.walk_animation:
        mov     dx, [anim_frame]    ; flip every 8 frames
        shr     dx, 3
        and     dx, FLAG_MIRROR
        jmp     .draw

.turtle:
        cmp     bl, TYPE_TURTLE
        jne     .shell
        mov     bx, turtle_sprite
        cmp     byte [si+E_DIR], DIR_LEFT
        jne     .draw
        mov     dx, FLAG_MIRROR
        jmp     .draw

.shell:
        cmp     bl, TYPE_SHELL
        jne     .mushroom
        mov     bx, shell_sprite
        jmp     .draw

.mushroom:
        mov     bx, mushroom_sprite

.draw:
        push    ax
        push    word [si+E_Y]
        push    bx
        push    16
        push    dx
        call    DrawSprite
.skip:
        add     si, E_SIZE
        loop    .next_entity

        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
