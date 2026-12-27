#!/usr/bin/env python3
"""Foto antigua B/N creada en casa: el viejo de la lampara de pie junto al
tren, niebla, grano, rayaduras y borde de foto vieja. Sospechosa: 03:33."""
import math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter

random.seed(33)
W, H = 900, 1150
img = Image.new("RGB", (W, H), (238, 234, 226))  # borde foto
d = ImageDraw.Draw(img, "RGBA")
x0, y0, x1, y1 = 55, 55, W - 55, H - 165
# cielo / niebla
for yy in range(y0, y1):
    t = (yy - y0) / (y1 - y0)
    v = int(178 - t * 105)
    d.line([x0, yy, x1, yy], fill=(v, v, v))
# tren a la derecha: vagon con ventanas, techo, ruedas, vias
d.rounded_rectangle([330, 300, 845, 760], radius=26, fill=(52, 52, 55))
d.rounded_rectangle([330, 300, 845, 380], radius=26, fill=(34, 34, 37))
d.rectangle([330, 700, 845, 760], fill=(28, 28, 30))
for i in range(4):
    wx = 375 + i * 118
    d.rounded_rectangle([wx, 415, wx + 86, 560], radius=12, fill=(168, 168, 166), outline=(20, 20, 22), width=7)
    # silueta dormida tras el cristal
    d.ellipse([wx + 24, 468, wx + 62, 512], fill=(70, 70, 70))
    d.rounded_rectangle([wx + 16, 505, wx + 70, 560], radius=14, fill=(70, 70, 70))
d.text((560, 330), "0", font=ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 64),
       anchor="mm", fill=(205, 205, 200))
for wx in (420, 760):
    d.ellipse([wx - 62, 735, wx + 62, 859], fill=(18, 18, 20), outline=(120, 120, 118), width=8)
    d.ellipse([wx - 20, 777, wx + 20, 817], fill=(130, 130, 128))
# vias y traviesas
d.line([x0, 905, x1, 885], fill=(30, 30, 30), width=9)
d.line([x0, 945, x1, 925], fill=(30, 30, 30), width=9)
for i in range(9):
    tx = 90 + i * 92
    d.line([tx, 888, tx - 14, 955], fill=(66, 62, 58), width=13)
# suelo
d.rectangle([x0, 855, x1, y1], fill=(88, 86, 82))
d.line([x0, 905, x1, 885], fill=(24, 24, 24), width=8)
# EL VIEJO de pie a la izquierda, mirando a camara
cx = 235
# tunica / cuerpo
d.polygon([(cx - 88, 905), (cx - 62, 520), (cx - 30, 455), (cx + 34, 455), (cx + 66, 520), (cx + 92, 905)],
          fill=(38, 38, 40))
d.polygon([(cx - 62, 520), (cx, 470), (cx + 66, 520), (cx + 40, 905), (cx - 38, 905)], fill=(58, 58, 60))
# brazos y manos
d.line([cx - 58, 500, cx - 105, 720], fill=(42, 42, 44), width=42)
d.line([cx + 60, 500, cx + 108, 715], fill=(42, 42, 44), width=42)
for hx, hy in [(cx - 108, 738), (cx + 111, 733)]:
    d.ellipse([hx - 24, hy - 30, hx + 24, hy + 34], fill=(196, 192, 186))
    for f in range(4):
        d.line([hx - 15 + f * 10, hy + 26, hx - 17 + f * 11, hy + 58], fill=(196, 192, 186), width=7)
# cabeza palida, pelo y barba blancos, ojos oscuros fijos
d.ellipse([cx - 72, 268, cx + 72, 452], fill=(205, 200, 194))
d.pieslice([cx - 80, 238, cx + 80, 400], start=180, end=360, fill=(232, 230, 226))
for _ in range(260):  # barba
    bx = cx + random.uniform(-58, 58)
    by = random.uniform(392, 470)
    d.line([bx, by, bx + random.uniform(-6, 6), by + random.uniform(60, 150)],
           fill=(random.randint(205, 240),) * 3, width=3)
for s in (-1, 1):
    ex = cx + s * 34
    d.ellipse([ex - 21, 338, ex + 21, 374], fill=(22, 22, 22))       # cuenca
    d.ellipse([ex - 12, 344, ex + 12, 368], fill=(8, 8, 8))          # ojo fijo
    d.ellipse([ex - 4, 347, ex + 3, 354], fill=(240, 240, 240))      # brillo
    d.line([ex - 26, 330, ex + 26, 338 - s * 8], fill=(235, 233, 230), width=11)  # ceja
d.line([cx, 362, cx - 6, 398], fill=(150, 146, 140), width=7)        # nariz
# niebla baja
for _ in range(46):
    fx, fy = random.uniform(x0, x1), random.uniform(700, y1)
    r = random.uniform(60, 190)
    d.ellipse([fx - r, fy - r * 0.28, fx + r, fy + r * 0.28], fill=(215, 215, 212, random.randint(26, 70)))
img = img.filter(ImageFilter.GaussianBlur(1.1))
d = ImageDraw.Draw(img, "RGBA")
# grano, rayaduras, manchas de edad
px = img.load()
for yy in range(H):
    for xx in range(W):
        n = random.randint(-16, 16)
        r, g, b = px[xx, yy]
        px[xx, yy] = tuple(max(0, min(255, c + n)) for c in (r, g, b))
d = ImageDraw.Draw(img, "RGBA")
for _ in range(38):
    x, y = random.uniform(x0, x1), random.uniform(y0, y1)
    d.line([x, y, x + random.uniform(-10, 10), y + random.uniform(40, 240)],
           fill=(240, 240, 238, random.randint(40, 110)), width=1)
for _ in range(16):
    x, y = random.uniform(0, W), random.uniform(0, H)
    r = random.uniform(14, 70)
    d.ellipse([x - r, y - r, x + r, y + r], fill=(150, 132, 104, random.randint(22, 60)))
# fecha escrita a mano en el borde
f = ImageFont.truetype("/usr/share/fonts/truetype/noto/NotoSerif-Italic.ttf", 46)
d.text((W / 2, H - 82), "03:33 — no lo despiertes", font=f, anchor="mm", fill=(74, 66, 58))
img.save("/home/hatch/workspace/vagon-0/textures/foto_viejo_tren.png")
print("OK foto_viejo_tren")
