#!/usr/bin/env python3
"""EL CONTENIDO de la web de este cartucho: lo unico que es de este juego.

jekyll.py y make_web.py son la maquinaria y no llevan dentro el nombre de
ningun juego: lo leen de aqui.

Las cifras estan medidas con las herramientas de tools/: CODIGO y DATOS los imprime tools/presupuesto.py
(make sanity), sobre los 16 KB del cartucho; INSTRUCCIONES, COMENTARIOS y RUTINAS los da tools/densidad.py
(make densidad: "de N" rutinas, "N instrucciones, M comentarios").
"""

NOMBRE = "Rally-X"
EDITOR = "Namcot"
ANIO = 1984
REPOSITORIO = "https://github.com/antxiko/RallyX-disassembly"
SHA1 = "fc7212c6813574224114c3bb5bfa99206c0816a5"          # rallyx.rom

CODIGO = 7362
DATOS = 9022
RUTINAS = 362
INSTRUCCIONES = 3924
COMENTARIOS = 1818


def densidad(idioma):
    """El porcentaje comentado, con la coma o el punto de cada idioma."""
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


PIE_LEGAL = {
    "es": "<em>Rally-X</em> es una recreativa de Namco de 1980; esta versi&oacute;n para MSX la public&oacute; Namcot "
          "en 1984 en un cartucho de 16 KB. Todos los derechos sobre el juego siguen siendo de sus titulares. Este "
          "trabajo es de preservaci&oacute;n, estudio y documentaci&oacute;n, y la imagen de la ROM no se distribuye.",
    "en": "<em>Rally-X</em> is a 1980 Namco arcade game; this MSX version was published by Namcot in 1984 on a 16 KB "
          "cartridge. All rights in the game remain with their holders. This is preservation, study and "
          "documentation work, and the ROM image is not distributed.",
}

PORTADA = {
    "es": dict(
        titulo="Rally-X - desensamblado comentado",
        claim="Un coche azul, diez banderas escondidas en un laberinto de 32 x 56 casillas, siete veces m&aacute;s alto que la "
              "pantalla, coches rojos que lo persiguen y una nube de humo para quit&aacute;rselos de encima. El "
              "cartucho entero, 16 KB, desmontado y comentado: un guion que es una corrutina, dos p&aacute;ginas de "
              "VRAM que se turnan, un laberinto guardado a un bit por casilla que se dibuja con 16 formas, una "
              "carretera que se desliza p&iacute;xel a p&iacute;xel reescribiendo sus patrones, un fin de ronda en "
              "eco y un cero que cae en el sitio equivocado. Todas las im&aacute;genes y los sonidos salen de leer la "
              "ROM o de ejecutarla.",
        ficha=["Namcot - <b>(c) 1984</b> (recreativa de Namco, 1980)",
               "Cartucho de <b>16 KB</b>", "<b>MSX</b>", "Volcado <b>fc7212c6...</b>"],
        aviso="<b>Aqu&iacute; no hay capturas.</b> Cada imagen sale de <b>leer la ROM</b> o de <b>ejecutarla</b> en un "
              "Z80 escrito en Python; los gr&aacute;ficos, los laberintos, los textos y las melod&iacute;as "
              "le&iacute;dos de la ROM, cotejados con el cartucho en marcha.",
    ),
    "en": dict(
        titulo="Rally-X - commented disassembly",
        claim="A blue car, ten flags hidden in a 32 x 56 tile maze, seven times as tall as the screen, red cars chasing it and a "
              "smoke screen to shake them off. The whole cartridge, 16 KB, taken apart and commented: a script that "
              "is a coroutine, two VRAM pages taking turns, a maze stored at one bit per tile and drawn with 16 "
              "shapes, a road that scrolls pixel by pixel by rewriting its own patterns, an end-of-round tune in "
              "canon and a zero that lands in the wrong place. Every picture and sound comes from reading the ROM "
              "or running it.",
        ficha=["Namcot - <b>(c) 1984</b> (Namco arcade, 1980)",
               "<b>16 KB</b> cartridge", "<b>MSX</b>", "Dump <b>fc7212c6...</b>"],
        aviso="<b>There are no screenshots here.</b> Every picture comes from <b>reading the ROM</b> or <b>running it</b> "
              "on a Z80 written in Python; the graphics, the mazes, the texts and the tunes read from the ROM, "
              "checked against the running cartridge.",
    ),
}

PAGINAS = [
    [("THE-GAME.html", "LA-PARTIDA.html", "The game", "La partida",
      "the controls, a game played in our emulator, the red cars, the smoke, the flags, the fuel and the rounds",
      "los mandos, una partida jugada en nuestro emulador, los coches rojos, el humo, las banderas, la gasolina "
      "y las rondas"),
     ("THE-MAZES.html", "LOS-LABERINTOS.html", "The mazes", "Los laberintos",
      "the four mazes drawn from the ROM, one bit per tile, the 16 shapes, the fine scroll and the radar",
      "los cuatro laberintos dibujados desde la ROM, un bit por casilla, las 16 formas, el desplazamiento fino y "
      "el radar"),
     ("THE-SPRITES.html", "LOS-DIBUJOS.html", "The sprites", "Los dibujos",
      "the sprites with their colours, the car rotated at power-on and the character sets",
      "los sprites con sus colores, el coche girado al encender y los juegos de caracteres"),
     ("THE-TEXTS.html", "LOS-TEXTOS.html", "The texts", "Los textos",
      "every text in the ROM, translated", "todos los textos de la ROM, traducidos"),
     ("THE-SOUND.html", "EL-SONIDO.html", "The sound", "El sonido",
      "the twelve pieces, in MP3, and the engine that plays them",
      "las doce piezas, en MP3, y el motor que las toca")],
    [("SECRETS-AND-BUGS.html", "SECRETOS-Y-FALLOS.html", "Secrets and bugs", "Secretos y fallos",
      "a zero in the wrong byte, a channel two frames short, a crash that resets the streak, code loaded as graphics",
      "un cero en el byte equivocado, un canal dos cuadros corto, un choque que borra la racha, c&oacute;digo "
      "cargado como gr&aacute;ficos")],
    [("UNDER-THE-HOOD.html", "POR-DENTRO.html", "Under the hood", "Por dentro",
      "rebuilding the ROM, the coroutine, the frame, the two pages, the RAM and the tools",
      "rehacer la ROM, la corrutina, el cuadro, las dos p&aacute;ginas, la RAM y las herramientas")],
]

# Repositorio nuevo: no hay paginas viejas que redirigir.
VIEJAS = {}

LOGOTIPO = "titulo.png"
