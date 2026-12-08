"""Motor de estilo de OpenCut IA.

``analyze_style`` mira un video (archivo local o URL) y extrae un
**perfil de estilo** en JSON: formato, ritmo de cortes, paleta y grado
de color, perfil de audio y tratamiento de texto. ``apply_style``
adopta ese perfil en un proyecto: grado (filtros ffmpeg), lienzo,
objetivo de sonoridad y defaults de texto.

Se copia el ESTILO, nunca el contenido protegido de la referencia
(ni su música ni su metraje): la referencia solo se mide.
"""

from __future__ import annotations

import json
import math
import re
import subprocess
import tempfile
from collections import Counter
from pathlib import Path

from . import model

SCENE_THRESHOLD = 0.35
SAMPLE_FRAMES = 6
SAMPLE_WIDTH = 160


# ------------------------------------------------------------------ fuentes

def fetch_source(source: str, dest_dir: str | None = None) -> str:
    """Si es una URL, la descarga con yt-dlp y devuelve la ruta local.

    La referencia descargada se usa SOLO para medir su estilo; nunca
    se re-sube ni se redistribuye.
    """
    if not source.startswith(("http://", "https://")):
        p = Path(source).expanduser()
        if not p.exists():
            raise FileNotFoundError(f"No existe el archivo: {source}")
        return str(p)
    dest = Path(dest_dir or tempfile.mkdtemp(prefix="opencut_ia_ref_"))
    dest.mkdir(parents=True, exist_ok=True)
    try:
        import yt_dlp
    except ImportError as exc:
        raise RuntimeError(
            "Para analizar URLs hace falta yt-dlp "
            "(pip install yt-dlp) o descargar el archivo a mano.") from exc
    outtmpl = str(dest / "referencia.%(ext)s")
    opts = {"outtmpl": outtmpl, "format": "mp4/best[height<=720]/best",
            "quiet": True, "no_warnings": True, "noplaylist": True}
    with yt_dlp.YoutubeDL(opts) as ydl:
        info = ydl.extract_info(source, download=True)
        path = ydl.prepare_filename(info)
    if not Path(path).exists():
        candidates = sorted(dest.glob("referencia.*"))
        if not candidates:
            raise RuntimeError("yt-dlp no produjo ningún archivo")
        path = str(candidates[0])
    return path


# ------------------------------------------------------------------ medidas

def _probe_full(path: str) -> dict:
    out = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries",
         "format=duration:stream=codec_type,width,height,avg_frame_rate",
         "-of", "json", path],
        capture_output=True, text=True, check=True)
    data = json.loads(out.stdout)
    info = {"duration": float(data.get("format", {}).get("duration", 0.0)),
            "width": 0, "height": 0, "fps": 0.0, "has_audio": False}
    for st in data.get("streams", []):
        if st.get("codec_type") == "video" and not info["width"]:
            info["width"] = int(st.get("width", 0))
            info["height"] = int(st.get("height", 0))
            num, _, den = st.get("avg_frame_rate", "0/1").partition("/")
            try:
                info["fps"] = round(float(num) / float(den or 1), 2)
            except (ValueError, ZeroDivisionError):
                info["fps"] = 0.0
        elif st.get("codec_type") == "audio":
            info["has_audio"] = True
    return info


def _scene_cuts(path: str, duration: float) -> list[float]:
    proc = subprocess.run(
        ["ffmpeg", "-v", "info", "-i", path,
         "-vf", f"select='gt(scene,{SCENE_THRESHOLD})',showinfo",
         "-f", "null", "-"],
        capture_output=True, text=True)
    times = []
    for m in re.finditer(r"pts_time:([0-9.]+)", proc.stderr):
        t = float(m.group(1))
        if 0.05 < t < duration - 0.05:
            times.append(round(t, 2))
    return times


