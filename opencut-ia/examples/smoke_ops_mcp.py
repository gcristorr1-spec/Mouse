"""Smoke test MCP: ejercita TODAS las operaciones restantes sobre
clips sintéticos diminutos (split, speed, ken_burns, crossfade,
ducking, grado por preset, watermark, reframe, thumbnail, open).
No forma parte de las pruebas de entrega; es control de calidad."""

from __future__ import annotations

import asyncio
import json
import os
import subprocess
import sys
from pathlib import Path

from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client

REPO = Path(__file__).resolve().parents[1]
TMP = Path("/tmp/ocsmoke")
TMP.mkdir(exist_ok=True)


def gen(name: str, video_src: str, freq: int) -> str:
    out = TMP / name
    subprocess.run(
        ["ffmpeg", "-y", "-v", "error",
         "-f", "lavfi", "-i", video_src,
         "-f", "lavfi", "-i", f"sine=frequency={freq}:duration=3",
         "-shortest", "-c:v", "libx264", "-pix_fmt", "yuv420p",
         "-c:a", "aac", str(out)], check=True)
    return str(out)


def _payload(result) -> dict:
    if getattr(result, "structuredContent", None):
        return result.structuredContent
    for block in result.content:
        if getattr(block, "type", None) == "text":
            try:
                return json.loads(block.text)
            except json.JSONDecodeError:
                return {"text": block.text}
    return {}


async def main() -> None:
    a = gen("a.mp4", "testsrc2=duration=3:size=640x360:rate=30", 440)
    b = gen("b.mp4", "smptebars=duration=3:size=640x360:rate=30", 660)
    music = TMP / "music.mp3"
    subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-f", "lavfi",
         "-i", "sine=frequency=220:duration=6",
         "-c:a", "libmp3lame", str(music)], check=True)

    env = dict(os.environ)
    env["PYTHONPATH"] = str(REPO / "src")
    env["OPENCUT_IA_PROJECTS"] = str(REPO / "projects")
    params = StdioServerParameters(
        command=str(REPO / ".venv/bin/python"),
        args=["-m", "opencut_ia.server"], env=env)
    async with stdio_client(params) as (read, write):
        async with ClientSession(read, write) as session:
            await session.initialize()

            async def call(tool_name: str, **kwargs) -> dict:
                res = await session.call_tool(tool_name, kwargs)
                if res.isError:
                    raise RuntimeError(f"{tool_name} falló: {res.content}")
                data = _payload(res)
                print(f"OK {tool_name}")
                return data

            await call("create_project", name="smoke")
            ca = await call("add_clip", source=a)
            cb = await call("add_clip", source=b)
            parts = await call("split_clip",
                               clip_id=ca["clip"]["id"], at=1.5)
            await call("set_speed", clip_id=cb["clip"]["id"], factor=1.5)
            await call("ken_burns",
                       clip_id=parts["first"]["id"],
                       zoom_from=1.0, zoom_to=1.3)
            await call("set_transition", type="crossfade", duration=0.5)
            await call("add_audio", source=str(music),
                       start=0.0, volume=0.4)
            await call("set_ducking", enabled=True)
            await call("set_grade", preset="cine_calido")
            await call("normalize_loudness", target_lufs=-16.0)
            thumb = await call("extract_thumbnail", video=a,
                               at_seconds=1.0,
                               output=str(TMP / "thumb.png"), width=160)
            await call("add_watermark", image=thumb["output"],
                       position="top-right", opacity=0.9)
            await call("reframe", width=640, height=360, fit="pad")
            out = await call("export_video", preset="youtube",
                             output=str(TMP / "smoke-out.mp4"))
            print(json.dumps(out, indent=2))
            assert out["has_audio"] and out["faststart"]
            assert 3.4 < out["duration"] < 4.6, out["duration"]
            await call("open_project",
                       path=str(REPO / "projects/prueba-opencut-ia.json"))
            print("\nSMOKE OK — duración con crossfades:", out["duration"])


if __name__ == "__main__":
    asyncio.run(main())
