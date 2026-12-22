# Rally-X - desensamblado comentado

*(Also [in English](README.md).)*

El desensamblado comentado de **Rally-X** (Namcot, 1984) para MSX: un cartucho de 16 KB.

- **100 %** del binario explicado: 7.362 bytes de código y 9.022 de datos con nombre; ni un byte sin asignar.
- **46,3 %** de las instrucciones comentadas, 362 rutinas y etiquetas.
- El listado se reensambla en el volcado **byte a byte** (`make verify`).
- Todas las imágenes y sonidos salen de leer la ROM o de ejecutarla en un Z80 escrito en Python (`make imagenes`, `make gif`, `make musica`); los cuatro laberintos, los gráficos y los textos leídos de la ROM se cotejan con el cartucho en marcha.
- El juego es un guion que cede el cuadro a la interrupción, en dos páginas de VRAM, con el laberinto deslizado píxel a píxel reescribiendo 16 patrones; un cero escrito un byte más allá en el motor de sonido, una música que lee dos cuadros de otra y un título que carga su propio código como gráficos están en [SECRETOS Y FALLOS](docs/es/SECRETOS-Y-FALLOS.md).

La web: <https://antxiko.github.io/RallyX-disassembly/es/>
(en inglés: <https://antxiko.github.io/RallyX-disassembly/>).

## Rehacerlo

La imagen de la ROM no se distribuye. Pon la tuya en la raíz como `rallyx.rom` (sha1 `fc7212c6...`) y ejecuta `make`. Los detalles están en [POR DENTRO](docs/es/POR-DENTRO.md).

## Legal

El juego es de Namco (Bandai Namco) y de quien tenga sus derechos. La licencia de `LICENSE` cubre solo las herramientas, comentarios, análisis y documentación de aquí. Ver [AVISO-LEGAL.md](AVISO-LEGAL.md).
