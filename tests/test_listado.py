"""Lo que se afirma del cartucho, comprobado contra sus bytes y su listado.

Con la ROM delante se lee ella; sin ella (un clon del repositorio), el binario que sale de reensamblar
el listado (`make verify` lo deja en work/rallyx.bin, igual que la ROM byte a byte).
"""

import os
import re
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402

ROM = os.path.join(RAIZ, "rallyx.rom")
BIN = os.path.join(RAIZ, "work", "rallyx.bin")
ASM = os.path.join(RAIZ, "src", "rallyx.asm")
_D = {}


def lee():
    if "rom" not in _D:
        with open(ROM if os.path.exists(ROM) else BIN, "rb") as f:
            _D["rom"] = f.read()
    return _D["rom"]


def m(a, n=1):
    return lee()[a - 0x4000:a - 0x4000 + n]


def w(a):
    b = m(a, 2)
    return b[0] | b[1] << 8


def lineas():
    if "asm" not in _D:
        with open(ASM, encoding="utf-8") as f:
            _D["asm"] = f.read().splitlines()
    return _D["asm"]


def instrucciones():
    out = {}
    for ln in lineas():
        g = re.match(r"^\t(\S.*?)\s*;([0-9a-f]{4})", ln)
        if g and not g.group(1).startswith("def"):
            out[int(g.group(2), 16)] = re.sub(r"\s+", " ", g.group(1)).strip()
    return out


class Cartucho(unittest.TestCase):
    def test_cabecera(self):
        self.assertEqual(m(0x4000, 4), bytes([0x41, 0x42, 0x24, 0x40]))   # AB, INIT 0x4024
        self.assertEqual(m(0x4011, 8), b"newRALLY")
        self.assertEqual(len(lee()), 0x4000)

    def test_registros_del_vdp(self):
        # SCREEN 1: nombres 0x0400, colores 0x0780, patrones 0x0800, sprites 0x0700 y 0x3000, de 16x16
        self.assertEqual(m(0x4DA7, 8), bytes([0x00, 0x82, 0x01, 0x1E, 0x01, 0x0E, 0x06, 0xF0]))

    def test_la_interrupcion_cambia_de_pagina(self):
        ins = instrucciones()
        self.assertEqual(ins[0x407E], "ld bc,00304h")      # R4 = 3: patrones en 0x1800
        self.assertEqual(ins[0x4086], "ld bc,00104h")      # R4 = 1: patrones en 0x0800
        self.assertEqual(ins[0x4092], "ld bc,00102h")      # R2 = 1: nombres en 0x0400
        self.assertEqual(ins[0x409B], "ld bc,00502h")      # R2 = 5: nombres en 0x1400

    def test_el_guion_es_una_corrutina(self):
        ins = instrucciones()
        self.assertEqual(ins[0x4043], "ld hl,04373h")
        self.assertEqual(ins[0x40B4], "ld hl,(0e085h)")
        self.assertEqual(ins[0x40B7], "jp (hl)")
        self.assertEqual(ins[0x40B9], "ld (0e085h),hl")

    def test_el_relleno_a_0xff(self):
        self.assertEqual(set(m(0x7318, 0x7C00 - 0x7318)), {0xFF})


