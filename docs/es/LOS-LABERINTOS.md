# Los laberintos

El cartucho trae cuatro laberintos, que salen de los bits 2-3 de la ronda (`es_pared`, 0x4B86): el 1 en las rondas
1-3, el 2 en las 4-7, el 3 en las 8-11, el 4 en las 12-15, y vuelta a empezar. Cada uno acaba con su ronda de
desafío (la 3, la 7, la 11, la 15). Aquí están enteros, dibujados
desde la ROM con `tools/imagenes.py`: cada casilla con sus 3 x 3 caracteres y los colores de su juego, el coche
azul en la casilla de salida (15, 50) y una roca en cada una de las 16 casillas donde pueden caer las rocas.
Pincha en cada uno para verlo a tamaño real (768 x 1.344 píxeles).

[![Laberinto 1](../imagenes/laberinto1.png)](../imagenes/laberinto1_1x1.png)
[![Laberinto 2](../imagenes/laberinto2.png)](../imagenes/laberinto2_1x1.png)
[![Laberinto 3](../imagenes/laberinto3.png)](../imagenes/laberinto3_1x1.png)
[![Laberinto 4](../imagenes/laberinto4.png)](../imagenes/laberinto4_1x1.png)

`tests/test_formatos.py` comprueba que la pantalla que dibuja el cartucho al empezar la ronda 1 es, píxel a
píxel, un recorte de este mapa.

## Un bit por casilla

Cada laberinto ocupa 0x100 bytes desde 0x7C00: 56 filas de 4 bytes, un bit por casilla (32 columnas; el bit 7
del primer byte es la columna 0), a 1 si es pared (`es_pared`, 0x4B86). Lo que está fuera de las 32 x 56
casillas cuenta como pared. Los 0x20 bytes que sobran al final (desde 0xE0) son las 16 casillas, columna y
fila, donde pueden caer las rocas (`pon_rocas`, 0x5623); algunas están repetidas, y la rutina vuelve a tirar
cuando le sale una ya usada.

## Dieciséis formas

Las paredes no se guardan dibujadas. Al empezar la ronda, `monta_mapa` (0x4BD1) mira para cada casilla cuatro
bits -ella, la de arriba, la de arriba a la derecha y la de la derecha (`vecinas`, 0x4BB7)- y apunta cuál de las
16 formas de 0x4AF6 le toca, cada una 3 x 3 caracteres. Así un laberinto de 224 bytes se convierte en un mapa de
96 x 171 caracteres, que se va pintando por trozos en una ventana de RAM de 30 x 30 caracteres en 0xEF00
(`pinta_casilla`, 0x4A95).

## El desplazamiento fino

La pantalla de SCREEN 1 solo se puede mover de 8 en 8 píxeles, pero el coche avanza de 1 en 1. El truco está en
que el laberinto se pinta solo con 16 caracteres, 0x80-0x8F, y lo que se mueve son sus patrones: en cada paso
`desliza` (0x4E0C) copia en la VRAM los 16 patrones que tocan para el píxel en que está el coche en X (8 juegos
de 0x80 bytes desde 0x4EEB) y, para el de Y, empieza a copiar unos bytes antes. Solo cuando el coche pasa de un
grupo de 8 píxeles a otro se vuelve a copiar la ventana entera a la pantalla (`vuelca_ventana`, 0x4EA0).

Para que no se vea el cambio a medias hay dos pantallas completas en la VRAM: nombres en 0x0400 y 0x1400,
patrones en 0x0800 y 0x1800. Se escribe en la que no se ve y la interrupción cambia R2 y R4 para mostrarla
(`interrupcion`, 0x405B).

## El radar

A la derecha, 14 filas de 8 caracteres hacen de radar (`radar`, 0x52EA). Cada caracter es un cuadro de 4 x 4
casillas, y su patrón dice en cuál de las 16 está el punto: las banderas usan los caracteres 0xA0-0xAF, el
jugador 0xB0 o 0xC0 (parpadea) y los coches rojos 0xD0-0xDF; son los mismos 16 patrones repetidos cuatro veces
con otro color (`prepara_ronda_vram`, 0x4117). Cuando dos cosas caen en el mismo cuadro se turnan, una en los
pasos pares y otra en los impares (`punto_coche_par`, 0x535A). La S parpadea en el radar: es la última
bandera que se pone (`pon_banderas`, 0x53D2), y su sitio queda en 0xE0A5.
