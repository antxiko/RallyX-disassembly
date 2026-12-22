#!/usr/bin/env python3
"""Las imagenes de la web, leidas de la ROM con tools/formatos.py (cotejado con el cartucho en
tests/test_formatos.py) y pintadas con la paleta de tools/vdp.py.

    titulo.png           la pantalla del titulo: formatos.vram_titulo() con los marcadores a cero (x2; _1x1)
    laberintoN.png       los 4 laberintos (N = 1-4; el de las rondas 1-4, 5-8...), 32 x 56 casillas de 3x3
                         caracteres (formatos.caracteres_mapa), con los patrones de la carretera de la salida
                         (formatos.patrones_carretera) y los colores de su juego; encima, el coche en su casilla de
                         salida (15, 50) y una roca en cada una de las 16 casillas posibles (x1; reducida a 1/3)
    sprites.png          los sprites con el color que les pone el codigo (x3; _1x1)
    caracteres.png       la tabla de patrones de la ronda 1 con sus colores (formatos.vram_ronda) (x2; _1x1)
    caracteres_titulo.png  la del titulo (formatos.vram_titulo) (x2; _1x1)

Uso: imagenes.py <carpeta>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402
import vdp  # noqa: E402


def lienzo(w, h, fondo=1):
    from PIL import Image
    im = Image.new("RGB", (w, h), vdp.PALETA[fondo])
    return im


def guarda_doble(im1, sal, nombre, escala):
    from PIL import Image
    im1.save(os.path.join(sal, nombre + "_1x1.png"))
    im1.resize((im1.width * escala, im1.height * escala), Image.NEAREST).save(os.path.join(sal, nombre + ".png"))


def caracter(px, pat8, color, x0, y0):
    """Un caracter de SCREEN 1: tinta en los 4 bits altos del color, fondo en los bajos (0 = el del borde, negro)."""
    tinta, fondo = color >> 4, color & 15
    for f in range(8):
        b = pat8[f]
        for k in range(8):
            c = tinta if b & (0x80 >> k) else fondo
            px[x0 + k, y0 + f] = vdp.PALETA[c or 1]


def dibujo16(px, spr32, color, x, y):
    """Un sprite de 16x16 (32 bytes: arriba izquierda, abajo izquierda, arriba derecha, abajo derecha)."""
    for c in range(2):
        for f in range(16):
            b = spr32[16 * c + f]
            for k in range(8):
                if b & (0x80 >> k):
                    px[x + 8 * c + k, y + f] = vdp.PALETA[color]


def titulo(sal):
    v = F.vram_titulo()
    for d in (0x0423, 0x0430):                    # 0x67AA con los puntos y el record a cero: "      00"
        v[d:d + 8] = bytes([0x40] * 6 + [0, 0])
    v[0x0430:0x0438] = bytes([0x40, 0x40, 0x40, 2, 0, 0, 0, 0])     # el record de 0x4373: 20000
    regs = list(F.Rom().m(0x4DA7, 8))
    regs[1] = 0xE2
    im = vdp.imagen(bytes(v), bytes(regs), escala=1)
    guarda_doble(im.convert("RGB"), sal, "titulo", 2)


def mapa_indices(n, rom=None):
    """El laberinto n en colores de la paleta (filas de pixeles), sin sprites: casilla (c, f) en (24c, 24f)."""
    rom = rom or F.Rom()
    pat = F.patrones_carretera(*F.fase(-12, -12), rom=rom)
    colores = rom.m(0x4333 + 0x10 * n, 2)          # los de 0x80-0x87 y 0x88-0x8F
    ch = F.caracteres_mapa(n, rom)
    filas, cols = F.FILAS * 3, F.COLUMNAS * 3
    out = [[0] * (cols * 8) for _ in range(filas * 8)]
    for f in range(filas):
        for c in range(cols):
            x = ch[f][c + 3]                       # la columna -1 va delante
            co = colores[(x - 0x80) >> 3]
            for r in range(8):
                b = pat[8 * (x - 0x80) + r]
                for k in range(8):
                    out[8 * f + r][8 * c + k] = co >> 4 if b & (0x80 >> k) else co & 15
    return out


def sprite_en_mapa(col, fila):
    """Donde cae en el mapa entero el sprite de la casilla (col, fila): X = (col - 15) * 24 + 0x58 e
    Y = (fila - 50) * 24 + 0x6F - 0x18 (0x548D, 0x555A) sobre la pantalla de la salida, que empieza en el pixel
    (24 * 11 + 8, 24 * 46 + 16) del mapa (ventana desde la casilla (11, 46), 0x4C24, corrida 1 columna y 2 filas
    de caracteres, 0x4E4D); el VDP pinta el sprite una linea mas abajo de su Y."""
    return 24 * col, 24 * fila + 8


def laberinto(n, sal):
    from PIL import Image
    rom = F.Rom()
    idx = mapa_indices(n, rom)
    im = lienzo(len(idx[0]), len(idx))
    px = im.load()
    for y, fila in enumerate(idx):
        for x, c in enumerate(fila):
            px[x, y] = vdp.PALETA[c or 1]
    v = F.vram_arranque(rom)
    for col, fila in set(F.sitios_rocas(n, rom)):
        dibujo16(px, v[0x3000 + 8 * 0x3C:0x3000 + 8 * 0x3C + 32], 6, *sprite_en_mapa(col, fila))
    dibujo16(px, v[0x3000:0x3020], 5, *sprite_en_mapa(15, 50))
    im.save(os.path.join(sal, "laberinto%d_1x1.png" % (n + 1)))
    im.resize((im.width // 3, im.height // 3), Image.LANCZOS).save(os.path.join(sal, "laberinto%d.png" % (n + 1)))


# (dibujo, color, que) con el color que les pone el codigo
SPRITES = [(4 * k, 5, "coche %d" % k) for k in range(12)] + \
          [(0, 6, "rojo"), (0x24, 6, "rojo de lado"), (0x30, 2, "bandera"), (0x34, 8, "L"), (0x38, 8, "S"),
           (0x3C, 6, "roca"), (0x40, 15, "nube"), (0x44, 8, "BANG")] + \
          [(0x80 + 8 * k + d, 1, "puntos") for k in range(10) for d in (0, 4)] + \
          [(0xD0, 15, "GAME"), (0xD4, 15, "OVER")]


def sprites(sal):
    v = F.vram_arranque()
    por_fila = 12
    filas = (len(SPRITES) + por_fila - 1) // por_fila
    im = lienzo(por_fila * 20 + 4, filas * 20 + 4, fondo=14)
    px = im.load()
    for i, (d, c, _) in enumerate(SPRITES):
        dibujo16(px, v[0x3000 + 8 * d:0x3000 + 8 * d + 32], c, 4 + 20 * (i % por_fila), 4 + 20 * (i // por_fila))
    guarda_doble(im, sal, "sprites", 3)


def tabla(v, sal, nombre):
    im = lienzo(16 * 9 + 1, 16 * 9 + 1, fondo=14)
    px = im.load()
    for c in range(256):
        caracter(px, v[0x0800 + 8 * c:0x0800 + 8 * c + 8], v[0x0780 + (c >> 3)], 1 + 9 * (c % 16), 1 + 9 * (c // 16))
    guarda_doble(im, sal, nombre, 2)


def main(sal):
    os.makedirs(sal, exist_ok=True)
    titulo(sal)
    for n in range(4):
        laberinto(n, sal)
    sprites(sal)
    tabla(F.vram_ronda(1), sal, "caracteres")
    tabla(F.vram_titulo(), sal, "caracteres_titulo")




def partida_gif(sal, cuadros=1500):
    """partida.gif: la ronda 1 desde que suena su musica (0xE510), jugada por tools/guion.py, un paso
    (dos cuadros) por imagen."""
    from cartucho_run import Cartucho, pulsa
    import guion
    g = Cartucho()
    g.arranca()
    guion_en = lambda: g.mem[0xE085] | g.mem[0xE086] << 8          # noqa: E731  por donde va el guion (0x40B8)
    while guion_en() != 0x4394:                    # el titulo esperando un boton (0x4391); 0xE080 no vale para
        g.un_cuadro()                              # esto: 0x4D0E usa 0xE000-0xE7FF de bufer y lo deja sucio
    while guion_en() == 0x4394:
        pulsa(g, ["espacio"] if g.cuadro % 8 < 4 else [])
        g.un_cuadro()
    pulsa(g, [])
    while not g.mem[0xE510]:                       # la musica de la salida y la ronda preparada
        g.un_cuadro()
    lab = F.laberinto((g.mem[0xE0B0] >> 2) & 3)
    gif = vdp.Gif()
    choques = 0
    for c in range(cuadros):
        pulsa(g, guion.teclas(g, lab))
        antes = g.mem[0xE0C9]
        g.un_cuadro()
        choques += g.mem[0xE0C9] and not antes
        if c % 2:
            gif.pon(vdp.imagen(bytes(g.vdp.vram), bytes(g.vdp.regs), escala=1), 2)
        if g.mem[0xE0AF]:
            break
    gif.guarda(os.path.join(sal, "partida.gif"))
    print("partida.gif", c + 1, "cuadros, banderas", g.mem[0xE0AC], "choques", choques, "vidas", g.mem[0xE0B5])


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[2] == "gif":
        partida_gif(sys.argv[1])
    else:
        main(sys.argv[1] if len(sys.argv) > 1 else "docs/imagenes")
