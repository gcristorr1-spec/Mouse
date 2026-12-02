#!/usr/bin/env python3
"""Generador de sprites pixel art para ARMADURA DE DIOS (Godot 2D).
Arte original dibujado por codigo pixel a pixel con PIL. Sin assets externos.
Sin antialiasing: solo rectangulos, elipses y poligonos de PIL (no suavizados).
"""
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sprites")
os.makedirs(OUT, exist_ok=True)

# ---------- helpers ----------
def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))

def R(d, x, y, w, h, c):
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=c)

def save(img, name):
    img.save(os.path.join(OUT, name))
    print(f"{name}: {img.size[0]}x{img.size[1]}")

# Paletas
BLUE=(38,84,180,255); BLUE_D=(24,52,124,255); BLUE_L=(90,140,230,255)
METAL=(168,172,184,255); METAL_D=(104,108,124,255); METAL_L=(220,224,236,255)
GOLD=(240,184,32,255); GOLD_D=(176,124,16,255); GOLD_L=(255,224,110,255)
SILVER=(210,216,228,255); SKIN=(240,196,148,255); SKIN_D=(208,152,104,255)
BROWN=(110,68,32,255); BROWN_D=(72,42,18,255); RED=(200,32,36,255); RED_D=(140,18,22,255)
WHITE=(245,245,245,255); BLACK=(16,16,20,255)

