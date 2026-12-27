#!/usr/bin/env python3
"""Pinta TODAS las texturas de FOBIA con PIL — ley de arte de Darrin:
viejo y descuidado, tétrico. Óxido, pintura pelada, manchas, rayaduras,
carteles amarillentos y rasgados. Sin assets externos."""
import math, random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

random.seed(1907)

import os
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "textures")
os.makedirs(SALIDA, exist_ok=True)
FUENTE = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FUENTE_N = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"

def F(tam, bold=True):
    return ImageFont.truetype(FUENTE if bold else FUENTE_N, tam)

def ruido(img, cantidad=900, alpha=40):
    d = ImageDraw.Draw(img, "RGBA")
    w, h = img.size
    for _ in range(cantidad):
        x, y = random.uniform(0, w), random.uniform(0, h)
        r = random.uniform(1, 5)
        c = random.choice([(0, 0, 0), (20, 14, 8), (60, 50, 30)])
        d.ellipse([x - r, y - r, x + r, y + r], fill=c + (random.randint(10, alpha),))
    return img

def manchas(img, n=14, oscuro=True):
    d = ImageDraw.Draw(img, "RGBA")
    w, h = img.size
    for _ in range(n):
        x, y = random.uniform(0, w), random.uniform(0, h)
        rw, rh = random.uniform(20, 130), random.uniform(14, 90)
        c = (10, 8, 4) if oscuro else (90, 70, 30)
        d.ellipse([x - rw, y - rh, x + rw, y + rh], fill=c + (random.randint(18, 60),))
    return img

def oxido(img, n=16):
    """Chorros de óxido verticales desde arriba/bordes."""
    d = ImageDraw.Draw(img, "RGBA")
    w, h = img.size
    for _ in range(n):
        x = random.uniform(0, w)
        largo = random.uniform(30, h * 0.8)
        ancho = random.uniform(2, 9)
        for i in range(int(largo)):
            a = int(120 * (1 - i / largo) * random.uniform(0.5, 1.0))
            tono = random.choice([(122, 62, 24), (96, 44, 16), (140, 78, 30)])
            d.line([x + random.uniform(-1.5, 1.5), i, x + random.uniform(-1.5, 1.5), i + 1],
                   fill=tono + (max(0, a),), width=max(1, int(ancho * (1 - i / largo) + 0.5)))
        d.ellipse([x - ancho, -4, x + ancho, 10], fill=(110, 54, 18, 150))
    return img

def rayaduras(img, n=26):
    d = ImageDraw.Draw(img, "RGBA")
    w, h = img.size
    for _ in range(n):
        x, y = random.uniform(0, w), random.uniform(0, h)
        dx, dy = random.uniform(-70, 70), random.uniform(-16, 16)
        d.line([x, y, x + dx, y + dy], fill=(200, 200, 190, random.randint(30, 90)), width=1)
    return img

def peladuras(img, n=12, base=(70, 74, 70)):
    d = ImageDraw.Draw(img, "RGBA")
    w, h = img.size
    for _ in range(n):
        x, y = random.uniform(0, w), random.uniform(0, h)
        pts = []
        for a in range(7):
            ang = a / 7 * math.tau
            r = random.uniform(6, 26)
            pts.append((x + math.cos(ang) * r, y + math.sin(ang) * r * 0.7))
        d.polygon(pts, fill=base + (random.randint(120, 200),))
        d.line(pts + [pts[0]], fill=(30, 26, 20, 160), width=1)
    return img

def guardar(img, nombre):
    img.convert("RGB").save(os.path.join(SALIDA, nombre), quality=92)
    print("textura:", nombre, img.size)

# ---------------------------------------------------------------- pared
def pared():
    img = Image.new("RGB", (512, 512), (86, 88, 82))
    d = ImageDraw.Draw(img, "RGBA")
    for x in (0, 170, 341):  # paneles remachados
        d.line([x, 0, x, 512], fill=(40, 42, 38, 255), width=3)
    d.line([0, 300, 512, 300], fill=(40, 42, 38, 255), width=3)
    for x in (14, 184, 355, 498):
        for y in (14, 286, 314, 498):
            d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=(52, 50, 44, 255), outline=(120, 118, 105, 255))
    img = oxido(img, 20); img = manchas(img, 18); img = peladuras(img, 14)
    img = rayaduras(img, 30); img = ruido(img, 1400, 46)
    guardar(img, "pared.png")

