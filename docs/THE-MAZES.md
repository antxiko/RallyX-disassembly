# The mazes

The cartridge has four mazes, chosen by bits 2-3 of the round (`es_pared`, 0x4B86): maze 1 in rounds 1-3, maze 2
in 4-7, maze 3 in 8-11, maze 4 in 12-15, and then round again. Each one ends with its challenging stage (3, 7,
11, 15). Here they are whole, drawn from the ROM with `tools/imagenes.py`: each tile with its 3 x 3 characters
and the colours of its set, the blue car on the starting tile (15, 50) and a rock on each of the 16 tiles where
rocks can land. Click each one to see it at full size (768 x 1,344 pixels).

[![Maze 1](imagenes/laberinto1.png)](imagenes/laberinto1_1x1.png)
[![Maze 2](imagenes/laberinto2.png)](imagenes/laberinto2_1x1.png)
[![Maze 3](imagenes/laberinto3.png)](imagenes/laberinto3_1x1.png)
[![Maze 4](imagenes/laberinto4.png)](imagenes/laberinto4_1x1.png)

`tests/test_formatos.py` checks that the screen the cartridge draws at the start of round 1 is, pixel by pixel,
a crop of this map.

## One bit per tile

Each maze takes 0x100 bytes from 0x7C00: 56 rows of 4 bytes, one bit per tile (32 columns; bit 7 of the first
byte is column 0), set if it is a wall (`es_pared`, 0x4B86). Anything outside the 32 x 56 tiles counts as wall.
The 0x20 bytes left over at the end (from 0xE0) are the 16 tiles, column and row, where rocks can land
(`pon_rocas`, 0x5623); some are repeated, and the routine draws again when it gets one already used.

## Sixteen shapes

The walls are not stored drawn. At the start of the round, `monta_mapa` (0x4BD1) looks at four bits for each
tile -the tile, the one above, the one above right and the one to the right (`vecinas`, 0x4BB7)- and notes which
of the 16 shapes at 0x4AF6 it gets, each 3 x 3 characters. So a 224-byte maze becomes a map of 96 x 171
characters, painted piece by piece into a RAM window of 30 x 30 characters at 0xEF00 (`pinta_casilla`, 0x4A95).

## Smooth scrolling

The SCREEN 1 screen can only move 8 pixels at a time, but the car moves 1 pixel at a time. The trick is that the
maze is drawn with just 16 characters, 0x80-0x8F, and what moves is their patterns: on every step `desliza`
(0x4E0C) copies into VRAM the 16 patterns for the pixel the car is on in X (8 sets of 0x80 bytes from 0x4EEB) and,
for Y, starts copying a few bytes earlier. Only when the car moves from one group of 8 pixels to the next is the
whole window copied to the screen again (`vuelca_ventana`, 0x4EA0).

So the change is never seen half done, there are two complete screens in VRAM: names at 0x0400 and 0x1400,
patterns at 0x0800 and 0x1800. The game writes to the hidden one and the interrupt changes R2 and R4 to show it
(`interrupcion`, 0x405B).

## The radar

On the right, 14 rows of 8 characters make the radar (`radar`, 0x52EA). Each character is a square of 4 x 4
tiles, and its pattern says which of the 16 the dot is on: flags use characters 0xA0-0xAF, the player 0xB0 or
0xC0 (it blinks) and the red cars 0xD0-0xDF; they are the same 16 patterns repeated four times in another colour
(`prepara_ronda_vram`, 0x4117). When two things fall in the same square they take turns, one on even steps and
the other on odd steps (`punto_coche_par`, 0x535A). The S blinks on the radar: it is the last flag placed
(`pon_banderas`, 0x53D2), and its place is kept in 0xE0A5.
