"""Modelo de proyecto de OpenCut IA.

Un proyecto es un documento JSON con pistas (tracks) y clips:

- pista ``video``: clips AV que se concatenan en orden (pista principal).
- pista ``audio``: clips de audio que se mezclan sobre la pista principal,
  colocados en su ``start`` de la línea de tiempo.
- pista ``text``: textos superpuestos (drawtext) con start/end.
- pista ``subtitle``: cues de subtítulos con start/end (se queman al exportar).

Clip de video:  {id, kind:"av", source, in, out, volume}
Clip de audio:  {id, kind:"audio", source, start, in, out, volume}
Clip de texto:  {id, kind:"text", text, start, end, position, fontsize, color}
Clip subtítulo: {id, kind:"subtitle", text, start, end}
"""

from __future__ import annotations

import json
import re
import subprocess
import uuid
from datetime import datetime, timezone
from pathlib import Path

FORMAT = "opencut-ia-project"
VERSION = 1


def _now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def _uid() -> str:
    return uuid.uuid4().hex[:8]


def probe(path: str) -> dict:
    """Devuelve {duration, has_audio, has_video, width, height} de un archivo."""
    out = subprocess.run(
        [
            "ffprobe", "-v", "error", "-show_entries",
            "format=duration:stream=codec_type,width,height",
            "-of", "json", str(path),
        ],
        capture_output=True, text=True, check=True,
    )
    data = json.loads(out.stdout)
    info = {"duration": 0.0, "has_audio": False, "has_video": False,
            "width": 0, "height": 0}
    info["duration"] = float(data.get("format", {}).get("duration", 0.0))
    for st in data.get("streams", []):
        if st.get("codec_type") == "audio":
            info["has_audio"] = True
        elif st.get("codec_type") == "video":
            info["has_video"] = True
            info["width"] = int(st.get("width", 0))
            info["height"] = int(st.get("height", 0))
    return info


def new_project(name: str, fps: int = 30) -> dict:
    return {
        "format": FORMAT,
        "version": VERSION,
        "name": name,
        "created": _now(),
        "modified": _now(),
        "fps": fps,
        "style": {},
        "transition": {"type": "none", "duration": 0.5},
        "ducking": {"enabled": False, "threshold_db": -30.0, "ratio": 6.0},
        "watermark": None,
        "tracks": [
            {"id": "video-1", "type": "video", "clips": []},
            {"id": "audio-1", "type": "audio", "clips": []},
            {"id": "text-1", "type": "text", "clips": []},
            {"id": "sub-1", "type": "subtitle", "clips": []},
        ],
    }


def save_project(project: dict, path: str | Path) -> str:
    project["modified"] = _now()
    p = Path(path)
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(project, indent=2, ensure_ascii=False),
                 encoding="utf-8")
    return str(p)


def load_project(path: str | Path) -> dict:
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    if data.get("format") != FORMAT:
        raise ValueError(f"No es un proyecto OpenCut IA: {path}")
    return data


def get_track(project: dict, track_type: str, create: bool = True) -> dict:
    for tr in project["tracks"]:
        if tr["type"] == track_type:
            return tr
    if not create:
        raise KeyError(f"El proyecto no tiene pista {track_type}")
    tr = {"id": f"{track_type}-{len(project['tracks']) + 1}",
          "type": track_type, "clips": []}
    project["tracks"].append(tr)
    return tr


def find_clip(project: dict, clip_id: str) -> tuple[dict, dict]:
    """Devuelve (track, clip) o lanza KeyError."""
    for tr in project["tracks"]:
        for clip in tr["clips"]:
            if clip["id"] == clip_id:
                return tr, clip
    raise KeyError(f"Clip no encontrado: {clip_id}")


def clip_duration(clip: dict) -> float:
    return float(clip["out"]) - float(clip["in"])


def timeline_duration(project: dict) -> float:
    """Duración total = suma de los clips de la pista de video principal."""
    try:
        tr = get_track(project, "video", create=False)
    except KeyError:
        return 0.0
    return sum(clip_duration(c) for c in tr["clips"])


# ---------------------------------------------------------------- operaciones

def add_clip(project: dict, source: str, in_point: float = 0.0,
             out_point: float | None = None, volume: float = 1.0) -> dict:
    src = str(Path(source).expanduser())
    if not Path(src).exists():
        raise FileNotFoundError(f"No existe el archivo fuente: {src}")
    info = probe(src)
    if not info["has_video"]:
        raise ValueError(f"La fuente no tiene pista de video: {src}")
    if out_point is None:
        out_point = info["duration"]
    if not (0.0 <= in_point < out_point <= info["duration"] + 0.05):
        raise ValueError(
            f"Rango inválido in={in_point} out={out_point} "
            f"(duración de la fuente: {info['duration']:.2f}s)")
    clip = {"id": _uid(), "kind": "av", "source": src,
            "in": float(in_point), "out": float(out_point),
            "volume": float(volume)}
    get_track(project, "video")["clips"].append(clip)
    return clip


