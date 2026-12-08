"""Servidor MCP de OpenCut IA.

Expone el editor como herramientas MCP (transporte stdio) para que
cualquier IA compatible con MCP pueda crear proyectos, editar clips,
copiar estilos, añadir textos/subtítulos y exportar video con presets.

Arquitectura «esteroides»: las operaciones viven en un REGISTRO
(``OPS``). Añadir una operación nueva = escribir una función con el
decorador ``@op(...)``; el núcleo no se toca. La herramienta
``describe_capabilities`` publica el registro a cualquier IA conectada.

Uso:
    python -m opencut_ia.server
    OPENCUT_IA_PROJECTS=/ruta/proyectos python -m opencut_ia.server
"""

from __future__ import annotations

import json
import os
import subprocess
from pathlib import Path

from mcp.server.fastmcp import FastMCP

from . import __version__, model, render, style as style_mod

mcp = FastMCP("opencut-ia")

_REPO_ROOT = Path(__file__).resolve().parents[2]
PROJECTS_DIR = Path(os.environ.get(
    "OPENCUT_IA_PROJECTS", _REPO_ROOT / "projects"))

STATE: dict = {"project": None, "path": None}

# ---------------------------------------------------------------- registro

OPS: list[dict] = []


def op(name: str, summary: str):
    """Registra una operación y la publica como herramienta MCP."""
    def deco(fn):
        OPS.append({"name": name, "summary": summary})
        return mcp.tool()(fn)
    return deco


def _require_project() -> dict:
    if STATE["project"] is None:
        raise ValueError(
            "No hay proyecto abierto. Usa create_project u open_project.")
    return STATE["project"]


def _persist() -> None:
    if STATE["path"]:
        model.save_project(STATE["project"], STATE["path"])


def _set_current(project: dict, path: str) -> dict:
    STATE["project"] = project
    STATE["path"] = path
    out = model.summary(project)
    out["path"] = path
    return out


# ------------------------------------------------------- capacidades

@op("describe_capabilities",
    "Describe todo lo que el editor sabe hacer: operaciones, presets "
    "de exportación y presets de grado. Úsala al conectar.")
def describe_capabilities() -> dict:
    """Devuelve el registro completo de capacidades de OpenCut IA."""
    return {
        "server": "opencut-ia",
        "version": __version__,
        "transport": "stdio (MCP)",
        "operations": OPS,
        "export_presets": {
            name: {"width": p["width"], "height": p["height"],
                   "loudnorm": p["loudnorm"]}
            for name, p in render.PRESETS.items()
        },
        "grade_presets": sorted(style_mod.GRADE_PRESETS),
        "project_format": "JSON con pistas video/audio/text/subtitle",
    }


# ------------------------------------------------------- proyecto

@op("create_project", "Crea un proyecto de edición nuevo y lo deja abierto.")
def create_project(name: str, fps: int = 30) -> dict:
    """Crea un proyecto nuevo. name: nombre (y archivo .json). fps: 30."""
    PROJECTS_DIR.mkdir(parents=True, exist_ok=True)
    safe = "".join(ch if ch.isalnum() or ch in "-_" else "-"
                   for ch in name).strip("-") or "proyecto"
    path = str(PROJECTS_DIR / f"{safe}.json")
    project = model.new_project(name, fps=fps)
    model.save_project(project, path)
    return _set_current(project, path)


@op("open_project", "Abre un proyecto existente desde su .json.")
def open_project(path: str) -> dict:
    """Abre un proyecto existente y lo deja activo."""
    project = model.load_project(path)
    return _set_current(project, str(path))


@op("list_project", "Devuelve el proyecto activo: pistas, clips, estilo.")
def list_project() -> dict:
    """Devuelve el proyecto activo completo."""
    project = _require_project()
    out = model.summary(project)
    out["path"] = STATE["path"]
    return out


# ------------------------------------------------------- edición base

@op("add_clip", "Añade un clip de video al final de la pista principal.")
def add_clip(source: str, in_point: float = 0.0,
             out_point: float | None = None, volume: float = 1.0) -> dict:
    """Añade un clip AV. out_point null = hasta el final de la fuente."""
    project = _require_project()
    clip = model.add_clip(project, source, in_point, out_point, volume)
    _persist()
    return {"clip": clip,
            "duration": round(model.timeline_duration(project), 3)}


@op("trim_clip", "Recorta un clip fijando in/out dentro de su fuente.")
def trim_clip(clip_id: str, in_point: float, out_point: float) -> dict:
    """Recorta un clip existente (segundos dentro de su fuente)."""
    project = _require_project()
    clip = model.trim_clip(project, clip_id, in_point, out_point)
    _persist()
    return {"clip": clip,
            "duration": round(model.timeline_duration(project), 3)}