# ---------- CABALLERO ----------
def draw_knight(img, ox, variant, pose, fi):
    """Dibuja un frame de 32x32 en offset ox. variant: 'a' o 'b'."""
    d = ImageDraw.Draw(img)
    x = ox
    bob = 0
    if pose == "idle": bob = 0 if fi == 0 else 1
    if pose == "hurt": x -= 2  # inclinado atras
    y = bob
    gold_armor = (variant == "b")
    helm = GOLD if gold_armor else METAL
    helm_d = GOLD_D if gold_armor else METAL_D
    helm_l = GOLD_L if gold_armor else METAL_L
    torso = GOLD if gold_armor else BLUE
    torso_d = GOLD_D if gold_armor else BLUE_D
    torso_l = GOLD_L if gold_armor else BLUE_L

    # --- piernas / botas segun pose ---
    if pose == "run":
        if fi % 2 == 0:  # pierna der adelante, izq atras
            R(d, x+11, y+22, 4, 6, BLUE_D); R(d, x+15, y+27, 5, 3, BROWN_D)  # boot fwd
            R(d, x+18, y+22, 4, 5, BLUE_D); R(d, x+17, y+26, 5, 3, BROWN_D)
        else:
            R(d, x+17, y+22, 4, 6, BLUE_D); R(d, x+20, y+27, 5, 3, BROWN_D)
            R(d, x+10, y+22, 4, 5, BLUE_D); R(d, x+7, y+26, 5, 3, BROWN_D)
    elif pose == "jump":
        if fi == 0:
            R(d, x+11, y+21, 4, 5, BLUE_D); R(d, x+10, y+25, 5, 3, BROWN_D)
            R(d, x+18, y+21, 4, 6, BLUE_D); R(d, x+19, y+26, 5, 3, BROWN_D)
        else:
            R(d, x+11, y+22, 4, 6, BLUE_D); R(d, x+9, y+27, 5, 3, BROWN_D)
            R(d, x+18, y+20, 4, 5, BLUE_D); R(d, x+20, y+24, 5, 3, BROWN_D)
    elif pose == "hurt":
        R(d, x+12, y+22, 4, 7, BLUE_D); R(d, x+10, y+28, 6, 3, BROWN_D)
        R(d, x+19, y+22, 4, 7, BLUE_D); R(d, x+19, y+28, 6, 3, BROWN_D)
    else:  # idle, attack, block
        R(d, x+12, y+22, 4, 7, BLUE_D); R(d, x+11, y+28, 6, 3, BROWN_D)
        R(d, x+18, y+22, 4, 7, BLUE_D); R(d, x+18, y+28, 6, 3, BROWN_D)

    # --- torso ---
    R(d, x+11, y+12, 11, 11, torso)
    R(d, x+11, y+12, 3, 11, torso_l)
    R(d, x+19, y+12, 3, 11, torso_d)
    R(d, x+11, y+20, 11, 3, BROWN)  # cinturon
    R(d, x+15, y+20, 3, 3, GOLD)   # hebilla
    if gold_armor:
        R(d, x+14, y+14, 5, 5, GOLD_L); R(d, x+15, y+15, 3, 3, RED)  # gema/cruz coraza
        R(d, x+16, y+13, 1, 7, GOLD_D); R(d, x+13, y+16, 7, 1, GOLD_D)
    else:
        R(d, x+16, y+13, 1, 6, WHITE); R(d, x+14, y+15, 5, 1, WHITE)  # cruz tunica

    # --- cabeza / casco (mirando a la derecha) ---
    R(d, x+12, y+3, 10, 9, SKIN)            # rostro
    R(d, x+19, y+7, 3, 2, SKIN)             # nariz/perfil der
    R(d, x+10, y+1, 13, 5, helm)            # casco
    R(d, x+10, y+1, 13, 2, helm_l)
    R(d, x+10, y+5, 3, 7, helm_d)           # guarda trasera
    R(d, x+20, y+5, 3, 3, helm)             # visera frente
    R(d, x+18, y+7, 2, 2, BLACK)            # ojo
    R(d, x+12, y+11, 10, 1, helm_d)         # borde inferior casco
    if gold_armor:  # cresta roja del yelmo
        R(d, x+14, y-2 if y>=2 else y, 3, 3, RED)
        R(d, x+13, y+0, 6, 2, RED); R(d, x+18, y+0, 3, 2, RED_D)
        if y == 0:
            R(d, x+14, 0, 4, 1, RED)
    if pose == "hurt":
        R(d, x+18, y+10, 3, 1, RED)  # gesto dolor / sangre leve en mejilla (marca)

    # --- brazo trasero (izq) ---
    R(d, x+8, y+13, 4, 7, torso_d); R(d, x+8, y+19, 4, 3, SKIN_D)

    # --- espada y brazo delantero segun pose ---
    sword_blade = SILVER; guard = GOLD
    if pose == "attack":
        if fi == 0:  # espada atras (arriba-atras)
            R(d, x+22, y+13, 4, 6, torso); R(d, x+24, y+17, 3, 3, SKIN)
            d.polygon([(x+26,y+16),(x+18,y+4),(x+21,y+3),(x+28,y+13)], fill=sword_blade)
            R(d, x+23, y+14, 5, 2, guard)
        elif fi == 1:  # espada extendida al frente
            R(d, x+21, y+13, 5, 4, torso); R(d, x+25, y+13, 3, 3, SKIN)
            R(d, x+27, y+12, 2, 5, guard)
            R(d, x+29, y+13, 3, 3, sword_blade)  # punta sale del frame lo maximo posible
            # hoja larga dibujada hasta el borde
            d.rectangle([x+28, y+13, x+31, y+15], fill=sword_blade)
        else:  # regreso (espada bajando)
            R(d, x+21, y+13, 4, 6, torso); R(d, x+23, y+18, 3, 3, SKIN)
            d.polygon([(x+25,y+20),(x+30,y+27),(x+28,y+28),(x+23,y+22)], fill=sword_blade)
            R(d, x+22, y+19, 5, 2, guard)
    elif pose == "block":
        R(d, x+21, y+13, 4, 5, torso); R(d, x+24, y+14, 3, 3, SKIN)
        # escudo al frente (cubre torso derecho)
        R(d, x+24, y+9, 7, 15, METAL_D); R(d, x+25, y+10, 5, 13, METAL)
        R(d, x+26, y+11, 3, 11, METAL_L)
        R(d, x+27, y+12, 1, 9, RED); R(d, x+25, y+16, 5, 1, RED)  # cruz del escudo
        # espada baja detras del escudo
        d.polygon([(x+23,y+18),(x+27,y+25),(x+25,y+26),(x+21,y+20)], fill=sword_blade)
    elif pose == "jump":
        R(d, x+21, y+11, 4, 6, torso); R(d, x+23, y+10, 3, 3, SKIN)
        d.polygon([(x+25,y+10),(x+30,y+3),(x+31,y+5),(x+27,y+12)], fill=sword_blade)
        R(d, x+22, y+11, 5, 2, guard)
    elif pose == "hurt":
        R(d, x+21, y+14, 4, 6, torso_d); R(d, x+23, y+19, 3, 3, SKIN)
        d.polygon([(x+25,y+20),(x+29,y+27),(x+27,y+28),(x+23,y+22)], fill=sword_blade)
    else:  # idle / run: espada en mano hacia abajo-adelante
        R(d, x+21, y+13, 4, 6, torso); R(d, x+23, y+18, 3, 3, SKIN)
        d.polygon([(x+25,y+19),(x+30,y+26),(x+28,y+27),(x+23,y+21)], fill=sword_blade)
        R(d, x+22, y+18, 5, 2, guard); R(d, x+21, y+16, 3, 3, BROWN_D)  # empuñadura

