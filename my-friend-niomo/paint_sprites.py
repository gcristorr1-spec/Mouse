#!/usr/bin/env python3
"""ÑIOMO — elfo aventurero ORIGINAL 48x64 (orden de Darrin 2026-12-07):
orejas puntiagudas, gorro y túnica verdes, cinturón con hebilla dorada,
botas marrones, pelo rubio con mechones, ojos con brillo, detalle a la vista.
Fotogramas: down/up/side x {0 reposo, 1 paso A, 2 paso B}. Diseño propio,
solo «inspirado en» el arquetipo del héroe elfo: sin activos de Nintendo."""
from PIL import Image, ImageDraw

OUT = "textures"
W, H = 48, 64
HAIR = (226, 178, 92, 255); HAIR_L = (246, 205, 125, 255); HAIR_D = (188, 138, 62, 255)
SKIN = (247, 207, 170, 255); SKIN_S = (232, 182, 140, 255)
EYE = (38, 52, 40, 255)
GREEN = (58, 148, 62, 255); GREEN_D = (38, 108, 46, 255); GREEN_L = (92, 184, 92, 255)
CREAM = (238, 228, 196, 255)
BELT = (110, 72, 38, 255); GOLD = (232, 192, 84, 255)
PANTS = (96, 78, 58, 255)
BOOT = (104, 66, 36, 255); BOOT_D = (76, 46, 24, 255)

def base():
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))

def orejas(d):
    # orejas puntiagudas que sobresalen a los lados (rasgo élfico)
    d.polygon([(13, 22), (4, 17), (7, 26), (13, 27)], fill=SKIN)
    d.polygon([(7, 21), (4, 17), (7, 26)], fill=SKIN_S)
    d.polygon([(35, 22), (44, 17), (41, 26), (35, 27)], fill=SKIN)
    d.polygon([(41, 21), (44, 17), (41, 26)], fill=SKIN_S)

def gorro(d):
    # gorro verde puntiagudo, con la punta caída hacia la izquierda
    d.polygon([(9, 14), (13, 2), (26, 0), (38, 6), (39, 14)], fill=GREEN)
    d.polygon([(26, 0), (38, 6), (30, 8), (20, 4)], fill=GREEN_L)
    d.polygon([(12, 3), (4, 1), (11, 10)], fill=GREEN_D)  # punta caída
    d.rectangle([9, 13, 39, 17], fill=GREEN_D)            # banda del gorro
    d.rectangle([9, 13, 39, 14], fill=GREEN_L)

def cara(d):
    d.rectangle([13, 14, 35, 31], fill=SKIN)
    d.rectangle([13, 28, 35, 31], fill=SKIN_S)
    for ex in (18, 28):  # ojos con brillo
        d.rectangle([ex, 21, ex + 3, 25], fill=EYE)
        d.rectangle([ex, 21, ex + 1, 22], fill=(255, 255, 255, 255))
        d.line([ex - 1, 20, ex + 4, 20], fill=HAIR_D)
    d.line([17, 18, 22, 18], fill=HAIR_D); d.line([27, 18, 32, 18], fill=HAIR_D)  # cejas
    d.rectangle([24, 26, 25, 27], fill=(214, 140, 105, 255))  # nariz
    d.arc([21, 26, 27, 31], 20, 160, fill=(178, 92, 74, 255))  # boca
    d.rectangle([14, 25, 17, 27], fill=(246, 165, 145, 255))  # mejillas
    d.rectangle([31, 25, 34, 27], fill=(246, 165, 145, 255))
    # pelo rubio asomando bajo el gorro (patillas con mechones)
    d.rectangle([13, 17, 15, 26], fill=HAIR); d.rectangle([33, 17, 35, 26], fill=HAIR)
    d.line([14, 19, 14, 25], fill=HAIR_D); d.line([34, 19, 34, 25], fill=HAIR_D)
    for x in (19, 24, 29):  # flequillo entre las cejas
        d.polygon([(x, 17), (x + 3, 17), (x + 1, 20)], fill=HAIR)

def tunica(d, fase=0, frente=True):
    d.rectangle([12, 32, 36, 50], fill=GREEN)
    d.rectangle([12, 32, 36, 34], fill=GREEN_L)
    d.rectangle([12, 46, 36, 50], fill=GREEN_D)         # bajo de la túnica
    if frente:
        d.polygon([(20, 32), (28, 32), (24, 38)], fill=CREAM)  # cuello en V (camisa)
        d.rectangle([12, 41, 36, 44], fill=BELT)        # cinturón
        d.rectangle([22, 41, 26, 44], fill=GOLD)        # hebilla
        d.line([13, 38, 35, 38], fill=GREEN_D)
    else:
        d.rectangle([12, 41, 36, 44], fill=BELT)
        d.line([15, 33, 33, 47], fill=BELT)             # correa cruzada trasera
    # brazos con vaivén (mangas verdes, manos de piel)
    sw = 0 if fase == 0 else (2 if fase == 1 else -2)
    d.rectangle([8, 33 - min(sw, 0), 12, 46 - min(sw, 0)], fill=GREEN)
    d.rectangle([8, 46 - min(sw, 0), 12, 49 - min(sw, 0)], fill=SKIN)
    d.rectangle([36, 33 + min(sw, 0), 40, 46 + min(sw, 0)], fill=GREEN)
    d.rectangle([36, 46 + min(sw, 0), 40, 49 + min(sw, 0)], fill=SKIN)

