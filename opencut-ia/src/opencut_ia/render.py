"""Motor de render de OpenCut IA: traduce el proyecto JSON a ffmpeg.

Presets de la casa:
- ``short``:    1080x1920, faststart, normalización LUFS a -14.
- ``whatsapp``: 720x1280, faststart.
- ``youtube``:  1920x1080 (1080p), faststart.

El bloque ``style`` del proyecto (ver style.py) puede sobreescribir el
lienzo, el ajuste (pad/crop), el grado de color y el objetivo LUFS.
"""

from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

from . import model

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

PRESETS = {
    "short": {"width": 1080, "height": 1920, "loudnorm": True, "lufs": -14.0},
    "whatsapp": {"width": 720, "height": 1280, "loudnorm": False},
    "youtube": {"width": 1920, "height": 1080, "loudnorm": False},
}


def _escape_drawtext(text: str) -> str:
    out = []
    for ch in text.replace("\n", " "):
        if ch in "\\':%":
            out.append("\\" + ch)
        else:
            out.append(ch)
    return "".join(out)


def _srt_time(seconds: float) -> str:
    ms = int(round(seconds * 1000))
    h, ms = divmod(ms, 3600000)
    m, ms = divmod(ms, 60000)
    s, ms = divmod(ms, 1000)
    return f"{h:02d}:{m:02d}:{s:02d},{ms:03d}"


def build_srt(project: dict) -> str:
    cues = []
    for tr in project["tracks"]:
        if tr["type"] == "subtitle":
            cues.extend(tr["clips"])
    cues.sort(key=lambda c: c["start"])
    lines = []
    for i, c in enumerate(cues, 1):
        lines.append(str(i))
        lines.append(f"{_srt_time(c['start'])} --> {_srt_time(c['end'])}")
        lines.append(c["text"])
        lines.append("")
    return "\n".join(lines)


def _atempo_chain(factor: float) -> str:
    """atempo acepta 0.5–2.0 por instancia; encadena si hace falta."""
    parts = []
    f = factor
    while f > 2.0:
        parts.append("atempo=2.0")
        f /= 2.0
    while f < 0.5:
        parts.append("atempo=0.5")
        f /= 0.5
    parts.append(f"atempo={f:.4f}")
    return ",".join(parts)


