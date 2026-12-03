#!/usr/bin/env python3
"""Arte GRABADO por capas para «SOBERANÍA» — duotono sepia, trama diagonal, viñeta.
Cada escena: bg (fondo lejano) + fg (siluetas cercanas con alfa) para parallax 2-2.4x."""
import math, random
from PIL import Image, ImageDraw, ImageFilter

W, H = 1080, 1920
random.seed(10319)
OUT = "assets/img/"

# ---------- utilidades ----------
def lut_duotono():
    """LUT sepia dorado: negro -> #0a0603, medios -> #8a6a34, luces -> #f5e2ac."""
    stops = [(0, (10, 6, 3)), (70, (52, 36, 16)), (128, (138, 106, 52)),
             (190, (205, 168, 102)), (235, (240, 214, 150)), (255, (250, 236, 199))]
    lut = []
    for ch in range(3):
        vals = []
        for i in range(256):
            for j in range(len(stops) - 1):
                x0, c0 = stops[j]; x1, c1 = stops[j + 1]
                if x0 <= i <= x1:
                    t = (i - x0) / max(1, (x1 - x0))
                    vals.append(int(c0[ch] + (c1[ch] - c0[ch]) * t)); break
            else:
                vals.append(stops[-1][1][ch])
        lut += vals
    return lut

LUT = lut_duotono()

def duotono(img_gray):
    return img_gray.convert("L").point(LUT * 1 if False else LUT, mode="RGB") if False else \
        Image.merge("RGB", [img_gray.point(LUT[i * 256:(i + 1) * 256]) for i in range(3)])

def hatch(img, alpha=26, gap=7):
    ov = Image.new("L", (W * 2, H * 2), 0)
    d = ImageDraw.Draw(ov)
    for x in range(-H * 2, W * 2, gap):
        d.line([(x, 0), (x + H * 2, H * 2)], fill=alpha, width=1)
    ov = ov.crop((W // 2, H // 2, W // 2 + W, H // 2 + H))
    black = Image.new("RGB", (W, H), (0, 0, 0))
    return Image.composite(black, img, ov.point(lambda v: v))

def grain(img, amt=7):
    n = Image.effect_noise((W, H), 18).convert("L")
    base = img.convert("RGB")
    return Image.composite(
        Image.eval(base, lambda v: min(255, v + amt)), base,
        n.point(lambda v: 255 if v > 200 else 0))

def clouds(draw_img, y0, y1, n=26, light=False, scale=1.0):
    layer = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(layer)
    for _ in range(n):
        cx = random.uniform(-100, W + 100)
        cy = random.uniform(y0, y1)
        rx = random.uniform(120, 340) * scale
        ry = rx * random.uniform(0.32, 0.5)
        v = random.randint(120, 235) if light else random.randint(60, 170)
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=v)
    layer = layer.filter(ImageFilter.GaussianBlur(28))
    return layer


def add_light(base, layer):
    from PIL import ImageChops
    return ImageChops.add(base, layer, scale=1.0, offset=0)

def screen(base, layer):
    from PIL import ImageChops
    return ImageChops.screen(base, layer)

def dark_clouds_layer(y0, y1, n=24, scale=1.0):
    layer = Image.new("L", (W, H), 255)
    d = ImageDraw.Draw(layer)
    for _ in range(n):
        cx = random.uniform(-100, W + 100); cy = random.uniform(y0, y1)
        rx = random.uniform(120, 340) * scale; ry = rx * random.uniform(0.32, 0.5)
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=random.randint(90, 175))
    return layer.filter(ImageFilter.GaussianBlur(28))

def multiply(base, layer):
    from PIL import ImageChops
    return ImageChops.multiply(base, layer)

def rays(size, cx, cy, n=12, length=1500, spread=2.6, val=70):
    layer = Image.new("L", size, 0)
    d = ImageDraw.Draw(layer)
    base = math.pi / 2  # hacia abajo
    for i in range(n):
        a = base + (i - (n - 1) / 2) * (spread / n) + random.uniform(-0.03, 0.03)
        wdt = random.uniform(0.02, 0.05)
        x1 = cx + math.cos(a - wdt) * length; y1 = cy + math.sin(a - wdt) * length
        x2 = cx + math.cos(a + wdt) * length; y2 = cy + math.sin(a + wdt) * length
        d.polygon([(cx, cy), (x1, y1), (x2, y2)], fill=val)
    return layer.filter(ImageFilter.GaussianBlur(18))

