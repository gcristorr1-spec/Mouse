#!/usr/bin/env python3
"""Genera las texturas pixel art del prototipo 3D (PIL, paletas fijas, ruido con semilla)."""
import random
from PIL import Image, ImageDraw

OUT = "texturas"
S = 32  # tamaño base


def ruido(base, tonos, n=90, semilla=1, tam=S):
    rnd = random.Random(semilla)
    img = Image.new("RGB", (tam, tam), base)
    d = ImageDraw.Draw(img)
    for _ in range(n):
        x, y = rnd.randrange(tam), rnd.randrange(tam)
        d.point((x, y), fill=rnd.choice(tonos))
    return img


def guardar(img, nombre):
    img.save(f"{OUT}/{nombre}.png")
    print("textura:", nombre)


# --- Mundo ---
g = ruido((86, 148, 56), [(74, 128, 46), (98, 164, 66), (66, 116, 40), (110, 176, 76)], 160, 11)
guardar(g, "hierba")
t = ruido((146, 104, 62), [(128, 90, 52), (162, 120, 74), (116, 80, 46)], 110, 12)
guardar(t, "tierra")
m = ruido((122, 82, 46), [(104, 68, 38), (140, 98, 56)], 40, 13)
d = ImageDraw.Draw(m)
for y in (0, 10, 21, 31):
    d.line([(0, y), (31, y)], fill=(84, 56, 30))
guardar(m, "madera")
p = ruido((128, 128, 134), [(108, 108, 114), (148, 148, 154), (96, 96, 104)], 80, 14)
d = ImageDraw.Draw(p)
d.line([(0, 15), (31, 15)], fill=(92, 92, 98)); d.line([(15, 0), (15, 15)], fill=(92, 92, 98)); d.line([(8, 16), (8, 31)], fill=(92, 92, 98)); d.line([(24, 16), (24, 31)], fill=(92, 92, 98))
guardar(p, "piedra")
h = ruido((52, 110, 44), [(42, 94, 36), (66, 128, 54), (36, 82, 30)], 150, 15)
guardar(h, "hoja")

# --- Caballero ---
a = ruido((58, 92, 168), [(46, 76, 146), (74, 110, 188), (96, 128, 205)], 60, 21)
d = ImageDraw.Draw(a)
d.rectangle([0, 0, 31, 3], fill=(212, 175, 55))   # borde dorado superior
d.rectangle([0, 28, 31, 31], fill=(40, 62, 120))
guardar(a, "armadura")
guardar(ruido((168, 44, 44), [(146, 34, 34), (190, 60, 56)], 50, 22), "tela")
guardar(ruido((232, 184, 148), [(214, 164, 128), (240, 198, 164)], 30, 23), "piel")
guardar(ruido((206, 198, 226), [(226, 220, 240), (178, 172, 198)], 50, 24), "acero")
guardar(ruido((216, 178, 60), [(196, 156, 44), (238, 202, 92)], 40, 25), "oro")
guardar(ruido((56, 60, 74), [(44, 48, 60), (70, 76, 92)], 40, 26), "oscuro")

# --- Enemigos ---
guardar(ruido((228, 224, 208), [(206, 200, 182), (240, 238, 226)], 50, 31), "hueso")
e = ruido((62, 142, 62), [(50, 120, 50), (80, 164, 76), (44, 104, 44)], 70, 32)
d = ImageDraw.Draw(e)
for y in range(4, 32, 8):  # franjas de escamas
    d.line([(0, y), (31, y)], fill=(44, 104, 44))
guardar(e, "escama")
guardar(ruido((120, 52, 140), [(100, 40, 120), (142, 70, 162)], 50, 33), "ala")

# --- Escudo de la fe: azul con cruz dorada (32x32) ---
s = Image.new("RGB", (32, 32), (40, 70, 150))
d = ImageDraw.Draw(s)
d.rectangle([0, 0, 31, 31], outline=(216, 178, 60), width=3)
d.rectangle([13, 6, 18, 26], fill=(232, 192, 70))
d.rectangle([7, 11, 24, 16], fill=(232, 192, 70))
guardar(s, "escudo")

# --- Iconos HUD (con alfa) ---
cor = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
d = ImageDraw.Draw(cor)
d.polygon([(8, 14), (1, 7), (1, 3), (4, 1), (8, 4), (12, 1), (15, 3), (15, 7)], fill=(224, 48, 60, 255))
d.point((4, 4), fill=(255, 150, 150, 255)); d.point((5, 3), fill=(255, 150, 150, 255))
cor.save(f"{OUT}/corazon.png"); print("textura: corazon")

iesp = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
d = ImageDraw.Draw(iesp)
d.line([(3, 13), (11, 5)], fill=(220, 224, 232, 255), width=2)
d.line([(11, 5), (14, 2)], fill=(220, 224, 232, 255), width=2)
d.line([(8, 8), (11, 11)], fill=(216, 178, 60, 255), width=2)
d.line([(3, 13), (5, 15)], fill=(120, 82, 46, 255), width=2)
iesp.save(f"{OUT}/icono_espada.png"); print("textura: icono_espada")

iesc = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
d = ImageDraw.Draw(iesc)
d.rectangle([3, 2, 12, 13], fill=(40, 70, 150, 255), outline=(216, 178, 60, 255))
d.line([(8, 4), (8, 12)], fill=(232, 192, 70, 255)); d.line([(5, 7), (11, 7)], fill=(232, 192, 70, 255))
iesc.save(f"{OUT}/icono_escudo.png"); print("textura: icono_escudo")

print("OK: texturas generadas")
