;=====================================================================
; File     : constants.inc
; Contents : Constants (EQU) and the TILE_RECT macro
; Author   : Wajdan Ali Zikria (23F-3022)
; Modules  : 1
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;=====================================================================
; 1. CONSTANTS
;=====================================================================

; ---- screen and level ----
SCREEN_W        equ 320
SCREEN_H        equ 200
TILE            equ 16
MAP_COLS        equ 60              ; level is 60 tiles wide
MAP_ROWS        equ 12              ; and 12 tiles high
MAP_SIZE        equ MAP_COLS*MAP_ROWS
LEVEL_W_PX      equ MAP_COLS*TILE   ; 960 pixels
MAP_BOTTOM      equ MAP_ROWS*TILE   ; 192: below this is a pit death
CAMERA_FOLLOW_X equ 160             ; hero stays here while scrolling
CAMERA_MAX      equ LEVEL_W_PX-SCREEN_W   ; 640
HERO_MAX_X      equ LEVEL_W_PX-16   ; 944: right end of the level
HERO_START_X    equ 32
HERO_START_Y    equ 144             ; small hero standing on row 9
POLE_COL        equ 53              ; map column of the flag pole
HERO_POLE_X     equ POLE_COL*TILE-6 ; hero x while sliding down pole
POLE_BASE_Y     equ 144             ; top of the block under the pole

; ---- tile codes (one byte per tile in the map) ----
T_SKY           equ 0
T_GROUND        equ 1
T_BRICK         equ 2
T_QCOIN         equ 3               ; "?" block with a coin
T_QMUSH         equ 4               ; "?" block with a mushroom
T_EMPTY         equ 5
T_PIPE_TL       equ 6
T_PIPE_TR       equ 7
T_PIPE_BL       equ 8
T_PIPE_BR       equ 9
T_STAIR         equ 10
T_COIN          equ 11
T_POLE          equ 12
; codes 1..10 are solid

; ---- colours (our own palette, set through ports 3C8h/3C9h) ----
C_TRANSP        equ 0               ; never drawn in sprites
C_SKY           equ 1
C_GROUND        equ 2
C_DARK          equ 3
C_RED           equ 4
C_SKIN          equ 5
C_BROWN         equ 6
C_BLUE          equ 7
C_YELLOW        equ 8
C_PIPE          equ 9
C_PIPE_LIGHT    equ 10
C_WHITE         equ 11
C_POLE          equ 12
C_WALKER        equ 13
C_BLACK         equ 14              ; solid black (0 is transparent)
C_GREEN         equ 15

; ---- keyboard scan codes ----
SC_ESC          equ 0x01
SC_T            equ 0x14            ; debug: time = 5
SC_P            equ 0x19
SC_ENTER        equ 0x1C
SC_LSHIFT       equ 0x2A
SC_C            equ 0x2E            ; debug: coins = 99
SC_SPACE        equ 0x39
SC_UP           equ 0x48
SC_LEFT         equ 0x4B
SC_RIGHT        equ 0x4D
SC_DOWN         equ 0x50

; ---- physics, 8.8 fixed point (high byte pixels, low byte fraction)
ACCEL           equ 0x0020          ; 0.125 px/frame each frame
FRICTION        equ 0x0010          ; 0.0625
WALK_MAX        equ 0x0180          ; 1.5
RUN_MAX         equ 0x0280          ; 2.5
GRAVITY         equ 0x0040          ; 0.25
JUMP_SPEED      equ -0x0580         ; -5.5  (FA80h)
JUMP_CUT        equ -0x0200         ; -2.0  (FE00h)
MAX_FALL        equ 0x0400          ; 4.0
BOUNCE_SPEED    equ -0x0300         ; -3.0  (FD00h)
DEATH_HOP       equ -0x0500         ; -5.0  (about 48 pixels up)

; ---- timing (the timer is set to 30 ticks per second) ----
FPS             equ 30
TIMER_DIVISOR   equ 39773           ; 1193182 / 30
START_TIME      equ 300
START_LIVES     equ 3
MAX_LIVES       equ 99
INVULN_FRAMES   equ 60              ; 2 seconds
FLAT_FRAMES     equ 30              ; squashed walker shown 1 second
KICK_GRACE      equ 8               ; shell ignores hero for 8 frames
DEATH_FRAMES    equ 45              ; 1.5 seconds
LIFE_LOST_FRAMES equ 60             ; 2 seconds
HIDE_FRAMES     equ 30              ; hero hidden 1 s after the pole

; ---- score limit 999999 = 000F423Fh ----
MAX_SCORE_HI    equ 0x000F
MAX_SCORE_LO    equ 0x423F

; ---- game states (index into state_table) ----
ST_TITLE        equ 0
ST_PLAYING      equ 1
ST_PAUSED       equ 2
ST_DYING        equ 3
ST_LIFE_LOST    equ 4
ST_WIN          equ 5
ST_LEVEL_DONE   equ 6
ST_GAME_OVER    equ 7
ST_EXIT         equ 8

; ---- entity record (16 bytes each) ----
E_TYPE          equ 0               ; byte: TYPE_xxx
E_STATE         equ 1               ; byte: STATE_xxx
E_X             equ 2               ; word: world x (whole pixels)
E_XFRAC         equ 4               ; byte: fraction of x
E_DIR           equ 5               ; byte: DIR_RIGHT / DIR_LEFT
E_Y             equ 6               ; word: world y (whole pixels)
E_YFRAC         equ 8               ; byte: fraction of y
E_ACTIVE        equ 9               ; byte: 0 = waiting, 1 = moving
E_VY            equ 10              ; word: vertical speed (8.8)
E_TIMER         equ 12              ; word: flat timer / kick grace
E_SIZE          equ 16
MAX_ENTITIES    equ 10              ; 7 enemies + room for mushrooms
ENTITY_TABLE_SIZE equ MAX_ENTITIES*E_SIZE

TYPE_NONE       equ 0
TYPE_WALKER     equ 1               ; manual name: Goomba
TYPE_TURTLE     equ 2               ; manual name: Koopa Troopa
TYPE_SHELL      equ 3
TYPE_MUSHROOM   equ 4

STATE_WALK      equ 0               ; walker / turtle walking
STATE_FLAT      equ 1               ; walker squashed
STATE_STILL     equ 0               ; shell not moving
STATE_SLIDING   equ 1               ; shell kicked

DIR_RIGHT       equ 0
DIR_LEFT        equ 1
FACE_RIGHT      equ 0
FACE_LEFT       equ 1

; ---- DrawSprite flags ----
FLAG_MIRROR     equ 1               ; draw facing left
FLAG_TALL       equ 2               ; draw every row twice (16x32)

;---------------------------------------------------------------------
; TILE_RECT macro: draws one rectangle inside a tile.
;   The tile's screen x must be in AX and screen y in DX.
;   %1 = x offset, %2 = y offset, %3 = width, %4 = height, %5 = colour
;   Changes BX (DrawTile saves it).
;---------------------------------------------------------------------
%macro TILE_RECT 5
        mov     bx, ax
        add     bx, %1
        push    bx                  ; x
        mov     bx, dx
        add     bx, %2
        push    bx                  ; y
        push    %3                  ; width
        push    %4                  ; height
        push    %5                  ; colour
        call    FillRect
%endmacro
