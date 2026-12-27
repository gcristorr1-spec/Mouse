#!/usr/bin/env python3
"""Genera el logo legible de FOBIA II y el icono de la app.

Orden de Darrin (2026-12-14): debe leerse claramente «FOBIA II»;
humo negro con borde claro, II rojo iridiscente de verdad (rojo
brillante, no morado) y garras sin tapar el texto.
"""
from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
YOUR_FILES = ROOT.parents[1] / "your_files"
FONT_BLACK = "/usr/share/fonts/truetype/noto/NotoSerifDisplay-Black.ttf"
FONT_BOLD = "/usr/share/fonts/truetype/noto/NotoSansDisplay-Black.ttf"


def font(size: int, path: str = FONT_BLACK) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size)


def text_mask(size, xy, text, fnt, tracking=0, stroke=0):
    """Máscara de la palabra completa; xy es el origen tipográfico."""
    mask = Image.new("L", size, 0)
    d = ImageDraw.Draw(mask)
    d.text(xy, text, font=fnt, fill=255, stroke_width=stroke,
           stroke_fill=255)
    return mask


def text_advance(text, fnt):
    d = ImageDraw.Draw(Image.new("L", (8, 8)))
    return d.textlength(text, font=fnt)


def text_width(text, fnt, tracking=0, stroke=0):
    return text_advance(text, fnt) + 2 * stroke


def fit_font(text, max_width, start, tracking_ratio=0.035, stroke_ratio=0.025):
    size = start
    while size > 20:
        fnt = font(size)
        tracking = round(size * tracking_ratio)
        stroke = max(2, round(size * stroke_ratio))
        if text_width(text, fnt, tracking, stroke) <= max_width:
            return fnt, tracking, stroke
        size -= 4
    raise RuntimeError("No cabe el texto")


def gradient(size, stops, diagonal=0.22):
    """Degradado vertical con leve inclinación; stops=(pos,(r,g,b))."""
    w, h = size
    img = Image.new("RGB", size)
    px = img.load()
    for y in range(h):
        for x in range(w):
            t = min(1.0, max(0.0, (y + diagonal * (x - w / 2)) / max(1, h - 1)))
            for (p0, c0), (p1, c1) in zip(stops, stops[1:]):
                if p0 <= t <= p1:
                    k = 0 if p1 == p0 else (t - p0) / (p1 - p0)
                    px[x, y] = tuple(round(c0[i] + (c1[i] - c0[i]) * k)
                                     for i in range(3))
                    break
    return img


def smoke_texture(size, seed=7, base=(12, 13, 17), light=(88, 94, 105)):
    rng = random.Random(seed)
    img = Image.new("RGB", size, base)
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    w, h = size
    for _ in range(260):
        cx, cy = rng.uniform(-0.1, 1.1) * w, rng.uniform(-0.1, 1.1) * h
        rx, ry = rng.uniform(50, 300), rng.uniform(18, 95)
        tone = rng.randint(light[0] - 28, light[0] + 28)
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry),
                  fill=(tone, tone + 5, tone + 13, rng.randint(10, 42)))
    layer = layer.filter(ImageFilter.GaussianBlur(28))
    img.paste(layer, (0, 0), layer)
    return img


def draw_claws(img, origin, length=330, spread=74, flip=1, alpha=235):
    """Cuatro zarpazos curvos en una esquina, lejos del texto."""
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    ox, oy = origin
    for i in range(4):
        x0 = ox + flip * i * spread
        pts = []
        for j in range(31):
            t = j / 30
            x = x0 + flip * (54 * t + 30 * math.sin(t * math.pi * 0.72))
            y = oy + length * t
            pts.append((x, y))
        # Borde rojo oscuro y núcleo hueso, afinando hacia la punta.
        for width, color in ((17, (105, 0, 0, alpha)),
                             (11, (232, 224, 207, alpha))):
            for a, b in zip(pts, pts[1:]):
                t = a[1] / max(1, oy + length)
                wdt = max(1, round(width * (1 - 0.72 * min(1, t))))
                d.line((a, b), fill=color, width=wdt)
    img.paste(layer, (0, 0), layer)


def paste_masked(base, fill, mask):
    base.paste(fill, (0, 0), mask)