def render(project: dict, preset: str, output: str) -> dict:
    if preset not in PRESETS:
        raise ValueError(
            f"Preset desconocido: {preset}. Opciones: {sorted(PRESETS)}")
    cfg = PRESETS[preset]
    style = project.get("style", {}) or {}
    canvas = style.get("canvas") or {"width": cfg["width"],
                                     "height": cfg["height"]}
    width, height = int(canvas["width"]), int(canvas["height"])
    fit = style.get("fit", "pad")
    fps = int(project.get("fps", 30))
    transition = project.get("transition", {"type": "none", "duration": 0.5})
    ttype = transition.get("type", "none")
    tdur = float(transition.get("duration", 0.5))

    video_track = model.get_track(project, "video", create=False)
    vclips = video_track["clips"]
    if not vclips:
        raise ValueError("El proyecto no tiene clips de video")

    audio_clips = []
    text_clips = []
    for tr in project["tracks"]:
        if tr["type"] == "audio":
            audio_clips.extend(tr["clips"])
        elif tr["type"] == "text":
            text_clips.extend(tr["clips"])

    watermark = project.get("watermark")

    # ---------------- entradas ----------------
    cmd: list[str] = ["ffmpeg", "-y"]
    for c in vclips:
        cmd += ["-i", c["source"]]
    silence_idx = len(vclips)
    cmd += ["-f", "lavfi", "-i", "anullsrc=r=48000:cl=stereo"]
    audio_input_idx = {}
    for j, c in enumerate(audio_clips):
        idx = silence_idx + 1 + j
        audio_input_idx[c["id"]] = idx
        cmd += ["-i", c["source"]]
    wm_idx = None
    if watermark:
        wm_idx = silence_idx + 1 + len(audio_clips)
        cmd += ["-loop", "1", "-i", watermark["image"]]

    # ---------------- segmentos ----------------
    filt: list[str] = []
    seg_durs: list[float] = []
    for i, c in enumerate(vclips):
        info = model.probe(c["source"])
        speed = float(c.get("speed", 1.0))
        dur = model.clip_duration(c) / speed
        seg_durs.append(dur)
        vchain = (f"[{i}:v]trim=start={c['in']}:end={c['out']},"
                  f"setpts=PTS-STARTPTS")
        if speed != 1.0:
            vchain += f",setpts=PTS/{speed}"
        vchain += f",fps={fps}"
        kb = c.get("kenburns")
        if kb:
            frames = max(1, int(round(dur * fps)))
            vchain += (
                f",scale={width * 2}:{height * 2}:"
                f"force_original_aspect_ratio=decrease,"
                f"pad={width * 2}:{height * 2}:(ow-iw)/2:(oh-ih)/2,"
                f"zoompan=z='{kb['from']}+({kb['to']}-{kb['from']})"
                f"*on/{frames}':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)'"
                f":d=1:s={width}x{height}:fps={fps}")
        elif fit == "crop":
            vchain += (
                f",scale={width}:{height}:"
                f"force_original_aspect_ratio=increase,"
                f"crop={width}:{height},setsar=1")
        else:
            vchain += (
                f",scale={width}:{height}:"
                f"force_original_aspect_ratio=decrease,"
                f"pad={width}:{height}:(ow-iw)/2:(oh-ih)/2,setsar=1")
        vchain += ",format=yuv420p"
        if ttype == "fade" and len(vclips) > 1:
            vchain += (f",fade=t=in:st=0:d={tdur},"
                       f"fade=t=out:st={max(0.0, dur - tdur)}:d={tdur}")
        vchain += f"[v{i}]"
        filt.append(vchain)

        achain = None
        if info["has_audio"]:
            achain = (f"[{i}:a]atrim=start={c['in']}:end={c['out']},"
                      f"asetpts=PTS-STARTPTS,aresample=48000")
            if speed != 1.0:
                achain += "," + _atempo_chain(speed)
            achain += f",volume={c.get('volume', 1.0)}"
        else:
            achain = (f"[{silence_idx}:a]atrim=duration={dur},"
                      f"asetpts=PTS-STARTPTS,aresample=48000")
        if ttype == "fade" and len(vclips) > 1:
            achain += (f",afade=t=in:st=0:d={tdur},"
                       f"afade=t=out:st={max(0.0, dur - tdur)}:d={tdur}")
        achain += f"[a{i}]"
        filt.append(achain)

    # ---------------- unión de segmentos ----------------
    n = len(vclips)
    if ttype == "crossfade" and n > 1:
        cur_v, cur_a = "[v0]", "[a0]"
        total = seg_durs[0]
        for i in range(1, n):
            offset = max(0.0, total - tdur)
            filt.append(
                f"{cur_v}[v{i}]xfade=transition=fade:duration={tdur}:"
                f"offset={offset}[vx{i}]")
            filt.append(
                f"{cur_a}[a{i}]acrossfade=d={tdur}:c1=tri:c2=tri[ax{i}]")
            cur_v, cur_a = f"[vx{i}]", f"[ax{i}]"
            total = total + seg_durs[i] - tdur
        filt.append(f"{cur_v}null[vcat]")
        filt.append(f"{cur_a}anull[acat]")
    else:
        labels = "".join(f"[v{i}][a{i}]" for i in range(n))
        filt.append(f"{labels}concat=n={n}:v=1:a=1[vcat][acat]")

    # ---------------- grado de color ----------------
    cur = "[vcat]"
    if style.get("grade_filter"):
        filt.append(f"{cur}{style['grade_filter']}[vgrad]")
        cur = "[vgrad]"

    # ---------------- textos superpuestos ----------------
    for k, t in enumerate(text_clips):
        pos = t.get("position", "top")
        if pos == "top":
            y = "h*0.07"
        elif pos == "center":
            y = "(h-text_h)/2"
        else:
            y = "h-text_h-h*0.07"
        nxt = f"[vt{k}]"
        filt.append(
            f"{cur}drawtext=fontfile={FONT}:"
            f"text='{_escape_drawtext(t['text'])}':"
            f"fontsize={t.get('fontsize', 64)}:"
            f"fontcolor={t.get('color', 'white')}:"
            f"borderw=3:bordercolor=black:"
            f"x=(w-text_w)/2:y={y}:"
            f"enable='between(t,{t['start']},{t['end']})'{nxt}")
        cur = nxt

    # ---------------- subtítulos quemados ----------------
    srt_text = build_srt(project)
    tmp_srt = None
    if srt_text.strip():
        fd, tmp_srt = tempfile.mkstemp(prefix="opencut_ia_", suffix=".srt")
        Path(tmp_srt).write_text(srt_text, encoding="utf-8")
        import os
        os.close(fd)
        style_str = ("FontName=DejaVu Sans,FontSize=20,"
                     "PrimaryColour=&HFFFFFF,OutlineColour=&H000000,"
                     "BorderStyle=1,Outline=2,Shadow=0,Alignment=2,MarginV=40")
        filt.append(
            f"{cur}subtitles=filename={tmp_srt}:"
            f"force_style='{style_str}'[vsub]")
        cur = "[vsub]"

    # ---------------- marca de agua ----------------
    if watermark and wm_idx is not None:
        pos = watermark.get("position", "top-right")
        xy = {
            "top-right": "W-w-24:24",
            "top-left": "24:24",
            "bottom-right": "W-w-24:H-h-24",
            "bottom-left": "24:H-h-24",
            "center": "(W-w)/2:(H-h)/2",
        }[pos]
        filt.append(
            f"[{wm_idx}:v]format=rgba,"
            f"colorchannelmixer=aa={watermark.get('opacity', 0.85)}[wm]")
        filt.append(f"{cur}[wm]overlay={xy}:eof_action=pass[vwm]")
        cur = "[vwm]"

    # ---------------- audio: mezcla + ducking ----------------
    acur = "[acat]"
    if audio_clips:
        duck = project.get("ducking", {"enabled": False})
        mix_inputs = ["[acat]"]
        ax_labels = []
        for j, c in enumerate(audio_clips):
            idx = audio_input_idx[c["id"]]
            delay = int(float(c.get("start", 0.0)) * 1000)
            filt.append(
                f"[{idx}:a]atrim=start={c['in']}:end={c['out']},"
                f"asetpts=PTS-STARTPTS,aresample=48000,"
                f"volume={c.get('volume', 1.0)},adelay={delay}:all=1[ax{j}]")
            ax_labels.append(f"[ax{j}]")
        if duck.get("enabled"):
            thr = 10 ** (float(duck.get("threshold_db", -30.0)) / 20.0)
            ratio = float(duck.get("ratio", 6.0))
            copies = len(ax_labels) + 1
            filt.append(f"[acat]asplit={copies}[acatmain]"
                        + "".join(f"[key{j}]" for j in range(len(ax_labels))))
            mix_inputs = ["[acatmain]"]
            for j, lbl in enumerate(ax_labels):
                filt.append(
                    f"{lbl}[key{j}]sidechaincompress=threshold={thr:.5f}:"
                    f"ratio={ratio}:attack=20:release=250[axd{j}]")
                mix_inputs.append(f"[axd{j}]")
        else:
            mix_inputs += ax_labels
        filt.append(
            "".join(mix_inputs)
            + f"amix=inputs={len(mix_inputs)}:duration=first:"
              f"dropout_transition=0[amixed]")
        acur = "[amixed]"

    # ---------------- sonoridad ----------------
    target = style.get("loudness_lufs")
    if target is None and cfg.get("loudnorm"):
        target = cfg.get("lufs", -14.0)
    if target is not None:
        filt.append(f"{acur}loudnorm=I={target}:TP=-1.0:LRA=11[afinal]")
        acur = "[afinal]"

    cmd += ["-filter_complex", ";".join(filt),
            "-map", cur, "-map", acur,
            "-c:v", "libx264", "-preset", "medium", "-crf", "20",
            "-c:a", "aac", "-b:a", "160k", "-ar", "48000",
            "-movflags", "+faststart", str(output)]

    try:
        proc = subprocess.run(cmd, capture_output=True, text=True)
        if proc.returncode != 0:
            tail = "\n".join(proc.stderr.splitlines()[-15:])
            raise RuntimeError(f"ffmpeg falló (rc={proc.returncode}):\n{tail}")
    finally:
        if tmp_srt:
            Path(tmp_srt).unlink(missing_ok=True)

    info = model.probe(str(output))
    size = Path(output).stat().st_size
    return {"output": str(output), "preset": preset,
            "duration": round(info["duration"], 3),
            "width": info["width"], "height": info["height"],
            "has_audio": info["has_audio"], "size_bytes": size}