def throne(d, cx, cy, s=1.0, val=18):
    """Silueta de trono: respaldo alto, brazos, escalones."""
    def P(x, y): return (cx + x * s, cy + y * s)
    # respaldo
    d.polygon([P(-95, -330), P(95, -330), P(120, 60), P(-120, 60)], fill=val)
    d.ellipse([cx - 60 * s, cy - 395 * s, cx + 60 * s, cy - 300 * s], fill=val)  # remate
    # asiento y brazos
    d.rectangle([P(-170, 60), P(170, 120)], fill=val)
    d.rectangle([P(-185, -40), P(-140, 130)], fill=val)
    d.rectangle([P(140, -40), P(185, 130)], fill=val)
    # faldón y escalones
    d.polygon([P(-130, 120), P(130, 120), P(160, 260), P(-160, 260)], fill=val)
    for i, w_ in enumerate((210, 260, 310)):
        yy = 260 + i * 52
        d.rectangle([P(-w_, yy), P(w_, yy + 40)], fill=val)

def crown(d, cx, cy, s=1.0, val=235):
    pts = []
    base_y = cy + 60 * s
    top = [(-150, 0), (-110, -95), (-55, -15), (0, -120), (55, -15), (110, -95), (150, 0)]
    poly = [(cx + x * s, base_y + y * s) for x, y in top] + [(cx + 150 * s, base_y), (cx - 150 * s, base_y)]
    d.polygon(poly, fill=val)
    d.rectangle([cx - 150 * s, base_y, cx + 150 * s, base_y + 26 * s], fill=val)
    for x in (-110, 0, 110):
        d.ellipse([cx + x * s - 13 * s, cy - 130 * s, cx + x * s + 13 * s, cy - 104 * s], fill=val)

def finish(gray, name, hatch_alpha=24):
    img = duotono(gray)
    img = hatch(img, alpha=hatch_alpha)
    img.save(OUT + name)
    print("ok", name)

# ---------- CIELO (S1/S4/S5): gloria, rayos, trono sobre nubes ----------
g = Image.new("L", (W, H), 96)
gd = ImageDraw.Draw(g)
for y in range(H):  # degradado vertical: luz arriba
    v = int(150 - 90 * (y / H))
    gd.line([(0, y), (W, y)], fill=max(40, v))
