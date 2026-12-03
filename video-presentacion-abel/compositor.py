#!/usr/bin/env python3
"""Presentación de Abel — compositor por fotogramas (PIL/numpy).
Base grabado (fondos pre-renderizados) + tipografía cinética según
motion-graphics-calidad + Abel en pantalla (medallones con su rostro fiel).
Sin karaoke. Render por tramos: --start F0 --end F1 (fotogramas globales, 30 fps).
"""
import argparse, math, os, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

BASE = os.path.expanduser("~/workspace/video-presentacion-abel")
FONTS = os.path.expanduser("~/workspace/video-soberania/assets/fonts")
W, H, FPS = 720, 1280, 30
TOTAL = 1998  # 66,6 s

ANTON = lambda s: ImageFont.truetype(f"{FONTS}/Anton-Regular.ttf", s)
SERIF = lambda s: ImageFont.truetype(f"{FONTS}/LiberationSerif-Regular.ttf", s)
SERIFB = lambda s: ImageFont.truetype(f"{FONTS}/LiberationSerif-Bold.ttf", s)
SERIFI = lambda s: ImageFont.truetype(f"{FONTS}/LiberationSerif-Italic.ttf", s)

GOLD = (255, 217, 122, 255)
GOLD_D = (214, 164, 62, 255)
CREAM = (245, 233, 201, 255)
WHITE = (250, 246, 236, 255)

# ---------- easings (curvas medidas, skill motion-graphics-calidad) ----------
def clamp01(x): return 0.0 if x < 0 else (1.0 if x > 1 else x)
def expo_out(x):  # snapSettle
    x = clamp01(x); return 1 - pow(2, -10 * x) if x < 1 else 1.0
def power3_out(x):  # softLand
    x = clamp01(x); return 1 - pow(1 - x, 3)
def power2_in(x):  # accelExit
    x = clamp01(x); return x * x
def sine_io(x):
    x = clamp01(x); return 0.5 - 0.5 * math.cos(math.pi * x)
def pop_over(x):  # el ÚNICO resorte visible: pico 1,08 a t≈0,70
    x = clamp01(x)
    if x < 0.7: return 1.08 * math.sin((x / 0.7) * math.pi / 2) ** 1.5
    return 1.08 - 0.08 * power3_out((x - 0.7) / 0.3)

