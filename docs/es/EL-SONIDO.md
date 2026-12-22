# El sonido

Todo el sonido lo hace `sonido` (0x68DC) una vez por cuadro: parte de unos registros del PSG por defecto (0x68CE),
deja que las músicas y los efectos pedidos los cambien y los manda al PSG. Las piezas se piden poniendo un 1 en
un byte de 0xE510 en adelante, y el motor lo vuelve a 0 cuando acaban.

Las notas son pares (nota, cuadros): la nota es el sitio de su periodo en la tabla de 0x7093, y cada canal lleva
una envolvente de volumen que vuelve a empezar en cada nota. Una pieza acaba en un 0xFF.

Las grabaciones de abajo salen de ejecutar ese motor, cuadro a cuadro, con cada pieza pedida
(`tools/sonidos.py`), y de sintetizar lo que escribe en el PSG. No hay grabación de ningún MSX.

## Las músicas

| Pieza | Quién la pide | Grabación |
|---|---|---|
| La salida, al empezar la partida (0xE520): tres canales, la melodía en A y acompañamiento en B y C (`salida`, 0x6AF4) | `partida` (0x439D) | <audio controls src="../audio/salida.mp3"></audio> |
| La de la ronda (0xE510), a dos canales: una entrada (0x6F05 y 0x6F8A), dos veces el estribillo (0x6DCF y 0x6E10) y vuelta a la entrada (`musica_ronda`, 0x6C75; `musica_vuelta`, 0x6BE4) | `vuelta` (0x4405), en cada paso | <audio controls src="../audio/musica_ronda.mp3"></audio> |
| La de la ronda de desafío: la entrada es el estribillo con otro canal B (0x6E40) (`musica_entrada`, 0x6C20) | `vuelta` | <audio controls src="../audio/musica_desafio.mp3"></audio> |
| Antes del desafío (0xE565), mientras se lee la explicación: una melodía en el canal C (`musica_c`, 0x6938) | `vuelta`, que espera a que acabe | <audio controls src="../audio/antes_del_desafio.mp3"></audio> |
| El fin de la ronda (0xE530): la misma melodía en los tres canales, B 8 cuadros tarde y C 16, en eco (`ronda_fin_sonido`, 0x6B28) | `ronda_acabada` (0x4566) | <audio controls src="../audio/fin_de_ronda.mp3"></audio> |

## Los efectos

| Efecto | Grabación |
|---|---|
| La gasolina que sobra, contada en puntos (0xE551): una escala en el canal B que suena a ratos (`cuenta_sonido`, 0x69EF) | <audio controls src="../audio/cuenta_gasolina.mp3"></audio> |
| Una bandera (0xE540) | <audio controls src="../audio/bandera.mp3"></audio> |
| La S, que dobla (0xE541) | <audio controls src="../audio/dobla.mp3"></audio> |
| Una nube de humo (0xE550) | <audio controls src="../audio/humo.mp3"></audio> |
| La alarma de poca gasolina (0xE561), una sola vez por ronda | <audio controls src="../audio/alarma.mp3"></audio> |
| Vida extra (0xE560) | <audio controls src="../audio/vida_extra.mp3"></audio> |
| El choque (0xE562): calla todo lo demás, tono grave y ruido que se apagan (`choque_sonido`, 0x6976) | <audio controls src="../audio/choque.mp3"></audio> |

Los cinco efectos de canal C los arranca `efecto_elige` (0x6A71), por ese orden de preferencia, y los toca
`efecto` (0x6A2B).
