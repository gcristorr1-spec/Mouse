#!/usr/bin/env python3
"""Máscaras de párpados para la apertura en PRIMERA PERSONA (orden de Darrin):
la película abre como abriendo los ojos — negro que se abre, dos parpadeos —
sobre el plano subjetivo de C1, y luego fluye a tercera persona.
Genera 96 PNG (24 fps x 4 s) con alfa: negro opaco fuera de la apertura."""
import numpy as np
from PIL import Image
import os

BASE = os.path.expanduser("~/workspace/corto-la-joven-del-puente/build/parpadeo")
os.makedirs(BASE, exist_ok=True)
W, H = 720, 1280
FPS, DUR = 24, 4.0
N = int(FPS * DUR)
CX, CY = W / 2, H * 0.46
RX = 470.0

yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
xn = (xx - CX) / RX

def ease_out(t):
    return 1 - (1 - t) ** 3

def openness(t):
    # Apertura inicial 0 -> 0.95 s
    if t < 0.95:
        o = ease_out(t / 0.95)
    else:
        o = 1.0
    # Parpadeos: caídas suaves a 0.05
    for c in (1.75, 2.95):
        d = abs(t - c)
        if d < 0.16:
            o *= 0.05 + 0.95 * (d / 0.16) ** 2
    return o

def strength(t):
    # El efecto se disuelve por completo entre 3.4 y 4.0 s
    if t < 3.4:
        return 1.0
    return max(0.0, 1.0 - (t - 3.4) / 0.6)

for i in range(N):
    t = i / FPS
    o = openness(t)
    s = strength(t)
    ry = max(26.0, 500.0 * o)
    d = xn ** 2 + ((yy - CY) / ry) ** 2
    mask = 1.0 / (1.0 + np.exp((d - 1.0) * 7.0))  # 1 dentro de la apertura
    alpha = (255 * (1.0 - mask) * s).astype(np.uint8)
    img = np.zeros((H, W, 4), np.uint8)
    img[..., 3] = alpha
    Image.fromarray(img, "RGBA").save(f"{BASE}/p_{i:03d}.png")
print("parpadeo:", N, "fotogramas")
