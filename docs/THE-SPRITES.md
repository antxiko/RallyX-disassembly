# The sprites

[![The sprites](imagenes/sprites.png)](imagenes/sprites_1x1.png)

The 16 x 16 sprites in the colour the code gives them, drawn from the ROM with `tools/imagenes.py`
(`formatos.vram_arranque`, checked byte by byte against the VRAM left by `inicia_vdp`, 0x4D0E):

- at the top, the 12 drawings of the car, in the player's blue (colour 5; `coche`, 0x4799);
- the red cars, which are the same drawings in colour 6, with the two they start with (0x4C5A): facing up and
  sideways (the two at the top head down but use drawing 0x24); the flag (colour 2), the L and the S (colour 8;
  `banderas_a_pantalla`, 0x548D), the rock (colour 6; `rocas_a_pantalla`, 0x566D), the smoke cloud (colour 15;
  `nubes`, 0x5C87) and the BANG sign of a crash (colour 8; `choque`, 0x4502);
- the point signs of the flags, from 100 to 1,000 and doubled (`coge_bandera`, 0x5596), shown in colour 1,
  black;
- and GAME OVER, in two sprites (0x455D).

## The car, rotated at power-on

The ROM holds only 3 drawings of the car (0x5CFA): facing up and two tilted. The other 9 are made by
`gira_sprites` (0x4DCF) at power-on: it takes each drawing, transposes its four 8 x 8 quarters (`traspone`,
0x4DFA) and swaps them round, which turns it a quarter turn; and does it again with the result. That gives the
12 headings, 30 degrees apart. The car does not jump from one heading to another: every two steps its drawing
moves one closer to its heading, the short way round (`coche`, 0x4799).

## The characters

[![The game characters](imagenes/caracteres.png)](imagenes/caracteres_1x1.png)
[![The title characters](imagenes/caracteres_titulo.png)](imagenes/caracteres_titulo_1x1.png)

On the left, the 256 game characters (round 1) with their colours; on the right, the title ones. 0x00-0x1F
(0x60DA) are the digits, a few loose letters and the Namcot sign. The letters are a single set of 32 (0x619A)
copied three times, at 0x20, 0x40 and 0x60, to have three colours (`inicia_vdp`, 0x4D0E). In the game, 0x80-0x8F
are the road (rewritten on every step), 0xA0-0xDF the radar and 0xE0-0xFF the fuel gauge, the word FUEL and the
spare cars.

The title loads its patterns 0x80-0xFF by copying 0x400 bytes from 0x629A, but the graphics end at 0x655A:
characters 0xD8-0xFF of the title are the code of `pantalla_titulo`. The logo does not use them.
