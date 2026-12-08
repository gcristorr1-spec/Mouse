#!/usr/bin/env python3
"""Pinta los sprites de los hostigadores v1.2 (cuervo, ardilla, saltamontes)
y sintetiza sus sonidos. Estilo: silueta redondeada y amable, 2 frames."""
import math
import struct
import wave

import numpy as np
from PIL import Image, ImageDraw

TEX = "textures"
AUD = "audio"


def guardar(img: Image.Image, nombre: str) -> None:
    img.save(f"{TEX}/{nombre}")
    print("textura", nombre, img.size)


# ---------------------------------------------------------------- cuervo
def cuervo(ala_arriba: bool) -> Image.Image:
    img = Image.new("RGBA", (160, 120), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cuerpo = (35, 42, 105, 82)
    d.ellipse(cuerpo, fill=(34, 35, 46, 255))                    # cuerpo
    d.ellipse((38, 46, 100, 78), fill=(44, 45, 58, 255))         # pecho
    d.polygon([(36, 58), (8, 48), (12, 66), (34, 70)], fill=(28, 29, 38, 255))  # cola
    d.ellipse((88, 30, 122, 64), fill=(34, 35, 46, 255))         # cabeza
    d.polygon([(118, 44), (140, 50), (118, 56)], fill=(232, 163, 61, 255))     # pico
    d.ellipse((104, 42, 112, 50), fill=(245, 245, 250, 255))     # ojo
    d.ellipse((106, 44, 110, 48), fill=(10, 10, 14, 255))
    if ala_arriba:
        d.polygon([(52, 52), (30, 6), (58, 8), (76, 44)], fill=(52, 53, 68, 255))
        d.polygon([(58, 50), (44, 16), (64, 18), (80, 46)], fill=(66, 67, 84, 255))
    else:
        d.polygon([(50, 56), (26, 96), (52, 100), (78, 62)], fill=(52, 53, 68, 255))
        d.polygon([(56, 58), (40, 90), (58, 92), (80, 62)], fill=(66, 67, 84, 255))
    return img


# ---------------------------------------------------------------- ardilla
def ardilla(salto: bool) -> Image.Image:
    img = Image.new("RGBA", (120, 120), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    marron = (158, 100, 55, 255)
    claro = (196, 144, 92, 255)
    oscuro = (128, 78, 40, 255)
    # cola grande detrás: arco grueso
    if salto:
        d.arc((2, 6, 62, 86), start=110, end=330, fill=oscuro, width=17)
        d.arc((6, 10, 62, 86), start=120, end=320, fill=marron, width=11)
    else:
        d.arc((0, 22, 58, 104), start=100, end=320, fill=oscuro, width=17)
        d.arc((4, 26, 58, 104), start=110, end=310, fill=marron, width=11)
    d.ellipse((34, 52, 92, 92), fill=marron)                     # cuerpo
    d.ellipse((52, 62, 88, 90), fill=claro)                      # panza
    d.ellipse((72, 30, 106, 64), fill=marron)                    # cabeza
    d.polygon([(80, 34), (84, 16), (94, 30)], fill=oscuro)       # oreja
    d.ellipse((90, 44, 98, 52), fill=(20, 14, 10, 255))          # ojo
    d.ellipse((100, 54, 108, 60), fill=(90, 55, 30, 255))        # nariz
    if salto:
        d.line([(52, 88), (36, 100)], fill=oscuro, width=6)      # pata trasera estirada
        d.line([(78, 66), (98, 74)], fill=oscuro, width=5)       # pata delantera
    else:
        d.line([(48, 88), (42, 102)], fill=oscuro, width=6)
        d.line([(66, 90), (64, 104)], fill=oscuro, width=6)
        d.line([(80, 68), (92, 80)], fill=oscuro, width=5)
    return img


# ------------------------------------------------------------ saltamontes
def saltamontes(extendido: bool) -> Image.Image:
    img = Image.new("RGBA", (96, 72), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    verde = (96, 168, 74, 255)
    verde_o = (70, 132, 52, 255)
    verde_c = (150, 205, 110, 255)
    if extendido:
        d.line([(38, 40), (8, 58)], fill=verde_o, width=7)       # pata trasera estirada
        d.line([(40, 44), (16, 62)], fill=verde_o, width=5)
        d.ellipse((28, 22, 82, 44), fill=verde)                  # cuerpo inclinado
        d.ellipse((66, 16, 88, 38), fill=verde)                  # cabeza
    else:
        d.line([(36, 34), (22, 16), (30, 44)], fill=verde_o, width=7)  # pata doblada
        d.line([(34, 40), (26, 56)], fill=verde_o, width=5)
        d.ellipse((26, 28, 80, 50), fill=verde)
        d.ellipse((64, 22, 86, 44), fill=verde)
    d.ellipse((58, 30, 78, 40), fill=verde_c)                     # ala
    d.ellipse((74, 27, 80, 33), fill=(20, 30, 16, 255))          # ojo
    d.line([(80, 20), (92, 6)], fill=verde_o, width=2)           # antenas
    d.line([(76, 19), (84, 4)], fill=verde_o, width=2)
    return img


guardar(cuervo(False), "cuervo_a.png")
guardar(cuervo(True), "cuervo_b.png")
guardar(ardilla(False), "ardilla_a.png")
guardar(ardilla(True), "ardilla_b.png")
guardar(saltamontes(False), "saltamontes_a.png")
guardar(saltamontes(True), "saltamontes_b.png")


# ----------------------------------------------------------------- audio
SR = 22050


def wav(nombre: str, datos: np.ndarray) -> None:
    datos = np.clip(datos, -1.0, 1.0)
    with wave.open(f"{AUD}/{nombre}", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(struct.pack("<%dh" % len(datos),
                                  *(int(x * 30000) for x in datos)))
    print("audio", nombre, len(datos) / SR, "s")


def graznido() -> np.ndarray:
    t = np.arange(int(SR * 0.9)) / SR
    out = np.zeros_like(t)
    for ini, dur in [(0.0, 0.34), (0.44, 0.38)]:
        m = (t >= ini) & (t < ini + dur)
        tt = t[m] - ini
        f = 640 - 900 * tt
        fase = np.cumsum(f) / SR * 2 * np.pi
        s = np.sign(np.sin(fase)) * 0.5 + 0.3 * np.sin(fase * 2.0)
        s *= 0.75 + 0.25 * np.sin(2 * np.pi * 28 * tt)
        s *= np.minimum(1.0, tt * 18) * np.minimum(1.0, (dur - tt) * 10)
        out[m] += s
    rng = np.random.default_rng(7)
    out += rng.normal(0, 0.05, len(t)) * (out != 0)
    return out * 0.8


def chasquido_ardilla() -> np.ndarray:
    t = np.arange(int(SR * 0.7)) / SR
    out = np.zeros_like(t)
    for k in range(6):
        ini = 0.05 + k * 0.1
        m = (t >= ini) & (t < ini + 0.05)
        tt = t[m] - ini
        out[m] += np.sin(2 * np.pi * (2500 - 9000 * tt) * tt) * np.exp(-tt * 60) * 0.7
    return out


def chasquido_saltamontes() -> np.ndarray:
    t = np.arange(int(SR * 0.5)) / SR
    out = np.zeros_like(t)
    for k in range(3):
        ini = 0.04 + k * 0.13
        m = (t >= ini) & (t < ini + 0.04)
        tt = t[m] - ini
        out[m] += np.sin(2 * np.pi * 3300 * tt) * np.exp(-tt * 90) * 0.4
    return out


wav("graznido.wav", graznido())
wav("ardilla.wav", chasquido_ardilla())
wav("saltamontes.wav", chasquido_saltamontes())
print("BICHOS_OK")
