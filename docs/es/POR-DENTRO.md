# Por dentro

## Rehacer la ROM

La imagen del cartucho no se distribuye. Con la tuya en la raíz como `rallyx.rom` (16.384 bytes, sha1
`fc7212c6813574224114c3bb5bfa99206c0816a5`):

    make comprueba    # el sha256 del volcado
    make              # trazado, listado, reensamblado byte a byte y comprobaciones
    make test         # los tests
    make imagenes     # las imágenes de la web (necesita PIL)
    make gif          # la partida de la portada (necesita PIL)
    make musica       # los MP3 (necesita lameenc)
    make web          # las páginas, con Jekyll

`make verify` reensambla `src/rallyx.asm` con pasmo y lo compara con la ROM: tiene que salir igual byte a byte.
`make sanity` comprueba lo que el reensamblado no ve: que ningún byte declarado como datos se esté leyendo
como código, que ningún punto de entrada caiga en una zona de datos y que no quede ni un byte sin asignar.

## Las cifras

| | |
|---|---|
| bytes de código | 7.362 |
| bytes de datos, con nombre | 9.022 |
| bytes sin identificar | 0 |
| instrucciones | 3.924 |
| instrucciones comentadas | 1.818 (46,3 %) |
| rutinas y etiquetas | 362 (ninguna por debajo del 10 % comentado) |

Las da `make sanity` y `make densidad`, y `tests/test_web.py` comprueba que la portada y esta página dicen lo
mismo que el listado. Más de la mitad del cartucho son datos: los gráficos, los cuatro laberintos (1 KB en
0x7C00), la música y 2.280 bytes de relleno.

## El cartucho

16 KB en 0x4000-0x7FFF, sin megarom. La cabecera AB apunta a `arranque` (0x4024): pila en 0xF380, el VDP y los
gráficos (`inicia_vdp`, 0x4D0E), la interrupción en H.KEYI, la RAM de 0xE000 a cero, el guion en 0x4373 y la
pantalla del título. No vuelve a la BIOS.

La pantalla es SCREEN 1 (0x4DA7) con dos páginas: nombres en 0x0400 y 0x1400, patrones en 0x0800 y 0x1800. La
tabla de colores (0x0780) y los sprites (tabla en 0x0700, formas en 0x3000) son comunes.

## Un guion que cede el cuadro

La interrupción del VDP (`interrupcion`, 0x405B) no vuelve: pone la pila otra vez en 0xF380, mira STOP
(`tecla_stop`, 0x40E0) y reparte los cuadros de dos en dos. En los pares avanza el azar (`azar`, 0x54EF); en los
impares cambia a la página que se acaba de escribir (R2 y R4), sube la lista de sprites de 0xE000 y salta al
guion por la dirección guardada en 0xE085. En los dos, el sonido (`sonido`, 0x68DC).

El guion (`guion`, 0x4373) es todo el juego escrito como un programa seguido: título, partida, ronda, pasos,
choque, GAME OVER. Cuando ha hecho un paso llama a `cede` (0x40B8), que guarda dónde se quedó en 0xE085, cierra
la lista de sprites con 0xD0 y espera a la interrupción siguiente. La partida va a 30 pasos por segundo.

Mientras el VDP enseña una página, el paso escribe en la otra el mapa (`desliza`, 0x4E0C), el radar
(`radar`, 0x52EA) y el marcador, y al cederse se cambian: nunca se ve una pantalla a medio pintar.

## La RAM

| dirección | qué hay |
|---|---|
| 0xE000 | la lista de sprites del paso |
| 0xE080 | el estado: ronda (0xE0B0), vidas (0xE0B5), gasolina (0xE0B9), banderas cogidas (0xE0AC), la S (0xE0AD), la L (0xE0BB), choque (0xE0C9), ronda acabada (0xE0AF)... |
| 0xE100 | las 10 banderas, 16 bytes cada una |
| 0xE200 | las rocas |
| 0xE300 | los 7 coches rojos, 16 bytes cada uno |
| 0xE400 | las 9 nubes de humo |
| 0xE500 | el sonido: los registros del PSG del cuadro y, desde 0xE510, las piezas pedidas |
| 0xE600 | el mapa de formas, 32 x 57 casillas |
| 0xEE00 | el radar, en dos capas |
| 0xEF00 | la ventana de casillas alrededor del coche |

Al encender, `inicia_vdp` usa 0xE000-0xE7FF como búfer para preparar los gráficos antes de mandarlos a la VRAM,
y luego `arranque` pone a cero 0xE000-0xE6FF.

## Las herramientas

- `tools/z80trace.py` traza el flujo desde los puntos de entrada de `src/rallyx.entries`; `tools/mkasm.py`
  escribe el listado con las notas de `src/rallyx.notes`.
- `tools/cartucho_run.py` ejecuta el cartucho en un Z80 escrito en Python, con el VDP de `tools/vdp.py`.
- `tools/formatos.py` lee de la ROM, sin ejecutarla, los laberintos, las formas, las rondas, los gráficos, los
  textos y las músicas; `tests/test_formatos.py` lo compara con el cartucho en marcha.
- `tools/guion.py` juega la GIF con las reglas del listado; `tools/imagenes.py` y `tools/sonidos.py` hacen las
  imágenes y los MP3.
