#!/usr/bin/env python3
"""Genera mapas PBR (normal / roughness / metallic) desde las texturas
existentes de FOBIA, de forma procedural y reproducible.

Método honesto y barato (gama baja): la luminancia del albedo actúa como
altura; la normal sale de un Sobel sobre esa altura suavizada, la
rugosidad es la inversa suavizada (la mugre oscura es más rugosa) y el
metálico solo se deriva donde tiene sentido (óxido y puerta metálica:
el óxido naranja no es metal, el acero gris sí). Todo ≤512 px; los
mapas de rugosidad/metal van a 256 px. Salida: textures/pbr/.
"""
import os
import numpy as np
from PIL import Image, ImageFilter

BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
TEX = os.path.join(BASE, "textures")
OUT = os.path.join(TEX, "pbr")

# nombre -> (fuerza de normal, rugosidad base, amplitud rugosidad, metal?)
FUENTES = {
    "pared":   (2.2, 0.82, 0.16, False),
    "suelo":   (2.6, 0.78, 0.18, False),
    "techo":   (1.8, 0.86, 0.12, False),
    "asiento": (1.6, 0.88, 0.10, False),
    "puerta":  (2.4, 0.62, 0.24, True),
    "oxido":   (3.2, 0.80, 0.20, True),
}


def luminancia(img: Image.Image) -> np.ndarray:
    a = np.asarray(img.convert("RGB")).astype(np.float32) / 255.0
    return a @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)


def normal_desde_altura(h: np.ndarray, fuerza: float) -> Image.Image:
    # Sobel con envoltura (las texturas del tren se repiten: sin costura)
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1))
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0))
    nx, ny = -gx * fuerza, gy * fuerza  # Godot/OpenGL: Y hacia arriba
    nz = np.ones_like(h)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    rgb = np.stack([nx * inv, ny * inv, nz * inv], -1)
    return Image.fromarray(((rgb * 0.5 + 0.5) * 255).astype(np.uint8), "RGB")


def guardar(img: Image.Image, nombre: str) -> None:
    ruta = os.path.join(OUT, nombre)
    img.save(ruta, optimize=True)
    print(nombre, img.size, os.path.getsize(ruta), "B")


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    for nombre, (fuerza, rug_base, rug_amp, con_metal) in FUENTES.items():
        img = Image.open(os.path.join(TEX, nombre + ".png")).convert("RGB")
        if max(img.size) > 512:
            img.thumbnail((512, 512), Image.LANCZOS)
        # altura = luminancia suavizada (sin grano de un píxel)
        suave = img.filter(ImageFilter.GaussianBlur(1.6))
        h = luminancia(suave)
        guardar(normal_desde_altura(h, fuerza), nombre + "_normal.png")
        # rugosidad a 256: base + mugre oscura más rugosa, con variación
        h256 = np.asarray(
            Image.fromarray((h * 255).astype(np.uint8)).resize(
                (min(256, img.width), min(256, img.height)), Image.LANCZOS)
        ).astype(np.float32) / 255.0
        rug = np.clip(rug_base + (0.5 - h256) * 2.0 * rug_amp, 0.35, 1.0)
        guardar(Image.fromarray((rug * 255).astype(np.uint8), "L"),
                nombre + "_rough.png")
        if con_metal:
            a = np.asarray(
                img.resize((min(256, img.width), min(256, img.height)),
                           Image.LANCZOS)).astype(np.float32) / 255.0
            # naranja/marrón de óxido = dieléctrico; gris = acero desnudo
            saturacion = a.max(-1) - a.min(-1)
            metal = np.clip(0.85 - saturacion * 2.6, 0.04, 0.9)
            metal = np.asarray(Image.fromarray((metal * 255).astype(np.uint8))
                               .filter(ImageFilter.GaussianBlur(1.2)),
                               dtype=np.float32) / 255.0
            guardar(Image.fromarray((metal * 255).astype(np.uint8), "L"),
                    nombre + "_metal.png")


if __name__ == "__main__":
    main()
