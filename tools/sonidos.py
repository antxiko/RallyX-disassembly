#!/usr/bin/env python3
"""Los sonidos del cartucho, sacados ejecutando su motor: 0x68DC una vez por cuadro, como lo llama la
interrupcion (0x404F), en partida (0xE080 = 1) y con el aviso de cada pieza puesto; lo que escribe al PSG
(WRTPSG) va a tools/psg_sintesis.py.

0x68DC empieza cada cuadro con el PSG en reposo (0x68CE: R7 = 0xB8) y los sonidos escriben encima, por orden:
musica de la ronda, efecto, salida, fin de ronda, melodia de desafio, efecto (otra vez), cuenta y choque.

    musica_ronda        0xE510 en una ronda normal: la entrada (771 cuadros) y dos veces el estribillo (385)
    musica_desafio      0xE510 en una de desafio: su entrada (385) y dos veces el estribillo
    salida              0xE520, a tres canales, 249 cuadros
    fin_de_ronda        0xE530, la misma melodia en eco en los tres canales, 109 cuadros
    antes_del_desafio   0xE565, canal C, 180 cuadros
    cuenta_gasolina     0xE551, una pasada de la escala, 36 cuadros
    bandera, dobla, humo, alarma, vida_extra   0xE540, 0xE541, 0xE550, 0xE561, 0xE560: las listas de 0x6E79-0x6EA7
    choque              0xE562, ruido y tono grave hasta el 0xFF de su envolvente

Uso: sonidos.py <carpeta_mp3>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

MOTOR = 0x68DC


def _efecto_acabado(g):
    """El efecto no se borra (0x6A26 escribe el 0 en 0xE547): acaba cuando su lista llega al 0xFF."""
    p = g.mem[0xE543] | g.mem[0xE544] << 8
    return g.mem[p] == 0xFF


def _vuelta_entera():
    """La musica de la ronda: 0xE511 vale 0 en la entrada, 1 y 2 en los estribillos y vuelve a 0 (0x6C20)."""
    visto = []

    def acabado(g, c):
        if g.mem[0xE511] == 2:
            visto.append(1)
        return bool(visto) and g.mem[0xE511] == 0
    return acabado


# (nombre, {direccion: valor} del aviso, ronda, acabado(g, cuadro))
PIEZAS = [
    ("musica_ronda", {0xE510: 1}, 1, None),
    ("musica_desafio", {0xE510: 1}, 3, None),
    ("salida", {0xE520: 1}, 1, lambda g, c: g.mem[0xE520] == 0),
    ("fin_de_ronda", {0xE530: 1}, 1, lambda g, c: g.mem[0xE530] == 0),
    ("antes_del_desafio", {0xE565: 1}, 3, lambda g, c: g.mem[0xE565] == 0),
    ("cuenta_gasolina", {0xE551: 1}, 1, lambda g, c: c >= 36),
    ("bandera", {0xE540: 1}, 1, lambda g, c: _efecto_acabado(g)),
    ("dobla", {0xE541: 1}, 1, lambda g, c: _efecto_acabado(g)),
    ("humo", {0xE550: 1}, 1, lambda g, c: _efecto_acabado(g)),
    ("alarma", {0xE561: 1}, 1, lambda g, c: _efecto_acabado(g)),
    ("vida_extra", {0xE560: 1}, 1, lambda g, c: _efecto_acabado(g)),
    ("choque", {0xE562: 1}, 1, lambda g, c: c > 0 and g.mem[0xE562] == 0),
]
TOPE = 60 * 60


def captura(aviso, ronda, acabado, tope=TOPE):
    """El motor por cuadros con el aviso puesto, hasta `acabado`: las escrituras al PSG de cada cuadro."""
    from cartucho_run import Cartucho
    g = Cartucho()
    escr = []
    base = g._bios

    def bios():
        if g.pc == 0x0093 and g.a < 14:
            escr.append((g.a, g.e))
        base()
    g._bios = bios
    g.mem[0xE080] = 1
    g.mem[0xE0B0] = ronda
    g.llama(MOTOR)                           # un cuadro en reposo: deja preparados musica, efecto y cuenta
    for d, v in aviso.items():
        g.mem[d] = v
    out = []
    for c in range(tope):
        escr.clear()
        g.llama(MOTOR)
        out.append(list(escr))
        if acabado(g, c + 1):
            break
    else:
        raise RuntimeError("no acaba")
    return out


def mp3s(carpeta):
    import psg_sintesis as ps
    os.makedirs(carpeta, exist_ok=True)
    for nombre, aviso, ronda, acabado in PIEZAS:
        cuadros = captura(aviso, ronda, acabado or _vuelta_entera())
        assert not ps.sonido_mudo(cuadros), nombre
        ruta = os.path.join(carpeta, nombre + ".mp3")
        ps.a_mp3(ps.sintetiza(cuadros, 60, {7: 0xB8}), ruta)
        print(ruta, len(cuadros), "cuadros", "%.1f s" % (len(cuadros) / 60))


if __name__ == "__main__":
    mp3s(sys.argv[1] if len(sys.argv) > 1 else "docs/audio")
