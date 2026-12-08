#!/usr/bin/env python3
"""Pinta los planos de las cinemáticas del mundo 10 (v1.2): rostro de
Ñiomo parametrizado (la sombra sube desde abajo), mano de sombra, humo
en sprites y el sonido oscuro de la Sombra."""
import math
import struct
import wave

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

TEX = "textures"
AUD = "audio"
W = 480

PIEL = (243, 199, 158, 255)
PIEL_S = (226, 172, 128, 255)
CABELLO = (110, 74, 44, 255)
GORRO = (52, 122, 62, 255)
GORRO_O = (38, 94, 48, 255)
NEGRO = (13, 11, 22, 255)
NEGRO2 = (24, 19, 38, 255)


def base(d: ImageDraw.ImageDraw, sombra: bool = False) -> None:
    piel = NEGRO if sombra else PIEL
    piel_s = NEGRO2 if sombra else PIEL_S
    # orejas puntiagudas de elfo
    d.polygon([(108, 235), (28, 205), (102, 285)], fill=piel)
    d.polygon([(372, 235), (452, 205), (378, 285)], fill=piel)
    d.polygon([(104, 240), (52, 218), (100, 272)], fill=piel_s)
    d.polygon([(376, 240), (428, 218), (380, 272)], fill=piel_s)
    # rostro
    d.ellipse((110, 100, 370, 400), fill=piel)
    # gorro verde con ala
    gorro = NEGRO2 if sombra else GORRO
    gorro_o = NEGRO if sombra else GORRO_O
    d.pieslice((96, 30, 384, 240), start=180, end=360, fill=gorro)
    d.ellipse((92, 128, 388, 176), fill=gorro_o)
    d.ellipse((222, 18, 258, 54), fill=gorro_o)  # punta del gorro
    if not sombra:
        # flequillo de cabello bajo el ala
        for cx in range(128, 360, 36):
            d.ellipse((cx, 150, cx + 44, 196), fill=CABELLO)


def ojos(d: ImageDraw.ImageDraw, blancos: bool, sombra: bool = False,
         feliz: bool = False) -> None:
    for cx in (185, 295):
        if feliz:
            d.arc((cx - 26, 218, cx + 26, 258), start=200, end=340,
                  fill=(30, 20, 14, 255), width=7)
        elif blancos:
            d.ellipse((cx - 27, 213, cx + 27, 267), fill=(245, 248, 255, 255))
            d.ellipse((cx - 33, 207, cx + 33, 273), outline=(200, 210, 255, 120), width=3)
        else:
            d.ellipse((cx - 26, 214, cx + 26, 266), fill=(250, 250, 250, 255))
            d.ellipse((cx - 12, 224, cx + 12, 258), fill=(40, 26, 16, 255))
            d.ellipse((cx - 4, 230, cx + 5, 242), fill=(255, 255, 255, 255))


def boca(d: ImageDraw.ImageDraw, abierta: bool, feliz: bool,
         sombra: bool = False) -> None:
    if abierta:
        d.ellipse((206, 316, 274, 386), fill=(8, 5, 10, 255))
        d.ellipse((222, 352, 258, 380), fill=(120, 40, 50, 255))  # lengua oscura
    elif feliz:
        d.arc((196, 292, 284, 356), start=15, end=165, fill=(120, 62, 40, 255), width=8)
    else:
        d.arc((208, 318, 272, 356), start=200, end=340, fill=(120, 62, 40, 255), width=6)


def subida(d: ImageDraw.ImageDraw, nivel: float) -> None:
    """Masa negra con borde ondulado que cubre desde abajo hasta nivel (0..1)."""
    y_top = int(470 - nivel * 330)
    pts = []
    for x in range(60, 421, 20):
        pts.append((x, y_top + int(16 * math.sin(x * 0.05 + nivel * 9.0))))
    pts += [(420, 480), (60, 480)]
    d.polygon(pts, fill=NEGRO)
    # zarcillos de humo negro por encima del borde
    for x, fase in [(140, 0.0), (220, 1.7), (310, 3.1)]:
        alto = 26 + 20 * math.sin(fase + nivel * 6.0)
        d.line([(x, y_top + 6), (x + int(10 * math.sin(fase)), y_top - int(alto))],
               fill=NEGRO2, width=7)


def cara(nombre: str, nivel: float = 0.0, abierta: bool = False,
         blancos: bool = False, sombra: bool = False, feliz: bool = False,
         luz: bool = False) -> None:
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    base(d, sombra)
    if luz and not sombra:
        d.ellipse((120, 260, 210, 340), fill=(255, 190, 90, 60))
        d.ellipse((270, 260, 360, 340), fill=(255, 190, 90, 60))
    ojos(d, blancos or sombra, sombra, feliz)
    boca(d, abierta, feliz, sombra)
    if nivel > 0.0 and not sombra:
        subida(d, nivel)
        # al subir del todo, los ojos blancos y la boca abierta emergen
        if nivel >= 0.55:
            ojos(d, True)
        if nivel >= 0.8:
            boca(d, True, False)
    img.save(f"{TEX}/{nombre}")
    print("cine", nombre)


cara("cara_niomo.png")                                        # normal (preocupado)
cara("cara_subiendo.png", nivel=0.55)                         # el negro a media cara
cara("cara_boca.png", nivel=0.85, abierta=True, blancos=True)  # boca abierta, ojos blancos
cara("cara_sombra.png", sombra=True, abierta=True)            # ñomo sombra completo
cara("cara_luz.png", feliz=True, luz=True)                    # rostro iluminado, feliz


def mano() -> None:
    img = Image.new("RGBA", (300, 300), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((95, 130, 215, 265), fill=NEGRO)                    # palma
    dedos = [(96, 138, 34, -64), (128, 122, 26, -88), (162, 118, 26, -96),
             (196, 126, 24, -78), (214, 168, 44, -30)]           # x, y, ancho, largo
    for x, y, a, largo in dedos:
        d.rounded_rectangle((x, y + largo, x + a, y + 14), radius=a // 2, fill=NEGRO)
    d.ellipse((88, 196, 138, 238), fill=NEGRO)                    # pulgar
    img.save(f"{TEX}/mano_sombra.png")
    print("cine mano_sombra.png")


def humo() -> None:
    img = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    capa = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    d = ImageDraw.Draw(capa)
    rng = np.random.default_rng(3)
    for _ in range(26):
        cx, cy = rng.normal(80, 22, 2)
        r = rng.uniform(14, 34)
        tono = int(rng.uniform(150, 205))
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(tono, tono, tono + 8, 120))
    capa = capa.filter(ImageFilter.GaussianBlur(7))
    img.alpha_composite(capa)
    img.save(f"{TEX}/humo.png")
    print("cine humo.png")


mano()
humo()

# ---------------------------------------------------------------- sonido
SR = 22050
t = np.arange(int(SR * 1.5)) / SR
env = np.minimum(1.0, t * 3.0) * np.exp(-t * 1.6)
s = (0.55 * np.sin(2 * np.pi * 52 * t) + 0.4 * np.sin(2 * np.pi * 55.3 * t)
     + 0.22 * np.sin(2 * np.pi * 104 * t + 0.4 * np.sin(2 * np.pi * 2 * t)))
s *= env
with wave.open(f"{AUD}/sombra.wav", "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(struct.pack("<%dh" % len(s), *(int(x * 26000) for x in np.clip(s, -1, 1))))
print("audio sombra.wav 1.5 s")
print("CINE_OK")
