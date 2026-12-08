#!/usr/bin/env python3
"""Logo «My Friend Ñiomo» pintado con PIL: letras cálidas de cuento,
gorro de elfo sobre la Ñ, orejas puntiagudas, hojas y el propio Ñiomo
(sprite del juego) asomando. Salida: logo.png del proyecto + copia en
your_files para que Darrin lo vea."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import math, os

W, H = 1100, 660
PROY = os.path.dirname(os.path.abspath(__file__))
F_BIG = "/usr/share/fonts/truetype/noto/NotoSansDisplay-Bold.ttf"
F_SMALL = "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"

img = Image.new("RGBA", (W, H), (0, 0, 0, 0))

# ---------------- utilidades ----------------
def texto_espaciado(base, centro_x, y, texto, fuente, fill, stroke_w, stroke_fill, arco=0.0):
    d = ImageDraw.Draw(base)
    anchos = []
    for ch in texto:
        b = d.textbbox((0, 0), ch, font=fuente, stroke_width=stroke_w)
        anchos.append(b[2] - b[0])
    total = sum(anchos) + 10 * (len(texto) - 1)
    x = centro_x - total / 2
    for i, ch in enumerate(texto):
        t = (x + anchos[i] / 2 - centro_x) / max(total, 1)
        yy = y - arco * math.sin(math.pi * (t + 0.5))
        d.text((x, yy), ch, font=fuente, fill=fill, stroke_width=stroke_w, stroke_fill=stroke_fill)
        x += anchos[i] + 10

def gradiente_texto(texto, fuente, top, bottom, stroke_layers):
    """Devuelve una imagen RGBA con el texto: trazos (de fuera a dentro) y relleno degradado."""
    d0 = ImageDraw.Draw(Image.new("RGBA", (10, 10)))
    b = d0.textbbox((0, 0), texto, font=fuente, stroke_width=stroke_layers[0][0])
    w, h = b[2] - b[0] + 8, b[3] - b[1] + 8
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(out)
    for sw, col in stroke_layers:
        d.text((4 - b[0], 4 - b[1]), texto, font=fuente, fill=col, stroke_width=sw, stroke_fill=col)
    # degradado vertical recortado por la silueta del texto sin trazo
    mask = Image.new("L", (w, h), 0)
    dm = ImageDraw.Draw(mask)
    dm.text((4 - b[0], 4 - b[1]), texto, font=fuente, fill=255)
    grad = Image.new("RGBA", (w, h))
    for yy in range(h):
        t = yy / max(h - 1, 1)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        ImageDraw.Draw(grad).line([(0, yy), (w, yy)], fill=c)
    out.paste(grad, (0, 0), mask)
    return out

# ---------------- sombra suave ----------------
sombra = Image.new("RGBA", (W, H), (0, 0, 0, 0))
ds = ImageDraw.Draw(sombra)
f_big = ImageFont.truetype(F_BIG, 252)
f_small = ImageFont.truetype(F_SMALL, 92)
ds.text((W / 2, 218), "ÑIOMO", font=f_big, anchor="ma", fill=(30, 20, 8, 160), stroke_width=16, stroke_fill=(30, 20, 8, 160))
sombra = sombra.filter(ImageFilter.GaussianBlur(7))
img.alpha_composite(sombra, (6, 10))

# ---------------- «My Friend» ----------------
texto_espaciado(img, W / 2, 96, "My Friend", f_small, (255, 241, 205, 255), 5, (96, 58, 26, 255), arco=14)

# ---------------- «ÑIOMO» con degradado verde ----------------
niomo = gradiente_texto("ÑIOMO", f_big, (146, 214, 92), (38, 110, 44),
                        [(16, (74, 44, 18, 255)), (8, (243, 197, 82, 255))])
img.alpha_composite(niomo, (int(W / 2 - niomo.width / 2), 196))

# ---------------- orejas puntiagudas ----------------
d = ImageDraw.Draw(img)
cy = 355
for sx in (-1, 1):
    bx = W / 2 + sx * 452
    punta = (bx + sx * 74, cy - 6)
    d.polygon([(bx, cy - 34), punta, (bx, cy + 30)], fill=(243, 198, 152, 255), outline=(120, 76, 40, 255))
    d.polygon([(bx + sx * 8, cy - 16), (bx + sx * 48, cy - 4), (bx + sx * 8, cy + 14)], fill=(214, 138, 110, 255))

# ---------------- gorro de elfo sobre la Ñ ----------------
gorro = Image.new("RGBA", (340, 240), (0, 0, 0, 0))
dg = ImageDraw.Draw(gorro)
dg.polygon([(30, 190), (120, 40), (210, 66), (268, 150), (300, 196), (236, 205), (196, 120), (150, 96), (96, 196)],
           fill=(46, 125, 50, 255), outline=(27, 78, 32, 255))
dg.ellipse([8, 176, 316, 224], fill=(56, 142, 60, 255), outline=(27, 78, 32, 255))
dg.ellipse([286, 178, 322, 214], fill=(243, 197, 82, 255), outline=(146, 104, 30, 255))
# hoja en el gorro
dg.ellipse([128, 84, 176, 116], fill=(129, 199, 84, 255), outline=(46, 100, 40, 255))
dg.line([(134, 112), (170, 90)], fill=(46, 100, 40, 255), width=3)
gorro = gorro.rotate(-8, expand=True, resample=Image.BICUBIC)
img.alpha_composite(gorro, (int(W / 2 - 468), 92))

# ---------------- Ñiomo asomando (sprite real del juego) ----------------
spr = Image.open(os.path.join(PROY, "textures", "char_down_0.png")).convert("RGBA")
spr = spr.resize((192, 256), Image.NEAREST)
img.alpha_composite(spr, (W - 218, H - 268))

# ---------------- hojas y destellos ----------------
def hoja(x, y, s, ang, col):
    himg = Image.new("RGBA", (60, 60), (0, 0, 0, 0))
    dh = ImageDraw.Draw(himg)
    dh.ellipse([8, 18, 52, 42], fill=col)
    dh.line([(10, 40), (50, 20)], fill=(30, 80, 30, 255), width=3)
    himg = himg.resize((int(60 * s), int(60 * s)), Image.NEAREST).rotate(ang, expand=True, resample=Image.BICUBIC)
    img.alpha_composite(himg, (x, y))

def destello(x, y, s, col=(255, 220, 120, 255)):
    d2 = ImageDraw.Draw(img)
    d2.polygon([(x, y - s), (x + s * 0.28, y - s * 0.28), (x + s, y), (x + s * 0.28, y + s * 0.28),
                (x, y + s), (x - s * 0.28, y + s * 0.28), (x - s, y), (x - s * 0.28, y - s * 0.28)], fill=col)

hoja(70, 470, 1.1, 24, (96, 175, 74, 255))
hoja(150, 520, 0.8, -30, (129, 199, 84, 255))
hoja(W - 330, 120, 0.9, 50, (96, 175, 74, 255))
destello(120, 190, 20)
destello(W - 120, 300, 15)
destello(210, 420, 13)
destello(W - 300, 520, 17)

img.save(os.path.join(PROY, "logo.png"))
img.save(os.path.expanduser("~/workspace/your_files/my-friend-niomo-logo.png"))
print("LOGO_OK", img.size)
