# Los dibujos

[![Los sprites](../imagenes/sprites.png)](../imagenes/sprites_1x1.png)

Los sprites de 16 x 16 con el color que les pone el código, dibujados desde la ROM con `tools/imagenes.py`
(`formatos.vram_arranque`, cotejado byte a byte con la VRAM que deja `inicia_vdp`, 0x4D0E):

- arriba, los 12 dibujos del coche, en el azul del jugador (color 5; `coche`, 0x4799);
- los coches rojos, que son los mismos dibujos en color 6, con los dos con que salen (0x4C5A): hacia arriba y de
  lado (los dos de arriba llevan rumbo abajo pero el dibujo 0x24); la bandera (color 2), la L y la S (color 8;
  `banderas_a_pantalla`, 0x548D), la roca (color 6; `rocas_a_pantalla`, 0x566D), la nube de humo (color 15;
  `nubes`, 0x5C87) y el cartel BANG del choque (color 8; `choque`, 0x4502);
- los carteles de puntos de las banderas, de 100 a 1.000 y doblados (`coge_bandera`, 0x5596), que salen en
  color 1, negro;
- y GAME OVER, en dos sprites (0x455D).

## El coche, girado al encender

En la ROM solo hay 3 dibujos del coche (0x5CFA): hacia arriba y dos inclinados. Los otros 9 los fabrica
`gira_sprites` (0x4DCF) al encender: coge cada dibujo, traspone sus cuatro cuartos de 8 x 8 (`traspone`, 0x4DFA)
y los cambia de sitio, que es girarlo un cuarto de vuelta; y lo vuelve a hacer con el resultado. Así salen los 12
rumbos, de 30 en 30 grados. El coche no salta de un rumbo a otro: cada dos pasos se acerca un dibujo hacia el
rumbo que lleva, por el lado más corto (`coche`, 0x4799).

## Los caracteres

[![Los caracteres de la partida](../imagenes/caracteres.png)](../imagenes/caracteres_1x1.png)
[![Los caracteres del título](../imagenes/caracteres_titulo.png)](../imagenes/caracteres_titulo_1x1.png)

A la izquierda, los 256 caracteres de la partida (ronda 1) con sus colores; a la derecha, los del título. Los
0x00-0x1F (0x60DA) son las cifras, unas letras sueltas y el rótulo de Namcot. Las
letras son un solo juego de 32 (0x619A) copiado tres veces, en 0x20, 0x40 y 0x60, para tener tres colores
(`inicia_vdp`, 0x4D0E). En la partida, 0x80-0x8F son la carretera (se reescriben en cada paso), 0xA0-0xDF el
radar y 0xE0-0xFF el indicador de gasolina, la palabra FUEL y los coches de reserva.

El título carga sus patrones 0x80-0xFF copiando 0x400 bytes desde 0x629A, pero los gráficos acaban en 0x655A:
los caracteres 0xD8-0xFF del título son el código de `pantalla_titulo`. El logotipo no los usa.