def _frame_rgb(path: str, at: float) -> tuple[int, int, bytes]:
    """Decodifica un fotograma pequeño a RGB crudo. Devuelve (w, h, bytes)."""
    proc = subprocess.run(
        ["ffmpeg", "-v", "error", "-ss", str(at), "-i", path,
         "-frames:v", "1", "-vf", f"scale={SAMPLE_WIDTH}:-2",
         "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
        capture_output=True)
    raw = proc.stdout
    if not raw:
        raise RuntimeError(f"No se pudo decodificar un fotograma en {at}s")
    # La altura se deduce del tamaño: ancho fijo SAMPLE_WIDTH (par).
    px = len(raw) // 3
    h = px // SAMPLE_WIDTH
    return SAMPLE_WIDTH, h, raw


def _color_stats(path: str, duration: float) -> dict:
    n = SAMPLE_FRAMES
    times = [duration * (i + 0.5) / n for i in range(n)]
    tot_r = tot_g = tot_b = 0.0
    tot_luma = tot_luma2 = 0.0
    tot_sat = 0.0
    count = 0
    palette: Counter = Counter()
    band_edge = {"top": 0.0, "bottom": 0.0}
    band_static = {"top": [], "bottom": []}
    prev_bands: dict[str, list[float]] = {}
    for t in times:
        w, h, raw = _frame_rgb(path, t)
        # rejilla de luminancia para bandas (texto quemado)
        lum = [0.0] * (w * h)
        for i in range(0, len(raw), 3):
            r, g, b = raw[i], raw[i + 1], raw[i + 2]
            tot_r += r
            tot_g += g
            tot_b += b
            y = 0.2126 * r + 0.7152 * g + 0.0722 * b
            lum[i // 3] = y
            tot_luma += y
            tot_luma2 += y * y
            mx, mn = max(r, g, b), min(r, g, b)
            tot_sat += (mx - mn) / mx if mx else 0.0
            count += 1
            palette[((r >> 6) << 4) | ((g >> 6) << 2) | (b >> 6)] += 1
        # bandas: densidad de bordes por filas
        def band_edges(y0: int, y1: int) -> list[float]:
            rows = []
            for yy in range(y0, y1):
                base = yy * w
                e = 0.0
                for xx in range(w - 1):
                    e += abs(lum[base + xx + 1] - lum[base + xx])
                rows.append(e / w)
            return rows
        top = band_edges(0, max(2, int(h * 0.18)))
        bot = band_edges(int(h * 0.80), h)
        for name, rows in (("top", top), ("bottom", bot)):
            band_edge[name] += sum(rows) / len(rows)
            if name in prev_bands:
                a, b = prev_bands[name], rows
                m = min(len(a), len(b))
                diff = sum(abs(a[i] - b[i]) for i in range(m)) / m
                band_static[name].append(diff)
            prev_bands[name] = rows
    mean_r, mean_g, mean_b = (tot_r / count, tot_g / count, tot_b / count)
    luma_mean = tot_luma / count
    luma_std = math.sqrt(max(0.0, tot_luma2 / count - luma_mean ** 2))
    top_colors = []
    for key, cnt in palette.most_common(5):
        r = ((key >> 4) & 3) * 85
        g = ((key >> 2) & 3) * 85
        b = (key & 3) * 85
        top_colors.append({"hex": f"#{r:02x}{g:02x}{b:02x}",
                           "share": round(cnt / count, 3)})
    text = {"method": "band-edge-heuristic (sin OCR)",
            "top_edge_density": round(band_edge["top"] / n, 2),
            "bottom_edge_density": round(band_edge["bottom"] / n, 2)}
    for name in ("top", "bottom"):
        density = text[f"{name}_edge_density"]
        changes = band_static[name]
        change = (sum(changes) / len(changes)) if changes else 999.0
        # texto quemado típico: muchos bordes y casi estático entre cortes
        text[f"{name}_likely_text"] = bool(density > 14 and change < 6)
    if text["bottom_likely_text"] and not text["top_likely_text"]:
        text["dominant_position"] = "bottom"
    elif text["top_likely_text"] and not text["bottom_likely_text"]:
        text["dominant_position"] = "top"
    elif text["top_likely_text"] and text["bottom_likely_text"]:
        text["dominant_position"] = "top+bottom"
    else:
        text["dominant_position"] = "none-detected"
    return {
        "mean_rgb": [round(mean_r, 1), round(mean_g, 1), round(mean_b, 1)],
        "luma_mean": round(luma_mean, 1),
        "luma_std_contrast": round(luma_std, 1),
        "saturation_mean": round(tot_sat / count, 3),
        "warmth_r_minus_b": round(mean_r - mean_b, 1),
        "palette": top_colors,
        "text": text,
    }


def _audio_stats(path: str, has_audio: bool) -> dict | None:
    if not has_audio:
        return None
    proc = subprocess.run(
        ["ffmpeg", "-v", "info", "-i", path, "-vn",
         "-af", "loudnorm=print_format=json", "-f", "null", "-"],
        capture_output=True, text=True)
    m = re.search(r"\{\s*\"input_i\".*?\}", proc.stderr, re.S)
    if not m:
        return {"error": "loudnorm no devolvió medición"}
    data = json.loads(m.group(0))
    return {
        "integrated_lufs": float(data["input_i"]),
        "true_peak_db": float(data["input_tp"]),
        "lra": float(data["input_lra"]),
        "threshold_lufs": float(data["input_thresh"]),
    }


def _clamp(v: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, v))


def derive_grade(color: dict) -> dict:
    """Traduce las medidas de color a un filtro de grado ffmpeg."""
    contrast = _clamp(color["luma_std_contrast"] / 52.0, 0.80, 1.40)
    saturation = _clamp(color["saturation_mean"] / 0.32, 0.60, 1.60)
    brightness = _clamp((color["luma_mean"] - 118.0) / 255.0, -0.08, 0.08)
    warm = _clamp(color["warmth_r_minus_b"] / 255.0, -0.25, 0.25)
    grade = (
        f"eq=contrast={contrast:.3f}:saturation={saturation:.3f}:"
        f"brightness={brightness:.3f},"
        f"colorbalance=rs={warm * 0.5:.3f}:gs=0.000:bs={-warm * 0.5:.3f}:"
        f"rm={warm * 0.4:.3f}:gm=0.000:bm={-warm * 0.4:.3f}")
    return {"filter": grade, "contrast": round(contrast, 3),
            "saturation": round(saturation, 3),
            "brightness": round(brightness, 3),
            "warmth_shift": round(warm, 3)}


# ------------------------------------------------------------------ API

def analyze_style(source: str) -> dict:
    """Analiza un video (ruta local o URL) y devuelve su perfil de estilo."""
    path = fetch_source(source)
    info = _probe_full(path)
    duration = info["duration"]
    cuts = _scene_cuts(path, duration)
    color = _color_stats(path, duration)
    audio = _audio_stats(path, info["has_audio"])
    grade = derive_grade(color)
    w, h = info["width"], info["height"]
    from math import gcd
    g = gcd(w, h) or 1
    text_pos = color["text"]["dominant_position"]
    profile = {
        "source": source,
        "analyzed_file": path,
        "format": {
            "width": w, "height": h, "fps": info["fps"],
            "aspect": f"{w // g}:{h // g}" if w and h else None,
            "duration": round(duration, 2),
        },
        "rhythm": {
            "cuts": len(cuts),
            "cut_times": cuts[:200],
            "cuts_per_minute": round(len(cuts) / (duration / 60.0), 2)
            if duration else 0.0,
            "avg_shot_length_s": round(duration / (len(cuts) + 1), 2)
            if duration else 0.0,
        },
        "color": color,
        "audio": audio,
        "derived": {
            "grade_filter": grade,
            "loudness_target_lufs": audio["integrated_lufs"] if audio
            and "integrated_lufs" in audio else None,
            "canvas": {"width": w, "height": h},
            "text_defaults": {
                "position": text_pos if text_pos in ("top", "bottom")
                else "bottom",
                "fontsize": 64, "color": "white",
            },
        },
        "note": "Perfil de ESTILO medido de la referencia. No contiene "
                "ni reutiliza su contenido (metraje/música).",
    }
    return profile


def _relative_grade(ref_color: dict, src_color: dict) -> str:
    """Grado RELATIVO: cuánto hay que corregir el clip destino para
    acercarlo al color medido de la referencia."""
    contrast = _clamp(
        ref_color["luma_std_contrast"]
        / max(src_color["luma_std_contrast"], 1.0), 0.70, 1.50)
    saturation = _clamp(
        ref_color["saturation_mean"]
        / max(src_color["saturation_mean"], 0.05), 0.50, 1.80)
    brightness = _clamp(
        (ref_color["luma_mean"] - src_color["luma_mean"]) / 255.0 * 0.7,
        -0.10, 0.10)
    warm = _clamp(
        (ref_color["warmth_r_minus_b"] - src_color["warmth_r_minus_b"])
        / 255.0, -0.25, 0.25)
    return (
        f"eq=contrast={contrast:.3f}:saturation={saturation:.3f}:"
        f"brightness={brightness:.3f},"
        f"colorbalance=rs={warm * 0.5:.3f}:gs=0.000:bs={-warm * 0.5:.3f}:"
        f"rm={warm * 0.4:.3f}:gm=0.000:bm={-warm * 0.4:.3f}")


def apply_style(project: dict, profile: dict) -> dict:
    """Adopta un perfil de estilo en el proyecto activo.

    Si el proyecto ya tiene clips, el grado se calcula RELATIVO:
    se mide el primer clip y se corrige hacia la referencia. Si no
    hay clips todavía, se usa el grado absoluto derivado del perfil.
    """
    derived = profile.get("derived", {})
    style = project.setdefault("style", {})
    grade = None
    basis = "absoluto (solo referencia)"
    try:
        vtrack = model.get_track(project, "video", create=False)
        if vtrack["clips"]:
            src = vtrack["clips"][0]["source"]
            src_info = _probe_full(src)
            src_color = _color_stats(src, src_info["duration"])
            grade = _relative_grade(profile["color"], src_color)
            basis = "relativo (medido sobre el primer clip)"
    except Exception:
        grade = None
    if grade:
        style["grade_filter"] = grade
    elif derived.get("grade_filter"):
        style["grade_filter"] = derived["grade_filter"]["filter"]
    style["grade_basis"] = basis
    if derived.get("canvas"):
        style["canvas"] = derived["canvas"]
        style.setdefault("fit", "pad")
    if derived.get("loudness_target_lufs") is not None:
        style["loudness_lufs"] = derived["loudness_target_lufs"]
    if derived.get("text_defaults"):
        style["text_defaults"] = derived["text_defaults"]
    project["style"] = style
    return style


# Presets de grado con nombre (para set_grade)
GRADE_PRESETS = {
    "ninguno": "",
    "grabado": ("eq=contrast=1.14:saturation=0.45:brightness=0.02,"
                "colorbalance=rs=0.14:gs=0.04:bs=-0.14:"
                "rm=0.12:gm=0.03:bm=-0.12"),
    "sepia": ("eq=contrast=1.05:saturation=0.45,"
              "colorbalance=rs=0.16:gs=0.06:bs=-0.16:"
              "rm=0.10:gm=0.02:bm=-0.12"),
    "cine_calido": ("eq=contrast=1.10:saturation=1.08,"
                    "colorbalance=rs=0.08:bs=-0.08:rm=0.06:bm=-0.06"),
    "cine_frio": ("eq=contrast=1.10:saturation=0.95,"
                  "colorbalance=rs=-0.08:bs=0.10:rm=-0.05:bm=0.07"),
    "vintage": ("eq=contrast=0.92:saturation=0.70:brightness=0.04,"
                "colorbalance=rs=0.10:gs=0.03:bs=-0.08"),
    "blanco_y_negro": "hue=s=0,eq=contrast=1.08",
    "vivido": "eq=contrast=1.08:saturation=1.45",
}
