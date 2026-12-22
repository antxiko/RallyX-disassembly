# La partida

[![El título](../imagenes/titulo.png)](../imagenes/titulo_1x1.png)

El título no es una captura: es la VRAM que dejan `inicia_vdp` (0x4D0E) y `pantalla_titulo` (0x655A), leída de
la ROM con `tools/formatos.py` (`vram_titulo`) y cotejada byte a byte con esas dos rutinas ejecutadas en nuestro
Z80. El logotipo son 7 filas de caracteres (0x664A) con sus propios patrones (0x629A).

## Los mandos

Los cursores o la palanca del puerto 1 llevan el coche; el coche no se para nunca: una dirección pide ese rumbo,
y el giro se hace al llegar al centro de una casilla si por ese lado no hay pared (`pide_rumbo`, 0x4A0C). Si se
llega a una pared sin pedir nada, el coche gira solo: a la derecha, a la izquierda o, si no, media vuelta
(`rumbo_libre`, 0x4A35). ESPACIO, Z, X o los botones sueltan humo (`mando_coche`, 0x49BD). STOP pone la pausa,
solo en partida (`tecla_stop`, 0x40E0). En el título, ESPACIO o un botón empiezan la partida (`titulo`, 0x4384).

## Una partida

Hay que coger las diez banderas del laberinto antes de que se acabe la gasolina, sin chocar con los coches rojos
ni con las rocas. El laberinto es mucho más grande que la pantalla: se ve una ventana de 23 x 24 caracteres
alrededor del coche, y a la derecha un radar con todo el mapa.

![Una partida, jugada en nuestro emulador](../imagenes/partida.gif)

La GIF es una partida de verdad: el cartucho corre en nuestro Z80 y la juega `tools/guion.py`, que lee de la RAM
lo mismo que lee el juego (la casilla del coche en 0xE0A3/0xE0A4, las banderas de 0xE100, los coches rojos de
0xE300) y, con el laberinto de la ROM, busca el camino más corto a la bandera más cercana sin acercarse a menos
de dos casillas de un coche rojo. Son los primeros 1.500 cuadros de la ronda 1: cuatro banderas y ningún choque.

## Los coches rojos

Salen 2 en la ronda 1 y hasta 7 más adelante (`ronda_datos`, 0x71AF). Los cinco primeros empiezan debajo del
coche, en la fila 52, y los dos últimos arriba del todo (0x4C5A); todos esperan 112 pasos antes de moverse, y
durante ese tiempo tampoco pueden chocar (`coches_empiezan`, 0x4C39).

Cada coche rojo decide en el centro de una casilla, una vez de cada dos (`coche_rojo`, 0x57A9): mira hacia
dónde está el jugador y, si está más lejos en filas que en columnas, prueba primero arriba o abajo y luego de
lado; si no, al revés. Nunca da media vuelta por su cuenta: si no puede ir hacia el jugador sigue recto, y si no
puede, gira a la derecha, a la izquierda y solo al final da la vuelta (`rumbo_o_giro`, 0x585E).

Cuando dos coches rojos se tocan, los dos dan media vuelta y se quedan quietos 120 pasos (`rojo_choca_rojo`,
0x5B09). Lo mismo si uno topa con una roca (`rojo_roca`, 0x5B84).

## El humo

Cada pulsación suelta tres nubes, una en cada casilla por la que pasa el coche, y cuesta 3 de gasolina
(`mando_coche`, 0x49BD; `humo`, 0x5C06). Un coche rojo que entra en una nube la deshace y se pone a dar vueltas
120 pasos, y luego sale en sentido contrario (`rojo_pinta`, 0x5A3C; `rojo_gira`, 0x5A1B). En las rondas de
desafío no hay humo.

## Las banderas

Las diez banderas caen en casillas al azar cada ronda: sin pared, lejos de las rocas y entre sí, y nunca en la
zona de salida (`pon_banderas`, 0x53D2). La primera que se coge vale 100, la segunda 200... la décima 1.000
(0x6803). Dos son especiales:

- la **S** dobla el valor de las que se cojan después (`coge_bandera`, 0x5596);
- la **L** cuenta en puntos la gasolina que queda, como al final de la ronda, y luego devuelve la gasolina
  como estaba (`bandera_l`, 0x4641).

Tras un choque, la cuenta vuelve a empezar: la siguiente bandera vale otra vez 100, y la S se pierde (`vuelta`,
0x4405).

## La gasolina

El depósito lleno son 60 unidades de 10 décimas (`vuelta`, 0x4405). Se gasta una décima cada pocos pasos, más
deprisa en las rondas altas (`gasolina`, 0x7125); por debajo de 10 el indicador se pone rojo y suena la alarma,
y a 0 el coche va despacio y los rojos le alcanzan (`avanza_rojo`, 0x588A). Al acabar la ronda, la gasolina que
sobra se cuenta en puntos: 10 puntos cada 4, 3, 2 o 1 décimas según la ronda (`ronda_acabada`, 0x4566).

## Las rondas

Cada ronda lleva de la tabla 0x720C sus rocas, sus coches rojos, el ritmo de la gasolina y un juego de
velocidades, con tres pares: con 6 banderas o más por coger, con 3-5 y con menos de 3
(`velocidades`, 0x71D7): en la ronda 1 los rojos empiezan a la misma velocidad que el coche (0x0300, una
casilla cada 8 pasos) y, con menos de 6 banderas, van más deprisa (0x0320); desde la ronda 2 ya empiezan así, y ronda a ronda suben hasta 0x0380, mientras el
coche sigue en 0x0300. Desde la ronda 20 se repiten los datos de las 16-19. Hay cuatro laberintos: el 1 en las
rondas 1-3, el 2 en las 4-7, el 3 en las 8-11 y el 4 en las 12-15, y vuelta a empezar.

Las rondas 3, 7, 11... son **de desafío**: los coches rojos no se mueven, el coche va más deprisa (0x0400), no
hay humo y un choque acaba la ronda
(`ronda`, 0x43DD; `choque`, 0x4502). Antes sale una pantalla con el número de desafío y cuántos coches y rocas
hay (`desafio_texto`, 0x46EA).

## Puntos y vidas

Se empieza con 2 coches de reserva y el récord en 20.000 (`partida`, 0x439D; `guion`, 0x4373). Hay un coche más
a los 20.000 puntos y otro a los 80.000 (`vida_extra`, 0x682D). Al chocar sale el cartel BANG y, si quedan
coches, se repite la ronda con las banderas que faltaban (`choque`, 0x4502).
