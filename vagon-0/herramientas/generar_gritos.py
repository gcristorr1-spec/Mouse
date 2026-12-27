#!/usr/bin/env python3
"""Dos rostros de grito creados en casa para dormidos del vagon 3, segun
referencias de Darrin (sin copiar las fotos ni marcas): 1) oscuro con barba,
ojos desorbitados y boca abierta con dientes; 2) palido mirando arriba,
ojos en blanco y boca ovalada enorme negra."""
import math, random
from PIL import Image, ImageDraw, ImageFilter

W = H = 512

def base(piel_centro, piel_borde, semilla):
    random.seed(semilla)
    img = Image.new("RGB", (W, H), (5, 4, 4))
    d = ImageDraw.Draw(img, "RGBA")
    cx, cy, rx, ry = W * 0.5, H * 0.48, W * 0.32, H * 0.42
    for i in range(60, 0, -1):
        t = i / 60.0
        col = tuple(int(piel_borde[k] + (piel_centro[k] - piel_borde[k]) * (1 - t)) for k in range(3))
        d.ellipse([cx - rx * t, cy - ry * t, cx + rx * t, cy + ry * t], fill=col + (255,))
    return img, d, cx, cy, rx, ry

def mancha(d, ex, ey, erx, ery, col, alfa=200, capas=24):
    for i in range(capas, 0, -1):
        t = i / capas
        d.ellipse([ex - erx * t, ey - ery * t, ex + erx * t, ey + ery * t],
                  fill=col + (int(alfa * (1 - t * 0.5)),))

def ojo(d, ex, ey, r, mirada=(0, -0.4), blanco=(225, 220, 205)):
    mancha(d, ex, ey, r * 1.7, r * 1.25, (18, 12, 10), 210)          # cuenca
    d.ellipse([ex - r, ey - r * 0.78, ex + r, ey + r * 0.78], fill=blanco + (255,))
    ix, iy = ex + mirada[0] * r, ey + mirada[1] * r
    d.ellipse([ix - r * 0.42, iy - r * 0.42, ix + r * 0.42, iy + r * 0.42], fill=(52, 34, 22, 255))
    d.ellipse([ix - r * 0.2, iy - r * 0.2, ix + r * 0.2, iy + r * 0.2], fill=(5, 4, 4, 255))
    d.ellipse([ix - r * 0.34, iy - r * 0.4, ix - r * 0.08, iy - r * 0.14], fill=(255, 255, 255, 220))
    # venas
    for _ in range(9):
        a = random.uniform(0, 6.28)
        d.line([ex + math.cos(a) * r * 0.95, ey + math.sin(a) * r * 0.7,
                ix + math.cos(a) * r * 0.45, iy + math.sin(a) * r * 0.45],
               fill=(150, 40, 35, 130), width=1)

def boca_abierta(d, mx, my, rx, ry, dientes=True):
    mancha(d, mx, my, rx * 1.18, ry * 1.12, (30, 14, 12), 220)
    d.ellipse([mx - rx, my - ry, mx + rx, my + ry], fill=(8, 3, 4, 255))
    mancha(d, mx, my + ry * 0.45, rx * 0.62, ry * 0.4, (72, 22, 24), 170)  # lengua/fondo
    if dientes:
        for fila, yy, alto in [(0, my - ry * 0.92, ry * 0.34), (1, my + ry * 0.98, -ry * 0.26)]:
            n = 9
            for i in range(n):
                t = (i + 0.5) / n
                x = mx + (t - 0.5) * rx * 1.55
                curva = (1 - abs(t - 0.5) * 2) * ry * 0.16
                y0 = yy + (curva if fila == 0 else -curva)
                ancho = rx * 1.55 / n * 0.82
                tono = random.randint(168, 222)
                d.polygon([(x - ancho / 2, y0), (x + ancho / 2, y0),
                           (x + ancho / 2.6, y0 + alto), (x - ancho / 2.6, y0 + alto)],
                          fill=(tono, int(tono * 0.94), int(tono * 0.78), 255))

def acabado(img, cx, cy, semilla, grano=15):
    random.seed(semilla + 99)
    img = img.filter(ImageFilter.GaussianBlur(2.0))
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(300):  # estrias horizontales (borroso/glitch base)
        y = random.uniform(cy - 220, cy + 220)
        x = random.uniform(cx - 210, cx + 60)
        claro = random.random() < 0.5
        v = random.randint(160, 240) if claro else random.randint(5, 55)
        d.line([x, y, x + random.uniform(25, 150), y], fill=(v, v, v, random.randint(12, 42)), width=1)
    px = img.load()
    for y in range(H):
        for x in range(W):
            n = random.randint(-grano, grano)
            r, g, b = px[x, y]
            px[x, y] = tuple(max(0, min(255, c + n)) for c in (r, g, b))
    vin = Image.new("L", (W, H), 0)
    vd = ImageDraw.Draw(vin)
    for i in range(70, 0, -1):
        t = i / 70.0
        vd.ellipse([cx - W * 0.72 * t, cy - H * 0.72 * t, cx + W * 0.72 * t, cy + H * 0.72 * t],
                   fill=int(255 * (1 - t * 0.92)))
    vin = vin.filter(ImageFilter.GaussianBlur(28))
    return Image.composite(img, Image.new("RGB", (W, H), (3, 3, 3)), vin)