def knight_sheet(variant, pose, frames):
    img = new(32 * frames, 32)
    for i in range(frames):
        draw_knight(img, i * 32, variant, pose, i)
    return img

for var in ("a", "b"):
    save(knight_sheet(var, "idle", 2), f"knight_{var}_idle.png")
    save(knight_sheet(var, "run", 4), f"knight_{var}_run.png")
    save(knight_sheet(var, "jump", 2), f"knight_{var}_jump.png")
    save(knight_sheet(var, "attack", 3), f"knight_{var}_attack.png")
    save(knight_sheet(var, "block", 1), f"knight_{var}_block.png")
    save(knight_sheet(var, "hurt", 1), f"knight_{var}_hurt.png")

# ---------- ENEMIGOS ----------
def draw_skeleton(img, ox, fi):
    d = ImageDraw.Draw(img); x = ox
    BONE=(238,238,230,255); BONE_D=(188,188,178,255)
    step = fi % 2
    # piernas
    if step == 0:
        R(d,x+7,22,3,7,BONE); R(d,x+6,28,5,3,BONE_D)
        R(d,x+14,22,3,6,BONE); R(d,x+15,27,5,3,BONE_D)
    else:
        R(d,x+14,22,3,7,BONE); R(d,x+14,28,5,3,BONE_D)
        R(d,x+7,22,3,6,BONE); R(d,x+5,27,5,3,BONE_D)
    # pelvis y costillas
    R(d,x+7,20,10,3,BONE_D)
    for r in range(3):
        R(d,x+6,11+r*3,12,2,BONE)
    R(d,x+11,10,2,11,BONE_D)  # columna
    # brazos
    R(d,x+3,12,3,8,BONE); R(d,x+18,12,3,8,BONE)
    R(d,x+2,19,4,3,BONE_D); R(d,x+18,19,4,3,BONE_D)
    # craneo
    R(d,x+5,1,14,9,BONE); R(d,x+7,9,10,3,BONE_D)
    R(d,x+7,4,4,4,BLACK); R(d,x+14,4,4,4,BLACK)
    R(d,x+8,5,2,2,RED); R(d,x+15,5,2,2,RED)  # ojos rojos
    R(d,x+11,7,2,2,BONE_D)  # nariz
    for t in range(3): R(d,x+8+t*3,10,1,2,BLACK)  # dientes

img = new(48, 32)
for i in range(2): draw_skeleton(img, i*24, i)
save(img, "skeleton.png")