def suelo():
    img = Image.new("RGB", (512, 512), (44, 42, 40))
    d = ImageDraw.Draw(img, "RGBA")
    for i in range(0, 513, 128):
        d.line([i, 0, i, 512], fill=(18, 16, 14, 255), width=4)
        d.line([0, i, 512, i], fill=(18, 16, 14, 255), width=4)
    img = manchas(img, 26); img = oxido(img, 8); img = ruido(img, 2000, 60)
    img = rayaduras(img, 12)
    guardar(img, "suelo.png")

def techo():
    img = Image.new("RGB", (512, 512), (70, 68, 60))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle([156, 156, 356, 356], outline=(30, 28, 24, 255), width=6)  # rejilla
    for i in range(170, 350, 22):
        d.line([i, 162, i, 350], fill=(34, 32, 28, 200), width=3)
    img = manchas(img, 22); img = oxido(img, 10); img = ruido(img, 1200, 50)
    guardar(img, "techo.png")

def asiento():
    img = Image.new("RGB", (256, 256), (96, 44, 36))  # cuero rojo gastado
    d = ImageDraw.Draw(img, "RGBA")
    for y in range(0, 256, 42):
        d.line([0, y, 256, y], fill=(50, 20, 16, 160), width=2)
    img = manchas(img, 12)
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(6):  # rotos: relleno amarillento asomando
        x, y = random.uniform(20, 236), random.uniform(20, 236)
        d.polygon([(x, y), (x + random.uniform(14, 40), y + 4), (x + 8, y + random.uniform(10, 26))],
                  fill=(168, 140, 92, 220))
    img = ruido(img, 700, 44); img = rayaduras(img, 10)
    guardar(img, "asiento.png")

def puerta():
    img = Image.new("RGB", (256, 512), (74, 72, 66))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle([28, 40, 228, 210], outline=(34, 32, 28, 255), width=5)  # ventana sucia
    d.rectangle([34, 46, 222, 204], fill=(16, 20, 26, 255))
    for _ in range(9):  # grietas de la ventana
        x, y = random.uniform(50, 210), random.uniform(60, 190)
        d.line([x, y, x + random.uniform(-50, 50), y + random.uniform(-40, 40)], fill=(150, 160, 170, 120), width=1)
    d.rectangle([28, 240, 228, 470], outline=(40, 38, 34, 200), width=3)
    img = oxido(img, 22); img = manchas(img, 14); img = rayaduras(img, 34); img = ruido(img, 900, 50)
    guardar(img, "puerta.png")

def ventana():
    img = Image.new("RGB", (256, 256), (10, 13, 20))
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(40):  # mugre en el cristal
        x, y = random.uniform(0, 256), random.uniform(0, 256)
        d.ellipse([x - 8, y - 5, x + 8, y + 5], fill=(70, 66, 50, random.randint(20, 60)))
    for _ in range(7):  # grietas
        x, y = 128, 128
        ang = random.uniform(0, math.tau); largo = random.uniform(50, 120)
        d.line([x, y, x + math.cos(ang) * largo, y + math.sin(ang) * largo], fill=(170, 180, 190, 130), width=1)
    img = ruido(img, 500, 40)
    guardar(img, "ventana.png")

# ------------------------------------------------------------- símbolos
def simbolo(idx, tam=128, color=(232, 226, 205), fondo=(24, 22, 20), anillo=True):
    img = Image.new("RGB", (tam, tam), fondo)
    d = ImageDraw.Draw(img)
    if anillo:
        d.ellipse([6, 6, tam - 6, tam - 6], outline=(120, 112, 96), width=3)
    c = tam / 2; r = tam * 0.30
    if idx == 0:  # triángulo
        d.polygon([(c, c - r), (c - r, c + r * 0.8), (c + r, c + r * 0.8)], fill=color)
    elif idx == 1:  # círculo
        d.ellipse([c - r, c - r, c + r, c + r], fill=color)
    elif idx == 2:  # cuadrado
        d.rectangle([c - r * 0.85, c - r * 0.85, c + r * 0.85, c + r * 0.85], fill=color)
    elif idx == 3:  # estrella
        pts = []
        for i in range(10):
            ang = -math.pi / 2 + i * math.pi / 5
            rr = r if i % 2 == 0 else r * 0.45
            pts.append((c + math.cos(ang) * rr, c + math.sin(ang) * rr))
        d.polygon(pts, fill=color)
    else:  # cruz
        a = r * 0.34
        d.rectangle([c - a, c - r, c + a, c + r], fill=color)
        d.rectangle([c - r, c - a, c + r, c + a], fill=color)
    return img

