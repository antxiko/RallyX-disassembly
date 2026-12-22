# The game

[![The title](imagenes/titulo.png)](imagenes/titulo_1x1.png)

The title is not a screenshot: it is the VRAM left by `inicia_vdp` (0x4D0E) and `pantalla_titulo` (0x655A), read
from the ROM with `tools/formatos.py` (`vram_titulo`) and checked byte by byte against those two routines run in
our Z80. The logo is 7 rows of characters (0x664A) with their own patterns (0x629A).

## Controls

The cursor keys or the joystick in port 1 steer the car; the car never stops: a direction asks for that heading,
and the turn happens at the centre of a tile if there is no wall on that side (`pide_rumbo`, 0x4A0C). On reaching
a wall without asking for anything, the car turns by itself: right, left or, failing that, back
(`rumbo_libre`, 0x4A35). SPACE, Z, X or the buttons release smoke (`mando_coche`, 0x49BD). STOP pauses, only
during a game (`tecla_stop`, 0x40E0). On the title, SPACE or a button starts a game (`titulo`, 0x4384).

## A game

You have to pick up the ten flags in the maze before the fuel runs out, without hitting the red cars or the
rocks. The maze is much bigger than the screen: you see a window of 23 x 24 characters around the car, and on
the right a radar with the whole map.

![A game, played in our emulator](imagenes/partida.gif)

The GIF is a real game: the cartridge runs in our Z80 and `tools/guion.py` plays it, reading from RAM the same
things the game reads (the car's tile in 0xE0A3/0xE0A4, the flags in 0xE100, the red cars in 0xE300) and, with
the maze from the ROM, looking for the shortest way to the nearest flag without getting within two tiles of a
red car. It is the first 1,500 frames of round 1: four flags and no crash.

## The red cars

There are 2 in round 1 and up to 7 later (`ronda_datos`, 0x71AF). The first five start below the car, in row
52, and the last two at the very top (0x4C5A); they all wait 112 steps before moving, and during that time they
cannot crash into you either (`coches_empiezan`, 0x4C39).

Each red car decides at the centre of a tile, once every two (`coche_rojo`, 0x57A9): it looks where the player
is and, if the player is further away in rows than in columns, it tries up or down first and then sideways;
otherwise the other way round. It never turns back on its own: if it cannot head for the player it goes straight
on, and if it cannot, it turns right, left and only last turns back (`rumbo_o_giro`, 0x585E).

When two red cars touch, both turn back and stay still for 120 steps (`rojo_choca_rojo`, 0x5B09). The same if
one runs into a rock (`rojo_roca`, 0x5B84).

## Smoke

Each press releases three clouds, one on each tile the car goes through, and costs 3 fuel (`mando_coche`, 0x49BD;
`humo`, 0x5C06). A red car that drives into a cloud breaks it up and spins for 120 steps, then drives off the
other way (`rojo_pinta`, 0x5A3C; `rojo_gira`, 0x5A1B). There is no smoke in the challenging stages.

## The flags

The ten flags land on random tiles every round: no wall, away from the rocks and from each other, and never in
the starting area (`pon_banderas`, 0x53D2). The first one picked up is worth 100, the second 200... the tenth
1,000 (0x6803). Two are special:

- the **S** doubles the value of the ones picked up after it (`coge_bandera`, 0x5596);
- the **L** turns the fuel left into points, as at the end of the round, and then gives the fuel back as it was
  (`bandera_l`, 0x4641).

After a crash the count starts again: the next flag is worth 100 again, and the S is lost (`vuelta`, 0x4405).

## Fuel

A full tank is 60 units of 10 tenths (`vuelta`, 0x4405). One tenth goes every few steps, faster in the higher
rounds (`gasolina`, 0x7125); below 10 the gauge turns red and the alarm sounds, and at 0 the car goes slowly and
the red cars catch it (`avanza_rojo`, 0x588A). At the end of the round, the fuel left is counted as points: 10
points every 4, 3, 2 or 1 tenths depending on the round (`ronda_acabada`, 0x4566).

## The rounds

Each round takes from the table at 0x720C its rocks, its red cars, the rate of fuel use and a speed set, with
three pairs: with 6 or more flags to go, with 3-5 and with fewer than 3 (`velocidades`, 0x71D7): in round 1 the
red cars start at the same speed as the car (0x0300, one tile every 8 steps) and, with fewer than 6 flags, go
faster (0x0320); from round 2 they already start that way, and round by round they rise to 0x0380, while the
car stays at 0x0300. From round 20 the data of rounds 16-19 repeat. There are four mazes: maze 1 in rounds 1-3,
maze 2 in 4-7, maze 3 in 8-11 and maze 4 in 12-15, and then round again.

Rounds 3, 7, 11... are **challenging stages**: the red cars do not move, the car is faster (0x0400), there is
no smoke and a crash ends the round (`ronda`, 0x43DD; `choque`, 0x4502). Before it, a screen shows the stage
number and how many cars and rocks there are (`desafio_texto`, 0x46EA).

## Score and lives

You start with 2 spare cars and a high score of 20,000 (`partida`, 0x439D; `guion`, 0x4373). There is one more
car at 20,000 points and another at 80,000 (`vida_extra`, 0x682D). On a crash the BANG sign comes up and, if
there are cars left, the round starts again with the flags still to get (`choque`, 0x4502).
