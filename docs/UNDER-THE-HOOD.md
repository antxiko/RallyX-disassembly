# Under the hood

## Rebuilding the ROM

The cartridge image is not distributed. With yours in the root as `rallyx.rom` (16,384 bytes, sha1
`fc7212c6813574224114c3bb5bfa99206c0816a5`):

    make comprueba    # the dump's sha256
    make              # trace, listing, byte-exact reassembly and checks
    make test         # the tests
    make imagenes     # the web images (needs PIL)
    make gif          # the game GIF (needs PIL)
    make musica       # the MP3s (needs lameenc)
    make web          # the pages, with Jekyll

`make verify` reassembles `src/rallyx.asm` with pasmo and compares it with the ROM: it must come out identical
byte by byte. `make sanity` checks what the reassembly cannot see: that no byte declared as data is being read as
code, that no entry point falls in a data area and that not a single byte is left unassigned.

## The figures

| | |
|---|---|
| code bytes | 7,362 |
| data bytes, named | 9,022 |
| unidentified bytes | 0 |
| instructions | 3,924 |
| commented instructions | 1,818 (46.3%) |
| routines and labels | 362 (none below 10% commented) |

They come from `make sanity` and `make densidad`, and `tests/test_web.py` checks that the front page and this
page say the same as the listing. More than half the cartridge is data: the graphics, the four mazes (1 KB at
0x7C00), the music and 2,280 bytes of padding.

## The cartridge

16 KB at 0x4000-0x7FFF, no megarom. The AB header points to `arranque` (0x4024): stack at 0xF380, the VDP and
the graphics (`inicia_vdp`, 0x4D0E), the interrupt on H.KEYI, RAM from 0xE000 cleared, the script at 0x4373 and
the title screen. It never returns to the BIOS.

The screen is SCREEN 1 (0x4DA7) with two pages: names at 0x0400 and 0x1400, patterns at 0x0800 and 0x1800. The
colour table (0x0780) and the sprites (table at 0x0700, shapes at 0x3000) are shared.

## A script that yields the frame

The VDP interrupt (`interrupcion`, 0x405B) never returns: it puts the stack back at 0xF380, checks STOP
(`tecla_stop`, 0x40E0) and splits frames in pairs. On even frames the random number moves on (`azar`, 0x54EF);
on odd frames it switches to the page just written (R2 and R4), uploads the sprite list from 0xE000 and jumps to
the script at the address kept in 0xE085. On both, the sound (`sonido`, 0x68DC).

The script (`guion`, 0x4373) is the whole game written as one straight program: title, game, round, steps, crash,
GAME OVER. When it has done a step it calls `cede` (0x40B8), which saves where it stopped in 0xE085, closes the
sprite list with 0xD0 and waits for the next interrupt. The game runs at 30 steps per second.

While the VDP shows one page, the step writes the map (`desliza`, 0x4E0C), the radar (`radar`, 0x52EA) and the
score to the other, and they are swapped when it yields: a half-drawn screen is never seen.

## The RAM

| address | what is there |
|---|---|
| 0xE000 | the step's sprite list |
| 0xE080 | the state: round (0xE0B0), lives (0xE0B5), fuel (0xE0B9), flags picked up (0xE0AC), the S (0xE0AD), the L (0xE0BB), crash (0xE0C9), round over (0xE0AF)... |
| 0xE100 | the 10 flags, 16 bytes each |
| 0xE200 | the rocks |
| 0xE300 | the 7 red cars, 16 bytes each |
| 0xE400 | the 9 smoke clouds |
| 0xE500 | the sound: the frame's PSG registers and, from 0xE510, the pieces asked for |
| 0xE600 | the shape map, 32 x 57 tiles |
| 0xEE00 | the radar, in two layers |
| 0xEF00 | the window of tiles around the car |

At power-on, `inicia_vdp` uses 0xE000-0xE7FF as a buffer to prepare the graphics before sending them to VRAM,
and then `arranque` clears 0xE000-0xE6FF.

## The tools

- `tools/z80trace.py` traces the flow from the entry points in `src/rallyx.entries`; `tools/mkasm.py` writes the
  listing with the notes in `src/rallyx.notes`.
- `tools/cartucho_run.py` runs the cartridge on a Z80 written in Python, with the VDP in `tools/vdp.py`.
- `tools/formatos.py` reads from the ROM, without running it, the mazes, the shapes, the rounds, the graphics,
  the texts and the music; `tests/test_formatos.py` compares it with the running cartridge.
- `tools/guion.py` plays the GIF with the rules from the listing; `tools/imagenes.py` and `tools/sonidos.py` make
  the images and the MP3s.
