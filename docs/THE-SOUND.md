# The sound

All the sound is made by `sonido` (0x68DC) once per frame: it starts from some default PSG registers (0x68CE),
lets the music and effects that were asked for change them and sends them to the PSG. A piece is asked for by
putting a 1 in a byte from 0xE510 onwards, and the engine puts it back to 0 when it ends.

Notes are pairs (note, frames): the note is the place of its period in the table at 0x7093, and each channel
has a volume envelope that starts again on every note. A piece ends with 0xFF.

The recordings below come from running that engine, frame by frame, with each piece asked for
(`tools/sonidos.py`), and synthesising what it writes to the PSG. Nothing is recorded from an MSX.

## The music

| Piece | Asked for by | Recording |
|---|---|---|
| The start, at the beginning of a game (0xE520): three channels, the tune on A and backing on B and C (`salida`, 0x6AF4) | `partida` (0x439D) | <audio controls src="audio/salida.mp3"></audio> |
| The round music (0xE510), on two channels: an opening (0x6F05 and 0x6F8A), the chorus twice (0x6DCF and 0x6E10) and back to the opening (`musica_ronda`, 0x6C75; `musica_vuelta`, 0x6BE4) | `vuelta` (0x4405), on every step | <audio controls src="audio/musica_ronda.mp3"></audio> |
| The challenging stage music: its opening is the chorus with another channel B (0x6E40) (`musica_entrada`, 0x6C20) | `vuelta` | <audio controls src="audio/musica_desafio.mp3"></audio> |
| Before the challenging stage (0xE565), while the explanation is on screen: a tune on channel C (`musica_c`, 0x6938) | `vuelta`, which waits for it to end | <audio controls src="audio/antes_del_desafio.mp3"></audio> |
| The end of the round (0xE530): the same tune on the three channels, B 8 frames late and C 16, as an echo (`ronda_fin_sonido`, 0x6B28) | `ronda_acabada` (0x4566) | <audio controls src="audio/fin_de_ronda.mp3"></audio> |

## The effects

| Effect | Recording |
|---|---|
| The fuel left, counted as points (0xE551): a scale on channel B that sounds now and then (`cuenta_sonido`, 0x69EF) | <audio controls src="audio/cuenta_gasolina.mp3"></audio> |
| A flag (0xE540) | <audio controls src="audio/bandera.mp3"></audio> |
| The S, which doubles (0xE541) | <audio controls src="audio/dobla.mp3"></audio> |
| A smoke cloud (0xE550) | <audio controls src="audio/humo.mp3"></audio> |
| The low fuel alarm (0xE561), only once per round | <audio controls src="audio/alarma.mp3"></audio> |
| Extra life (0xE560) | <audio controls src="audio/vida_extra.mp3"></audio> |
| The crash (0xE562): silences everything else, a low tone and noise that die away (`choque_sonido`, 0x6976) | <audio controls src="audio/choque.mp3"></audio> |

The five channel C effects are started by `efecto_elige` (0x6A71), in that order of preference, and played by
`efecto` (0x6A2B).
