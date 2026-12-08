"""Prueba de punta a punta de OpenCut IA usando SOLO herramientas MCP.

Arranca el servidor por stdio (SDK oficial de MCP), crea un proyecto,
añade un clip real, lo recorta, pone un título, añade subtítulos y
exporta con el preset ``whatsapp``. Nada de llamar a ffmpeg a mano:
toda la edición pasa por las herramientas MCP del servidor.

Uso:
    .venv/bin/python examples/prueba_cliente_mcp.py [video_fuente] [salida]
"""

from __future__ import annotations

import asyncio
import json
import os
import sys
from pathlib import Path

from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client

REPO = Path(__file__).resolve().parents[1]
SOURCE = sys.argv[1] if len(sys.argv) > 1 else str(
    Path.home() / "workspace/your_files/clip-vigilia-30s-whatsapp.mp4")
OUTPUT = sys.argv[2] if len(sys.argv) > 2 else str(
    Path.home() / "workspace/your_files/opencut-ia-prueba.mp4")


def _payload(result) -> dict:
    """Extrae el dict de un resultado de herramienta MCP."""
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
    env = dict(os.environ)
    env["PYTHONPATH"] = str(REPO / "src")
    env["OPENCUT_IA_PROJECTS"] = str(REPO / "projects")
    params = StdioServerParameters(
        command=str(REPO / ".venv/bin/python"),
        args=["-m", "opencut_ia.server"],
        env=env,
    )
    async with stdio_client(params) as (read, write):
        async with ClientSession(read, write) as session:
            await session.initialize()

            tools = await session.list_tools()
            print("== Herramientas MCP disponibles ==")
            for t in tools.tools:
                print(f" - {t.name}")

            async def call(tool_name: str, **kwargs) -> dict:
                res = await session.call_tool(tool_name, kwargs)
                if res.isError:
                    raise RuntimeError(f"{tool_name} falló: {res.content}")
                data = _payload(res)
                print(f"\n== {tool_name} ==\n{json.dumps(data, indent=2, ensure_ascii=False)}")
                return data

            await call("create_project", name="prueba-opencut-ia")
            added = await call("add_clip", source=SOURCE)
            clip_id = added["clip"]["id"]
            await call("trim_clip", clip_id=clip_id,
                       in_point=2.0, out_point=14.0)
            await call("add_text_overlay",
                       text="PRUEBA · OPENCUT IA",
                       start=0.0, end=3.0, position="top", fontsize=54)
            await call("add_subtitles", cues_json=json.dumps([
                {"start": 0.5, "end": 4.0,
                 "text": "Editado por una IA con OpenCut IA"},
                {"start": 4.5, "end": 8.0,
                 "text": "Servidor MCP + ffmpeg, sin tocar un editor"},
                {"start": 8.5, "end": 11.5,
                 "text": "Preset WhatsApp · 720x1280 · faststart"},
            ]))
            await call("list_project")
            result = await call("export_video", preset="whatsapp",
                                output=OUTPUT)
            print("\n== EXPORTACIÓN ==")
            print(json.dumps(result, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    asyncio.run(main())