def make_logo():
    W, H = 1920, 1080
    img = smoke_texture((W, H), seed=14, base=(4, 5, 8),
                        light=(58, 64, 76)).convert("RGBA")

    # Halo rojo tenue detrás del II, sin teñir el resto de morado.
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((1260, 205, 1840, 760), fill=(255, 20, 10, 72))
    glow = glow.filter(ImageFilter.GaussianBlur(95))
    img.alpha_composite(glow)

    # Garras en esquinas superiores; terminan antes del bloque de texto.
    draw_claws(img, (1760, -18), length=255, spread=58, flip=-1)
    draw_claws(img, (155, -28), length=205, spread=48, flip=1, alpha=190)

    fnt, tracking, stroke = fit_font("FOBIA II", 1580, 360)
    gap = 72
    total = (text_advance("FOBIA", fnt) + gap + text_advance("II", fnt)
             + 2 * (stroke + 9))
    x = (W - total) / 2 + stroke + 9
    y = 252
    ii_x = x + text_advance("FOBIA", fnt) + gap

    # Sombra profunda para separar las letras del fondo.
    for word, wx in (("FOBIA", x), ("II", ii_x)):
        shadow = text_mask((W, H), (wx + 12, y + 16), word, fnt,
                           tracking, stroke + 8).filter(
                               ImageFilter.GaussianBlur(13))
        img.paste((0, 0, 0), (0, 0), shadow.point(lambda a: int(a * 0.88)))

    # Borde claro completo: primero máscaras dilatadas color hueso.
    for word, wx in (("FOBIA", x), ("II", ii_x)):
        outline = text_mask((W, H), (wx, y), word, fnt, tracking, stroke + 9)
        paste_masked(img, Image.new("RGBA", (W, H), (238, 229, 211, 255)),
                     outline)

    # FOBIA: humo negro/grisáceo, nunca tan oscuro que se pierda.
    fobia_mask = text_mask((W, H), (x, y), "FOBIA", fnt, tracking, stroke)
    fobia_fill = smoke_texture((W, H), seed=31, base=(20, 22, 28),
                               light=(116, 122, 132)).convert("RGBA")
    paste_masked(img, fobia_fill, fobia_mask)

    # II: rojo brillante iridiscente (naranja/amarillo solo como brillo).
    ii_mask = text_mask((W, H), (ii_x, y), "II", fnt, tracking, stroke)
    ii_fill = gradient((W, H), [
        (0.00, (255, 116, 54)),
        (0.28, (255, 38, 24)),
        (0.52, (255, 82, 42)),
        (0.76, (224, 0, 8)),
        (1.00, (128, 0, 4)),
    ], diagonal=0.30).convert("RGBA")
    paste_masked(img, ii_fill, ii_mask)

    # Brillo especular estrecho sobre el II para el efecto iridiscente.
    shine = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shine)
    sd.polygon([(ii_x + 35, y + 285), (ii_x + 190, y + 20),
                (ii_x + 285, y + 20), (ii_x + 130, y + 285)],
               fill=(255, 238, 190, 118))
    shine.putalpha(Image.composite(shine.getchannel("A"),
                                   Image.new("L", (W, H), 0), ii_mask))
    img.alpha_composite(shine.filter(ImageFilter.GaussianBlur(7)))

    # Subtítulo claro y separado del título.
    sub = "L A   E S T A C I Ó N"
    sf = font(56, FONT_BOLD)
    sw = text_advance(sub, sf)
    sx, sy = (W - sw) / 2, 752
    d = ImageDraw.Draw(img)
    d.line((sx - 150, sy + 38, sx - 42, sy + 38), fill=(255, 42, 28, 255), width=5)
    d.line((sx + sw + 42, sy + 38, sx + sw + 150, sy + 38),
           fill=(255, 42, 28, 255), width=5)
    d.text((sx, sy), sub, font=sf, fill=(238, 229, 211, 255),
           stroke_width=2, stroke_fill=(0, 0, 0, 255))

    # Viñeta suave.
    vig = Image.new("L", (W, H), 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse((-420, -300, W + 420, H + 330), fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(190))
    black = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    img = Image.composite(img, black, vig.point(lambda a: 90 + int(a * 0.65)))

    out = img.convert("RGB")
    out.save(ROOT / "logo_fobia2.png", optimize=True)
    YOUR_FILES.mkdir(parents=True, exist_ok=True)
    out.save(YOUR_FILES / "fobia2-logo.png", optimize=True)
    return out


def make_icon():
    S = 768
    img = smoke_texture((S, S), seed=44, base=(4, 5, 8),
                        light=(62, 68, 80)).convert("RGBA")
    draw_claws(img, (742, -16), length=128, spread=34, flip=-1)

    # FOBIA arriba y II enorme abajo: legible incluso a 48 px.
    fnt, tracking, stroke = fit_font("FOBIA", 650, 190)
    x = (S - text_advance("FOBIA", fnt)) / 2
    y = 72
    outline = text_mask((S, S), (x, y), "FOBIA", fnt, tracking, stroke + 7)
    paste_masked(img, Image.new("RGBA", (S, S), (238, 229, 211, 255)), outline)
    mask = text_mask((S, S), (x, y), "FOBIA", fnt, tracking, stroke)
    paste_masked(img, smoke_texture((S, S), seed=45, base=(22, 24, 30),
                                    light=(120, 126, 136)).convert("RGBA"), mask)

    fnt2, tracking2, stroke2 = fit_font("II", 430, 390)
    x2 = (S - text_advance("II", fnt2)) / 2
    y2 = 282
    outline2 = text_mask((S, S), (x2, y2), "II", fnt2, tracking2, stroke2 + 8)
    paste_masked(img, Image.new("RGBA", (S, S), (255, 226, 211, 255)), outline2)
    mask2 = text_mask((S, S), (x2, y2), "II", fnt2, tracking2, stroke2)
    fill2 = gradient((S, S), [
        (0.0, (255, 116, 54)), (0.35, (255, 32, 22)),
        (0.68, (235, 0, 10)), (1.0, (132, 0, 4)),
    ], diagonal=0.25).convert("RGBA")
    paste_masked(img, fill2, mask2)

    icon = img.convert("RGB").resize((192, 192), Image.LANCZOS)
    icon.save(ROOT / "icono.png", optimize=True)
    icon.save(YOUR_FILES / "fobia2-icono.png", optimize=True)
    return icon


if __name__ == "__main__":
    make_logo()
    make_icon()
    print("logo_fobia2.png + icono.png generados")
