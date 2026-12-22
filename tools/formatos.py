#!/usr/bin/env python3
"""Los datos del cartucho leidos de la ROM sin ejecutarla, tal como los usa el codigo.

    laberinto(n)      el laberinto n (0-3) de 0x7C00: 56 filas x 32 casillas, True = pared (0x4B86)
    sitios_rocas(n)   las 16 casillas (columna, fila) donde pueden caer las rocas (0x5623)
    formas()          las 16 formas de casilla de 0x4AF6, 3x3 caracteres cada una
    mapa_formas(n)    el mapa de formas que monta 0x4BD1 en 0xE600 (forma de cada casilla, 0-15)
    rondas()          las rondas 1-19 de 0x720C: rocas, coches rojos, ritmo de la gasolina, velocidades
    velocidades(j)    los tres pares (rojos, jugador) del juego j de 0x7258 (0x71D7)
    coches_salida()   los 7 coches rojos de 0x4C5A
    pistas()          las melodias: pares (nota, cuadros) hasta 0xFF, con el corte del canal que manda
    textos()          los textos de la ROM, con lo que significa cada caracter
"""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class Rom:
    def __init__(self, ruta=None):
        if ruta is None:
            ruta = os.path.join(RAIZ, "rallyx.rom")
            if not os.path.exists(ruta):
                ruta = os.path.join(RAIZ, "work", "rallyx.bin")
        self.b = open(ruta, "rb").read()

    def m(self, a, n=1):
        return self.b[a - 0x4000:a - 0x4000 + n]

    def u8(self, a):
        return self.b[a - 0x4000]

    def w(self, a):
        return self.b[a - 0x4000] | self.b[a - 0x3FFF] << 8


FILAS, COLUMNAS = 56, 32