def piernas(d, fase, perfil=False):
    if not perfil:
        if fase == 0:
            d.rectangle([16, 50, 21, 59], fill=PANTS); d.rectangle([27, 50, 32, 59], fill=PANTS)
            d.rectangle([15, 59, 22, 64], fill=BOOT); d.rectangle([26, 59, 33, 64], fill=BOOT)
        elif fase == 1:
            d.rectangle([13, 50, 18, 58], fill=PANTS); d.rectangle([28, 50, 33, 59], fill=PANTS)
            d.rectangle([11, 58, 18, 62], fill=BOOT); d.rectangle([27, 59, 34, 64], fill=BOOT)
        else:
            d.rectangle([28, 50, 33, 58], fill=PANTS); d.rectangle([15, 50, 20, 59], fill=PANTS)
            d.rectangle([29, 58, 36, 62], fill=BOOT); d.rectangle([14, 59, 21, 64], fill=BOOT)
        d.line([17, 60, 20, 60], fill=BOOT_D); d.line([28, 60, 31, 60], fill=BOOT_D)  # cordones
    else:
        if fase == 0:
            d.rectangle([19, 50, 24, 59], fill=PANTS); d.rectangle([25, 50, 30, 59], fill=PANTS)
            d.rectangle([18, 59, 25, 64], fill=BOOT); d.rectangle([25, 59, 32, 64], fill=BOOT)
        elif fase == 1:
            d.rectangle([26, 50, 31, 58], fill=PANTS); d.rectangle([17, 50, 22, 59], fill=PANTS)
            d.rectangle([27, 58, 35, 62], fill=BOOT); d.rectangle([16, 59, 23, 64], fill=BOOT)
        else:
            d.rectangle([17, 50, 22, 58], fill=PANTS); d.rectangle([26, 50, 31, 59], fill=PANTS)
            d.rectangle([15, 58, 23, 62], fill=BOOT); d.rectangle([26, 59, 33, 64], fill=BOOT)

def front(fase):
    img = base(); d = ImageDraw.Draw(img)
    orejas(d); cara(d); gorro(d); tunica(d, fase); piernas(d, fase)
    return img

def back(fase):
    img = base(); d = ImageDraw.Draw(img)
    d.rectangle([13, 14, 35, 32], fill=HAIR)   # melena rubia trasera
    for x in range(15, 35, 4):
        d.line([x, 16, x - 1, 30], fill=HAIR_D)
    orejas(d)
    d.polygon([(9, 14), (13, 2), (26, 0), (38, 6), (39, 14)], fill=GREEN)  # gorro trasero
    d.polygon([(26, 0), (38, 6), (30, 8), (20, 4)], fill=GREEN_L)
    d.rectangle([9, 13, 39, 17], fill=GREEN_D)
    tunica(d, fase, frente=False); piernas(d, fase)
    return img

def side(fase):
    img = base(); d = ImageDraw.Draw(img)
    # oreja puntiaguda larga, hacia atrás (perfil élfico inconfundible)
    d.polygon([(20, 21), (6, 14), (10, 24), (20, 26)], fill=SKIN)
    d.polygon([(11, 20), (6, 14), (10, 24)], fill=SKIN_S)
    d.rectangle([18, 11, 36, 31], fill=SKIN)  # cara de perfil
    d.rectangle([18, 28, 36, 31], fill=SKIN_S)
    d.rectangle([14, 12, 20, 30], fill=HAIR)  # pelo trasero
    for y in range(15, 29, 4):
        d.line([15, y, 19, y], fill=HAIR_D)
    # gorro con la punta cayendo hacia atrás
    d.polygon([(15, 13), (20, 2), (34, 3), (38, 13)], fill=GREEN)
    d.polygon([(20, 2), (10, 0), (16, 9)], fill=GREEN_D)
    d.rectangle([15, 12, 38, 16], fill=GREEN_D)
    d.polygon([(24, 16), (27, 16), (25, 19)], fill=HAIR)  # flequillo
    d.rectangle([30, 20, 33, 24], fill=EYE)   # ojo
    d.rectangle([30, 20, 31, 21], fill=(255, 255, 255, 255))
    d.line([29, 18, 34, 18], fill=HAIR_D)     # ceja
    d.rectangle([35, 23, 36, 25], fill=SKIN_S)  # nariz
    d.arc([30, 24, 36, 29], 30, 150, fill=(178, 92, 74, 255))
    d.rectangle([29, 24, 32, 26], fill=(246, 165, 145, 255))
    # túnica de perfil
    d.rectangle([15, 32, 36, 50], fill=GREEN)
    d.rectangle([15, 32, 36, 34], fill=GREEN_L)
    d.rectangle([15, 46, 36, 50], fill=GREEN_D)
    d.rectangle([15, 41, 36, 44], fill=BELT)
    d.rectangle([24, 41, 28, 44], fill=GOLD)
    if fase == 1:
        d.rectangle([32, 34, 36, 46], fill=GREEN); d.rectangle([32, 46, 36, 49], fill=SKIN)
        d.rectangle([12, 34, 16, 45], fill=GREEN); d.rectangle([12, 45, 16, 48], fill=SKIN)
    elif fase == 2:
        d.rectangle([11, 34, 15, 46], fill=GREEN); d.rectangle([11, 46, 15, 49], fill=SKIN)
        d.rectangle([33, 34, 37, 45], fill=GREEN); d.rectangle([33, 45, 37, 48], fill=SKIN)
    else:
        d.rectangle([31, 34, 35, 46], fill=GREEN); d.rectangle([31, 46, 35, 49], fill=SKIN)
    piernas(d, fase, perfil=True)
    return img

for name, fn in [("down", front), ("up", back), ("side", side)]:
    for ph in (0, 1, 2):
        fn(ph).save(f"{OUT}/char_{name}_{ph}.png")
        print("ok", f"char_{name}_{ph}.png")
front(0).save(f"{OUT}/char.png")
print("Niomo, elfo aventurero original 48x64, listo")
