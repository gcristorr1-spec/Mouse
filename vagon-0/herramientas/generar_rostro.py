#!/usr/bin/env python3
"""Rostro dormido creado en casa (procedural, sin copiar la foto de referencia):
palido, borroso horizontal, ojos oscuros hundidos, boca oscura distorsionada, grano."""
import math, random
from PIL import Image, ImageDraw, ImageFilter, ImageChops

random.seed(33)
W = H = 512
img = Image.new("RGB", (W, H), (8, 7, 7))
d = ImageDraw.Draw(img, "RGBA")

# fondo oscuro con manchas / pelo
for _ in range(260):
    x, y = random.uniform(0, W), random.uniform(0, H)
    r = random.uniform(18, 90)
    v = random.randint(4, 34)
    d.ellipse([x - r, y - r, x + r, y + r], fill=(v, v - 1, v - 2, 60))

cx, cy = W * 0.5, H * 0.47
rx, ry = W * 0.315, H * 0.415

# ovalo palido por capas (centro mas luminoso, frente brillante)
for i in range(60, 0, -1):
    t = i / 60.0
    # tono: borde gris oscuro -> centro casi blanco calido
    base = int(52 + (1 - t) * 168)
    col = (base, int(base * 0.985), int(base * 0.94), 255)
    d.ellipse([cx - rx * t, cy - ry * t, cx + rx * t, cy + ry * t], fill=col)
# frente / puente luminoso
for i in range(34, 0, -1):
    t = i / 34.0
    a = int(90 * (1 - t))
    d.ellipse([cx - rx * 0.72 * t, cy - ry * 0.98 * t - 8,
               cx + rx * 0.72 * t, cy - ry * 0.05 * t + 30],
              fill=(245, 242, 235, a))

def mancha(ex, ey, erx, ery, oscuro=12, alfa=235, capas=26):
    for i in range(capas, 0, -1):
        t = i / capas
        v = int(oscuro + (1 - t) * 26)
        d.ellipse([ex - erx * t, ey - ery * t, ex + erx * t, ey + ery * t],
                  fill=(v, v, v + 2, int(alfa * (1 - t * 0.55))))

# cuencas hundidas + ojos oscuros alargados horizontalmente (borroso)
for s in (-1, 1):
    ex = cx + s * rx * 0.42
    ey = cy - ry * 0.16
    mancha(ex, ey - 6, rx * 0.46, ry * 0.20, oscuro=38, alfa=170)   # cuenca
    mancha(ex, ey + 4, rx * 0.30, ry * 0.085, oscuro=5, alfa=245)   # ojo
    # ceja / sombra superior corrida
    mancha(ex + s * 8, ey - ry * 0.17, rx * 0.40, ry * 0.075, oscuro=30, alfa=150)
    # mejilla hueca
    mancha(cx + s * rx * 0.55, cy + ry * 0.28, rx * 0.34, ry * 0.24, oscuro=70, alfa=95)

# nariz: sombra vertical suave + fosas
mancha(cx + 6, cy + ry * 0.16, rx * 0.13, ry * 0.30, oscuro=86, alfa=105)
for s in (-1, 1):
    mancha(cx + s * rx * 0.13, cy + ry * 0.34, rx * 0.11, ry * 0.055, oscuro=28, alfa=190)
# brillo del puente
for i in range(18, 0, -1):
    t = i / 18.0
    d.ellipse([cx - 13 * t, cy - ry * 0.28, cx + 13 * t, cy + ry * 0.30],
              fill=(250, 248, 242, int(70 * (1 - t))))

# boca oscura distorsionada, ancha, borde irregular
mx, my = cx + 4, cy + ry * 0.58
pts_top, pts_bot = [], []
for i in range(41):
    t = i / 40.0
    x = mx + (t - 0.5) * rx * 1.28
    onda = math.sin(t * 19.0) * 5 + math.sin(t * 7.0 + 1.3) * 7
    apertura = math.sin(t * math.pi) ** 0.7
    pts_top.append((x, my - apertura * ry * 0.105 + onda * 0.5))
    pts_bot.append((x, my + apertura * ry * 0.16 + onda))
d.polygon(pts_top + pts_bot[::-1], fill=(7, 6, 7, 252))
mancha(mx, my + 4, rx * 0.62, ry * 0.17, oscuro=10, alfa=190)
# estrias verticales dentro de la boca (dientes borrosos)
for i in range(46):
    x = mx + random.uniform(-rx * 0.52, rx * 0.52)
    alto = random.uniform(10, ry * 0.20)
    v = random.randint(70, 150)
    d.line([x, my - alto * 0.35, x + random.uniform(-3, 3), my + alto],
           fill=(v, v, v, random.randint(60, 150)), width=random.randint(2, 5))
# labio inferior palido corrido
mancha(mx - 8, my + ry * 0.24, rx * 0.42, ry * 0.07, oscuro=150, alfa=80)
# barbilla / mandibula en sombra
mancha(cx, cy + ry * 0.92, rx * 0.55, ry * 0.16, oscuro=55, alfa=120)

img = img.filter(ImageFilter.GaussianBlur(3.2))

# borroso de movimiento horizontal: copias corridas en x
acum = img.copy()
for dx, peso in [(-26, .16), (-17, .22), (-9, .30), (9, .30), (17, .22), (26, .16)]:
    corrida = ImageChops.offset(img, dx, 0)
    acum = Image.blend(acum, corrida, peso * 0.55)
img = acum.filter(ImageFilter.GaussianBlur(1.6))

# estrias horizontales finas
d = ImageDraw.Draw(img, "RGBA")
for _ in range(420):
    y = random.uniform(cy - ry, cy + ry)
    x = random.uniform(cx - rx * 1.25, cx + rx * 0.4)
    largo = random.uniform(30, 190)
    claro = random.random() < 0.55
    v = random.randint(170, 245) if claro else random.randint(5, 60)
    d.line([x, y, x + largo, y + random.uniform(-1.5, 1.5)],
           fill=(v, v, v, random.randint(14, 52)), width=1)

# grano fotografico + rayaduras
px = img.load()
for y in range(H):
    for x in range(W):
        n = random.randint(-17, 17)
        r, g, b = px[x, y]
        px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)))
d = ImageDraw.Draw(img, "RGBA")
for _ in range(26):
    x, y = random.uniform(0, W), random.uniform(0, H)
    d.line([x, y, x + random.uniform(-8, 8), y + random.uniform(20, 130)],
           fill=(200, 200, 200, random.randint(18, 55)), width=1)
# vineta oscura en bordes (pelo/fondo)
# vineta radial (sin marco cuadrado)
vin = Image.new("L", (W, H), 0)
vd = ImageDraw.Draw(vin)
for i in range(70, 0, -1):
    t = i / 70.0
    vd.ellipse([cx - W*0.72*t, cy - H*0.72*t, cx + W*0.72*t, cy + H*0.72*t], fill=int(255*(1-t*0.92)))
vin = vin.filter(ImageFilter.GaussianBlur(28))
negro = Image.new("RGB", (W, H), (3, 3, 3))
img = Image.composite(img, negro, vin)

img.save("/home/hatch/workspace/vagon-0/textures/rostro_dormido.png")
print("OK rostro_dormido.png", img.size)