def laberinto(n, rom=None):
    """0x4B86: 4 bytes por fila, el bit 7 del primero es la columna 0; a 1, pared."""
    rom = rom or Rom()
    base = 0x7C00 + 0x100 * n
    return [[bool(rom.u8(base + 4 * f + c // 8) & (0x80 >> (c & 7))) for c in range(COLUMNAS)]
            for f in range(FILAS)]


def es_pared(lab, col, fila):
    """Como 0x4B86: fuera del laberinto (columna 32 o mas, fila 56 o mas, o -1) cuenta como pared."""
    if not (0 <= col < COLUMNAS and 0 <= fila < FILAS):
        return True
    return lab[fila][col]


def sitios_rocas(n, rom=None):
    rom = rom or Rom()
    base = 0x7C00 + 0x100 * n + 0xE0
    return [(rom.u8(base + 2 * k), rom.u8(base + 2 * k + 1)) for k in range(16)]


def formas(rom=None):
    """La forma k (0-15) son los 9 caracteres de 0x4AF6 + 9 * k, en 3 filas de 3."""
    rom = rom or Rom()
    return [[list(rom.m(0x4AF6 + 9 * k + 3 * f, 3)) for f in range(3)] for k in range(16)]


def vecinas(lab, col, fila):
    """0x4BB7: los bits de la casilla, la de arriba, la de arriba a la derecha y la de la derecha."""
    c = 0
    for dc, df in ((0, 0), (0, -1), (1, -1), (1, 0)):
        c = c << 1 | es_pared(lab, col + dc, fila + df)
    return c


def mapa_formas(n, rom=None):
    """0x4BD1: 57 filas (la 56 ya es "fuera") de 32 columnas, mas la columna -1 de 0xED20."""
    lab = laberinto(n, rom)
    return [[vecinas(lab, c, f) for c in range(-1, COLUMNAS)] for f in range(FILAS + 1)]


def caracteres_mapa(n, rom=None):
    """El laberinto entero como lo pinta 0x4A95: cada casilla, 3x3 caracteres de su forma.
    Filas 0-56 y columnas -1..31 (la -1, la de 0xED20)."""
    rom = rom or Rom()
    fs = formas(rom)
    mf = mapa_formas(n, rom)
    out = []
    for fila in mf:
        for k in range(3):
            out.append([x for forma in fila for x in fs[forma][k]])
    return out


def rondas(rom=None):
    """(rocas, coches rojos, ritmo de la gasolina, juego de velocidades) de las rondas 1 a 19."""
    rom = rom or Rom()
    out = []
    for r in range(19):
        a, b, c, d = rom.m(0x720C + 4 * r, 4)
        out.append((a, b >> 4, c, d))
    return out


def ronda_indice(ronda):
    """0x71AF: desde la 20, las 16-19 una y otra vez (la 20 es como la 16, la 23 como la 19)."""
    if ronda >= 0x14:
        ronda = (ronda & 3) + 0x10
    return ronda - 1


def es_desafio(ronda):
    return ronda & 3 == 3


def velocidades(j, rom=None):
    """Los tres pares (rojos, jugador) del juego j (desplazamiento en 0x7258): 6 o mas banderas, 3-5, menos de 3."""
    rom = rom or Rom()
    return [(rom.w(0x7258 + j + 4 * k), rom.w(0x7258 + j + 4 * k + 2)) for k in range(3)]


def coches_salida(rom=None):
    """Los 7 coches de 0x4C5A: (columna, fila, rumbo, dibujo, color)."""
    rom = rom or Rom()
    out = []
    for k in range(7):
        b = rom.m(0x4C5A + 16 * k, 16)
        out.append((b[5], b[8], b[15], b[13], b[14]))
    return out


def periodo(rom, nota):
    return rom.w(0x7093 + nota)


def pista(rom, a, tope=None):
    """Pares (nota, cuadros) desde a hasta el 0xFF, o hasta sumar `tope` cuadros si el canal que manda
    se acaba antes (el ultimo se recorta)."""
    out, t = [], 0
    while rom.u8(a) != 0xFF:
        n, d = rom.u8(a), rom.u8(a + 1)
        if tope is not None and t + d >= tope:
            out.append((n, tope - t))
            return out
        out.append((n, d))
        t += d
        a += 2
    if tope is not None and t < tope:
        raise ValueError("el canal se acaba antes que el que manda")
    return out


def duracion(p):
    return sum(d for _, d in p)


# (nombre, [canal que manda, otros...]) de las musicas a varios canales; el que manda es el primero
MUSICAS = [("entrada", [0x6F05, 0x6F8A]), ("estribillo", [0x6DCF, 0x6E10]),
           ("entrada_desafio", [0x6DCF, 0x6E40]), ("salida", [0x706E, 0x704E, 0x701C]),
           ("fin_de_ronda", [0x6EAC, 0x6EAA, 0x6EA8]), ("antes_del_desafio", [0x6ED0]),
           ("cuenta_gasolina", [0x6EBF])]


def pistas(rom=None):
    """{nombre: [pares de cada canal]}, cada canal recortado donde se acaba el que manda."""
    rom = rom or Rom()
    out = {}
    for nombre, canales in MUSICAS:
        manda = pista(rom, canales[0])
        t = duracion(manda)
        out[nombre] = [manda] + [_pista_hasta(rom, a, t) for a in canales[1:]]
    return out


def _pista_hasta(rom, a, t):
    """Un canal que no manda: el motor no mira su 0xFF (0x6B9F, 0x6CDF) y sigue los bytes como pares hasta
    que se acaba el que manda (t cuadros). Asi el fin de ronda sale en eco y la entrada lee 2 cuadros de 0x701C."""
    out, s = [], 0
    while s < t:
        n, d = rom.u8(a), rom.u8(a + 1)
        d = min(d, t - s)
        out.append((n, d))
        s += d
        a += 2
    return out


def traspone(b8):
    """0x4DFA: el bit 7-k de la fila r pasa al bit r de la fila k."""
    out = [0] * 8
    for x in b8:
        for k in range(8):
            out[k] = ((out[k] >> 1) | (0x80 if x & (0x80 >> k) else 0)) & 0xFF
    return bytes(out)


def gira(s):
    """0x4DCF: un sprite de 16x16 girado; sus cuartos: 0-7 -> +0x10, 8-15 -> +0, 16-23 -> +0x18, 24-31 -> +8."""
    d = bytearray(32)
    for o, dst in ((0, 0x10), (8, 0), (16, 0x18), (24, 8)):
        d[dst:dst + 8] = traspone(s[o:o + 8])
    return bytes(d)


def vram_arranque(rom=None):
    """La VRAM que deja 0x4D0E: colores, los patrones de las dos paginas y los sprites (los 3 coches de 0x5CFA
    y los 9 girados, 0x5D5A y 0x5E1A)."""
    rom = rom or Rom()
    v = bytearray(0x4000)
    v[0x0780:0x07A0] = rom.m(0x4DAF, 0x20)
    pat = rom.m(0x60DA, 0x100) + rom.m(0x619A, 0x100) * 3 + bytes(0x400)
    v[0x0800:0x1000] = pat
    v[0x1800:0x2000] = pat
    spr = bytearray(rom.m(0x5CFA, 0x60))
    for k in range(9):
        spr += gira(bytes(spr[32 * k:32 * k + 32]))
    v[0x3000:0x3180] = spr
    v[0x3180:0x3280] = rom.m(0x5D5A, 0x100)
    v[0x3400:0x36C0] = rom.m(0x5E1A, 0x2C0)
    return v


def patrones_carretera(fx, fy, rom=None):
    """0x4E0C: los 16 patrones 0x80-0x8F para el pixel fx (0-7) en X y fy (0-7) en Y: 0x80 bytes desde el
    puntero fx de 0x4ED2, fy + 1 bytes antes."""
    rom = rom or Rom()
    return rom.m(rom.w(0x4ED2 + 2 * fx) - (fy + 1), 0x80)


def fase(paso_x, paso_y):
    """Los fx, fy de 0x4E0C para los pasos finos de 0xE089/0xE08B (-12..+11)."""
    return (paso_x + 0x18) & 7, (-(paso_y + 0x18)) & 7


def vram_ronda(ronda, rom=None):
    """La VRAM que deja 0x4117 sobre la del arranque: las dos ventanas en blanco, 0x80-0x9F a cero, 0xA0-0xDF
    cuatro veces 0x42B3, 0xE0-0xFF de 0x41D3 y los colores 0x0790 del juego (ronda >> 2) & 3 de 0x4333."""
    rom = rom or Rom()
    v = vram_arranque(rom)
    for base in (0x0400, 0x1400):
        for f in range(24):
            v[base + 32 * f:base + 32 * f + 23] = bytes([0x40]) * 23
    for pat in (0x0800, 0x1800):
        v[pat + 0x400:pat + 0x500] = bytes(0x100)
        for k in range(4):
            v[pat + 0x500 + 0x80 * k:pat + 0x580 + 0x80 * k] = rom.m(0x42B3, 0x80)
        v[pat + 0x700:pat + 0x800] = rom.m(0x41D3, 0x100)
    v[0x0790:0x07A0] = rom.m(0x4333 + 0x10 * ((ronda >> 2) & 3), 0x10)
    return v


def vram_titulo(rom=None):
    """La VRAM que deja 0x655A sobre la del arranque: la pagina 0x0400 en blanco, los colores 0x0790 a 0x50,
    los patrones 0x80-0xFF de 0x629A (0x400 bytes, los ultimos son codigo), el logotipo y los textos."""
    rom = rom or Rom()
    v = vram_arranque(rom)
    v[0x0400:0x0700] = bytes([0x40]) * 0x300
    v[0x0790:0x07A0] = bytes([0x50]) * 0x10
    v[0x0C00:0x1000] = rom.m(0x629A, 0x400)
    v[0x1C00:0x2000] = rom.m(0x629A, 0x400)
    v[0x04A0:0x0580] = rom.m(0x664A, 0xE0)
    for o, d, n in ((0x65F8, 0x0406, 0x13), (0x660B, 0x05C8, 0x0E), (0x6619, 0x062B, 8), (0x6621, 0x0685, 0x16),
                    (0x6637, 0x06C6, 0x13)):
        v[d:d + n] = rom.m(o, n)
    return v


def letra(b):
    """Los caracteres de la ROM: 0x00-0x09 cifras; 0x20-0x7F, tres copias del mismo juego (0x40 + n)."""
    if b <= 0x09:
        return chr(0x30 + b)
    if 0x10 <= b <= 0x17:
        return ""                       # el logotipo "namcot"
    if 0x20 <= b <= 0x7F:
        n = b & 0x1F
        return {0x00: " ", 0x1B: "(C)", 0x1D: ".", 0x1E: " ", 0x1F: "-"}.get(n, chr(0x40 + n))
    return "[%02X]" % b


# (direccion, bytes, donde se pinta, para que)
TEXTOS = [(0x65F8, 19, "0x6598", "titulo: marcadores"), (0x660B, 14, "0x65C8", "titulo: pulsar"),
          (0x6621, 22, "0x65E0", "titulo: copyright"), (0x6637, 19, "0x65EC", "titulo: derechos"),
          (0x674C, 5, "0x6759", "marcador: puntos"), (0x6751, 8, "0x6759", "marcador: record"),
          (0x4633, 6, "0x443A", "ronda"), (0x477C, 17, "0x46EA", "ronda de desafio"),
          (0x478D, 3, "0x46EA", "numero de la ronda de desafio")]


def textos(rom=None):
    rom = rom or Rom()
    return [(a, "".join(letra(x) for x in rom.m(a, n)), quien, que) for a, n, quien, que in TEXTOS]


def traducciones():
    """{direccion: (original, castellano, ingles)} de tools/traducciones.tsv."""
    out = {}
    with open(os.path.join(RAIZ, "tools", "traducciones.tsv"), encoding="utf-8") as f:
        for ln in f.read().splitlines():
            if ln and not ln.startswith("#"):
                a, o, es, en = ln.split("\t")
                out[int(a, 16)] = (o, es, en)
    return out