@op("split_clip", "Parte un clip en dos a los N segundos de su inicio.")
def split_clip(clip_id: str, at: float) -> dict:
    """Parte un clip en dos a los ``at`` segundos desde su inicio."""
    project = _require_project()
    first, second = model.split_clip(project, clip_id, at)
    _persist()
    return {"first": first, "second": second,
            "duration": round(model.timeline_duration(project), 3)}


@op("add_text_overlay", "Texto superpuesto visible entre start y end.")
def add_text_overlay(text: str, start: float, end: float,
                     position: str = "top", fontsize: int = 64,
                     color: str = "white") -> dict:
    """Añade un texto superpuesto. position: top|center|bottom.

    Si el proyecto tiene un estilo aplicado y se usan los valores por
    defecto, se adoptan los defaults de texto del estilo.
    """
    project = _require_project()
    defaults = (project.get("style", {}) or {}).get("text_defaults")
    if defaults and position == "top" and fontsize == 64 \
            and color == "white":
        position = defaults.get("position", position)
        fontsize = int(defaults.get("fontsize", fontsize))
        color = defaults.get("color", color)
    clip = model.add_text_overlay(project, text, start, end, position,
                                  fontsize, color)
    _persist()
    return {"clip": clip}


@op("add_audio", "Añade audio que se mezcla sobre la pista principal.")
def add_audio(source: str, start: float = 0.0, volume: float = 1.0,
              in_point: float = 0.0,
              out_point: float | None = None) -> dict:
    """Añade un clip de audio mezclado desde el segundo ``start``."""
    project = _require_project()
    clip = model.add_audio(project, source, start, in_point, out_point,
                           volume)
    _persist()
    return {"clip": clip}


@op("set_volume", "Fija el volumen de un clip (1.0 = original).")
def set_volume(clip_id: str, volume: float) -> dict:
    """Fija el volumen de un clip de video o audio."""
    project = _require_project()
    clip = model.set_volume(project, clip_id, volume)
    _persist()
    return {"clip": clip}


@op("add_subtitles", "Añade subtítulos (SRT o cues JSON) que se queman "
                     "al exportar.")
def add_subtitles(srt: str = "", cues_json: str = "") -> dict:
    """Añade subtítulos desde un texto .srt o una lista JSON de cues
    {"start": s, "end": s, "text": "..."}."""
    project = _require_project()
    cues = json.loads(cues_json) if cues_json else None
    added = model.add_subtitles(project, srt=srt or None, cues=cues)
    _persist()
    return {"added": len(added), "clips": added}


# ------------------------------------------------------- esteroides

@op("set_speed", "Cambia la velocidad de un clip (rampa simple).")
def set_speed(clip_id: str, factor: float) -> dict:
    """Velocidad del clip: 0.5 = cámara lenta, 2.0 = rápido."""
    project = _require_project()
    clip = model.set_speed(project, clip_id, factor)
    _persist()
    return {"clip": clip,
            "duration": round(model.timeline_duration(project), 3)}


@op("ken_burns", "Zoom/paneo suave (Ken Burns) sobre un clip de video.")
def ken_burns(clip_id: str, zoom_from: float = 1.0,
              zoom_to: float = 1.25) -> dict:
    """Aplica un zoom progresivo centrado al clip (1.0–3.0)."""
    project = _require_project()
    clip = model.ken_burns(project, clip_id, zoom_from, zoom_to)
    _persist()
    return {"clip": clip}


@op("set_transition", "Transición entre clips: none|fade|crossfade.")
def set_transition(type: str, duration: float = 0.5) -> dict:
    """Fija la transición entre los clips de la pista principal."""
    project = _require_project()
    result = model.set_transition(project, type, duration)
    _persist()
    return {"transition": result}


@op("set_grade", "Grado de color por preset con nombre o filtro ffmpeg.")
def set_grade(preset: str = "", filter: str = "") -> dict:
    """Aplica un grado de color al proyecto.

    preset: ninguno|grabado|sepia|cine_calido|cine_frio|vintage|
    blanco_y_negro|vivido. O pasa ``filter`` con una cadena ffmpeg
    (eq=..., colorbalance=...) que tiene prioridad.
    """
    project = _require_project()
    if filter:
        grade = filter
    elif preset:
        if preset not in style_mod.GRADE_PRESETS:
            raise ValueError(
                f"Preset desconocido. Opciones: "
                f"{sorted(style_mod.GRADE_PRESETS)}")
        grade = style_mod.GRADE_PRESETS[preset]
    else:
        raise ValueError("Pasa preset o filter")
    result = model.set_grade(project, grade)
    _persist()
    return {"style": result}


