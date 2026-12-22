# Rally-X - commented disassembly

*(También [en español](README.es.md).)*

The commented disassembly of **Rally-X** (Namcot, 1984) for the MSX: a 16 KB cartridge.

- **100 %** of the binary explained: 7,362 bytes of code and 9,022 of named data; not one byte unassigned.
- **46.3 %** of the instructions commented, 362 routines and labels.
- The listing reassembles into the dump **byte for byte** (`make verify`).
- Every picture and sound comes from reading the ROM or running it on a Z80 written in Python (`make imagenes`, `make gif`, `make musica`); the four mazes, the graphics and the texts read from the ROM are checked against the running cartridge.
- The game is one script that yields the frame to the interrupt, on two VRAM pages, with the maze scrolled pixel by pixel by rewriting 16 patterns; a zero written one byte off in the sound engine, a tune that reads two frames of another and a title that loads its own code as graphics are in [SECRETS AND BUGS](docs/SECRETS-AND-BUGS.md).

The site: <https://antxiko.github.io/RallyX-disassembly/>
(in Spanish: <https://antxiko.github.io/RallyX-disassembly/es/>).

## Rebuilding it

The ROM image is not distributed. Put yours in the root as `rallyx.rom` (sha1 `fc7212c6...`) and run `make`. The details are in [UNDER THE HOOD](docs/UNDER-THE-HOOD.md).

## Legal

The game belongs to Namco (Bandai Namco) and its rights holders. The licence in `LICENSE` covers only the tools, comments, analysis and documentation here. See [LEGAL-NOTICE.md](LEGAL-NOTICE.md).
