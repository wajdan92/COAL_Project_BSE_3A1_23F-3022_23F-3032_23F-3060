# Game test checklist

Tick each box after testing. If something fails, write down the test number, what happened, and take a screenshot if you can.

## How to start

In DOSBox:

```
mount c <path to src>
c:
cycles=max
MARIO.COM
```

**Debug keys**
- **T**: time becomes 5 seconds
- **C**: coins become 99

**Level map, left to right** (1 tile = 16 pixels; the hero starts at tile 2)

| Tiles | What is there |
|-------|---------------|
| 5–10 | Floating blocks: **?coin, brick, brick, ?mushroom, brick, ?coin** |
| 11 | Walker (Goomba-type enemy) |
| 13–14 | Short pipe, with 2 coins above it |
| 15 | Turtle (Koopa-type), between the two pipes |
| 17–18 | Tall pipe |
| 20–21 | **Pit 1**, with 2 coins above it |
| 23 | Walker |
| 24–27 | Brick, brick, brick, ?coin |
| 29–30 | 2 walkers side by side; 3 coins above them (tiles 29–31) |
| 33 | ?mushroom block |
| 37–39 | **Pit 2**, with 3 coins above it |
| 42 | Turtle |
| 44 | Walker |
| 47–50 | Stairs (4 steps) |
| 53 | Flag pole |

---

## A. Start and title screen

| # | Test | Expected | ✔ |
|---|------|----------|---|
| A1 | Run MARIO.COM | Title screen: name, START GAME / EXIT, roll numbers, border | ☐ |
| A2 | Press Up / Down | Arrow and yellow highlight move between the two options | ☐ |
| A3 | Press Enter on START GAME | Game starts. HUD shows SCORE 000000, COINS x00, WORLD 1-1, TIME 300, LIVES x03, HP with 1 full and 1 empty heart | ☐ |
| A4 | Press Esc on the title screen | Back to DOS, normal text mode, typing works | ☐ |
| A5 | Choose EXIT and press Enter | Same as A4 | ☐ |

## B. Movement

| # | Test | Expected | ✔ |
|---|------|----------|---|
| B1 | Hold Right | Hero speeds up slowly, faces right, legs animate | ☐ |
| B2 | Hold Left | Hero turns to face left (mirrored) | ☐ |
| B3 | Release the arrow | Hero slides a little, then stops | ☐ |
| B4 | Hold Shift + Right | Hero moves faster than walking | ☐ |
| B5 | Tap Space quickly | Small hop | ☐ |
| B6 | Hold Space | Higher jump, about 3–4 tiles | ☐ |
| B7 | Press Space again in the air | No double jump | ☐ |
| B8 | Keep Space held after landing | Does not jump again until Space is pressed again | ☐ |
| B9 | Steer with Left / Right in the air | Hero moves sideways while in the air | ☐ |
| B10 | Hold Right + Shift + Space together | All three work at the same time | ☐ |
| B11 | Hero shows the right pose | Standing, running, and jumping poses each look different | ☐ |

## C. Camera and scrolling

| # | Test | Expected | ✔ |
|---|------|----------|---|
| C1 | Walk right from the start | Screen does not move until the hero reaches the middle | ☐ |
| C2 | Keep walking right | Hero stays in the middle and the world slides left | ☐ |
| C3 | Run (Shift) | Scrolling gets faster | ☐ |
| C4 | Walk back left | Screen does **not** scroll back; hero moves left on screen | ☐ |
| C5 | Reach the left edge of the screen | Invisible wall: hero stops | ☐ |
| C6 | Go to the end of the level | Scrolling stops; hero walks past the middle toward the pole | ☐ |
| C7 | Jump | No up/down scrolling | ☐ |
| C8 | Scroll slowly | Tiles move smoothly, 1 pixel at a time, with no flicker | ☐ |

## D. Walls and floors

| # | Test | Expected | ✔ |
|---|------|----------|---|
| D1 | Walk into the short pipe | Hero stops against it and does not enter it | ☐ |
| D2 | Jump onto the pipes | Hero stands on top | ☐ |
| D3 | Get past the tall pipe | Hero can get over it (jump over, or onto it then off) | ☐ |
| D4 | Fall from a height | Hero never sinks into the ground | ☐ |
| D5 | Walk under the floating blocks | Small hero passes under; big hero also passes under | ☐ |
| D6 | Climb the stairs | Hero can jump up all 4 steps | ☐ |
| D7 | Jump over pit 2 (3 tiles wide) | Hero can cross it | ☐ |

## E. Coins and blocks