def draw_goblin(img, ox, fi):
    d = ImageDraw.Draw(img); x = ox
    G=(84,176,64,255); G_D=(52,124,40,255); G_L=(140,216,110,255)
    step = fi % 2
    if step == 0:
        R(d,x+7,20,4,5,G_D); R(d,x+6,24,6,3,BROWN_D)
        R(d,x+14,20,4,4,G_D); R(d,x+15,23,6,3,BROWN_D)
    else:
        R(d,x+14,20,4,5,G_D); R(d,x+14,24,6,3,BROWN_D)
        R(d,x+7,20,4,4,G_D); R(d,x+5,23,6,3,BROWN_D)
    # taparrabos y torso
    R(d,x+7,17,11,4,BROWN); R(d,x+9,20,6,3,BROWN_D)
    R(d,x+7,10,11,8,G); R(d,x+7,10,3,8,G_L); R(d,x+15,10,3,8,G_D)
    R(d,x+10,16,5,2,(220,200,60,255))  # cinturon
    # brazos con garra / daga en frame alterno no: brazo fijo
    R(d,x+3,11,4,7,G_D); R(d,x+2,17,4,3,G)
    R(d,x+18,11,4,7,G_D); R(d,x+19,17,4,3,G)
    R(d,x+21,13,2,7,SILVER)  # daga pequeña
    # cabeza + orejas puntiagudas
    R(d,x+6,2,13,9,G); R(d,x+6,2,13,2,G_L)
    d.polygon([(x+6,y) if False else (x+6,4),(x+0,1),(x+1,6),(x+6,7)], fill=G_D)  # oreja izq
    d.polygon([(x+18,4),(x+24,1),(x+23,6),(x+18,7)], fill=G_D)  # oreja der
    R(d,x+8,5,3,3,(255,220,60,255)); R(d,x+15,5,3,3,(255,220,60,255))  # ojos amarillos
    R(d,x+9,6,1,1,BLACK); R(d,x+16,6,1,1,BLACK)
    R(d,x+10,9,6,1,G_D); R(d,x+11,9,1,2,WHITE); R(d,x+14,9,1,2,WHITE)  # boca/dientes

img = new(48, 28)
for i in range(2): draw_goblin(img, i*24, i)
save(img, "goblin.png")

def draw_bat(img, ox, fi):
    d = ImageDraw.Draw(img); x = ox
    P=(92,52,140,255); P_D=(56,30,92,255); P_L=(140,100,190,255)
    if fi == 0:  # alas arriba
        d.polygon([(x+8,7),(x+0,0),(x+1,6),(x+4,4),(x+5,8)], fill=P_D)
        d.polygon([(x+16,7),(x+24,0),(x+23,6),(x+20,4),(x+19,8)], fill=P_D)
    else:  # alas abajo
        d.polygon([(x+8,8),(x+0,15),(x+2,9),(x+5,12),(x+6,9)], fill=P_D)
        d.polygon([(x+16,8),(x+24,15),(x+22,9),(x+19,12),(x+18,9)], fill=P_D)
    R(d,x+8,5,8,7,P); R(d,x+9,4,6,2,P_L)
    R(d,x+8,3,3,3,P_D); R(d,x+13,3,3,3,P_D)  # orejas
    R(d,x+9,7,2,2,RED); R(d,x+13,7,2,2,RED)  # ojos
    R(d,x+10,10,4,1,WHITE)  # colmillos linea
    R(d,x+10,10,1,2,WHITE); R(d,x+13,10,1,2,WHITE)

img = new(48, 16)
for i in range(2): draw_bat(img, i*24, i)
save(img, "bat.png")

