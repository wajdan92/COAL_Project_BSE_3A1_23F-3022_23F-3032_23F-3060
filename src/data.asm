;=====================================================================
; File     : data.asm
; Contents : Tables, palette, strings, level map, enemy start table, sprites, variables
; Author   : Wajdan Ali Zikria (23F-3022)
; Modules  : 3, 4
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;=====================================================================
; 10. DATA
;=====================================================================

; ---- jump table of the state machine (index = game_state)
state_table:
        dw      TitleState          ; 0 ST_TITLE
        dw      PlayingState        ; 1 ST_PLAYING
        dw      PausedState         ; 2 ST_PAUSED
        dw      DyingState          ; 3 ST_DYING
        dw      LifeLostState       ; 4 ST_LIFE_LOST
        dw      WinState            ; 5 ST_WIN
        dw      LevelDoneState      ; 6 ST_LEVEL_DONE
        dw      GameOverState       ; 7 ST_GAME_OVER

; ---- jump table for DrawTile (index = tile code)
tile_draw_table:
        dw      DrawTile.done             ; 0 sky (nothing to draw)
        dw      DrawTile.ground           ; 1
        dw      DrawTile.brick            ; 2
        dw      DrawTile.question         ; 3 ? coin
        dw      DrawTile.question         ; 4 ? mushroom
        dw      DrawTile.empty            ; 5
        dw      DrawTile.pipe_top_left    ; 6
        dw      DrawTile.pipe_top_right   ; 7
        dw      DrawTile.pipe_body_left   ; 8
        dw      DrawTile.pipe_body_right  ; 9
        dw      DrawTile.stair            ; 10
        dw      DrawTile.coin             ; 11
        dw      DrawTile.pole             ; 12

; ---- points for stomps 1..10 in one jump (11th and more: 1 life)
stomp_points:
        dw      100, 200, 400, 500, 800, 1000, 2000, 4000, 5000, 8000

; ---- flag points by the map row of the hero's feet (rows 0..9)
flag_points:
        dw      5000, 5000, 5000, 5000, 2000, 800, 400, 400, 100, 100

; ---- speed of each entity type (8.8), index = type
entity_speed:
        dw      0                   ; none
        dw      0x0080              ; walker  0.5
        dw      0x00C0              ; turtle  0.75
        dw      0x0300              ; shell   3.0
        dw      0x0100              ; mushroom 1.0

; ---- palette: index, red, green, blue (each 0..63)
palette_data:
        db      C_SKY,        23, 37, 63
        db      C_GROUND,     50, 19,  3
        db      C_DARK,       22, 10,  0
        db      C_RED,        54, 10,  0
        db      C_SKIN,       63, 47, 29
        db      C_BROWN,      34, 22,  0
        db      C_BLUE,        8, 14, 52
        db      C_YELLOW,     63, 47, 15
        db      C_PIPE,        0, 42,  0
        db      C_PIPE_LIGHT, 32, 52,  4
        db      C_WHITE,      63, 63, 63
        db      C_POLE,       40, 40, 40
        db      C_WALKER,     40, 20,  8
        db      C_BLACK,       2,  2,  2
        db      C_GREEN,       0, 40, 10
PALETTE_COUNT   equ ($-palette_data)/4

; ---- strings (0 terminated)
txt_game_name   db "PIXEL PLUMBER", 0
txt_subtitle    db "COAL SEMESTER PROJECT", 0
txt_start       db "START GAME", 0
txt_exit        db "EXIT", 0
txt_team        db "TEAM MEMBERS", 0
txt_roll1       db "23F-3022", 0
txt_roll2       db "23F-3032", 0
txt_roll3       db "23F-3060", 0
txt_controls    db "ARROWS MOVE SHIFT RUN SPACE JUMP", 0
txt_score       db "SCORE", 0
txt_coins       db "COINS", 0
txt_world       db "WORLD", 0
txt_world_number db "1-1", 0
txt_world_full  db "WORLD 1-1", 0
txt_time        db "TIME", 0
txt_lives       db "LIVES", 0
txt_hp          db "HP", 0
txt_x           db "x", 0
txt_paused      db "PAUSED", 0
txt_level_done  db "LEVEL COMPLETE!", 0
txt_time_left   db "TIME LEFT", 0
txt_bonus       db "BONUS x50", 0
txt_press_enter db "PRESS ENTER", 0
txt_game_over   db "GAME OVER", 0
txt_final_score db "FINAL SCORE", 0

