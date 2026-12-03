#!/usr/bin/env python3
"""Tarjetas FINALES separadas de «EL NIÑO QUE NO VEÍA» (720x1280):
- tarjeta_versiculo.png: SOLO Marcos 10:52 (RVR1960 verificado), centrado.
- tarjeta_esperanza.png: SOLO la línea de esperanza APROBADA por Darrin
  (2026-12-02, tal cual), como segmento propio intercambiable.
Mismo fondo cálido y tipografía Noto Serif de la línea de la casa."""
from PIL import Image, ImageDraw, ImageFont
import os

BASE = os.path.expanduser("~/workspace/corto-el-nino-ciego/build")
SERIF = "/usr/share/fonts/truetype/noto/NotoSerif-Regular.ttf"
SERIF_B = "/usr/share/fonts/truetype/noto/NotoSerif-Bold.ttf"
SERIF_I = "/usr/share/fonts/truetype/noto/NotoSerif-Italic.ttf"
W, H = 720, 1280
ORO = (232, 204, 140, 255)
ORO_SUAVE = (214, 182, 116, 255)
BLANCO_CALIDO = (242, 236, 224, 255)

def centrado(dr, y, texto, font, fill):
    b = dr.textbbox((0, 0), texto, font=font)
    dr.text(((W - (b[2] - b[0])) / 2, y), texto, font=font, fill=fill)
    return b[3] - b[1]

fondo = Image.open(f"{BASE}/tarjeta_fondo.png").convert("RGBA")

def ornamento(dr, y):
    dr.line([(260, y), (460, y)], fill=(212, 168, 80, 200), width=3)
    dr.ellipse([352, y - 12, 368, y + 4], fill=(212, 168, 80, 220))

# ---------- TARJETA VERSÍCULO (solo) ----------
im = fondo.copy()
dr = ImageDraw.Draw(im)
fv = ImageFont.truetype(SERIF, 37)
fvb = ImageFont.truetype(SERIF_B, 32)
ornamento(dr, 400)
versiculo = ["«Y Jesús le dijo: Vete,",
             "tu fe te ha salvado.",
             "Y en seguida recobró la vista,",
             "y seguía a Jesús",
             "en el camino.»"]
y = 448
for ln in versiculo:
    centrado(dr, y, ln, fv, ORO)
    y += 56
centrado(dr, y + 22, "— Marcos 10:52", fvb, ORO_SUAVE)
im.convert("RGB").save(f"{BASE}/tarjeta_versiculo.png")
print("tarjeta_versiculo.png")

# ---------- TARJETA ESPERANZA (solo, línea aprobada tal cual) ----------
im = fondo.copy()
dr = ImageDraw.Draw(im)
fh = ImageFont.truetype(SERIF_I, 34)
fhb = ImageFont.truetype(SERIF, 34)
ornamento(dr, 470)
esperanza = ["Si el mundo te ha hecho",
             "sentir invisible: Dios sí te ve.",
             "Él puede abrir tus ojos",
             "y darte una vida nueva"]
y = 522
for ln in esperanza:
    centrado(dr, y, ln, fh, BLANCO_CALIDO)
    y += 54
im.convert("RGB").save(f"{BASE}/tarjeta_esperanza.png")
print("tarjeta_esperanza.png")
