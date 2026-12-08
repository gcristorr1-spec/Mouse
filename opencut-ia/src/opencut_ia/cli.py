"""CLI de respaldo de OpenCut IA (las mismas operaciones que el MCP).

Ejemplos:
    python -m opencut_ia.cli create mi-proyecto
    python -m opencut_ia.cli add-clip projects/mi-proyecto.json video.mp4 --in 2 --out 14
    python -m opencut_ia.cli text projects/mi-proyecto.json "Título" 0 3
    python -m opencut_ia.cli export projects/mi-proyecto.json whatsapp salida.mp4
    python -m opencut_ia.cli serve        # arranca el servidor MCP (stdio)
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

from . import model, render


def _load(path: str) -> tuple[dict, str]:
    return model.load_project(path), path


def _save(project: dict, path: str) -> None:
    model.save_project(project, path)


def _print(obj) -> None:
    print(json.dumps(obj, indent=2, ensure_ascii=False))


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(prog="opencut-ia", description=__doc__)
    sub = ap.add_subparsers(dest="cmd", required=True)

    p = sub.add_parser("create"); p.add_argument("name")
    p.add_argument("--fps", type=int, default=30)
    p.add_argument("--dir", default="projects")

    p = sub.add_parser("show"); p.add_argument("project")

    p = sub.add_parser("add-clip"); p.add_argument("project")
    p.add_argument("source"); p.add_argument("--in", dest="inp", type=float, default=0.0)
    p.add_argument("--out", dest="outp", type=float, default=None)
    p.add_argument("--volume", type=float, default=1.0)

    p = sub.add_parser("trim"); p.add_argument("project")
    p.add_argument("clip_id"); p.add_argument("inp", type=float)
    p.add_argument("outp", type=float)

    p = sub.add_parser("split"); p.add_argument("project")
    p.add_argument("clip_id"); p.add_argument("at", type=float)

    p = sub.add_parser("text"); p.add_argument("project")
    p.add_argument("text"); p.add_argument("start", type=float)
    p.add_argument("end", type=float)
    p.add_argument("--position", default="top")
    p.add_argument("--fontsize", type=int, default=64)
    p.add_argument("--color", default="white")

    p = sub.add_parser("audio"); p.add_argument("project")
    p.add_argument("source"); p.add_argument("--start", type=float, default=0.0)
    p.add_argument("--volume", type=float, default=1.0)

    p = sub.add_parser("volume"); p.add_argument("project")
    p.add_argument("clip_id"); p.add_argument("volume", type=float)

    p = sub.add_parser("subs"); p.add_argument("project")
    p.add_argument("srt_file")

    p = sub.add_parser("export"); p.add_argument("project")
    p.add_argument("preset"); p.add_argument("output")

    p = sub.add_parser("analyze"); p.add_argument("source")

    p = sub.add_parser("thumb"); p.add_argument("video")
    p.add_argument("at", type=float); p.add_argument("output")

    sub.add_parser("serve")

    args = ap.parse_args(argv)

    if args.cmd == "serve":
        from .server import main as serve_main
        serve_main()
        return 0

    if args.cmd == "analyze":
        from . import style as style_mod
        _print(style_mod.analyze_style(args.source))
        return 0

    if args.cmd == "thumb":
        proc = subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-ss", str(args.at),
             "-i", args.video, "-frames:v", "1", args.output])
        return proc.returncode

    if args.cmd == "create":
        project = model.new_project(args.name, fps=args.fps)
        path = str(Path(args.dir) / f"{args.name}.json")
        model.save_project(project, path)
        _print({"path": path, **model.summary(project)})
        return 0

    project, path = _load(args.project)

    if args.cmd == "show":
        _print(model.summary(project))
    elif args.cmd == "add-clip":
        _print(model.add_clip(project, args.source, args.inp, args.outp,
                              args.volume))
        _save(project, path)
    elif args.cmd == "trim":
        _print(model.trim_clip(project, args.clip_id, args.inp, args.outp))
        _save(project, path)
    elif args.cmd == "split":
        first, second = model.split_clip(project, args.clip_id, args.at)
        _print({"first": first, "second": second})
        _save(project, path)
    elif args.cmd == "text":
        _print(model.add_text_overlay(project, args.text, args.start,
                                      args.end, args.position, args.fontsize,
                                      args.color))
        _save(project, path)
    elif args.cmd == "audio":
        _print(model.add_audio(project, args.source, start=args.start,
                               volume=args.volume))
        _save(project, path)
    elif args.cmd == "volume":
        _print(model.set_volume(project, args.clip_id, args.volume))
        _save(project, path)
    elif args.cmd == "subs":
        srt = Path(args.srt_file).read_text(encoding="utf-8")
        _print(model.add_subtitles(project, srt=srt))
        _save(project, path)
    elif args.cmd == "export":
        _print(render.render(project, args.preset, args.output))
    return 0


if __name__ == "__main__":
    sys.exit(main())