;---------------------------------------------------------------------
; Level map (60 x 12). Written with letters so it is easy to read;
; TranslateBytes turns the letters into tile codes at start-up.
;   . sky   # ground   B brick   C ? coin   M ? mushroom   E empty
;   [ ] pipe top   { } pipe body   S stair / block   o coin   | pole
; Row 0 is the HUD. Ground is rows 10 and 11.
;---------------------------------------------------------------------
level_original:
;                 0         1         2         3         4         5
;                 012345678901234567890123456789012345678901234567890123456789
        db       "............................................................" ; 0
        db       "............................................................" ; 1
        db       ".....................................................|......" ; 2
        db       ".....................................................|......" ; 3
        db       ".....................................................|......" ; 4
        db       ".............oo......................................|......" ; 5
        db       ".....CBBMBC.........oo..BBBC.....M...ooo..........S..|......" ; 6
        db       ".................[]..............................SS..|......" ; 7
        db       ".............[]..{}..........ooo................SSS..|......" ; 8
        db       ".............{}..{}............................SSSS..S......" ; 9
        db       "####################..###############...####################" ; 10
        db       "####################..###############...####################" ; 11

; ---- starting enemy table, copied to enemy_table on every reset
;      record: type, state, x, x fraction, direction, y, y fraction,
;              active, vertical speed, timer, padding
%macro ENTITY 3                     ; type, world x, world y
        db      %1, 0
        dw      %2
        db      0, DIR_LEFT
        dw      %3
        db      0, 0
        dw      0, 0, 0
%endmacro

enemy_start:
        ENTITY  TYPE_WALKER, 11*TILE, 144
        ENTITY  TYPE_TURTLE, 15*TILE, 144
        ENTITY  TYPE_WALKER, 23*TILE, 144
        ENTITY  TYPE_WALKER, 29*TILE, 144
        ENTITY  TYPE_WALKER, 30*TILE, 144
        ENTITY  TYPE_TURTLE, 42*TILE, 144
        ENTITY  TYPE_WALKER, 44*TILE, 144
        ENTITY  TYPE_NONE, 0, 0         ; free slots for mushrooms
        ENTITY  TYPE_NONE, 0, 0
        ENTITY  TYPE_NONE, 0, 0

;---------------------------------------------------------------------
; Sprites: 16 pixels wide, one letter per pixel. TranslateBytes turns
; the letters into colours at start-up ('.' = 0 = transparent).
;   K black  R red  S skin  H brown  B blue  Y yellow  W white
;   N walker brown  G green  L light green  D dark brown
; All pictures face right.
;---------------------------------------------------------------------
sprite_data_start:

hero_stand_sprite:
        db      "......RRRR......"
        db      "....RRRRRRRR...."
        db      "...RRRRRRRRRRRR."
        db      "....HHSSSSS....."
        db      "...HSSSKSSKS...."
        db      "...HSSSSSSSSS..."
        db      "....SSSKKKSS...."
        db      "......SSSS......"
        db      "....BBRRRRBB...."
        db      "...BBBRRRRBBB..."
        db      "..SSBBRRRRBBSS.."
        db      "..SS.BBBBBB.SS.."
        db      ".....BBBBBB....."
        db      ".....BB..BB....."
        db      "....KKK..KKK...."
        db      "....KKK..KKK...."

hero_run_sprite:
        db      "......RRRR......"
        db      "....RRRRRRRR...."
        db      "...RRRRRRRRRRRR."
        db      "....HHSSSSS....."
        db      "...HSSSKSSKS...."
        db      "...HSSSSSSSSS..."
        db      "....SSSKKKSS...."
        db      "......SSSS......"
        db      "...SBBRRRRBB...."
        db      "..SSBBRRRRBBB..."
        db      "....BBRRRRBBSS.."
        db      ".....BBBBBB.SS.."
        db      ".....BBBBBBB...."
        db      "....BB....BB...."
        db      "...KKK.....KK..."
        db      "..KKK......KKK.."

hero_jump_sprite:
        db      "......RRRR...SS."
        db      "....RRRRRRRR.SS."
        db      "...RRRRRRRRRRRR."
        db      "....HHSSSSS..B.."
        db      "...HSSSKSSKS.B.."
        db      "...HSSSSSSSSSB.."
        db      "....SSSKKKSSB..."
        db      "......SSSS.B...."
        db      "....BBRRRRBB...."
        db      "...BBBRRRRBB...."
        db      "..SSBBRRRRBB...."
        db      "..SS.BBBBBB....."
        db      ".....BBBBBB....."
        db      "....BB...BB....."
        db      "...KKK....KKK..."
        db      "..KK........KK.."

walker_sprite:
        db      "................"
        db      "................"
        db      "......NNNN......"
        db      "....NNNNNNNN...."
        db      "...NNNNNNNNNN..."
        db      "..NNWWNNNNWWNN.."
        db      "..NNWKNNNNKWNN.."
        db      ".NNNWKNNNNKWNNN."
        db      ".NNNNNNNNNNNNNN."
        db      ".NNNNKKKKKKNNNN."
        db      "..NNNNNNNNNNNN.."
        db      "...NNNNNNNNNN..."
        db      "....SSSSSSSS...."
        db      "...SSSSSSSSSS..."
        db      "..KKKK....KKKK.."
        db      "..KKKK....KKKK.."

