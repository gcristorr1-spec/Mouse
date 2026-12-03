#!/usr/bin/env python3
"""Tarjetas de «EL NIÑO QUE NO VEÍA» a 720x1280.
Tarjeta de cierre (versículo Hebreos 10:12 RVR1960 verificado + línea de
esperanza aprobada por Darrin) y tira de créditos rodantes sobre negro.
Tipografía Noto Serif, la de la línea animada de la casa."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import os

BASE = os.path.expanduser("~/workspace/corto-el-nino-ciego/build")
SERIF = "/usr/share/fonts/truetype/noto/NotoSerif-Regular.ttf"
SERIF_B = "/usr/share/fonts/truetype/noto/NotoSerif-Bold.ttf"
SERIF_I = "/usr/share/fonts/truetype/noto/NotoSerif-Italic.ttf"
W, H = 720, 1280

def texto_espaciado(dr, centro_x, y, texto, font, fill, esp=6):
    anchos = []
    for ch in texto:
        b = dr.textbbox((0, 0), ch, font=font)
        anchos.append(b[2] - b[0])
    total = sum(anchos) + esp * (len(texto) - 1)
    x = centro_x - total / 2
    for ch, a in zip(texto, anchos):
        dr.text((x, y), ch, font=font, fill=fill)
        x += a + esp
    return total

def centrado(dr, y, texto, font, fill):
    b = dr.textbbox((0, 0), texto, font=font)
    dr.text(((W - (b[2] - b[0])) / 2, y), texto, font=font, fill=fill)
    return b[3] - b[1]

# ------------------------------------------------- FONDO TARJETA (luz cálida)
yy, xx = np.mgrid[0:H, 0:W]
fondo = np.zeros((H, W, 3), float)
fondo[:] = np.array([16, 11, 6], float)
glow = np.exp(-(((xx - W / 2) ** 2) / (2 * 210 ** 2) + ((yy - 560) ** 2) / (2 * 300 ** 2)))
fondo += glow[..., None] * np.array([96, 60, 20], float)
glow2 = np.exp(-(((xx - W / 2) ** 2) / (2 * 90 ** 2) + ((yy - 520) ** 2) / (2 * 130 ** 2)))
fondo += glow2[..., None] * np.array([60, 38, 12], float)
vig = 1 - 0.35 * np.clip(np.sqrt(((xx - W / 2) / (W * 0.62)) ** 2 + ((yy - H / 2) / (H * 0.62)) ** 2) - 0.5, 0, 1)
fondo *= vig[..., None]
Image.fromarray(np.clip(fondo, 0, 255).astype(np.uint8)).save(f"{BASE}/tarjeta_fondo.png")
print("tarjeta_fondo.png")

# ------------------------------------------------- TARJETA COMPLETA (fondo+texto)
im = Image.open(f"{BASE}/tarjeta_fondo.png").convert("RGBA")
dr = ImageDraw.Draw(im)
ORO = (232, 204, 140, 255)
ORO_SUAVE = (214, 182, 116, 255)
BLANCO_CALIDO = (242, 236, 224, 255)
GRIS = (168, 160, 146, 255)

fv = ImageFont.truetype(SERIF, 35)
fvb = ImageFont.truetype(SERIF_B, 31)
fh = ImageFont.truetype(SERIF, 30)

# Ornamento superior
dr.line([(260, 300), (460, 300)], fill=(212, 168, 80, 200), width=3)
dr.ellipse([352, 288, 368, 304], fill=(212, 168, 80, 220))

versiculo = ["«Y Jesús le dijo: Vete,",
             "tu fe te ha salvado.",
             "Y en seguida recobró la vista,",
             "y seguía a Jesús",
             "en el camino.»"]
y = 348
for ln in versiculo:
    centrado(dr, y, ln, fv, ORO)
    y += 52
centrado(dr, y + 16, "— Marcos 10:52", fvb, ORO_SUAVE)

# Divisor
y2 = 730
dr.line([(200, y2), (520, y2)], fill=(212, 168, 80, 140), width=2)

esperanza = ["Si el mundo te ha hecho",
             "sentir invisible: Dios sí te ve.",
             "Él puede abrir tus ojos",
             "y darte una vida nueva"]
y = 776
for ln in esperanza:
    centrado(dr, y, ln, fh, BLANCO_CALIDO)
    y += 48

im.convert("RGB").save(f"{BASE}/tarjeta_cierre.png")
print("tarjeta_cierre.png")

# ------------------------------------------------- CREDITOS (tira sobre negro)
HC = 1560
im = Image.new("RGB", (W, HC), (0, 0, 0))
dr = ImageDraw.Draw(im)
ft = ImageFont.truetype(SERIF_B, 40)
fr = ImageFont.truetype(SERIF, 21)
fn = ImageFont.truetype(SERIF_B, 27)
texto_espaciado(dr, W / 2, 20, "EL NIÑO QUE NO VEÍA", ft, (198, 16, 34, 255), esp=5)
creditos = [
    ("Una historia de", "DARRIN"),
    ("Dirección y coordinación", "ABEL (MUSE)"),
    ("Guion", "EQUIPO DE ANIMACIÓN"),
    ("Animación y movimiento", "EQUIPO DE ANIMACIÓN DE PERSONAJE"),
    ("Narración", "RAFAEL · ELEVENLABS"),
    ("Versículo", "MARCOS 10:52 (RVR1960)"),
    ("Filtros de calidad", "SUPERVISOR VISUAL · PÚBLICO 1 · PÚBLICO 2"),
    ("Producción", "MINISTERIO TIEMPO DE AVIVAMIENTO"),
]
y = 130
for rol, nombre in creditos:
    centrado(dr, y, rol.upper(), fr, (150, 144, 132, 255))
    centrado(dr, y + 30, nombre, fn, (240, 236, 228, 255))
    y += 118
fc = ImageFont.truetype(SERIF_I, 25)
centrado(dr, y + 26, "«Si quieres más, comparte", fc, (214, 190, 140, 255))
centrado(dr, y + 62, "y sigue esta cuenta para más»", fc, (214, 190, 140, 255))
im.save(f"{BASE}/creditos.png")
print("creditos.png", im.size)
