# Secretos y fallos

Lo que el código hace distinto de lo que parece, y lo que está en la ROM y la partida no usa. Cada cosa con su
dirección; las que se pueden comprobar sobre el listado están en `tests/test_listado.py`.

## Un cero en el sitio equivocado

Cuando no suena ningún efecto, `efecto_fin` (0x6A20) deja la envolvente del canal C en 0x6D4F y luego escribe
un 0 que debía ir a 0xE542 (el efecto sonando) en 0xE547, el byte bajo de esa envolvente. El puntero queda en
0x6D00, dentro de la envolvente del canal B, y el primer cuadro de cada efecto toma el volumen de allí: 11 en
vez de 12. Y 0xE542 se queda a 1 para siempre, sin otra consecuencia. Apenas se oye, pero se ve en lo que se escribe
en el PSG.

## La música de la ronda lee dos cuadros de otra

La entrada de la música de la ronda tiene dos canales: el A dura 771 cuadros y acaba en 0xFF; el B dura 769 y no
tiene 0xFF (0x6F8A). Solo el canal A mira el final (`musica_ronda`, 0x6C75), así que en los dos cuadros que
faltan el B lee lo que viene detrás: el primer par de 0x701C, la nota 0x5A de la melodía de la salida.

## Un choque borra la racha

Las banderas valen más según se cogen: 100, 200, 300... y el doble tras la S. Tras un choque, `vuelta` (0x4405)
pone a 0 la cuenta de banderas cogidas (0xE0AC, en 0x441E) y quita la S (0xE0AD, en 0x4415): las banderas
cogidas siguen cogidas, pero la siguiente vuelve a valer 100 y sin doblar.

## El título carga código como gráficos

`pantalla_titulo` (0x655A) copia 0x400 bytes desde 0x629A a los patrones 0x80-0xFF, pero los gráficos del
título acaban en 0x655A, a los 0x2C0. Los patrones 0xD8-0xFF del título son el principio de la propia rutina.
El logotipo solo usa hasta el 0xD7, así que no se ven.

## Dos sprites de sobra

`inicia_vdp` (0x4D0E) copia 0x100 bytes desde 0x5D5A para los sprites 0x30-0x4F, pero allí solo hay seis
dibujos (bandera, L, S, roca, nube y BANG, hasta 0x5E1A). Los 0x40 bytes de más son los dos primeros carteles de
puntos, 100 y 100 x 2, que quedan también como sprites 0x48 y 0x4C. El código no pone nunca esos números: los
coches usan 0x00-0x2C, los objetos 0x30-0x44, los puntos 0x80-0xCC y GAME OVER 0xD0 y 0xD4.

## Los dos rojos de arriba salen de lado

En la tabla de salida (0x4C5A), los dos coches rojos de arriba llevan rumbo abajo, pero el dibujo 0x24, que es
el coche de lado; el de abajo es el 0x18. El dibujo se va acercando a su rumbo en `rojo_pinta` (0x5A3C).

## Rondas sin fin

Hay datos para 19 rondas (0x720C, 4 bytes cada una). Desde la 20, `ronda_datos` (0x71AF) usa los de la 16 a la
19 una y otra vez; el laberinto, en cambio, sale de la ronda misma, (ronda / 4) & 3 (`es_pared`, 0x4B86), y
sigue cambiando cada cuatro. La ronda es un byte: tras la 255, `ronda` (0x43DD) pone
la 240.

## Las rondas de desafío

Las rondas 3, 7, 11, 15 y 19 (y desde ahí cada cuatro) son de desafío: los coches rojos tienen velocidad 0
(`velocidades`, 0x71D7) y no se mueven, el coche del jugador va a 0x0400, no hay humo (`mando_coche`, 0x49BD) y
un choque, en vez de repetir la ronda, pasa a la siguiente con una vida menos (`choque`, 0x4502).

## Espacio libre

De 0x7318 a 0x7C00, 2.280 bytes de 0xFF: el programa acaba antes y los laberintos tienen que empezar en 0x7C00.