SECUENCIAS = [[1, 0, 2, 3, 4], [3, 1, 4, 2, 0], [2, 4, 1, 0, 3],
              [4, 3, 0, 1, 2], [0, 2, 3, 4, 1], [3, 4, 1, 2, 0]]
NOMBRES_SIM = ["TRIÁNGULO", "CÍRCULO", "CUADRADO", "ESTRELLA", "CRUZ"]
LORE = [
    ("23:47", "EL TREN SALIÓ DE LA\nTERMINAL. NADIE RECUERDA\nHABER SUBIDO."),
    ("SIN PULSO", "EL CONDUCTOR MURIÓ CON\nLA MANO EN LA PALANCA.\nEL TREN SIGUIÓ SOLO."),
    ("SELLADO", "SELLARON LOS VAGONES\nPOR DENTRO. LAS RATAS\nHEREDARON LOS PASILLOS."),
    ("ELLA COME LUZ", "LA LUZ SE APAGA PORQUE\nALGO SE ALIMENTA\nDE ELLA."),
    ("CINCO VERDADES", "CINCO PUERTAS, CINCO\nVERDADES. LA ÚLTIMA\nESTÁ EN LA CABINA."),
    ("EL FRENO", "TIRA DEL FRENO SOLO\nCUANDO SEPAS TODA\nLA VERDAD."),
]

def cartel(num):
    """Cartel amarillento y rasgado: título tétrico, la fila de símbolos
    (LA clave del acertijo) y el texto de la historia."""
    W, H = 512, 682
    img = Image.new("RGB", (W, H), (178, 158, 108))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle([10, 10, W - 10, H - 10], outline=(60, 44, 26, 255), width=4)
    titulo, texto = LORE[num - 1]
    d.text((W / 2, 66), titulo, font=F(54), fill=(96, 22, 14), anchor="mm")
    d.line([40, 116, W - 40, 116], fill=(60, 44, 26), width=3)
    # dibujo tétrico: un ojo que mira
    cx, cy = W / 2, 218
    d.ellipse([cx - 120, cy - 52, cx + 120, cy + 52], outline=(40, 32, 22), width=5)
    d.ellipse([cx - 34, cy - 34, cx + 34, cy + 34], fill=(30, 26, 22))
    d.ellipse([cx - 10, cy - 44, cx + 12, cy - 20], fill=(210, 200, 170))
    d.line([cx - 120, cy, cx - 190, cy - 30], fill=(40, 32, 22), width=4)
    d.line([cx + 120, cy, cx + 190, cy - 30], fill=(40, 32, 22), width=4)
    # fila de símbolos = la clave
    sec = SECUENCIAS[num - 1]
    x0, y0, paso, tam = 36, 330, 92, 76
    for i, s in enumerate(sec):
        mini = simbolo(s, tam, color=(52, 40, 26), fondo=(196, 176, 122), anillo=False)
        img.paste(mini, (x0 + i * paso, y0))
        d.text((x0 + i * paso + tam / 2, y0 + tam + 16), str(i + 1), font=F(26), fill=(96, 22, 14), anchor="mm")
    d.line([40, 470, W - 40, 470], fill=(60, 44, 26), width=3)
    for j, linea in enumerate(texto.split("\n")):
        d.text((W / 2, 520 + j * 44), linea, font=F(30), fill=(44, 34, 22), anchor="mm")
    img = manchas(img, 16); img = ruido(img, 1100, 40)
    d = ImageDraw.Draw(img, "RGBA")
    # esquinas rasgadas
    d.polygon([(0, 0), (70, 0), (0, 54)], fill=(24, 22, 20, 255))
    d.polygon([(W, H), (W - 88, H), (W, H - 66)], fill=(24, 22, 20, 255))
    d.polygon([(W, 0), (W - 40, 0), (W, 88)], fill=(24, 22, 20, 200))
    guardar(img, "cartel_%d.png" % num)

