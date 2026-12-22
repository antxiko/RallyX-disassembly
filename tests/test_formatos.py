"""tools/formatos.py lee la ROM sin ejecutarla; aqui se coteja con el codigo del cartucho ejecutado
(tools/cartucho_run.py), llamando a la rutina que hace cada cosa. Va aparte del gate (tarda algo):
python3 -m unittest tests.test_formatos"""

import os
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402
from cartucho_run import Cartucho  # noqa: E402


def arranque():
    """La VRAM cuando el arranque llega a 0x4049 (0x4D0E ya ha subido colores, patrones y sprites)."""
    g = Cartucho()
    g.arranca()
    while g.pc != 0x4049:
        g.paso()
    return bytes(g.vdp.vram)


def mapa_de(ronda):
    """0x4C07 con la ronda puesta: el mapa de formas de 0xE600/0xED20 y la ventana de 0xEF00."""
    g = Cartucho()
    g.mem[0xE0B0] = ronda
    g.llama(0x4C07)
    return bytes(g.mem[0xE600:0xED20]), bytes(g.mem[0xED20:0xED59]), bytes(g.mem[0xEF00:0xEF00 + 900])


class Graficos(unittest.TestCase):
    def test_vram_del_arranque(self):
        v, e = F.vram_arranque(), arranque()
        for a, b in ((0x0780, 0x07A0), (0x0800, 0x1000), (0x1800, 0x2000), (0x3000, 0x3280), (0x3400, 0x36C0)):
            self.assertEqual(bytes(v[a:b]), e[a:b], hex(a))


class Vram(unittest.TestCase):
    def test_vram_de_ronda_y_de_titulo(self):
        for ronda in (1, 5, 9, 13):
            g = Cartucho()
            g.llama(0x4D0E)
            g.mem[0xE0B0] = ronda
            g.llama(0x4117)
            self.assertEqual(bytes(g.vdp.vram[:0x4000]), bytes(F.vram_ronda(ronda)), ronda)
        g = Cartucho()
        g.llama(0x4D0E)
        g.llama(0x655A)
        v = F.vram_titulo()
        # los marcadores del titulo (0x67AA) no se cotejan: dependen de la RAM
        for a, b in ((0x0400, 0x0423), (0x0438, 0x0700), (0x0780, 0x1000), (0x1C00, 0x2000)):
            self.assertEqual(bytes(g.vdp.vram[a:b]), bytes(v[a:b]), hex(a))

    def test_la_carretera_de_la_salida(self):
        # tras 0x4C07 y un paso de 0x4E0C: patrones 0x80-0x8F de la fase de los pasos -12/-12
        g = Cartucho()
        g.llama(0x4D0E)
        g.mem[0xE0B0] = 1
        g.llama(0x4117)
        g.llama(0x4C07)
        g.llama(0x4E0C)
        fx, fy = F.fase(-12, -12)
        pat = 0x0C00 if g.mem[0xE087] & 1 else 0x1C00
        self.assertEqual(bytes(g.vdp.vram[pat:pat + 0x80]), F.patrones_carretera(fx, fy))


class Pantalla(unittest.TestCase):
    def test_la_salida_es_un_recorte_del_mapa_entero(self):
        import imagenes
        import vdp
        g = Cartucho()
        g.llama(0x4D0E)
        g.mem[0xE0B0] = 1
        g.llama(0x4117)
        g.llama(0x4C07)
        g.llama(0x4E0C)
        regs = bytearray(g.vdp.regs)
        regs[1] = 0xE2
        regs[2] = 5 if g.mem[0xE08E] else 1            # la pagina que 0x4EA0 deja a la vista
        regs[4] = 1 if g.mem[0xE087] & 1 else 3        # los patrones que escribio 0x4E0C
        t = vdp.tela(bytes(g.vdp.vram), bytes(regs), con_sprites=False)
        m = imagenes.mapa_indices(0)
        x0, y0 = 24 * 11 + 8, 24 * 46 + 16
        for y in range(192):
            self.assertEqual([c or 1 for c in t[y][:184]], [c or 1 for c in m[y0 + y][x0:x0 + 184]], y)
        self.assertEqual(imagenes.sprite_en_mapa(15, 50), (x0 + 0x58, y0 + 0x57 + 1))


class Mapa(unittest.TestCase):
    def test_mapa_de_formas_y_ventana(self):
        for n in range(4):
            mapa, col_menos1, ventana = mapa_de(4 * n + 1)
            mf = F.mapa_formas(n)
            self.assertEqual(mapa, bytes(9 * x for fila in mf for x in fila[1:]), n)
            self.assertEqual(col_menos1, bytes(9 * fila[0] for fila in mf), n)
            # la ventana: 10 x 10 casillas desde la columna 11 y la fila 46 (0x4C24), 3x3 caracteres cada una
            ch = F.caracteres_mapa(n)
            esperada = bytes(x for f in range(46 * 3, 56 * 3) for x in ch[f][(11 + 1) * 3:(21 + 1) * 3])
            self.assertEqual(ventana, esperada, n)


class Sonido(unittest.TestCase):
    def test_periodos_del_motor_igual_que_las_pistas(self):
        import sonidos as S
        rom = F.Rom()
        p = F.pistas()
        # (pieza, pista, canal, registros, cuadros de menos de la primera nota): 0x6B5C baja la cuenta antes de
        # tocar (la primera nota suena un cuadro menos); 0x6938 toca y luego baja
        casos = [("salida", "salida", 0, (0, 1), 1), ("fin_de_ronda", "fin_de_ronda", 0, (0, 1), 1),
                 ("fin_de_ronda", "fin_de_ronda", 1, (2, 3), 1),
                 ("antes_del_desafio", "antes_del_desafio", 0, (4, 5), 0)]
        piezas = {n: (av, r, ac) for n, av, r, ac in S.PIEZAS}
        for pieza, pista, canal, regs, menos in casos:
            av, r, ac = piezas[pieza]
            cuadros = S.captura(av, r, ac)
            esperado = []
            for k, (n, d) in enumerate(p[pista][canal]):
                esperado += [F.periodo(rom, n)] * (d - menos if k == 0 else d)
            visto = []
            for esc in cuadros:
                rr = dict(esc)
                visto.append(rr.get(regs[0], 0) | rr.get(regs[1], 0) << 8)
            self.assertEqual(visto[:len(esperado) - 1], esperado[:-1], (pieza, canal))


if __name__ == "__main__":
    unittest.main()