# ---------- DRAGONES (mirando a la IZQUIERDA) ----------
def draw_dragon(img, ox, w, h, fi, body, belly, wing, horn=None, crest=None):
    d = ImageDraw.Draw(img)
    sx = w / 128.0; sy = h / 96.0
    def X(v): return int(ox + v * sx)
    def Y(v): return int(v * sy)
    def RW(v): return max(2, int(v * sx))
    def RH(v): return max(2, int(v * sy))
    dark = tuple(max(0, c-50) for c in body[:3]) + (255,)
    light = tuple(min(255, c+45) for c in body[:3]) + (255,)
    # cola a la derecha con punta
    d.polygon([(X(78),Y(52)),(X(122),Y(38)),(X(126),Y(48)),(X(84),Y(62))], fill=body)
    d.polygon([(X(122),Y(38)),(X(128),Y(44)),(X(122),Y(50))], fill=dark)  # pua cola
    # cuerpo
    d.ellipse([X(34),Y(38),X(88),Y(72)], fill=body)
    d.ellipse([X(42),Y(52),X(80),Y(71)], fill=belly)  # panza
    for i in range(4):  # lineas panza
        R(d, X(48+i*7), Y(54), RW(1), RH(15), dark)
    # patas
    R(d, X(42), Y(68), RW(8), RH(18), dark); R(d, X(38), Y(84), RW(13), RH(4), dark)
    R(d, X(70), Y(68), RW(8), RH(18), dark); R(d, X(66), Y(84), RW(13), RH(4), dark)
    for cx in (38, 66):
        for t in range(3): R(d, X(cx+t*4), Y(83), RW(2), RH(5), (240,240,230,255))
    # cuello y cabeza a la izquierda
    d.polygon([(X(44),Y(44)),(X(16),Y(26)),(X(24),Y(18)),(X(50),Y(34))], fill=body)
    R(d, X(4), Y(14), RW(26), RH(16), body)       # cabeza
    R(d, X(2), Y(22), RW(14), RH(8), light)       # hocico
    R(d, X(2), Y(28), RW(20), RH(3), dark)        # boca
    for t in range(3): R(d, X(4+t*5), Y(29), RW(2), RH(4), WHITE)  # dientes
    R(d, X(7), Y(24), RW(3), RH(2), BLACK)        # fosa nasal
    R(d, X(10), Y(17), RW(6), RH(6), (255,200,40,255)); R(d, X(12), Y(19), RW(2), RH(2), BLACK)  # ojo
    R(d, X(8), Y(12), RW(16), RH(3), dark)        # ceja
    if horn:
        d.polygon([(X(24),Y(14)),(X(34),Y(2)),(X(28),Y(16))], fill=horn)
        d.polygon([(X(16),Y(13)),(X(20),Y(3)),(X(21),Y(14))], fill=horn)
    if crest:
        for i in range(4):
            d.polygon([(X(30+i*10),Y(34-i*2)),(X(36+i*10),Y(22-i*2)),(X(38+i*10),Y(36-i*2))], fill=crest)
    # ala: arriba / abajo
    if fi == 0:
        d.polygon([(X(56),Y(42)),(X(72),Y(4)),(X(84),Y(26)),(X(96),Y(8)),(X(94),Y(44)),(X(74),Y(34))], fill=wing)
        d.polygon([(X(58),Y(40)),(X(72),Y(10)),(X(80),Y(30))], fill=dark)
    else:
        d.polygon([(X(56),Y(44)),(X(84),Y(30)),(X(98),Y(48)),(X(88),Y(62)),(X(66),Y(54))], fill=wing)
        d.polygon([(X(60),Y(46)),(X(82),Y(36)),(X(88),Y(50))], fill=dark)
    # espinas dorsales
    for i in range(5):
        d.polygon([(X(52+i*7),Y(38)),(X(56+i*7),Y(30)),(X(59+i*7),Y(39))], fill=dark)

def dragon_sheet(w, h, body, belly, wing, name, horn=None, crest=None):
    img = new(w*2, h)
    for i in range(2): draw_dragon(img, i*w, w, h, i, body, belly, wing, horn, crest)
    save(img, name)

dragon_sheet(128, 96, (56,160,60,255), (220,200,120,255), (40,120,90,255), "dragon1.png")
dragon_sheet(160, 112, (150,28,28,255), (230,170,90,255), (110,20,36,255), "dragon2.png", horn=(230,220,200,255))
dragon_sheet(192, 128, (28,26,34,255), (200,160,60,255), (52,48,66,255), "dragon3.png", horn=GOLD, crest=GOLD)

# ---------- OTROS ----------
# fireball
img = new(16, 16); d = ImageDraw.Draw(img)
d.polygon([(0,8),(5,4),(5,12)], fill=(230,90,10,255))
d.ellipse([4,2,15,14], fill=(245,110,10,255))
d.ellipse([6,4,13,12], fill=(255,170,20,255))
d.ellipse([8,6,12,11], fill=(255,230,120,255))
save(img, "fireball.png")