@op("set_ducking", "La música baja automáticamente bajo la voz.")
def set_ducking(enabled: bool, threshold_db: float = -30.0,
                ratio: float = 6.0) -> dict:
    """Activa/desactiva el ducking de las pistas de audio bajo la
    pista principal (sidechain)."""
    project = _require_project()
    result = model.set_ducking(project, enabled, threshold_db, ratio)
    _persist()
    return {"ducking": result}


@op("normalize_loudness", "Objetivo de sonoridad LUFS de la exportación.")
def normalize_loudness(target_lufs: float) -> dict:
    """Fija el objetivo LUFS (p. ej. -14) aplicado al exportar."""
    project = _require_project()
    result = model.normalize_loudness(project, target_lufs)
    _persist()
    return {"style": result}


@op("add_watermark", "Logo/marca de agua sobre todo el video.")
def add_watermark(image: str, position: str = "top-right",
                  opacity: float = 0.85) -> dict:
    """Superpone una imagen (logo) durante todo el video.
    image vacío ("") quita la marca de agua."""
    project = _require_project()
    result = model.set_watermark(
        project, image or None, position, opacity)
    _persist()
    return {"watermark": result}


@op("reframe", "Reencuadra el lienzo: 9:16 <-> 16:9, pad o crop.")
def reframe(width: int, height: int, fit: str = "pad") -> dict:
    """Cambia el lienzo de salida. fit: pad (bandas) | crop (llenar)."""
    project = _require_project()
    result = model.reframe(project, width, height, fit)
    _persist()
    return {"style": result}


@op("extract_thumbnail", "Extrae un fotograma (miniatura) de un video.")
def extract_thumbnail(video: str, at_seconds: float, output: str,
                      width: int = 720) -> dict:
    """Guarda un fotograma del video en ``at_seconds`` como imagen."""
    if not Path(video).exists():
        raise FileNotFoundError(f"No existe el video: {video}")
    cmd = ["ffmpeg", "-y", "-v", "error", "-ss", str(at_seconds),
           "-i", video, "-frames:v", "1",
           "-vf", f"scale={width}:-2", output]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    if proc.returncode != 0:
        raise RuntimeError(f"ffmpeg falló: {proc.stderr[-500:]}")
    return {"output": output,
            "size_bytes": Path(output).stat().st_size}


# ------------------------------------------------------- estilo

@op("analyze_style", "Mide el ESTILO de un video o URL: formato, ritmo "
                     "de cortes, paleta/grado, audio y texto.")
def analyze_style(source: str) -> dict:
    """Analiza una referencia (ruta local o URL http/https) y devuelve
    su perfil de estilo JSON. La referencia solo se mide: nunca se
    reutiliza su contenido."""
    return style_mod.analyze_style(source)


@op("apply_style", "Adopta un perfil de estilo en el proyecto activo.")
def apply_style(profile_json: str) -> dict:
    """Aplica el perfil devuelto por analyze_style (como JSON) al
    proyecto: grado, lienzo, objetivo LUFS y defaults de texto."""
    project = _require_project()
    profile = json.loads(profile_json)
    result = style_mod.apply_style(project, profile)
    _persist()
    return {"style": result}


# ------------------------------------------------------- exportar

@op("export_video", "Renderiza el proyecto con un preset de la casa.")
def export_video(preset: str = "whatsapp", output: str = "") -> dict:
    """Exporta el proyecto activo.

    preset: short (1080x1920, LUFS -14, faststart) |
            whatsapp (720x1280, faststart) |
            youtube (1920x1080, faststart).
    Si el proyecto tiene estilo aplicado, su lienzo y su LUFS mandan.
    """
    project = _require_project()
    if not output:
        base = Path(STATE["path"]).stem if STATE["path"] else "export"
        output = str(PROJECTS_DIR / f"{base}-{preset}.mp4")
    result = render.render(project, preset, output)
    result["faststart"] = is_faststart(output)
    return result


def is_faststart(path: str) -> bool:
    """True si el átomo moov aparece antes que mdat (inicio rápido)."""
    with open(path, "rb") as fh:
        data = fh.read(1 << 20)
    moov = data.find(b"moov")
    mdat = data.find(b"mdat")
    return moov != -1 and (mdat == -1 or moov < mdat)


def main() -> None:
    mcp.run()


if __name__ == "__main__":
    main()
