#!/usr/bin/env python3
"""Pinta todas las texturas pixel-art de la Aldea HD-2D de forma procedural.
Salida: textures/*.png (tileables o con alfa segun el caso)."""
import random
from PIL import Image, ImageDraw

random.seed(20261207)
OUT = "textures"

def save(img, name):
    img.save(f"{OUT}/{name}")
    print("ok", name, img.size)

def speckle(d, box, colors, n, size=1):
    x0, y0, x1, y1 = box
    for _ in range(n):
        x = random.randint(x0, x1 - size)
        y = random.randint(y0, y1 - size)
        d.rectangle([x, y, x + size - 1, y + size - 1], fill=random.choice(colors))

# ---------------------------------------------------------------- grass 128
img = Image.new("RGB", (128, 128), (74, 116, 44))
d = ImageDraw.Draw(img)
speckle(d, (0, 0, 128, 128), [(64, 102, 38), (86, 130, 52), (58, 94, 34)], 900)
for _ in range(260):  # briznas
    x, y = random.randint(0, 126), random.randint(0, 125)
    c = random.choice([(102, 150, 62), (118, 168, 74), (52, 88, 30)])
    d.line([x, y + 2, x + random.choice([-1, 0, 1]), y], fill=c)
save(img, "grass.png")

# ---------------------------------------------------------------- dirt (bajo el agua / orillas)
img = Image.new("RGB", (128, 128), (92, 74, 52))
d = ImageDraw.Draw(img)
speckle(d, (0, 0, 128, 128), [(80, 62, 42), (104, 86, 60), (70, 54, 36)], 800)
save(img, "dirt.png")

# ---------------------------------------------------------------- cobble 128
img = Image.new("RGB", (128, 128), (52, 46, 42))
d = ImageDraw.Draw(img)
for row in range(4):
    for col in range(4):
        off = 16 if row % 2 else 0
        x = (col * 32 + off) % 128
        y = row * 32
        tone = random.randint(-8, 10)
        base = (118 + tone, 108 + tone, 98 + tone)
        d.rounded_rectangle([x + 2, y + 3, x + 29, y + 29], 7, fill=base)
        d.rounded_rectangle([x + 4, y + 5, x + 27, y + 16], 6,
                            fill=(base[0] + 16, base[1] + 15, base[2] + 13))
        # envolver piedras que cruzan el borde para que sea tileable
        if x + 29 >= 128:
            d.rounded_rectangle([x - 126, y + 3, x - 99, y + 29], 7, fill=base)
speckle(d, (0, 0, 128, 128), [(70, 62, 54), (140, 130, 116)], 260)
save(img, "cobble.png")

# ---------------------------------------------------------------- stone wall 128
img = Image.new("RGB", (128, 128), (58, 52, 48))
d = ImageDraw.Draw(img)
rows = [(0, 30), (32, 62), (64, 94), (96, 127)]
for ri, (y0, y1) in enumerate(rows):
    off = 32 if ri % 2 else 0
    for col in range(3):
        x0 = (col * 64 + off) % 128 - 32
        tone = random.randint(-10, 8)
        base = (112 + tone, 104 + tone, 94 + tone)
        d.rectangle([x0 + 2, y0 + 2, x0 + 61, y1 - 2], fill=base)
        d.rectangle([x0 + 2, y0 + 2, x0 + 61, y0 + 8],
                    fill=(base[0] + 18, base[1] + 17, base[2] + 15))
        d.rectangle([x0 + 2, y1 - 8, x0 + 61, y1 - 2],
                    fill=(base[0] - 22, base[1] - 21, base[2] - 18))
speckle(d, (0, 0, 128, 128), [(84, 76, 66), (134, 124, 110)], 300)
save(img, "stone_wall.png")

# ---------------------------------------------------------------- plaster 64
img = Image.new("RGB", (64, 64), (232, 214, 182))
d = ImageDraw.Draw(img)
speckle(d, (0, 0, 64, 64), [(222, 202, 168), (240, 224, 196), (210, 190, 156)], 260)
save(img, "plaster.png")

