# Secrets and bugs

What the code does differently from how it looks, and what is in the ROM and the game does not use. Each item
with its address; the ones that can be checked on the listing are in `tests/test_listado.py`.

## A zero in the wrong place

When no effect is playing, `efecto_fin` (0x6A20) sets the channel C envelope to 0x6D4F and then writes a 0 meant
for 0xE542 (the effect playing) into 0xE547, the low byte of that envelope. The pointer ends up at 0x6D00, inside
the channel B envelope, and the first frame of every effect takes its volume from there: 11 instead of 12. And
0xE542 stays at 1 for good, with no other consequence. It is hard to hear, but it shows in what is written to
the PSG.

## The round music reads two frames of another tune

The opening of the round music has two channels: A lasts 771 frames and ends with 0xFF; B lasts 769 and has no
0xFF (0x6F8A). Only channel A looks for the end (`musica_ronda`, 0x6C75), so in the two frames left over B reads
what comes after it: the first pair of 0x701C, note 0x5A of the start tune.

## A crash resets the streak

Flags are worth more as you pick them up: 100, 200, 300... and double after the S. After a crash, `vuelta`
(0x4405) sets the count of flags picked up to 0 (0xE0AC, at 0x441E) and removes the S (0xE0AD, at 0x4415): the
flags picked up stay picked up, but the next one is worth 100 again and is not doubled.

## The title loads code as graphics

`pantalla_titulo` (0x655A) copies 0x400 bytes from 0x629A to patterns 0x80-0xFF, but the title graphics end at
0x655A, after 0x2C0. Patterns 0xD8-0xFF of the title are the start of the routine itself. The logo only uses up
to 0xD7, so they are never seen.

## Two spare sprites

`inicia_vdp` (0x4D0E) copies 0x100 bytes from 0x5D5A for sprites 0x30-0x4F, but there are only six drawings
there (flag, L, S, rock, cloud and BANG, up to 0x5E1A). The 0x40 extra bytes are the first two point signs, 100
and 100 x 2, which are also left as sprites 0x48 and 0x4C. The code never uses those numbers: the cars use
0x00-0x2C, the objects 0x30-0x44, the points 0x80-0xCC and GAME OVER 0xD0 and 0xD4.

## The two red cars at the top start sideways

In the starting table (0x4C5A), the two red cars at the top head down, but with drawing 0x24, the car sideways;
facing down is 0x18. The drawing moves towards the heading in `rojo_pinta` (0x5A3C).

## Endless rounds

There is data for 19 rounds (0x720C, 4 bytes each). From round 20, `ronda_datos` (0x71AF) uses rounds 16 to 19
over and over; the maze, on the other hand, comes from the round itself, (round / 4) & 3 (`es_pared`, 0x4B86),
and keeps changing every four. The round is a byte: after 255, `ronda` (0x43DD) sets 240.

## The challenging stages

Rounds 3, 7, 11, 15 and 19 (and from there every four) are challenging stages: the red cars have speed 0
(`velocidades`, 0x71D7) and do not move, the player's car goes at 0x0400, there is no smoke (`mando_coche`,
0x49BD) and a crash, instead of repeating the round, moves on to the next one with one life less (`choque`,
0x4502).

## Free space

From 0x7318 to 0x7C00, 2,280 bytes of 0xFF: the program ends earlier and the mazes have to start at 0x7C00.