def trim_clip(project: dict, clip_id: str, in_point: float,
              out_point: float) -> dict:
    _, clip = find_clip(project, clip_id)
    if clip["kind"] not in ("av", "audio"):
        raise ValueError("Solo se puede recortar un clip de video o audio")
    info = probe(clip["source"])
    if not (0.0 <= in_point < out_point <= info["duration"] + 0.05):
        raise ValueError(
            f"Rango inválido in={in_point} out={out_point} "
            f"(duración de la fuente: {info['duration']:.2f}s)")
    clip["in"] = float(in_point)
    clip["out"] = float(out_point)
    return clip


def split_clip(project: dict, clip_id: str, at: float) -> tuple[dict, dict]:
    """Parte un clip AV/audio a los ``at`` segundos desde su inicio."""
    track, clip = find_clip(project, clip_id)
    if clip["kind"] not in ("av", "audio"):
        raise ValueError("Solo se puede partir un clip de video o audio")
    dur = clip_duration(clip)
    if not (0.0 < at < dur):
        raise ValueError(f"El corte debe estar entre 0 y {dur:.2f}s del clip")
    cut = float(clip["in"]) + float(at)
    second = dict(clip)
    second["id"] = _uid()
    second["in"] = cut
    if clip["kind"] == "audio":
        second["start"] = float(clip.get("start", 0.0)) + float(at)
    clip["out"] = cut
    idx = track["clips"].index(clip)
    track["clips"].insert(idx + 1, second)
    return clip, second


def add_text_overlay(project: dict, text: str, start: float, end: float,
                     position: str = "top", fontsize: int = 64,
                     color: str = "white") -> dict:
    if position not in ("top", "center", "bottom"):
        raise ValueError("position debe ser top, center o bottom")
    if not (0.0 <= start < end):
        raise ValueError("start debe ser menor que end")
    clip = {"id": _uid(), "kind": "text", "text": text,
            "start": float(start), "end": float(end),
            "position": position, "fontsize": int(fontsize), "color": color}
    get_track(project, "text")["clips"].append(clip)
    return clip


def add_audio(project: dict, source: str, start: float = 0.0,
              in_point: float = 0.0, out_point: float | None = None,
              volume: float = 1.0) -> dict:
    src = str(Path(source).expanduser())
    if not Path(src).exists():
        raise FileNotFoundError(f"No existe el archivo de audio: {src}")
    info = probe(src)
    if not info["has_audio"]:
        raise ValueError(f"La fuente no tiene pista de audio: {src}")
    if out_point is None:
        out_point = info["duration"]
    if not (0.0 <= in_point < out_point <= info["duration"] + 0.05):
        raise ValueError(
            f"Rango inválido in={in_point} out={out_point} "
            f"(duración de la fuente: {info['duration']:.2f}s)")
    clip = {"id": _uid(), "kind": "audio", "source": src,
            "start": float(start), "in": float(in_point),
            "out": float(out_point), "volume": float(volume)}
    get_track(project, "audio")["clips"].append(clip)
    return clip


def set_volume(project: dict, clip_id: str, volume: float) -> dict:
    _, clip = find_clip(project, clip_id)
    if clip["kind"] not in ("av", "audio"):
        raise ValueError("Ese clip no tiene volumen ajustable")
    if volume < 0:
        raise ValueError("El volumen no puede ser negativo")
    clip["volume"] = float(volume)
    return clip


_SRT_TIME = re.compile(
    r"(\d+):(\d+):(\d+)[,.](\d+)\s*-->\s*(\d+):(\d+):(\d+)[,.](\d+)")


def _srt_seconds(h: str, m: str, s: str, ms: str) -> float:
    return (int(h) * 3600 + int(m) * 60 + int(s)
            + int(ms.ljust(3, "0")[:3]) / 1000.0)


def parse_srt(srt_text: str) -> list[dict]:
    cues = []
    blocks = re.split(r"\n\s*\n", srt_text.strip())
    for block in blocks:
        lines = [ln for ln in block.strip().splitlines() if ln.strip()]
        for i, ln in enumerate(lines):
            m = _SRT_TIME.search(ln)
            if m:
                text = " ".join(lines[i + 1:]).strip()
                if text:
                    cues.append({
                        "start": _srt_seconds(*m.groups()[:4]),
                        "end": _srt_seconds(*m.groups()[4:]),
                        "text": text,
                    })
                break
    return cues


def add_subtitles(project: dict, srt: str | None = None,
                  cues: list[dict] | None = None) -> list[dict]:
    """Añade subtítulos desde un texto SRT o una lista de cues."""
    parsed: list[dict] = []
    if srt:
        parsed = parse_srt(srt)
    if cues:
        for c in cues:
            parsed.append({"start": float(c["start"]), "end": float(c["end"]),
                           "text": str(c["text"])})
    if not parsed:
        raise ValueError("No se encontró ningún subtítulo válido")
    track = get_track(project, "subtitle")
    added = []
    for c in parsed:
        if not (0.0 <= c["start"] < c["end"]):
            raise ValueError(f"Cue inválido: {c}")
        clip = {"id": _uid(), "kind": "subtitle", "text": c["text"],
                "start": c["start"], "end": c["end"]}
        track["clips"].append(clip)
        added.append(clip)
    return added