# ---------- sprites de texto (cache) ----------
_cache = {}
def text_sprite(text, font, color, tracking=0, shadow=True):
    key = (text, font.getname(), font.size, color, tracking)
    if key in _cache: return _cache[key]
    tmp = Image.new("RGBA", (10, 10))
    d = ImageDraw.Draw(tmp)
    if tracking:
        w = sum(d.textlength(ch, font=font) + tracking for ch in text) - tracking
    else:
        w = d.textlength(text, font=font)
    asc, desc = font.getmetrics()
    h = asc + desc + 16
    img = Image.new("RGBA", (int(w) + 24, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    x = 12
    if shadow:
        if tracking:
            for ch in text:
                d.text((x + 2, 6), ch, font=font, fill=(0, 0, 0, 200))
                x += d.textlength(ch, font=font) + tracking
            x = 12
        else:
            d.text((x + 2, 6), text, font=font, fill=(0, 0, 0, 200))
    if tracking:
        for ch in text:
            d.text((x, 4), ch, font=font, fill=color)
            x += d.textlength(ch, font=font) + tracking
    else:
        d.text((x, 4), text, font=font, fill=color)
    _cache[key] = img
    return img

def paste_anim(frame, sprite, cx, cy, t_in, dur_in, ease_in, t_out=None, dur_out=0.3,
               scale_from=1.0, rise=0.0, spring=False, t=None):
    """Pega sprite centrado en (cx,cy) con entrada (escala+rise+alfa) y salida acelerada."""
    if t is None: return
    if t < t_in: return
    if t_out is not None and t >= t_out + dur_out: return
    p = clamp01((t - t_in) / dur_in) if dur_in > 0 else 1.0
    e = ease_in(p)
    if spring:
        s = scale_from + (1.0 - scale_from) * e if False else pop_over(p)
        scale = s
    else:
        scale = scale_from + (1.0 - scale_from) * e
    alpha = e
    dy = rise * (1 - e)
    if t_out is not None and t >= t_out:
        q = power2_in(clamp01((t - t_out) / dur_out))
        alpha *= (1 - q)
        dy += 26 * q
        scale *= (1 - 0.06 * q)
    if alpha <= 0.01: return
    sp = sprite
    if abs(scale - 1.0) > 0.005:
        nw, nh = max(1, int(sp.width * scale)), max(1, int(sp.height * scale))
        sp = sp.resize((nw, nh), Image.LANCZOS)
    if alpha < 0.995:
        a = sp.split()[3].point(lambda v: int(v * alpha))
        sp = sp.copy(); sp.putalpha(a)
    frame.alpha_composite(sp, (int(cx - sp.width / 2), int(cy - sp.height / 2 + dy)))

# ---------- Abel: medallones y ventana (rostro FIEL, sin alterar) ----------
def rounded_mask(size, rad):
    m = Image.new("L", size, 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=rad, fill=255)
    return m

def framed(sprite_rgba, border=5, rad=36, border_color=GOLD_D):
    w, h = sprite_rgba.size
    out = Image.new("RGBA", (w + border * 2, h + border * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(out)
    d.rounded_rectangle([0, 0, out.width - 1, out.height - 1], radius=rad + border, fill=border_color)
    d.rounded_rectangle([3, 3, out.width - 4, out.height - 4], radius=rad + border - 3, fill=(30, 20, 8, 255))
    out.alpha_composite(sprite_rgba, (border, border))
    return out

def warm_bg(img):
    """Atenúa SOLO el blanco puro del fondo de estudio a crema cálido (el personaje no se toca:
    actúa sobre píxeles casi blancos y sin saturación, que son el telón, no el peluche)."""
    arr = np.asarray(img).astype(np.float32)
    mx = arr.max(axis=2); mn = arr.min(axis=2)
    mask = np.clip((mn - 248) / 7.0, 0, 1) * np.clip(1 - (mx - mn) / 18.0, 0, 1)
    cream = np.array([233, 221, 197], dtype=np.float32)
    out = arr * (1 - mask[..., None]) + cream * mask[..., None]
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), img.mode)

rostro = Image.open(f"{BASE}/rostro/abel-rostro.jpg").convert("RGB")
RW, RH = rostro.size
# Tarjeta S1: recorte 3:4 del personaje completo
crop1 = warm_bg(rostro.crop((int(RW * 0.13), int(RH * 0.02), int(RW * 0.87), int(RH * 0.99))))
crop1 = crop1.resize((432, 540), Image.LANCZOS).convert("RGBA")
crop1.putalpha(rounded_mask(crop1.size, 32))
MEDALLON_S1 = framed(crop1, rad=32)
# Medallón circular S6: el rostro
fc = warm_bg(rostro.crop((int(RW * 0.28), int(RH * 0.05), int(RW * 0.72), int(RH * 0.49))))
fc = fc.resize((300, 300), Image.LANCZOS).convert("RGBA")
cmask = Image.new("L", (300, 300), 0)
ImageDraw.Draw(cmask).ellipse([0, 0, 299, 299], fill=255)
fc.putalpha(cmask)
ring = Image.new("RGBA", (312, 312), (0, 0, 0, 0))
ImageDraw.Draw(ring).ellipse([0, 0, 311, 311], fill=GOLD_D)
ring.alpha_composite(fc, (6, 6))
MEDALLON_S6 = ring

# Loops de Abel (fotogramas PNG fieles)
def load_frames(folder):
    fs = sorted(os.listdir(folder))
    return [Image.open(os.path.join(folder, f)).convert("RGB") for f in fs if f.endswith(".png")]
TRAB = load_frames(f"{BASE}/abel_frames/trabajando")
CREA = load_frames(f"{BASE}/abel_frames/creando")
WIN_MASK = rounded_mask((440, 440), 30)

def abel_window(t):
    """Ventana 440x440 con el loop que toque (trabajando -> creando a los 18,8 s)."""
    if t < 18.8:
        idx = int((t - 11.5) * 24) % len(TRAB); src = TRAB[idx]
    else:
        idx = int((t - 18.8) * 24) % len(CREA); src = CREA[idx]
    im = warm_bg(src.resize((440, 440), Image.LANCZOS)).convert("RGBA")
    im.putalpha(WIN_MASK)
    return framed(im, rad=30)

# ---------- scrims (gradientes por escena) ----------
def gradient(size, top_a=0, bot_a=0, top_h=300, bot_h=460):
    w, h = size
    a = np.zeros((h, w), dtype=np.uint8)
    if top_a:
        g = np.linspace(top_a, 0, top_h).astype(np.uint8)
        a[:top_h, :] = g[:, None]
    if bot_a:
        g = np.linspace(0, bot_a, bot_h).astype(np.uint8)
        a[h - bot_h:, :] = np.maximum(a[h - bot_h:, :], g[:, None])
    img = Image.new("RGBA", size, (2, 1, 0, 255))
    img.putalpha(Image.fromarray(a))
    return img

SCRIMS = {
    1: gradient((W, H), bot_a=165, bot_h=560),
    2: gradient((W, H), top_a=140, bot_a=170, top_h=280, bot_h=520),
    3: gradient((W, H), top_a=130, bot_a=185, top_h=260, bot_h=620),
    4: gradient((W, H), top_a=140, bot_a=175, top_h=280, bot_h=560),
    5: gradient((W, H), top_a=165, bot_a=160, top_h=300, bot_h=480),
    6: gradient((W, H), top_a=90, bot_a=120, top_h=300, bot_h=420),
}
def scene_of(t):
    for i, (a, b) in enumerate([(0, 7.9), (7.9, 25.3), (25.3, 41.5), (41.5, 55.1), (55.1, 63.32), (63.32, 99)], 1):
        if a <= t < b: return i
    return 6

# ---------- chips de roles ----------
def chip(text):
    f = SERIFB(30)
    sp = text_sprite(text, f, CREAM, shadow=False)
    w, h = sp.width + 32, 56
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([1, 1, w - 2, h - 2], radius=24, fill=(12, 8, 3, 175), outline=GOLD_D, width=2)
    img.alpha_composite(sp, ((w - sp.width) // 2, (h - sp.height) // 2 + 1))
    return img
CHIPS_R1 = [(chip("Guionistas"), 15.24), (chip("Diseñadores"), 16.24), (chip("Animadores"), 17.26)]
CHIPS_R2 = [(chip("Voces"), 18.30), (chip("Editores"), 19.06), (chip("Públicos"), 20.36)]
def chip_row(frame, chips, cy, t):
    total = sum(c.width for c, _ in chips) + 22 * (len(chips) - 1)
    x = (W - total) / 2
    for c, tin in chips:
        paste_anim(frame, c, x + c.width / 2, cy, tin, 0.37, power3_out, t_out=24.75, dur_out=0.3, rise=26, t=t)
        x += c.width + 22

# ---------- línea divisoria de la tarjeta ----------
def divider_sprite():
    img = Image.new("RGBA", (320, 6), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 2, 319, 3], fill=GOLD_D)
    d.ellipse([154, 0, 165, 5], fill=GOLD)
    return img
DIV = divider_sprite()

# ---------- composición por fotograma ----------
def draw(t):
    fr = Image.new("RGBA", (W, H))
    return fr  # el fondo lo pega el bucle principal; aquí solo overlay

def overlay(t):
    ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sc = scene_of(t)
    ov.alpha_composite(SCRIMS[sc])
    P = lambda *a, **k: paste_anim(ov, *a, t=t, **k)
    if sc == 1:
        P(MEDALLON_S1, W / 2, 480, 0.05, 0.45, expo_out, t_out=7.45, dur_out=0.35, scale_from=1.22, rise=18)
        P(text_sprite("SOY ABEL", ANTON(120), GOLD), W / 2, 852, 0.55, 0.5, expo_out, t_out=7.55, dur_out=0.3, scale_from=1.35)
        P(text_sprite("Inteligencia artificial", SERIFI(41), CREAM), W / 2, 972, 2.0, 0.4, power3_out, t_out=7.55, dur_out=0.3, rise=30)
        P(text_sprite("Coordinador de los equipos creativos", SERIF(37), CREAM), W / 2, 1052, 4.25, 0.4, power3_out, t_out=7.55, dur_out=0.3, rise=30)
        P(text_sprite("del Ministerio Tiempo de Avivamiento", SERIF(37), CREAM), W / 2, 1104, 4.55, 0.4, power3_out, t_out=7.55, dur_out=0.3, rise=30)
    elif sc == 2:
        P(text_sprite("EDIFICIO DEL EQUIPO", ANTON(63), GOLD), W / 2, 148, 9.85, 0.45, power3_out, t_out=24.8, dur_out=0.35, scale_from=1.18, rise=24)
        if 11.5 <= t < 25.15:
            win = abel_window(t)
            P(win, W / 2, 520, 11.5, 0.5, expo_out, t_out=24.8, dur_out=0.35, scale_from=1.15)
        chip_row(ov, CHIPS_R1, 838, t)
        chip_row(ov, CHIPS_R2, 912, t)
        P(text_sprite("…que no dejan pasar un video sin revisarlo", SERIFI(36), CREAM), W / 2, 1020, 21.7, 0.4, power3_out, t_out=24.8, dur_out=0.3, rise=26)
    elif sc == 3:
        P(text_sprite("¿QUÉ HAGO?", ANTON(86), GOLD), W / 2, 150, 25.45, 0.5, expo_out, t_out=32.5, dur_out=0.35, scale_from=1.3)
        P(text_sprite("Convierto una idea en un video", SERIF(43), CREAM), W / 2, 1006, 26.5, 0.4, power3_out, t_out=32.5, dur_out=0.35, rise=30)
        P(text_sprite("listo para publicar", SERIFB(43), GOLD), W / 2, 1068, 26.85, 0.4, power3_out, t_out=32.5, dur_out=0.35, rise=30)
        pasos = [("Escribo el guion", 33.24), ("Dirijo la animación", 34.56), ("Elijo las voces", 36.10), ("Cuido cada fotograma", 37.16)]
        for i, (txt, tin) in enumerate(pasos):
            sp = text_sprite("◆  " + txt, SERIFB(43), CREAM)
            # alineado a la izquierda: paste_anim centra; compensamos con cx
            P(sp, 96 + sp.width / 2, 872 + i * 76, tin, 0.37, power3_out, t_out=40.95, dur_out=0.3, rise=30)
        P(text_sprite("…hasta que el mensaje llegue con poder", SERIFI(39), GOLD), W / 2, 1206, 38.9, 0.4, power3_out, t_out=40.95, dur_out=0.3, rise=26)
    elif sc == 4:
        P(text_sprite("¿CÓMO SE ME USA?", ANTON(70), GOLD), W / 2, 148, 41.65, 0.45, expo_out, t_out=45.45, dur_out=0.35, scale_from=1.25)
        P(text_sprite("Muy fácil.", SERIFI(46), GOLD), W / 2, 1085, 43.1, 0.4, power3_out, t_out=45.45, dur_out=0.3, rise=26)
        P(text_sprite("Una nota de voz por WhatsApp", SERIFB(50), CREAM), W / 2, 946, 45.95, 0.4, power3_out, t_out=49.9, dur_out=0.3, rise=30)
        P(text_sprite("y el equipo entero", SERIF(42), CREAM), W / 2, 1024, 47.35, 0.4, power3_out, t_out=49.9, dur_out=0.3, rise=30)
        P(text_sprite("SE PONE EN MARCHA", ANTON(74), GOLD), W / 2, 1112, 47.95, 0.5, expo_out, t_out=49.9, dur_out=0.3, scale_from=1.3)
        P(text_sprite("Así nacieron los cortos, las series infantiles", SERIF(37), CREAM), W / 2, 1086, 50.1, 0.4, power3_out, rise=28)
        P(text_sprite("y este mismo video", SERIF(37), CREAM), W / 2, 1138, 50.45, 0.4, power3_out, rise=28)
    elif sc == 5:
        P(text_sprite("Narrado con la voz que él eligió para mí", SERIFI(37), CREAM), W / 2, 156, 55.25, 0.4, power3_out, t_out=57.6, dur_out=0.3, rise=24)
        P(text_sprite("SOY ABEL", ANTON(112), GOLD), W / 2, 566, 58.05, 0.55, expo_out, scale_from=1.3)
        P(text_sprite("Estoy aquí para servir a la obra de Dios,", SERIF(41), CREAM), W / 2, 1058, 58.95, 0.4, power3_out, rise=28)
        P(text_sprite("junto a ti", SERIFB(46), GOLD), W / 2, 1124, 62.05, 0.4, power3_out, rise=28)
    elif sc == 6:
        lt = t - 63.32
        P(MEDALLON_S6, W / 2, 392, 63.42, 0.45, power3_out, scale_from=1.15, rise=16)
        sp = text_sprite("ABEL", ANTON(124), GOLD)
        P(sp, W / 2, 640, 63.67, 0.6, expo_out, spring=True)
        P(text_sprite("Coordinador de los equipos creativos", SERIF(39), CREAM), W / 2, 762, 63.95, 0.4, power3_out, rise=24)
        P(DIV, W / 2, 838, 64.2, 0.35, sine_io)
        P(text_sprite("MINISTERIO TIEMPO DE AVIVAMIENTO", SERIFB(28), GOLD, tracking=2), W / 2, 892, 64.35, 0.4, power3_out, rise=20)
        P(text_sprite("Si quieres más, comparte y sigue", SERIFI(37), CREAM), W / 2, 1052, 64.6, 0.4, power3_out, rise=22)
        P(text_sprite("esta cuenta para más", SERIFI(37), CREAM), W / 2, 1104, 64.75, 0.4, power3_out, rise=22)
    return ov

# ---------- bucle principal ----------
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--start", type=int, required=True)
    ap.add_argument("--end", type=int, required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    # Entrada: fondos s1..s6 recortados a los fotogramas exactos de cada escena
    segs = [("s1", 237), ("s2", 522), ("s3", 486), ("s4", 408), ("s5", 247), ("s6", 98)]
    fc = []
    for i, (name, n) in enumerate(segs):
        fc.append(f"[{i}:v]trim=end_frame={n},setpts=N/(30*TB)[v{i}]")
    fc.append("".join(f"[v{i}]" for i in range(len(segs))) + f"concat=n={len(segs)}:v=1[out]")
    fc.append(f"[out]trim=start_frame={a.start}:end_frame={a.end},setpts=N/(30*TB)[final]")
    cmd_in = ["ffmpeg", "-v", "error"]
    for name, _ in segs:
        cmd_in += ["-i", f"{BASE}/fondos/{name}.mp4"]
    cmd_in += ["-filter_complex", ";".join(fc), "-map", "[final]", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"]
    pin = subprocess.Popen(cmd_in, stdout=subprocess.PIPE)
    cmd_out = ["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
               "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-an", "-c:v", "libx264",
               "-crf", "16", "-preset", "medium", "-pix_fmt", "yuv420p", a.out]
    pout = subprocess.Popen(cmd_out, stdin=subprocess.PIPE)
    fsize = W * H * 3
    bounds = [(0, 237), (237, 759), (759, 1245), (1245, 1653), (1653, 1900), (1900, 1998)]
    for f in range(a.start, a.end):
        raw = pin.stdout.read(fsize)
        if len(raw) < fsize:
            print(f"FIN DE ENTRADA en fotograma {f}", file=sys.stderr); break
        img = Image.frombuffer("RGB", (W, H), raw).convert("RGBA")
        # push-in lento por escena (todas; los fondos ya no traen zoompan)
        for si, (fa, fb) in enumerate(bounds):
            if fa <= f < fb:
                pr = (f - fa) / max(1, fb - fa)
                z = 1.0 + 0.05 * pr
                nw, nh = int(W * z), int(H * z)
                img = img.resize((nw, nh), Image.LANCZOS).crop(((nw - W) // 2, (nh - H) // 2, (nw - W) // 2 + W, (nh - H) // 2 + H))
                break
        img.alpha_composite(overlay(f / FPS))
        pout.stdin.write(img.convert("RGB").tobytes())
        if f % 150 == 0: print(f"frame {f}", flush=True)
    pin.stdout.close(); pout.stdin.close(); pout.wait(); pin.wait()
    print("CHUNK_OK", a.out)

if __name__ == "__main__":
    main()
