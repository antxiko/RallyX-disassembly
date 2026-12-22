#!/usr/bin/env python3
"""El guion que juega la partida de las GIF, sacado del listado (no a tientas):

    - el coche: su casilla en 0xE0A3 (columna) / 0xE0A4 (fila), la de debajo contando el medio paso (0x47E1)
    - las banderas: 0xE100, 10 de 0x10 bytes; +0 estado (1 = por coger), +1 columna, +2 fila (0x53D2)
    - los rojos: 0xE300, 7 de 0x10 bytes; +0 estado (0 = no hay), +5 columna, +8 fila (0x5789)
    - una direccion pulsada pide ese rumbo, que se toma en el centro de la casilla si esta libre (0x4A0C);
      el espacio es humo (0x49BD), asi que no se pulsa
    - el laberinto, de tools/formatos.py (el de la ronda: bits 2-3, 0x4B86)

Cada cuadro: el camino mas corto (BFS) a la bandera por coger mas cercana, sin pasar a 2 casillas o menos de
un rojo (si no hay otro, sin esa condicion), y la tecla hacia la casilla siguiente del camino.
"""
from collections import deque

import formatos as F

TECLA = {(0, -1): "arriba", (0, 1): "abajo", (-1, 0): "izq", (1, 0): "der"}


def camino(lab, desde, metas, prohibidas):
    previo = {desde: None}
    q = deque([desde])
    while q:
        c = q.popleft()
        if c in metas:
            while previo[c] != desde and previo[c] is not None:
                c = previo[c]
            return c
        for d in TECLA:
            n = (c[0] + d[0], c[1] + d[1])
            if n not in previo and not F.es_pared(lab, *n) and n not in prohibidas:
                previo[n] = c
                q.append(n)
    return None


def teclas(g, lab):
    m = g.mem
    coche = (m[0xE0A3], m[0xE0A4])
    metas = {(m[0xE101 + 16 * k], m[0xE102 + 16 * k]) for k in range(10) if m[0xE100 + 16 * k] == 1}
    rojos = [(m[0xE305 + 16 * k], m[0xE308 + 16 * k]) for k in range(7) if m[0xE300 + 16 * k]]
    cerca = {(x + dx, y + dy) for x, y in rojos for dx in range(-2, 3) for dy in range(-2, 3)
             if abs(dx) + abs(dy) <= 2}
    sig = camino(lab, coche, metas, cerca - {coche}) or camino(lab, coche, metas, set())
    if sig is None or sig == coche:
        return []
    d = (sig[0] - coche[0], sig[1] - coche[1])
    return [TECLA[d]] if d in TECLA else []
