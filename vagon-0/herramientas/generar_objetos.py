#!/usr/bin/env python3
"""Objetos grandes de inventario creados en casa: llave dorada antigua y
maletin de cuero (cerrado / entreabierto / abierto con la nota dentro)."""
import math, random
from PIL import Image, ImageDraw, ImageFilter

random.seed(5)
# ---------- LLAVE ----------
W = H = 900
img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(img, "RGBA")
# resplandor
for r in range(330, 0, -12):
    d.ellipse([W/2-r, H/2-r, W/2+r, H/2+r], fill=(255, 190, 80, int(26*(1-r/330))))
oro = (206, 158, 62); oro_claro = (246, 205, 110); oro_oscuro = (140, 102, 34)
# anillo / cabeza de la llave (izquierda)
cx, cy, R = 265, 450, 165
d.ellipse([cx-R, cy-R, cx+R, cy+R], outline=oro_oscuro, width=58)
d.ellipse([cx-R, cy-R, cx+R, cy+R], outline=oro, width=44)
d.ellipse([cx-R+8, cy-R-6, cx+R-8, cy+R-14], outline=oro_claro, width=13)
d.ellipse([cx-58, cy-58, cx+58, cy+58], outline=oro, width=26)  # adorno interior
# vastago
d.rounded_rectangle([cx+120, cy-34, 790, cy+34], radius=30, fill=oro)
d.rounded_rectangle([cx+120, cy-34, 790, cy-6], radius=14, fill=oro_claro)
d.rectangle([cx+150, cy+16, 780, cy+34], fill=oro_oscuro)
# collar
d.rounded_rectangle([470, cy-58, 530, cy+58], radius=16, fill=oro_oscuro)
d.rounded_rectangle([482, cy-58, 512, cy+58], radius=12, fill=oro_claro)
# dientes
d.rounded_rectangle([640, cy+20, 700, cy+150], radius=12, fill=oro)
d.rounded_rectangle([716, cy+20, 790, cy+205], radius=12, fill=oro)
d.rectangle([716, cy+20, 790, cy+52], fill=oro_claro)
# desgaste / manchas
for _ in range(240):
    x, y = random.uniform(90, 800), random.uniform(280, 660)
    r = random.uniform(2, 9)
    d.ellipse([x-r, y-r, x+r, y+r], fill=(110, 78, 30, random.randint(30, 90)))
img = img.filter(ImageFilter.GaussianBlur(0.7))
img.save("/home/hatch/workspace/vagon-0/textures/llave_grande.png")
print("OK llave_grande")

# ---------- MALETIN ----------
def cuero(d, caja, base=(96, 62, 38)):
    d.rounded_rectangle(caja, radius=42, fill=base)
    for _ in range(900):
        x = random.uniform(caja[0]+8, caja[2]-8); y = random.uniform(caja[1]+8, caja[3]-8)
        v = random.randint(-16, 18)
        d.point((x, y), fill=(base[0]+v, base[1]+v, base[2]+v, 160))
    for _ in range(26):  # aranazos
        x, y = random.uniform(caja[0]+30, caja[2]-140), random.uniform(caja[1]+20, caja[3]-20)
        d.line([x, y, x+random.uniform(30, 130), y+random.uniform(-14, 14)], fill=(60, 38, 22, 110), width=2)

def maletin(apertura, nombre):
    # apertura 0 cerrado, 0.5 entreabierto, 1 abierto con nota
    img = Image.new("RGBA", (1100, 900), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    for r in range(430, 0, -14):
        d.ellipse([550-r, 470-r*0.8, 550+r, 470+r*0.8], fill=(255, 200, 120, int(22*(1-r/430))))
    # tapa: sube y se inclina segun apertura
    alto_tapa = 300 - apertura * 215
    y_tapa = 250 - apertura * 165
    if apertura > 0.05:  # interior oscuro visible
        d.rounded_rectangle([150, y_tapa+alto_tapa-40, 950, 560], radius=36, fill=(38, 24, 16))
        d.rounded_rectangle([185, y_tapa+alto_tapa-15, 915, 545], radius=28, fill=(74, 48, 30))
    cuero(d, [140, y_tapa, 960, y_tapa+alto_tapa], (104, 68, 42))
    d.rounded_rectangle([140, y_tapa, 960, y_tapa+alto_tapa], radius=42, outline=(52, 34, 20), width=10)
    # correas de la tapa
    for x in (300, 760):
        d.rectangle([x, y_tapa+6, x+56, y_tapa+alto_tapa-6], fill=(70, 44, 26))
        d.rectangle([x+6, y_tapa+6, x+20, y_tapa+alto_tapa-6], fill=(120, 82, 50))
    if apertura > 0.45:  # la nota dentro, asomando
        nota = Image.open("/home/hatch/workspace/vagon-0/textures/carta_nota2.png").resize((430, 565))
        nota = nota.rotate(4, resample=Image.BILINEAR, expand=True)
        img.paste(nota, (345, int(300 - apertura*70)), nota)
        d = ImageDraw.Draw(img, "RGBA")
    # cuerpo inferior
    cuero(d, [140, 520, 960, 810], (92, 58, 36))
    d.rounded_rectangle([140, 520, 960, 810], radius=42, outline=(48, 30, 18), width=10)
    for x in (300, 760):
        d.rectangle([x, 526, x+56, 804], fill=(66, 42, 25))
        d.rectangle([x+6, 526, x+20, 804], fill=(114, 78, 48))
    # asa
    d.arc([430, 150 - apertura*165, 670, 330 - apertura*165], start=180, end=360, fill=(52, 34, 20), width=30)
    d.arc([430, 150 - apertura*165, 670, 330 - apertura*165], start=180, end=360, fill=(120, 82, 50), width=13)
    # cerradura dorada
    ly = 505 if apertura < 0.1 else 545
    d.rounded_rectangle([505, ly, 595, ly+92], radius=14, fill=(196, 150, 58), outline=(110, 80, 28), width=6)
    d.ellipse([532, ly+22, 568, ly+58], fill=(40, 28, 14))
    d.rectangle([543, ly+44, 557, ly+76], fill=(40, 28, 14))
    img = img.filter(ImageFilter.GaussianBlur(0.6))
    img.save(f"/home/hatch/workspace/vagon-0/textures/{nombre}.png")
    print("OK", nombre)

maletin(0.0, "maletin_cerrado")
maletin(0.5, "maletin_entreabierto")
maletin(1.0, "maletin_abierto")