walker_flat_sprite:
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "..NNNNNNNNNNNN.."
        db      ".NNWKNNNNNNKWNN."
        db      ".NNNNNNNNNNNNNN."
        db      "..NNKKKKKKKKNN.."
        db      "..SSSSSSSSSSSS.."
        db      ".KKKK......KKKK."

turtle_sprite:
        db      "...........SSS.."
        db      "..........SSSSS."
        db      "..........SKSWS."
        db      "..........SSSSS."
        db      "....GGGG...SSS.."
        db      "..GGLGGLGG.SS..."
        db      ".GGLLGGLLGGSS..."
        db      ".GLLGGGGLLGS...."
        db      "GGGGLLLLGGGG...."
        db      "GLLGGGGGGLLG...."
        db      "GWWWWWWWWWWG...."
        db      ".YYYYYYYYYY....."
        db      "..SS.....SS....."
        db      "..SSS....SSS...."
        db      ".KKKK...KKKK...."
        db      "................"

shell_sprite:
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "................"
        db      "....GGGGGGGG...."
        db      "..GGLLGGGGLLGG.."
        db      ".GGLLLGGGGLLLGG."
        db      ".GLLGGLLLLGGLLG."
        db      "GGGGGLLLLLLGGGGG"
        db      "GLLGGGGGGGGGGLLG"
        db      "GWWWWWWWWWWWWWWG"
        db      ".YYYYYYYYYYYYYY."
        db      "..YYYYYYYYYYYY.."
        db      "................"

mushroom_sprite:
        db      "................"
        db      "................"
        db      ".....RRRRRR....."
        db      "...RRWWRRRRRR..."
        db      "..RRWWWRRRWWRR.."
        db      ".RRRWWRRRRWWWRR."
        db      ".RRRRRRRRRRWRRR."
        db      "RRWWRRRRRRRRRRRR"
        db      "RRWWWRRRRRWWRRRR"
        db      ".RRRRRRRRRRRRRR."
        db      "....WWWWWWWW...."
        db      "...WWKWWWWKWW..."
        db      "...WWKWWWWKWW..."
        db      "...WWWWWWWWWW..."
        db      "....WWWWWWWW...."
        db      "................"

heart_full_sprite:                  ; 8 rows
        db      ".RR.RR.........."
        db      "RRRRRRR........."
        db      "RRRRRRR........."
        db      "RRRRRRR........."
        db      ".RRRRR.........."
        db      "..RRR..........."
        db      "...R............"
        db      "................"

heart_empty_sprite:                 ; 8 rows
        db      ".WW.WW.........."
        db      "W..W..W........."
        db      "W.....W........."
        db      "W.....W........."
        db      ".W...W.........."
        db      "..W.W..........."
        db      "...W............"
        db      "................"

sprite_data_end:

;---------------------------------------------------------------------
; Variables
;---------------------------------------------------------------------

; ---- hero
hero_x          dw 0                ; world x, whole pixels
hero_xfrac      db 0                ; fraction of x
hero_y          dw 0                ; world y of the top of the sprite
hero_yfrac      db 0
hero_vx         dw 0                ; 8.8 speed
hero_vy         dw 0                ; 8.8 speed (+ = down)
hero_on_ground  db 0
hero_facing     db 0
hero_hp         db 1                ; 1 = small, 2 = big
hero_invuln     dw 0                ; frames of blinking left
hero_prev_bottom dw 0               ; feet before this frame's move
stomp_chain     dw 0
jump_lock       db 0                ; 1 until Space is released

; ---- camera, score, clock
camera_x        dw 0
score_lo        dw 0                ; 32-bit score: low word
score_hi        dw 0                ;               high word
coins           dw 0
lives           dw 0
time_left       dw 0
second_frames   dw 0
time_bonus      dw 0

; ---- game state
game_state      db 0
menu_choice     db 0
win_phase       db 0
state_timer     dw 0
anim_frame      dw 0

; ---- interrupts and keyboard
tick_count      dw 0
last_key        db 0
old_kb_isr      dd 0
old_timer_isr   dd 0
fb_seg          dw 0
key_state       times 128 db 0      ; 1 = key held

; ---- tables filled at start-up
sprite_color_table times 128 db 0
tile_char_table    times 128 db 0
font_data          times 1024 db 0
level_map          times MAP_SIZE db 0          ; working copy
enemy_table        times ENTITY_TABLE_SIZE db 0 ; working copy
