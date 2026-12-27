#!/usr/bin/env python3
"""Letras DESPIERTA pintadas a mano y desgastadas (casa): pintura crema
pelada, arañazos y manchas, legibles. Una textura transparente por letra."""
import random
from PIL import Image, ImageDraw, ImageFont

PALABRA = "DESPIERTA"
W = H = 256
font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 190)
for i, letra in enumerate(PALABRA):
    random.seed(700 + i * 13)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # sombra de pintura corrida
    d.text((W / 2 + 3, H / 2 + 4), letra, font=font, anchor="mm", fill=(30, 18, 10, 150))
    d.text((W / 2, H / 2), letra, font=font, anchor="mm", fill=(238, 220, 180, 255))
    px = img.load()
    # pelado: agujeros y desgaste de bordes (sin perder legibilidad)
    for y in range(H):
        for x in range(W):
            r, g, b, a = px[x, y]
            if a > 0:
                n = random.random()
                if n < 0.055:
                    px[x, y] = (r, g, b, int(a * random.uniform(0.05, 0.4)))
                elif n < 0.16:
                    f = random.uniform(0.72, 0.95)
                    px[x, y] = (int(r * f), int(g * f), int(b * f), a)
    # arañazos que borran pintura (mascara sobre el alfa)
    mascara = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mascara)
    d = ImageDraw.Draw(img)
    for _ in range(26):
        x, y = random.uniform(20, W - 60), random.uniform(20, H - 20)
        largo = random.uniform(25, 110)
        ang = random.uniform(-0.5, 0.5)
        md.line([x, y, x + largo, y + largo * ang], fill=235, width=random.randint(1, 3))
        d.line([x, y + 2, x + largo, y + largo * ang + 2], fill=(70, 45, 28, 110), width=1)
    alfa = img.split()[3]
    from PIL import ImageChops
    img.putalpha(ImageChops.subtract(alfa, mascara))
    d = ImageDraw.Draw(img)
    # manchas de óxido / suciedad sobre la pintura
    for _ in range(40):
        x, y = random.uniform(0, W), random.uniform(0, H)
        r = random.uniform(3, 16)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(96, 58, 32, random.randint(30, 90)))
    # chorreo de pintura
    for _ in range(5):
        x = random.uniform(W * 0.3, W * 0.7)
        d.line([x, H * 0.72, x + random.uniform(-3, 3), H * random.uniform(0.85, 0.98)],
               fill=(232, 214, 172, 130), width=random.randint(2, 4))
    img.save(f"/home/hatch/workspace/vagon-0/textures/letra_{i}.png")
    print("OK", i, letra)
