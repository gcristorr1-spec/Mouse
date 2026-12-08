#!/usr/bin/env python3
"""Piezas para la INTRO ANIMADA del logo (texturas/letras/): cada letra de
«ÑIOMO» por separado (mismo estilo del logo: degradado verde, trazo dorado
y marrón), la línea «My Friend», el gorro, las orejas, el anillo del toque
en el cristal y un destello. El juego las compone y anima en código."""
from PIL import Image, ImageDraw, ImageFont
import os

PROY = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(PROY, "textures", "letras")
os.makedirs(OUT, exist_ok=True)
F_BIG = "/usr/share/fonts/truetype/noto/NotoSansDisplay-Bold.ttf"
F_SMALL = "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"

def gradiente_texto(texto, fuente, top, bottom, stroke_layers):
    d0 = ImageDraw.Draw(Image.new("RGBA", (10, 10)))
    b = d0.textbbox((0, 0), texto, font=fuente, stroke_width=stroke_layers[0][0])
    w, h = b[2] - b[0] + 8, b[3] - b[1] + 8
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(out)
    for sw, col in stroke_layers:
        d.text((4 - b[0], 4 - b[1]), texto, font=fuente, fill=col, stroke_width=sw, stroke_fill=col)
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).text((4 - b[0], 4 - b[1]), texto, font=fuente, fill=255)
    grad = Image.new("RGBA", (w, h))
    gd = ImageDraw.Draw(grad)
    for yy in range(h):
        t = yy / max(h - 1, 1)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        gd.line([(0, yy), (w, yy)], fill=c)
    out.paste(grad, (0, 0), mask)
    return out

f_big = ImageFont.truetype(F_BIG, 252)
for i, ch in enumerate("ÑIOMO"):
    letra = gradiente_texto(ch, f_big, (146, 214, 92), (38, 110, 44),
                            [(16, (74, 44, 18, 255)), (8, (243, 197, 82, 255))])
    letra.save(os.path.join(OUT, "n%d.png" % i))
    print("letra", ch, letra.size)

# línea «My Friend» con espaciado y arco suave (igual que el logo)
linea = Image.new("RGBA", (1100, 210), (0, 0, 0, 0))
d = ImageDraw.Draw(linea)
f_small = ImageFont.truetype(F_SMALL, 92)
texto = "My Friend"
anchos = []
for ch in texto:
    b = d.textbbox((0, 0), ch, font=f_small, stroke_width=5)
    anchos.append(b[2] - b[0])
total = sum(anchos) + 10 * (len(texto) - 1)
import math
x = 550 - total / 2
for i, ch in enumerate(texto):
    t = (x + anchos[i] / 2 - 550) / max(total, 1)
    yy = 40 - 14 * math.sin(math.pi * (t + 0.5))
    d.text((x, yy), ch, font=f_small, fill=(255, 241, 205, 255), stroke_width=5, stroke_fill=(96, 58, 26, 255))
    x += anchos[i] + 10
linea.save(os.path.join(OUT, "myfriend.png"))
print("myfriend", linea.size)

# gorro de elfo (mismo dibujo del logo)
gorro = Image.new("RGBA", (340, 240), (0, 0, 0, 0))
dg = ImageDraw.Draw(gorro)
dg.polygon([(30, 190), (120, 40), (210, 66), (268, 150), (300, 196), (236, 205), (196, 120), (150, 96), (96, 196)],
           fill=(46, 125, 50, 255), outline=(27, 78, 32, 255))
dg.ellipse([8, 176, 316, 224], fill=(56, 142, 60, 255), outline=(27, 78, 32, 255))
dg.ellipse([286, 178, 322, 214], fill=(243, 197, 82, 255), outline=(146, 104, 30, 255))
dg.ellipse([128, 84, 176, 116], fill=(129, 199, 84, 255), outline=(46, 100, 40, 255))
dg.line([(134, 112), (170, 90)], fill=(46, 100, 40, 255), width=3)
gorro = gorro.rotate(-8, expand=True, resample=Image.BICUBIC)
gorro.save(os.path.join(OUT, "gorro.png"))
print("gorro", gorro.size)

# orejas puntiagudas
for nombre, espejo in [("oreja_i", False), ("oreja_d", True)]:
    o = Image.new("RGBA", (130, 90), (0, 0, 0, 0))
    do = ImageDraw.Draw(o)
    if not espejo:
        do.polygon([(122, 12), (4, 42), (122, 76)], fill=(243, 198, 152, 255), outline=(120, 76, 40, 255))
        do.polygon([(104, 28), (34, 44), (104, 62)], fill=(214, 138, 110, 255))
    else:
        do.polygon([(8, 12), (126, 42), (8, 76)], fill=(243, 198, 152, 255), outline=(120, 76, 40, 255))
        do.polygon([(26, 28), (96, 44), (26, 62)], fill=(214, 138, 110, 255))
    o.save(os.path.join(OUT, nombre + ".png"))

# anillo del toque en el cristal (onda suave)
a = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
da = ImageDraw.Draw(a)
da.ellipse([28, 28, 228, 228], outline=(255, 255, 255, 235), width=10)
da.ellipse([58, 58, 198, 198], outline=(255, 255, 255, 130), width=5)
a.save(os.path.join(OUT, "anillo.png"))

# destello de 4 puntas
e = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
de = ImageDraw.Draw(e)
cx = cy = 48
s = 44
de.polygon([(cx, cy - s), (cx + s * 0.26, cy - s * 0.26), (cx + s, cy), (cx + s * 0.26, cy + s * 0.26),
            (cx, cy + s), (cx - s * 0.26, cy + s * 0.26), (cx - s, cy), (cx - s * 0.26, cy - s * 0.26)],
           fill=(255, 222, 120, 255))
e.save(os.path.join(OUT, "destello.png"))
print("INTRO_TEX_OK")