def cartel_roto():
    W, H = 512, 682
    img = Image.new("RGB", (W, H), (150, 132, 92))
    d = ImageDraw.Draw(img, "RGBA")
    d.text((W / 2, 120), "NO MIRES", font=F(64), fill=(80, 20, 12), anchor="mm")
    d.text((W / 2, 200), "POR LA VENTANA", font=F(44), fill=(60, 40, 24), anchor="mm")
    d.ellipse([W / 2 - 90, 320, W / 2 + 90, 470], outline=(40, 32, 22), width=6)
    d.ellipse([W / 2 - 26, 368, W / 2 + 26, 420], fill=(24, 20, 16))
    img = manchas(img, 20); img = ruido(img, 1300, 48)
    d = ImageDraw.Draw(img, "RGBA")
    d.polygon([(0, H), (200, H), (0, H - 240)], fill=(24, 22, 20, 255))  # rasgón grande
    d.line([60, 640, 300, 420], fill=(24, 22, 20), width=3)
    guardar(img, "cartel_roto.png")

def placas_simbolos():
    for i in range(5):
        img = simbolo(i, 128, color=(238, 232, 210), fondo=(30, 26, 22))
        img = ruido(img, 160, 36)
        guardar(img, "simbolo_%d.png" % i)

def humo():
    img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    for _ in range(46):
        x, y = random.uniform(48, 208), random.uniform(48, 208)
        r = random.uniform(22, 62)
        capa = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
        dd = ImageDraw.Draw(capa)
        dd.ellipse([x - r, y - r, x + r, y + r], fill=(200, 200, 200, 26))
        img = Image.alpha_composite(img, capa.filter(ImageFilter.GaussianBlur(14)))
    img.save(os.path.join(SALIDA, "humo.png")); print("textura: humo.png")

def garra():
    img = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for k in range(4):  # 4 zarpazos paralelos
        x0 = 240 + k * 130; y0 = 120
        pts = [(x0 + i * 3.2, y0 + i * 9.0 + math.sin(i / 9.0) * 26) for i in range(80)]
        d.line(pts, fill=(235, 230, 225, 235), width=15)
        d.line([(p[0] + 7, p[1]) for p in pts], fill=(120, 10, 8, 160), width=4)
    img.save(os.path.join(SALIDA, "garra.png")); print("textura: garra.png")

def logo_y_icono():
    # LOGO entregable 1920×1080: letras como humo negro sobre fondo oscuro.
    W, H = 1920, 1080
    img = Image.new("RGB", (W, H), (3, 3, 5))
    capa = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(capa)
    d.text((W / 2, H / 2), "FOBIA", font=F(430), fill=(16, 16, 20, 255), anchor="mm",
           stroke_width=10, stroke_fill=(58, 56, 66, 255))
    capa = capa.filter(ImageFilter.GaussianBlur(3))
    img = Image.alpha_composite(img.convert("RGBA"), capa)
    # humo que se come las letras
    for _ in range(260):
        x = random.gauss(W / 2, 330); y = random.gauss(H / 2, 120)
        r = random.uniform(14, 70)
        c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        dd = ImageDraw.Draw(c)
        dd.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=(2, 2, 3, 34))
        img = Image.alpha_composite(img, c.filter(ImageFilter.GaussianBlur(18)))
    d = ImageDraw.Draw(img, "RGBA")
    for k in range(4):
        x0 = 1330 + k * 96; y0 = 240
        pts = [(x0 + i * 2.4, y0 + i * 6.4 + math.sin(i / 8.0) * 18) for i in range(70)]
        d.line(pts, fill=(225, 220, 215, 220), width=11)
    img.convert("RGB").save(os.path.join(SALIDA, "..", "logo_fobia.png"))
    # icono 192
    ic = Image.new("RGB", (192, 192), (4, 4, 6))
    d = ImageDraw.Draw(ic)
    d.text((96, 88), "F", font=F(120), fill=(140, 30, 22), anchor="mm")
    for k in range(3):
        d.line([120 + k * 18, 30, 100 + k * 18, 160], fill=(220, 215, 210), width=4)
    ic.save(os.path.join(SALIDA, "..", "icono.png"))
    print("logo_fobia.png + icono.png")

def piel_rata():
    img = Image.new("RGB", (128, 128), (52, 48, 46))
    img = manchas(img, 8); img = ruido(img, 900, 60)
    guardar(img, "piel_rata.png")

if __name__ == "__main__":
    pared(); suelo(); techo(); asiento(); puerta(); ventana()
    for n in range(1, 7):
        cartel(n)
    cartel_roto(); placas_simbolos(); humo(); garra(); logo_y_icono(); piel_rata()
    print("PINTURA_OK")
