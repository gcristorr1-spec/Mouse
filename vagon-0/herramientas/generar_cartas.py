#!/usr/bin/env python3
"""Cartas en papel viejo creadas en casa: papel amarillento con bordes
rasgados, manchas, dobleces y texto en tinta cursiva legible."""
import math, random, textwrap
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 900, 1180
CARTAS = {
    "nota1": ("Me llamo ELENA.", "Si lees esto, no intentes despertarnos a gritos. El tren escucha.", "Recuerda mi nombre:", "ELENA", "— E."),
    "nota2": ("El reloj de la cabina", "se detuvo a las 03:33. A esa hora el agua se tiñe de rojo.", "Corre por el centro.", "03:33", "— E."),
    "nota3": ("El viejo de la lámpara", "hará tres preguntas. Las respuestas están en estas notas.", "No las olvides.", "ELENA · 03:33 · AGUA ROJA", "— E."),
}
f_titulo = ImageFont.truetype("/usr/share/fonts/truetype/noto/NotoSerif-BoldItalic.ttf", 64)
f_texto = ImageFont.truetype("/usr/share/fonts/truetype/noto/NotoSerif-Italic.ttf", 54)
f_clave = ImageFont.truetype("/usr/share/fonts/truetype/noto/NotoSerif-BoldItalic.ttf", 58)
f_firma = ImageFont.truetype("/usr/share/fonts/truetype/noto/NotoSerif-Italic.ttf", 56)

for nombre, (titulo, cuerpo, cierre, clave, firma) in CARTAS.items():
    random.seed(hash(nombre) % 9999)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    papel = Image.new("RGB", (W, H), (226, 208, 172))
    d = ImageDraw.Draw(papel, "RGBA")
    # tono envejecido por manchas
    for _ in range(320):
        x, y = random.uniform(0, W), random.uniform(0, H)
        r = random.uniform(20, 150)
        tono = random.choice([(214, 192, 148), (236, 220, 188), (198, 172, 128), (220, 196, 150)])
        d.ellipse([x - r, y - r, x + r, y + r], fill=tono + (random.randint(24, 70),))
    # fibras y grano
    px = papel.load()
    for y in range(H):
        for x in range(W):
            n = random.randint(-9, 9)
            r, g, b = px[x, y]
            px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)))
    d = ImageDraw.Draw(papel, "RGBA")
    # renglones tenues
    for y in range(210, H - 140, 86):
        d.line([70, y, W - 70, y], fill=(150, 140, 120, 70), width=2)
    # manchas de humedad / café
    for _ in range(7):
        x, y = random.uniform(60, W - 60), random.uniform(60, H - 60)
        r = random.uniform(26, 80)
        d.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], outline=(140, 100, 58, 90), width=5)
        d.ellipse([x - r * 0.8, y - r * 0.55, x + r * 0.8, y + r * 0.55], fill=(170, 132, 84, 36))
    # dobleces
    d.line([W * 0.5, 0, W * 0.5 + 8, H], fill=(120, 100, 70, 60), width=3)
    d.line([0, H * 0.52, W, H * 0.52 - 6], fill=(120, 100, 70, 50), width=3)
    # texto en tinta, leve inclinación manuscrita por línea
    tinta = (52, 38, 30)
    lineas = [(titulo, f_titulo, 150)]
    y = 300
    for linea in textwrap.wrap(cuerpo, width=24):
        lineas.append((linea, f_texto, y)); y += 86
    lineas.append((cierre, f_texto, y + 30))
    lineas.append((clave, f_clave, y + 190))
    lineas.append((firma, f_firma, H - 170))
    for texto, fuente, yy in lineas:
        capa = Image.new("RGBA", (W, 130), (0, 0, 0, 0))
        cd = ImageDraw.Draw(capa)
        x = W - 110 if texto == firma else 84
        ancla = "ra" if texto == firma else "la"
        cd.text((x + 1, 12), texto, font=fuente, anchor=ancla, fill=(90, 70, 55, 120))
        cd.text((x, 10), texto, font=fuente, anchor=ancla, fill=tinta + (255,))
        capa = capa.transform((W, 130), Image.AFFINE, (1, -0.06, 4, 0, 1, 0), resample=Image.BILINEAR)
        capa = capa.rotate(random.uniform(-0.7, 0.7), resample=Image.BILINEAR, center=(W / 2, 65))
        papel.paste(capa, (0, yy - 20), capa)
    # bordes rasgados (alfa irregular) y sombra quemada en el borde
    mascara = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mascara)
    pts = []
    for x in range(0, W + 40, 40):
        pts.append((x, random.uniform(4, 22)))
    for y in range(0, H + 40, 40):
        pts.append((W - random.uniform(4, 22), y))
    for x in range(W, -40, -40):
        pts.append((x, H - random.uniform(4, 22)))
    for y in range(H, -40, -40):
        pts.append((random.uniform(4, 22), y))
    md.polygon(pts, fill=255)
    mascara = mascara.filter(ImageFilter.GaussianBlur(1.2))
    img.paste(papel, (0, 0))
    img.putalpha(mascara)
    img.save(f"/home/hatch/workspace/vagon-0/textures/carta_{nombre}.png")
    print("OK", nombre)