# ---- Grito 1: oscuro, barba, ojos desorbitados, dientes ----
img, d, cx, cy, rx, ry = base((148, 112, 92), (38, 28, 24), 41)
for s in (-1, 1):  # mejillas / sienes en sombra
    mancha(d, cx + s * rx * 0.72, cy + ry * 0.1, rx * 0.42, ry * 0.5, (30, 20, 16), 150)
    mancha(d, cx + s * rx * 0.45, cy - ry * 0.62, rx * 0.4, ry * 0.16, (24, 16, 12), 170)  # ceja
ojo(d, cx - rx * 0.42, cy - ry * 0.34, rx * 0.21, mirada=(-0.25, -0.45))
ojo(d, cx + rx * 0.42, cy - ry * 0.34, rx * 0.21, mirada=(0.3, -0.5))
mancha(d, cx, cy + ry * 0.02, rx * 0.16, ry * 0.3, (70, 48, 38), 130)  # nariz
for s in (-1, 1):
    mancha(d, cx + s * rx * 0.14, cy + ry * 0.16, rx * 0.1, ry * 0.05, (22, 14, 10), 210)
# barba oscura alrededor de la boca y mandibula
for _ in range(1500):
    a = random.uniform(math.pi * 0.05, math.pi * 0.95)
    rr = random.uniform(0.62, 1.02)
    x = cx + math.cos(a) * rx * rr * random.uniform(0.85, 1.05)
    y = cy + ry * 0.18 + math.sin(a) * ry * 0.78 * rr
    v = random.randint(14, 52)
    d.line([x, y, x + random.uniform(-3, 3), y + random.uniform(7, 20)], fill=(v, v - 3, v - 6, 200), width=2)
boca_abierta(d, cx, cy + ry * 0.52, rx * 0.46, ry * 0.34, dientes=True)
img = acabado(img, cx, cy, 41)
img.save("/home/hatch/workspace/vagon-0/textures/rostro_grito1.png")
print("OK rostro_grito1.png")

# ---- Grito 2: palido, ojos en blanco mirando arriba, boca ovalada enorme ----
img, d, cx, cy, rx, ry = base((196, 168, 150), (52, 40, 34), 87)
for i in range(30, 0, -1):  # frente luminosa
    t = i / 30.0
    d.ellipse([cx - rx * 0.8 * t, cy - ry * 1.0 * t, cx + rx * 0.8 * t, cy - ry * 0.25 * t],
              fill=(238, 226, 210, int(80 * (1 - t))))
for s in (-1, 1):
    mancha(d, cx + s * rx * 0.78, cy + ry * 0.25, rx * 0.3, ry * 0.42, (58, 38, 32), 130)
    mancha(d, cx + s * rx * 0.44, cy - ry * 0.5, rx * 0.36, ry * 0.13, (66, 48, 38), 150)  # ceja alzada
    # herida / mancha en mejilla
    mancha(d, cx + s * rx * 0.66, cy + ry * 0.12, rx * 0.2, ry * 0.2, (86, 34, 30), 110)
ojo(d, cx - rx * 0.4, cy - ry * 0.3, rx * 0.19, mirada=(0, -0.95), blanco=(238, 236, 228))
ojo(d, cx + rx * 0.4, cy - ry * 0.3, rx * 0.19, mirada=(0.1, -0.95), blanco=(238, 236, 228))
mancha(d, cx, cy + ry * 0.08, rx * 0.2, ry * 0.3, (120, 92, 76), 110)  # nariz vista desde abajo
for s in (-1, 1):
    mancha(d, cx + s * rx * 0.16, cy + ry * 0.24, rx * 0.12, ry * 0.06, (34, 20, 16), 220)
boca_abierta(d, cx, cy + ry * 0.62, rx * 0.5, ry * 0.42, dientes=False)
# dientes inferiores amarillentos asomando
for i in range(7):
    t = (i + 0.5) / 7
    x = cx + (t - 0.5) * rx * 0.72
    tono = random.randint(150, 196)
    d.polygon([(x - 8, cy + ry * 1.0), (x + 8, cy + ry * 1.0),
               (x + 6, cy + ry * 0.9), (x - 6, cy + ry * 0.9)],
              fill=(tono, int(tono * 0.88), int(tono * 0.6), 255))
img = acabado(img, cx, cy, 87)
img.save("/home/hatch/workspace/vagon-0/textures/rostro_grito2.png")
print("OK rostro_grito2.png")