def summary(project: dict) -> dict:
    return {
        "name": project["name"],
        "fps": project["fps"],
        "duration": round(timeline_duration(project), 3),
        "style": project.get("style", {}),
        "transition": project.get("transition", {"type": "none"}),
        "ducking": project.get("ducking", {"enabled": False}),
        "watermark": project.get("watermark"),
        "tracks": [
            {"id": tr["id"], "type": tr["type"], "clips": tr["clips"]}
            for tr in project["tracks"]
        ],
    }


# ------------------------------------------------------- operaciones «esteroides»

def set_speed(project: dict, clip_id: str, factor: float) -> dict:
    """Cambia la velocidad de un clip (0.5 = mitad, 2.0 = doble)."""
    _, clip = find_clip(project, clip_id)
    if clip["kind"] not in ("av", "audio"):
        raise ValueError("Ese clip no admite cambio de velocidad")
    if not (0.1 <= factor <= 8.0):
        raise ValueError("factor debe estar entre 0.1 y 8.0")
    clip["speed"] = float(factor)
    return clip


def ken_burns(project: dict, clip_id: str, zoom_from: float = 1.0,
              zoom_to: float = 1.25) -> dict:
    """Aplica efecto Ken Burns (zoom suave) a un clip de video."""
    _, clip = find_clip(project, clip_id)
    if clip["kind"] != "av":
        raise ValueError("Ken Burns solo aplica a clips de video")
    if not (1.0 <= zoom_from <= 3.0 and 1.0 <= zoom_to <= 3.0):
        raise ValueError("Los zooms deben estar entre 1.0 y 3.0")
    clip["kenburns"] = {"from": float(zoom_from), "to": float(zoom_to)}
    return clip


def set_grade(project: dict, grade_filter: str) -> dict:
    """Fija el filtro de grado de color del proyecto (cadena ffmpeg)."""
    style = project.setdefault("style", {})
    if grade_filter:
        style["grade_filter"] = grade_filter
    else:
        style.pop("grade_filter", None)
    return style


def set_transition(project: dict, type_: str, duration: float = 0.5) -> dict:
    """Transición entre clips de la pista principal: none|fade|crossfade."""
    if type_ not in ("none", "fade", "crossfade"):
        raise ValueError("type debe ser none, fade o crossfade")
    if not (0.05 <= duration <= 3.0):
        raise ValueError("duration debe estar entre 0.05 y 3.0")
    project["transition"] = {"type": type_, "duration": float(duration)}
    return project["transition"]


def set_ducking(project: dict, enabled: bool, threshold_db: float = -30.0,
                ratio: float = 6.0) -> dict:
    """Ducking: la música (pistas de audio) baja bajo la voz principal."""
    project["ducking"] = {"enabled": bool(enabled),
                          "threshold_db": float(threshold_db),
                          "ratio": float(ratio)}
    return project["ducking"]


def set_watermark(project: dict, image: str | None,
                  position: str = "top-right",
                  opacity: float = 0.85) -> dict | None:
    """Marca de agua / logo superpuesto durante todo el video."""
    if image is None:
        project["watermark"] = None
        return None
    if position not in ("top-right", "top-left", "bottom-right",
                        "bottom-left", "center"):
        raise ValueError("position no válida")
    src = str(Path(image).expanduser())
    if not Path(src).exists():
        raise FileNotFoundError(f"No existe la imagen: {src}")
    if not (0.0 < opacity <= 1.0):
        raise ValueError("opacity debe estar entre 0 y 1")
    project["watermark"] = {"image": src, "position": position,
                            "opacity": float(opacity)}
    return project["watermark"]


def reframe(project: dict, width: int, height: int, fit: str = "pad") -> dict:
    """Reencuadra el lienzo de salida (p. ej. 9:16 <-> 16:9).

    fit: pad (bandas) o crop (recorte para llenar).
    """
    if fit not in ("pad", "crop"):
        raise ValueError("fit debe ser pad o crop")
    if width <= 0 or height <= 0:
        raise ValueError("Dimensiones no válidas")
    style = project.setdefault("style", {})
    style["canvas"] = {"width": int(width), "height": int(height)}
    style["fit"] = fit
    return style


def normalize_loudness(project: dict, target_lufs: float) -> dict:
    """Fija el objetivo de sonoridad integrada (LUFS) de la exportación."""
    if not (-36.0 <= target_lufs <= -5.0):
        raise ValueError("target_lufs debe estar entre -36 y -5")
    style = project.setdefault("style", {})
    style["loudness_lufs"] = float(target_lufs)
    return style