class Partida(unittest.TestCase):
    def test_record_inicial_y_vidas(self):
        ins = instrucciones()
        self.assertEqual(ins[0x4373], "ld hl,00200h")      # 0xE081-2 = 00 02: 20.000
        self.assertEqual(ins[0x43B1], "ld a,002h")         # 2 vidas de reserva
        self.assertEqual(ins[0x6830], "cp 002h")           # vida extra a 20.000...
        self.assertEqual(ins[0x683D], "cp 008h")           # ...y a 80.000

    def test_gasolina_llena_es_60(self):
        self.assertEqual(instrucciones()[0x4424], "ld hl,03c01h")

    def test_banderas_s_y_l(self):
        ins = instrucciones()
        self.assertEqual(ins[0x55AA], "cp 034h")           # la L: la gasolina a puntos
        self.assertEqual(ins[0x55B5], "cp 038h")           # la S: dobla
        self.assertEqual(m(0x6803, 20), bytes([1, 2, 2, 4, 3, 6, 4, 8, 5, 0x10, 6, 0x12, 7, 0x14, 8, 0x16,
                                               9, 0x18, 0x10, 0x20]))

    def test_tras_un_choque_la_cuenta_de_banderas_vuelve_a_0(self):
        ins = instrucciones()
        self.assertEqual(ins[0x441E], "ld (0e0ach),a")
        self.assertEqual(ins[0x4415], "ld (0e0adh),a")     # y se pierde la S

    def test_el_choque_pone_el_cartel_bang_0x44(self):
        ins = instrucciones()
        self.assertEqual(ins[0x450D], "ld hl,00844h")
        self.assertEqual(ins[0x4510], "ld (0e002h),hl")

    def test_rondas_de_desafio_sin_velocidad(self):
        for r in (3, 7, 11, 15, 19):
            j = F.rondas()[r - 1][3]
            self.assertTrue(F.es_desafio(r))
            self.assertEqual({v[0] for v in F.velocidades(j)}, {0}, r)

    def test_rondas_desde_la_20(self):
        self.assertEqual([F.ronda_indice(r) for r in (19, 20, 21, 24, 25)], [18, 15, 16, 15, 16])


class Laberintos(unittest.TestCase):
    def test_salida_libre(self):
        # el coche empieza en la casilla (15, 50) y los rojos en la fila 52 y la 2
        for n in range(4):
            lab = F.laberinto(n)
            self.assertFalse(lab[50][15], n)
            for col, fila, *_ in F.coches_salida():
                self.assertFalse(lab[fila][col], (n, col, fila))

    def test_las_rocas_en_casillas_libres(self):
        for n in range(4):
            lab = F.laberinto(n)
            for col, fila in F.sitios_rocas(n):
                self.assertFalse(lab[fila][col], (n, col, fila))

    def test_formas_de_casilla(self):
        fs = F.formas()
        self.assertEqual(fs[0], [[0x8C] * 3] * 3)             # todo libre
        self.assertEqual(fs[15], [[0x84] * 3] * 3)            # todo pared


class Sonido(unittest.TestCase):
    def test_duraciones(self):
        p = F.pistas()
        self.assertEqual([F.duracion(c) for c in p["entrada"]], [771, 771])
        self.assertEqual(F.duracion(p["estribillo"][0]), 385)
        self.assertEqual(F.duracion(p["salida"][0]), 249)

    def test_la_entrada_b_lee_dos_cuadros_de_0x701c(self):
        b = F.pistas()["entrada"][1]
        self.assertEqual(b[-1], (m(0x701C)[0], 2))

    def test_fin_de_ronda_en_eco(self):
        a, b, c = F.pistas()["fin_de_ronda"]
        self.assertEqual(b[1:-1], a[:len(b) - 2])             # B = A tras 8 cuadros de silencio
        self.assertEqual(b[0], (0, 8))
        self.assertEqual(c[:2], [(0, 8), (0, 8)])

    def test_el_0_que_cae_en_0xe547(self):
        ins = instrucciones()
        self.assertEqual(ins[0x6A20], "ld hl,06d4fh")
        self.assertEqual(ins[0x6A27], "ld (0e547h),a")


class Textos(unittest.TestCase):
    def test_textos_y_traducciones(self):
        t = {a: s for a, s, _, _ in F.textos()}
        self.assertEqual(t[0x660B], "PUSH SPACE KEY")
        self.assertEqual(t[0x477C], "CHALLENGING STAGE")
        tr = F.traducciones()
        for a, s in t.items():
            self.assertEqual(tr[a][0], s, hex(a))


class Listado(unittest.TestCase):
    def test_comentado_al_menos_al_45(self):
        n = c = 0
        for ln in lineas():
            g = re.match(r"^\t(\S+).*;([0-9a-f]{4})(.*)$", ln)
            if g and not g.group(1).startswith("def"):
                n += 1
                c += ";" in g.group(3)
        self.assertGreaterEqual(c / n, 0.45)


if __name__ == "__main__":
    unittest.main()