# coin 2 frames
img = new(24, 12); d = ImageDraw.Draw(img)
for i, wdt in enumerate((10, 4)):
    cx = i*12 + 6
    d.ellipse([cx-wdt//2, 1, cx+wdt//2, 11], fill=GOLD)
    d.ellipse([cx-wdt//2+1, 2, cx+wdt//2-1, 10], fill=GOLD_L)
    if wdt > 4:
        R(d, cx, 3, 1, 6, GOLD_D); R(d, cx-2, 5, 5, 1, GOLD_D)  # cruz
    else:
        R(d, cx, 3, 1, 6, GOLD_D)
save(img, "coin.png")

# hearts: forma por filas
HEART_ROWS = ["01100110","11111111","11111111","11111111","01111110","00111100","00011000","00000000"]
# escala a 14x14 aprox usando mapa 7x6
HEART_MAP = [
    ".XX.XX.",
    "XXXXXXX",
    "XXXXXXX",
    "XXXXXXX",
    ".XXXXX.",
    "..XXX..",
    "...X...",
]
def draw_heart(name, fillc, outline_only=False):
    img = new(14, 14); d = ImageDraw.Draw(img)
    for r, row in enumerate(HEART_MAP):
        for c, ch in enumerate(row):
            if ch == "X":
                x, y = c*2, r*2
                if outline_only:
                    edge = (r==0 or c==0 or c==6 or HEART_MAP[r][c-1]=="." if c>0 else True)
                    # contorno: pinta solo si vecino es '.' o borde
                    neigh = []
                    for dr, dc in ((-1,0),(1,0),(0,-1),(0,1)):
                        rr, cc = r+dr, c+dc
                        neigh.append(not (0 <= rr < len(HEART_MAP) and 0 <= cc < 7 and HEART_MAP[rr][cc]=="X"))
                    col = (150,150,158,255) if any(neigh) else (0,0,0,0)
                    if col[3]: R(d, x, y, 2, 2, col)
                else:
                    R(d, x, y, 2, 2, fillc)
    if not outline_only:
        R(d, 2, 2, 2, 2, (255,140,140,255))  # brillo
    save(img, name)
draw_heart("heart.png", (225,30,45,255))
draw_heart("heart_empty.png", None, outline_only=True)

# ---------- ICONOS 24x24 ----------
def icon_base():
    img = new(24, 24); return img, ImageDraw.Draw(img)

img, d = icon_base()  # cinturon
R(d,2,9,20,7,BROWN); R(d,2,9,20,2,BROWN_D); R(d,9,8,6,9,GOLD); R(d,11,10,2,5,BROWN_D); R(d,4,12,3,2,GOLD_L); R(d,17,12,3,2,GOLD_L)
save(img, "icon_cinturon.png")

img, d = icon_base()  # coraza
d.polygon([(5,3),(19,3),(21,8),(19,20),(12,22),(5,20),(3,8)], fill=GOLD)
d.polygon([(5,3),(19,3),(20,7),(12,9),(4,7)], fill=GOLD_L)
R(d,11,6,2,12,GOLD_D); R(d,7,10,10,2,GOLD_D)  # cruz
R(d,5,18,14,2,GOLD_D)
save(img, "icon_coraza.png")

img, d = icon_base()  # calzado (bota/sandalia)
R(d,7,2,6,12,BROWN); R(d,7,12,12,5,BROWN); R(d,5,16,16,4,BROWN_D)  # bota
R(d,7,2,6,3,GOLD); R(d,9,5,2,7,GOLD_L)  # correas doradas / ala de sandalia
R(d,13,13,5,2,BROWN_D)
save(img, "icon_calzado.png")

img, d = icon_base()  # escudo
d.polygon([(4,2),(20,2),(20,12),(12,22),(4,12)], fill=METAL)
d.polygon([(6,4),(18,4),(18,11),(12,19),(6,11)], fill=BLUE)
R(d,11,5,2,11,WHITE); R(d,8,8,8,2,WHITE)  # cruz
save(img, "icon_escudo.png")

img, d = icon_base()  # yelmo
R(d,6,8,12,10,METAL); R(d,4,6,16,4,METAL_L); R(d,11,2,2,6,RED); R(d,8,1,8,2,RED)  # cresta
R(d,11,10,2,8,METAL_D); R(d,7,12,3,2,BLACK); R(d,14,12,3,2,BLACK)  # visera/ojos
R(d,5,17,14,2,METAL_D)
save(img, "icon_yelmo.png")

img, d = icon_base()  # espada
d.polygon([(15,1),(19,1),(10,14),(8,12)], fill=SILVER)  # hoja diagonal
R(d,6,13,6,3,GOLD); R(d,4,16,4,4,BROWN_D); R(d,3,19,3,3,GOLD)  # guarda, mango, pomo
R(d,16,2,1,8,METAL_L)
save(img, "icon_espada.png")

# ---------- TILES 48x16 ----------
def tile_sheet(name, top, surf, fill, fill_d, deco):
    img = new(48, 16); d = ImageDraw.Draw(img)
    # [0] superficie
    R(d,0,0,16,16,fill); R(d,0,0,16,4,surf)
    for px,py in deco: R(d,px,py,2,2,fill_d)
    R(d,2,6,3,2,fill_d); R(d,10,10,3,2,fill_d); R(d,5,13,2,2,fill_d)
    # [1] relleno
    R(d,16,0,16,16,fill)
    R(d,18,3,3,2,fill_d); R(d,26,7,3,2,fill_d); R(d,20,12,3,2,fill_d); R(d,29,13,2,2,fill_d)
    # [2] plataforma flotante
    R(d,32,4,16,8,fill); R(d,32,4,16,3,surf); R(d,32,11,16,1,fill_d); R(d,35,8,3,2,fill_d); R(d,42,7,3,2,fill_d)
    save(img, name)

tile_sheet("tile_bosque.png", (240,240,240,0), (64,176,52,255), (122,78,40,255), (90,54,26,255), [(3,8),(12,5)])
# nota: top arg no usado como color; superficie ya aplicada con surf
# Regenerar bosque correctamente (surf= hierba) -> se corrige abajo en verificacion si hace falta
tile_sheet("tile_ruinas.png", (240,240,240,0), (110,150,90,255), (142,144,152,255), (100,102,110,255), [(4,7),(11,12)])
tile_sheet("tile_fuego.png", (240,240,240,0), (255,110,20,255), (52,44,52,255), (30,26,32,255), [(3,9),(12,6)])

# Correccion tile_bosque/tile_ruinas/tile_fuego: la funcion usa surf como franja superior (correcto):
# bosque surf=hierba verde, ruinas surf=musgo, fuego surf=vetas lava. Quedan coherentes.

# ---------- FONDOS 480x270 ----------
def gradient(d, w, h, top, bot):
    for y in range(h):
        t = y / max(1, h-1)
        c = tuple(int(top[i] + (bot[i]-top[i])*t) for i in range(3)) + (255,)
        d.line([(0,y),(w,y)], fill=c)

# bosque lejos
img = Image.new("RGBA", (480,270), (0,0,0,255)); d = ImageDraw.Draw(img)
gradient(d,480,270,(120,190,235),(210,235,250))
d.ellipse([400,18,446,64], fill=(255,244,180,255))  # sol
d.polygon([(0,170),(90,90),(180,170)], fill=(110,150,120,255))
d.polygon([(130,170),(250,70),(370,170)], fill=(90,135,110,255))
d.polygon([(300,170),(410,95),(480,150),(480,170)], fill=(110,150,120,255))
R(d,0,168,480,102,(70,130,70,255))  # bosque lejano
for x in range(0,480,18):
    hh = 26 + (x*37 % 22)
    d.polygon([(x,172),(x+9,172-hh),(x+18,172)], fill=(52,110,58,255))
R(d,0,225,480,45,(58,118,54,255))
save(img, "bg_bosque_lejos.png")

# bosque cerca (transparente)
img = new(480,270); d = ImageDraw.Draw(img)
for (tx, th) in [(6,210),(38,170),(420,200),(452,165)]:
    R(d,tx+10,270-th+40,8, th, (60,40,22,255))  # tronco
    d.polygon([(tx,270-th+50),(tx+14,270-th),(tx+28,270-th+50)], fill=(22,64,30,255))
    d.polygon([(tx-6,270-th+80),(tx+14,270-th+28),(tx+34,270-th+80)], fill=(28,80,38,255))
R(d,0,258,480,12,(22,64,30,255))
for x in range(0,480,26): d.polygon([(x,262),(x+5,246),(x+10,262)], fill=(28,80,38,255))
save(img, "bg_bosque_cerca.png")

# ruinas lejos
img = Image.new("RGBA", (480,270), (0,0,0,255)); d = ImageDraw.Draw(img)
gradient(d,480,270,(240,140,70),(250,205,140))
d.ellipse([36,26,86,76], fill=(255,220,150,255))
R(d,0,215,480,55,(150,110,80,255))
# castillo en ruinas
R(d,185,120,110,95,(128,120,118,255)); R(d,175,95,26,120,(110,102,100,255)); R(d,280,105,24,110,(110,102,100,255))
R(d,175,95,26,10,(88,82,80,255)); R(d,280,105,24,10,(88,82,80,255))
R(d,228,165,24,50,(60,50,48,255))  # puerta
R(d,205,135,14,20,(60,50,48,255)); R(d,258,135,14,20,(60,50,48,255))  # ventanas
d.polygon([(185,120),(225,88),(250,120)], fill=(96,90,88,255))  # techo roto parcial
R(d,150,200,40,15,(100,94,92,255)); R(d,320,205,48,10,(100,94,92,255))  # escombros
save(img, "bg_ruinas_lejos.png")

# ruinas cerca (transparente)
img = new(480,270); d = ImageDraw.Draw(img)
for (cx, chh, broken) in [(28,190,False),(92,130,True),(392,175,False),(448,120,True)]:
    R(d,cx,270-chh,30,chh,(70,68,74,255)); R(d,cx-4,270-chh,38,10,(86,84,90,255))
    R(d,cx-4,262,38,8,(86,84,90,255))
    for yy in range(270-chh+22, 255, 26): R(d,cx,yy,30,3,(56,54,60,255))
    if broken: d.polygon([(cx,270-chh),(cx+30,270-chh+16),(cx+8,270-chh+22)], fill=(0,0,0,0))
R(d,0,260,480,10,(70,68,74,255))
save(img, "bg_ruinas_cerca.png")

# fuego lejos
img = Image.new("RGBA", (480,270), (0,0,0,255)); d = ImageDraw.Draw(img)
gradient(d,480,270,(70,14,14),(150,50,26))
d.ellipse([390,20,430,60], fill=(255,150,60,255))
d.polygon([(40,220),(130,80),(220,220)], fill=(52,36,40,255))  # volcan
d.polygon([(108,108),(130,80),(152,108),(140,118),(130,106),(120,118)], fill=(255,110,20,255))  # lava crater
d.polygon([(122,118),(130,106),(138,150),(132,220),(126,150)], fill=(255,90,16,255))  # rio lava
d.polygon([(300,220),(390,110),(480,220)], fill=(44,30,34,255))
d.polygon([(372,132),(390,110),(408,132)], fill=(255,110,20,255))
R(d,0,218,480,52,(36,26,30,255))
for x in range(10,480,52): R(d,x,232+(x%30),18,3,(255,110,20,255))  # vetas lava suelo
save(img, "bg_fuego_lejos.png")

# fuego cerca (transparente)
img = new(480,270); d = ImageDraw.Draw(img)
d.polygon([(0,270),(0,190),(60,150),(110,210),(130,270)], fill=(22,18,22,255))
d.polygon([(480,270),(480,180),(420,140),(370,205),(350,270)], fill=(22,18,22,255))
R(d,0,252,480,18,(22,18,22,255))
for x in range(0,480,34): d.polygon([(x,254),(x+10,232),(x+20,254)], fill=(28,22,28,255))
for x in range(24,480,68): R(d,x,246,10,3,(255,110,20,255))  # vetas lava
save(img, "bg_fuego_cerca.png")

print("OK - sprites generados en", OUT)