# ---------------------------------------------------------------- wood 64
img = Image.new("RGB", (64, 64), (104, 72, 44))
d = ImageDraw.Draw(img)
for x in range(0, 64, 16):
    tone = random.randint(-8, 8)
    d.rectangle([x, 0, x + 15, 63], fill=(104 + tone, 72 + tone // 2, 44))
    d.rectangle([x + 15, 0, x + 15, 63], fill=(64, 44, 26))
    for _ in range(5):
        gx = x + random.randint(2, 12)
        d.line([gx, 0, gx + random.choice([-1, 1]), 63], fill=(88, 58, 34))
save(img, "wood.png")

# ---------------------------------------------------------------- roofs 64
def roof(base, dark, light, name):
    img = Image.new("RGB", (64, 64), dark)
    d = ImageDraw.Draw(img)
    for row in range(4):
        y = row * 16
        off = 8 if row % 2 else 0
        for col in range(5):
            x = col * 16 + off - 8
            tone = random.randint(-7, 7)
            d.rectangle([x + 1, y + 6, x + 14, y + 15], fill=(base[0] + tone, base[1] + tone, base[2] + tone))
            d.rectangle([x + 1, y + 6, x + 14, y + 9], fill=light)
    save(img, name)

roof((148, 74, 52), (96, 44, 32), (178, 100, 70), "roof_red.png")
roof((62, 74, 110), (38, 46, 74), (88, 102, 140), "roof_blue.png")
roof((70, 62, 54), (44, 38, 32), (96, 88, 76), "roof_dark.png")

# ---------------------------------------------------------------- leaves 128 (opaca, para copas/arbustos)
img = Image.new("RGB", (128, 128), (44, 76, 30))
d = ImageDraw.Draw(img)
for _ in range(240):
    x, y = random.randint(0, 120), random.randint(0, 120)
    r = random.randint(3, 7)
    c = random.choice([(56, 96, 38), (70, 116, 46), (38, 64, 26), (88, 134, 56)])
    d.ellipse([x, y, x + r, y + r], fill=c)
speckle(d, (0, 0, 128, 128), [(104, 152, 66), (30, 54, 22)], 240)
save(img, "leaves.png")

# ---------------------------------------------------------------- window 32x48 (emisiva)
img = Image.new("RGB", (32, 48), (58, 40, 26))
d = ImageDraw.Draw(img)
g = Image.new("RGB", (24, 40))
gd = ImageDraw.Draw(g)
for y in range(40):
    t = y / 39.0
    gd.line([0, y, 23, y], fill=(int(255 - 60 * t), int(196 - 66 * t), int(96 - 40 * t)))
img.paste(g, (4, 4))
d.rectangle([14, 4, 17, 43], fill=(58, 40, 26))
d.rectangle([4, 21, 27, 24], fill=(58, 40, 26))
d.rectangle([0, 0, 31, 47], outline=(46, 32, 20), width=2)
# brillo calido en una esquina
d.rectangle([6, 6, 12, 14], fill=(255, 232, 170))
save(img, "window.png")

# ---------------------------------------------------------------- tuft (alfa) 32x32
img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
for i in range(11):
    x = 3 + i * 3 + random.randint(-1, 1)
    h = random.randint(12, 27)
    c = random.choice([(86, 138, 52, 255), (104, 158, 62, 255), (66, 112, 40, 255)])
    d.line([x, 31, x + random.choice([-3, -1, 1, 3]), 31 - h], fill=c, width=2)
save(img, "tuft.png")

# ---------------------------------------------------------------- flower tuft (alfa)
img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
for i in range(7):
    x = 4 + i * 4
    d.line([x, 31, x, 16], fill=(70, 118, 44, 255), width=2)
for (x, y, c) in [(6, 12, (240, 120, 140)), (15, 9, (250, 210, 90)),
                  (24, 13, (240, 130, 110)), (11, 15, (250, 240, 250)),
                  (21, 16, (240, 120, 140))]:
    d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=c + (255,))
save(img, "flowers.png")

# ---------------------------------------------------------------- character sprite 36x48 (alfa)
img = Image.new("RGBA", (36, 48), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
HAIR = (146, 74, 44, 255); HAIR_D = (116, 54, 32, 255)
SKIN = (246, 205, 168, 255)
COAT = (238, 178, 62, 255); COAT_D = (206, 148, 44, 255)
SCARF = (84, 148, 158, 255)
PANTS = (74, 84, 116, 255); BOOT = (84, 56, 36, 255)
# moños laterales
d.ellipse([3, 6, 11, 16], fill=HAIR); d.ellipse([25, 6, 33, 16], fill=HAIR)
d.ellipse([4, 7, 9, 13], fill=HAIR_D); d.ellipse([27, 7, 32, 13], fill=HAIR_D)
# pelo trasero
d.rectangle([7, 8, 29, 26], fill=HAIR)
# cara
d.rectangle([10, 10, 26, 24], fill=SKIN)
# flequillo
d.rectangle([7, 6, 29, 12], fill=HAIR)
d.rectangle([7, 12, 12, 15], fill=HAIR); d.rectangle([24, 12, 29, 15], fill=HAIR)
# ojos y mejillas
d.rectangle([13, 17, 15, 20], fill=(40, 30, 26, 255))
d.rectangle([21, 17, 23, 20], fill=(40, 30, 26, 255))
d.rectangle([11, 21, 14, 22], fill=(244, 160, 140, 255))
d.rectangle([22, 21, 25, 22], fill=(244, 160, 140, 255))
d.rectangle([17, 22, 19, 23], fill=(196, 110, 84, 255))
# bufanda
d.rectangle([10, 24, 26, 28], fill=SCARF)
d.rectangle([22, 28, 26, 33], fill=SCARF)
# abrigo amarillo
d.rectangle([8, 28, 28, 40], fill=COAT)
d.rectangle([8, 28, 28, 30], fill=COAT_D)
d.rectangle([17, 30, 19, 40], fill=COAT_D)
d.rectangle([5, 29, 8, 38], fill=COAT); d.rectangle([28, 29, 31, 38], fill=COAT)
d.rectangle([5, 38, 8, 40], fill=SKIN); d.rectangle([28, 38, 31, 40], fill=SKIN)
# piernas y botas
d.rectangle([11, 40, 16, 45], fill=PANTS); d.rectangle([20, 40, 25, 45], fill=PANTS)
d.rectangle([10, 45, 17, 48], fill=BOOT); d.rectangle([19, 45, 26, 48], fill=BOOT)
save(img, "char.png")

# ---------------------------------------------------------------- bird (alfa) 32x16
img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.polygon([(2, 10), (12, 3), (16, 9), (20, 3), (30, 10), (20, 8), (16, 11), (12, 8)],
          fill=(30, 26, 30, 235))
save(img, "bird.png")

# ---------------------------------------------------------------- kite (alfa) 24x24
img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.polygon([(12, 1), (21, 10), (12, 23), (3, 10)], fill=(216, 92, 60, 255))
d.polygon([(12, 1), (21, 10), (12, 12)], fill=(240, 130, 84, 255))
d.polygon([(12, 12), (3, 10), (12, 23)], fill=(188, 70, 44, 255))
save(img, "kite.png")

# ---------------------------------------------------------------- rain streak (alfa) 8x32
img = Image.new("RGBA", (8, 32), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.line([4, 2, 3, 29], fill=(200, 220, 245, 130), width=2)
d.line([4, 2, 4, 12], fill=(230, 240, 255, 180), width=1)
save(img, "rain.png")

# ---------------------------------------------------------------- foam streaks (alfa, para el agua) 128
img = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
for _ in range(46):
    x, y = random.randint(0, 110), random.randint(0, 126)
    ln = random.randint(6, 18)
    a = random.randint(50, 130)
    d.line([x, y, x + ln, y], fill=(210, 230, 245, a), width=1)
save(img, "foam.png")

# ---------------------------------------------------------------- cloth stripes 32 (ropa tendida)
img = Image.new("RGB", (32, 32), (226, 228, 230))
d = ImageDraw.Draw(img)
for y in range(0, 32, 8):
    d.rectangle([0, y, 31, y + 3], fill=(188, 74, 64))
save(img, "cloth_red.png")
img = Image.new("RGB", (32, 32), (96, 128, 178))
d = ImageDraw.Draw(img)
speckle(d, (0, 0, 32, 32), [(84, 114, 164), (110, 142, 192)], 90)
save(img, "cloth_blue.png")
img = Image.new("RGB", (32, 32), (238, 234, 224))
d = ImageDraw.Draw(img)
speckle(d, (0, 0, 32, 32), [(226, 220, 206)], 60)
save(img, "cloth_white.png")

print("todas las texturas listas")

# ---------------------------------------------------------------- water surface (opaca) 128
img = Image.new("RGB", (128, 128), (46, 92, 138))
d = ImageDraw.Draw(img)
random.seed(7)
for _ in range(90):
    x, y = random.randint(0, 120), random.randint(0, 127)
    ln = random.randint(6, 22)
    col = random.choice([(70, 120, 165), (90, 140, 185), (60, 105, 150)])
    d.line([x, y, x + ln, y], fill=col, width=1)
for _ in range(40):
    x, y = random.randint(0, 112), random.randint(0, 127)
    ln = random.randint(5, 16)
    d.line([x, y, x + ln, y], fill=(205, 228, 246), width=1)
for _ in range(50):
    x, y = random.randint(0, 127), random.randint(0, 127)
    d.point((x, y), fill=(225, 240, 252))
save(img, "water.png")
