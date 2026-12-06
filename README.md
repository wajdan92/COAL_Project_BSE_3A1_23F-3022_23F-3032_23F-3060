# Pixel Plumber: a 16-bit platform game in x86 assembly

A side-scrolling platform game for real-mode 16-bit x86, written in NASM. It runs as `MARIO.COM` inside DOSBox and uses VGA mode 13h (320 × 200, 256 colours).

## Team

| Name | Roll number | Modules |
|------|-------------|---------|
| _Name_ | 23F-3022 | 1, 2, 3, 4, 5 (skeleton, video, map, sprites, frame buffer) |
| _Name_ | 23F-3032 | 6, 7, 8, 9, 10 (camera, keyboard, timer, physics, collision) |
| _Name_ | 23F-3060 | 11, 12, 13, 14, 15 (enemies, blocks, HUD, states, win/lose/exit) |

## Build and run

Requirements: NASM and DOSBox 0.74-3 or later.

```
cd src
nasm -f bin mario.asm -o MARIO.COM      (or run build.bat)
```

In DOSBox:

```
mount c <path to src>
c:
cycles=max
MARIO.COM
```

Set `cycles=max` (or at least 30000). The game redraws the full screen 30 times a second, so it needs more than DOSBox's default CPU speed.

## Controls

| Key | Action |
|-----|--------|
| Left / Right arrow | Move |
| Left Shift (held) | Run |
| Space | Jump (hold for a higher jump) |
| Up / Down arrow | Move the menu highlight |
| Enter | Select in menus, continue on end screens |
| P | Pause / resume |
| Esc | Back to the title / exit from the title |

### Debug keys (for the demo)

| Key | Effect |
|-----|--------|
| T | Sets the time to 5 seconds (to test death by time) |
| C | Sets coins to 99 (to test the extra life at 100 coins) |

## Memory choices

- `MARIO.COM` is one segment: code, data and stack share 64 KB, and `ORG 100h` is the entry point.
- The frame buffer (64,000 bytes) is the 64 KB segment right after the program (`CS + 1000h`). DOS gives a .COM program all free conventional memory, so this space belongs to the program and no allocation call is needed.
- Every frame is drawn into the frame buffer, then copied to video memory `A000h` with one `REP MOVSW`.
- There are two copies of the level map: `level_original` (never changed) and `level_map` (the working copy). `ResetMap` restores the working copy with `REP MOVSB`. The enemy table is restored the same way from `enemy_start`.

## Interrupts

- **INT 10h**, used twice: mode 13h at start, text mode 03h at exit.
- **INT 21h**, used once: `AH = 4Ch` to exit to DOS.
- The keyboard (INT 9) and timer (INT 8) vectors are saved and replaced by writing straight into the interrupt vector table at segment 0, not through INT 21h functions 25h/35h. Both are restored before exit.
- **Keyboard handler:** reads port 60h, ignores the `E0h` prefix, keeps a 128-byte key-state table, and sends EOI to port 20h.
- **Timer handler:** increments `tick_count`, then jumps to the original BIOS handler. The timer chip is set to 30 Hz (divisor 39773 on ports 43h/40h) and set back to the normal rate on exit.

## Game states

The current state is stored in `game_state`, and each frame calls the matching procedure through the jump table `state_table`.

| State | What happens |
|-------|--------------|
| TITLE | Up/Down choose START GAME or EXIT. Enter selects. Esc exits. |
| PLAYING | One game frame. P → PAUSED, Esc → TITLE, death → DYING, flag → WIN. |
| PAUSED | Everything is frozen and "PAUSED" is shown. P → PLAYING, Esc → TITLE. |
| DYING | The hero hops up (no hop for a pit) and falls for 1.5 s. Lives − 1, then LIFE LOST or GAME OVER. |
| LIFE LOST | World name, hero and lives are shown for 2 s, then the level restarts. |
| WIN | The hero slides down the pole and then disappears for 1 s. Time × 50 is added, then LEVEL COMPLETE. |
| LEVEL COMPLETE | Shows score, coins, time left and bonus. Enter → TITLE. |
| GAME OVER | Shows the final score. Enter → TITLE. |
| EXIT | Restores the vectors and the timer rate, returns to text mode and exits to DOS. |

## Level

The level is 60 × 12 tiles and is written in the source as letters (see `level_original`). It contains:

- 2 pits (2 and 3 tiles wide)
- 2 pipes (2 and 3 tiles high)
- 3 coin "?" blocks and 2 mushroom "?" blocks (one early in the level)
- 2 brick groups
- 10 free coins (above the pits and on high spots)
- 5 walkers (Goomba role) and 2 turtles (Koopa role)
- 4 stair steps, then a 7-tile flag pole on a base block

## Deviations from the manual

- **Original names and artwork.** The game is called "Pixel Plumber", and the enemies are "walker" (Goomba rules) and "turtle" (Koopa rules). All the game rules are the same as in the manual.
- **Big hero sprite.** The 16 × 32 big hero is the small sprite with every row drawn twice (`FLAG_TALL` in `DrawSprite`).
- **Tiles.** Tiles are drawn from filled rectangles instead of bitmaps, to keep the data small.
- **Text font.** Text uses the 8 × 8 font copied once from the BIOS ROM at `F000:FA6E` (direct memory read, no interrupt).
- **End of the win sequence.** After the slide the hero simply disappears (the manual allows this), and no castle is drawn.
- **Coin from a "?" block.** It is added at once, with no pop-up animation.
- **Inputs and outputs.** Procedures take their inputs on the stack. Shared game state (hero, score, camera) lives in named variables.

## Bonus features

- Walking animation (the hero switches between the stand and run poses, and walkers flip as they walk).
- "Hurry" blink: the time turns red and blinks when it is below 100.

## Known limitations

- Needs a high DOSBox `cycles` setting because the whole screen is redrawn every frame.
- Pixels are drawn one call at a time through `PutPixel`. This is easy to follow but slow.
- While the timer runs at 30 Hz, the DOS clock runs faster than real time during play. It is correct again after exit.
- Only one level.
