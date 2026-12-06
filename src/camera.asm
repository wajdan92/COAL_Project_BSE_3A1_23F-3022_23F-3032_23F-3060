;=====================================================================
; File     : camera.asm
; Contents : Camera and scrolling
; Author   : Muhammad Uzair (23F-3032)
; Modules  : 6
; Part of  : COAL semester project (included by mario.asm)
;=====================================================================

;---------------------------------------------------------------------
; UpdateCamera
; Purpose : camera rule of the manual:
;           if screen_x > 160 then new = hero_x - 160, max 640,
;           the camera never moves back (left), and the hero cannot
;           go left of the screen (invisible wall).
; Registers changed: none
;---------------------------------------------------------------------
UpdateCamera:
        push    ax

        mov     ax, [hero_x]
        sub     ax, [camera_x]      ; AX = screen x of the hero
        cmp     ax, CAMERA_FOLLOW_X
        jle     .left_wall

        mov     ax, [hero_x]
        sub     ax, CAMERA_FOLLOW_X
        cmp     ax, CAMERA_MAX
        jle     .not_too_far
        mov     ax, CAMERA_MAX
.not_too_far:
        cmp     ax, [camera_x]      ; never move back
        jle     .left_wall
        mov     [camera_x], ax

.left_wall:
        mov     ax, [camera_x]
        cmp     [hero_x], ax
        jge     .done
        mov     [hero_x], ax
        mov     byte [hero_xfrac], 0
        mov     word [hero_vx], 0
.done:
        pop     ax
        ret