| # | Test | Expected | ✔ |
|---|------|----------|---|
| E1 | Collect a map coin (above the short pipe) | +200, COINS +1, coin disappears | ☐ |
| E2 | Hit the ?coin block (tile 5) from below | +200, COINS +1, block turns dark (empty) | ☐ |
| E3 | Hit the same block again | Nothing happens | ☐ |
| E4 | Hit a brick while small | Nothing; brick stays; no points | ☐ |
| E5 | Hit the ?mushroom block (tile 8) | Block turns empty, mushroom appears on top and moves right | ☐ |
| E6 | Watch the mushroom | It falls with gravity, turns at walls, and disappears into pits | ☐ |
| E7 | Collect the mushroom | +1000, hero becomes tall, 2 full hearts | ☐ |
| E8 | Collect a 2nd mushroom (tile 33) while big | +1000 only, still 2 hearts | ☐ |
| E9 | Hit a brick while big | Brick disappears, +50 | ☐ |
| E10 | Press **C**, then collect 1 coin | LIVES +1, COINS back to 00 | ☐ |

## F. Enemies

| # | Test | Expected | ✔ |
|---|------|----------|---|
| F1 | Walker starts walking | Starts moving only when it comes onto the screen | ☐ |
| F2 | Jump on a walker | +100, it goes flat for about 1 second and then disappears; hero bounces | ☐ |
| F3 | Land on both walkers at tiles 29–30 in one jump | +100, then +200 (chain) | ☐ |
| F4 | Land on the ground, then stomp again | Chain resets to +100 | ☐ |
| F5 | Turtle between the pipes | Walks and turns at the pipes | ☐ |
| F6 | Turtle near a ledge (tile 42) | Turns at the platform edge instead of falling | ☐ |
| F7 | Two walkers bump into each other | Both turn around | ☐ |
| F8 | Stomp a turtle | Chain points; it becomes a still shell | ☐ |
| F9 | Touch the still shell from the side | +400; shell slides away from the hero; hero is not hurt | ☐ |
| F10 | Sliding shell hits a walker | Walker disappears, +500 | ☐ |
| F11 | Sliding shell hits a wall | Bounces back | ☐ |
| F12 | Sliding shell comes back and hits the hero | Hero is hurt | ☐ |
| F13 | Stomp a sliding shell | It stops; chain points | ☐ |

## G. Health and death

| # | Test | Expected | ✔ |
|---|------|----------|---|
| G1 | While big, walk into an enemy | Hero becomes small, feet stay on the ground, 1 heart, blinks about 2 s | ☐ |
| G2 | While blinking, touch an enemy | No damage | ☐ |
| G3 | While small, walk into an enemy | Death: hero hops up, then falls off the screen | ☐ |
| G4 | After death | Screen shows "WORLD 1-1", the hero and lives for about 2 s; then the level restarts | ☐ |
| G5 | Level after restart | LIVES −1, TIME 300, hero small, camera at the start, blocks/coins/enemies back, score and coins **kept** | ☐ |
| G6 | Fall into a pit | Death with no hop; same steps as G4 and G5 | ☐ |
| G7 | Fall into a pit while big | Still dies | ☐ |
| G8 | Press **T** and wait | Time reaches 0 and the hero dies | ☐ |
| G9 | Time below 100 | Time digits blink red | ☐ |
| G10 | Clock speed | TIME drops by 1 every real second | ☐ |

## H. Flag pole and win

| # | Test | Expected | ✔ |
|---|------|----------|---|
| H1 | Jump from the top stair and touch the pole high | About 5000 points | ☐ |
| H2 | New game: touch the pole low (stand on the block under it) | 100 points | ☐ |
| H3 | After touching the pole | Clock stops, keys do nothing, hero slides down, then disappears | ☐ |
| H4 | LEVEL COMPLETE screen | Shows score, coins, time left, and bonus = time × 50 added to the score | ☐ |
| H5 | Press Enter | Back to the title; lives are **not** increased | ☐ |

## I. Pause, game over, restart, exit

| # | Test | Expected | ✔ |
|---|------|----------|---|
| I1 | Press P while playing | Everything freezes, "PAUSED" box shows, clock stops | ☐ |
| I2 | Press P again | Game continues | ☐ |
| I3 | Press Esc while paused or playing | Back to the title | ☐ |
| I4 | Lose all 3 lives | GAME OVER screen with the final score | ☐ |
| I5 | Press Enter, then START GAME | Score 0, coins 0, lives 3, everything fresh | ☐ |
| I6 | Play a win, a loss and a quit in a row | Nothing hangs | ☐ |
| I7 | Exit to DOS | Text mode returns, typing works, DOSBox does not freeze | ☐ |

## J. General

| # | Test | Expected | ✔ |
|---|------|----------|---|
| J1 | Whole game | No flicker, no stray pixels, no garbage at screen edges | ☐ |
| J2 | Sprites half off the screen (left, right, top) | Drawn cut off cleanly, with no crash | ☐ |
| J3 | Score | Never shows wrong digits | ☐ |

---

## Bug report format

```
Test #: F9
What happened: shell hurt the hero instead of being kicked
How to repeat: stomp the turtle at tile 15, then walk into the shell
Screenshot: yes / no
```
