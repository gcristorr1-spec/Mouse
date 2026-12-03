#!/usr/bin/env python3
"""Tarjetas de texto (sobreimpresiones) para «PAN: LA PALABRA DE HOY» ep. 2 (la luz).
Canvas transparente 1080x1920; tarjeta pergamino cálida, texto marrón oscuro.
Adaptado de build/make_cards.py del ep. 1 (ruta Anton corregida)."""
from PIL import Image, ImageDraw, ImageFont

W, H = 1080, 1920
ANTON = "/home/hatch/workspace/video-360/Anton-Regular.ttf"
NOTO_B = "/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf"
NOTO_SB = "/usr/share/fonts/truetype/noto/NotoSans-SemiBold.ttf"
NOTO_R = "/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf"
HEB_B = "/usr/share/fonts/truetype/noto/NotoSansHebrew-Bold.ttf"

CREAM = (255, 244, 214, 244)
BORDER = (146, 96, 38, 255)
DARK = (74, 44, 16, 255)
ACCENT = (176, 106, 28, 255)


def font(path, size):
    return ImageFont.truetype(path, size)


def wrap(draw, text, fnt, max_w):
    words, lines, cur = text.split(), [], ""
    for w_ in words:
        trial = (cur + " " + w_).strip()
        if draw.textlength(trial, font=fnt) <= max_w:
            cur = trial
        else:
            lines.append(cur)
            cur = w_
    if cur:
        lines.append(cur)
    return lines


def draw_card(d, x0, y0, x1, y1):
    d.rounded_rectangle([x0, y0, x1, y1], radius=36, fill=CREAM, outline=BORDER, width=6)


# ---------- Tarjeta del versículo (zona inferior, sobre S2, 4.5-10.0 s) ----------
img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
x0, x1 = 70, 1010
y1 = 1850
f_quote = font(NOTO_SB, 56)
lines = wrap(d, "“Yo soy la luz del mundo; el que me sigue, no andará en tinieblas, sino que tendrá la luz de la vida”", f_quote, x1 - x0 - 90)
line_h = 74
f_cite = font(ANTON, 46)
cite = "JUAN 8:12 · RVR1960"
content_h = line_h * len(lines) + 30 + 58
y0 = y1 - content_h - 64
draw_card(d, x0, y0, x1, y1)
ty = y0 + 34
for ln in lines:
    tw = d.textlength(ln, font=f_quote)
    d.text(((W - tw) / 2, ty), ln, font=f_quote, fill=DARK)
    ty += line_h
ty += 22
tw = d.textlength(cite, font=f_cite)
d.text(((W - tw) / 2, ty), cite, font=f_cite, fill=ACCENT)
img.save("/home/hatch/workspace/animacion-pan/ep2/build/card-versiculo.png")
print("card-versiculo ok", len(lines), "lineas", y0, y1)

# ---------- Tarjeta de etimología (zona inferior, sobre S2 cola + S3, 10.0-15.1 s) ----------
img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
x0, x1 = 90, 990
y1 = 1850
f_lab = font(ANTON, 44)
f_word_lat = font(NOTO_B, 84)
f_word_heb = font(HEB_B, 84)
# La palabra se dibuja en dos partes: latín con NotoSans-Bold, original con su
# fuente (NotoSansHebrew-Bold no trae glifos latinos: dibujarla junta salía tofu).
rows = [("EN HEBREO SE DICE", "or", "\u05d0\u05d5\u05e8", f_word_lat, f_word_heb),
        ("EN GRIEGO SE DICE", "fos", "\u03c6\u1ff6\u03c2", f_word_lat, f_word_lat)]
content_h = 2 * (52 + 104) + 26
y0 = y1 - content_h - 56
draw_card(d, x0, y0, x1, y1)
ty = y0 + 30
for lab, lat, orig, f_lat, f_orig in rows:
    lw = d.textlength(lab, font=f_lab)
    d.text(((W - lw) / 2, ty), lab, font=f_lab, fill=ACCENT)
    ty += 56
    gap = 28
    total = d.textlength(lat, font=f_lat) + gap + d.textlength(orig, font=f_orig)
    x = (W - total) / 2
    d.text((x, ty), lat, font=f_lat, fill=DARK)
    d.text((x + d.textlength(lat, font=f_lat) + gap, ty), orig, font=f_orig, fill=DARK)
    ty += 108
img.save("/home/hatch/workspace/animacion-pan/ep2/build/card-etimologia.png")
print("card-etimologia ok", y0, y1)

# ---------- Tarjeta final (cierre sobre S5, 25.0-30.0 s; tercio inferior, sin tapar la boca) ----------
img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
x0, x1 = 70, 1010
f_call = font(NOTO_B, 58)
lines = wrap(d, "Si quieres más, comparte y sigue esta cuenta para más", f_call, x1 - x0 - 90)
line_h = 78
f_sign = font(ANTON, 50)
sign = "MINISTERIO TIEMPO DE AVIVAMIENTO"
content_h = line_h * len(lines) + 34 + 66
y0 = 1060
y1 = y0 + content_h + 60
draw_card(d, x0, y0, x1, y1)
ty = y0 + 32
for ln in lines:
    tw = d.textlength(ln, font=f_call)
    d.text(((W - tw) / 2, ty), ln, font=f_call, fill=DARK)
    ty += line_h
ty += 26
tw = d.textlength(sign, font=f_sign)
d.text(((W - tw) / 2, ty), sign, font=f_sign, fill=ACCENT)
img.save("/home/hatch/workspace/animacion-pan/ep2/build/card-final.png")
print("card-final ok", y0, y1)
