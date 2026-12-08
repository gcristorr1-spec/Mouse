#!/usr/bin/env python3
"""Texturas para las ráfagas de viento visibles: hoja y punto suave."""
from PIL import Image, ImageDraw
import os

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "textures")

# hoja 32x32 (verde; se tiñe por mundo: naranja en otoño, etc.)
img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.ellipse([3, 9, 29, 23], fill=(120, 200, 90, 255))
d.line([(4, 22), (28, 10)], fill=(50, 110, 45, 255), width=2)
d.line([(15, 16), (16, 26)], fill=(50, 110, 45, 255), width=1)
img.save(os.path.join(D, "hoja.png"))

# punto suave 32x32 (radial; nieve, arena, polen según tinte)
img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
px = img.load()
for y in range(32):
    for x in range(32):
        r = ((x - 15.5) ** 2 + (y - 15.5) ** 2) ** 0.5
        a = max(0.0, 1.0 - r / 15.0)
        px[x, y] = (255, 255, 255, int(235 * a * a))
img.save(os.path.join(D, "punto.png"))
print("VIENTO_TEX_OK")