g = add_light(g, rays((W, H), W // 2, 300, n=13, val=95))
g = screen(g, clouds(g, 1050, 1500, n=30, light=True))
g = multiply(g, dark_clouds_layer(1400, 1850, n=24))
gd = ImageDraw.Draw(g)
throne(gd, W // 2, 880, s=1.05, val=22)
g = g.filter(ImageFilter.GaussianBlur(1.2))
finish(g, "bg_cielo.png")

# primer plano cielo: volutas de nube oscuras abajo (parallax cercano)
fg = Image.new("RGBA", (W, H), (0, 0, 0, 0))
cl = clouds(fg, 1560, 1980, n=22, light=False, scale=1.25)
cld = ImageDraw.Draw(cl)
fg = Image.merge("RGBA", (Image.new("L", (W, H), 8), Image.new("L", (W, H), 5),
                          Image.new("L", (W, H), 2), cl.point(lambda v: int(v * 0.95))))
fg.save(OUT + "fg_nubes.png"); print("ok fg_nubes.png")

# ---------- TRONO (S2 héroe): corona + trono grande + alas ----------
g = Image.new("L", (W, H), 88)
gd = ImageDraw.Draw(g)
for y in range(H):
    v = int(160 - 100 * (y / H)); gd.line([(0, y), (W, y)], fill=max(36, v))
g = add_light(g, rays((W, H), W // 2, 330, n=15, val=110))
gd = ImageDraw.Draw(g)
# alas laterales (siluetas abstractas de plumas)
for side in (-1, 1):
    for i in range(5):
        x0 = W // 2 + side * (240 + i * 42)
        y0 = 700 + i * 58
        gd.polygon([(W // 2 + side * 180, 640), (x0 + side * 190, y0 - 120),
                    (x0 + side * 60, y0 + 130)], fill=30)
crown(gd, W // 2, 560, s=1.15, val=225)
throne(gd, W // 2, 1090, s=1.35, val=16)
g = screen(g, clouds(g, 1330, 1750, n=26, light=True))
g = g.filter(ImageFilter.GaussianBlur(1.2))
finish(g, "bg_trono.png")

# ---------- NACIONES: colinas, ciudad, torres y estandartes ----------
g = Image.new("L", (W, H), 110)
gd = ImageDraw.Draw(g)
for y in range(H):
    v = int(140 - 70 * (y / H)); gd.line([(0, y), (W, y)], fill=max(45, v))
g = add_light(g, rays((W, H), W // 2, 200, n=9, val=60))
gd = ImageDraw.Draw(g)
# colinas lejanas
gd.polygon([(0, 1150), (260, 980), (520, 1120), (800, 950), (1080, 1100), (1080, 1920), (0, 1920)], fill=52)
# ciudad silueta
base = 1420
random.seed(7)
x = 40
while x < W - 60:
    wdt = random.randint(70, 130); hgt = random.randint(140, 330)
    gd.rectangle([x, base - hgt, x + wdt, base], fill=26)
    if random.random() < 0.55:  # torre con remate
        gd.rectangle([x + wdt / 2 - 13, base - hgt - 90, x + wdt / 2 + 13, base - hgt], fill=26)
        gd.polygon([(x + wdt / 2 - 24, base - hgt - 88), (x + wdt / 2 + 24, base - hgt - 88),
                    (x + wdt / 2, base - hgt - 140)], fill=26)
    if random.random() < 0.5:  # estandarte
        px = x + wdt / 2
        gd.line([(px, base - hgt - 130), (px, base - hgt - 40)], fill=200, width=5)
        gd.polygon([(px, base - hgt - 130), (px + 52, base - hgt - 112), (px, base - hgt - 94)], fill=190)
    x += wdt + random.randint(8, 30)
gd.rectangle([0, base, W, H], fill=38)
# colina cercana oscura
gd.polygon([(0, 1620), (340, 1500), (720, 1600), (1080, 1520), (1080, 1920), (0, 1920)], fill=20)
g = g.filter(ImageFilter.GaussianBlur(1.1))
finish(g, "bg_naciones.png")

# ---------- TORMENTA: mar y oleaje ----------
g = Image.new("L", (W, H), 74)
gd = ImageDraw.Draw(g)
for y in range(H):
    v = int(105 - 55 * (y / H)); gd.line([(0, y), (W, y)], fill=max(30, v))
g = multiply(g, dark_clouds_layer(120, 620, n=30, scale=1.3))
gd = ImageDraw.Draw(g)
# relámpago: resplandor
gd.ellipse([700, 90, 1090, 420], fill=120)
g = g.filter(ImageFilter.GaussianBlur(30))
gd = ImageDraw.Draw(g)
# olas: arcos superpuestos
random.seed(11)
for fila in range(9):
    yb = 980 + fila * 115
    amp = 46 + fila * 9
    for x0 in range(-160, W + 160, 210):
        gd.arc([x0, yb - amp, x0 + 300, yb + amp], start=180, end=360, fill=26 + fila * 6, width=13)
        gd.arc([x0 + 40, yb - amp + 16, x0 + 260, yb + amp - 8], start=190, end=350, fill=120, width=5)
gd.rectangle([0, 1830, W, H], fill=22)
g = g.filter(ImageFilter.GaussianBlur(1.1))
finish(g, "bg_tormenta.png")

# lluvia (capa cercana con alfa)
rain = Image.new("RGBA", (W, H), (0, 0, 0, 0))
rd = ImageDraw.Draw(rain)
random.seed(23)
for _ in range(210):
    x = random.uniform(0, W); y = random.uniform(0, H); ln = random.uniform(46, 96)
    rd.line([(x, y), (x - ln * 0.32, y + ln)], fill=(240, 226, 190, random.randint(50, 110)), width=3)
rain.save(OUT + "fg_lluvia.png"); print("ok fg_lluvia.png")

# ---------- VIDA: camino al horizonte luminoso ----------
g = Image.new("L", (W, H), 104)
gd = ImageDraw.Draw(g)
for y in range(H):
    v = int(150 - 80 * (y / H)); gd.line([(0, y), (W, y)], fill=max(42, v))
g = add_light(g, rays((W, H), W // 2, 760, n=11, val=85))
gd = ImageDraw.Draw(g)
gd.ellipse([W // 2 - 120, 640, W // 2 + 120, 880], fill=215)  # sol en el horizonte
gd.polygon([(0, 900), (330, 800), (620, 880), (1080, 790), (1080, 1920), (0, 1920)], fill=58)
gd.polygon([(0, 1180), (420, 1060), (1080, 1150), (1080, 1920), (0, 1920)], fill=40)
# camino serpenteante (claro)
path = [(540, 1920), (470, 1650), (590, 1420), (505, 1200), (560, 1010), (540, 880)]
for i in range(len(path) - 1):
    w0 = 300 - i * 44; w1 = 300 - (i + 1) * 44
    gd.polygon([(path[i][0] - w0 / 2, path[i][1]), (path[i][0] + w0 / 2, path[i][1]),
                (path[i + 1][0] + w1 / 2, path[i + 1][1]), (path[i + 1][0] - w1 / 2, path[i + 1][1])], fill=150)
# figura pequeña caminando (silueta de espaldas)
fx, fy = 520, 1330
gd.ellipse([fx - 17, fy - 118, fx + 17, fy - 84], fill=14)
gd.polygon([(fx - 26, fy - 84), (fx + 26, fy - 84), (fx + 34, fy + 8), (fx - 34, fy + 8)], fill=14)
gd.polygon([(fx - 30, fy + 4), (fx - 6, fy + 4), (fx - 14, fy + 74), (fx - 38, fy + 74)], fill=14)
gd.polygon([(fx + 6, fy + 4), (fx + 30, fy + 4), (fx + 40, fy + 74), (fx + 16, fy + 74)], fill=14)
g = g.filter(ImageFilter.GaussianBlur(1.1))
finish(g, "bg_vida.png")
print("ARTE COMPLETO")
