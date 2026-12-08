"""Prueba 2 — motor de estilo de OpenCut IA usando SOLO herramientas MCP.

1) analyze_style sobre una referencia con look fuerte (un corto estilo
   grabado de la casa) -> perfil JSON.
2) Se crea un proyecto con un clip plano distinto, apply_style adopta
   el perfil y export_video renderiza el resultado.

Uso:
    .venv/bin/python examples/prueba_estilo_mcp.py [referencia] [clip_plano] [salida]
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
HOME = Path.home()
REFERENCE = sys.argv[1] if len(sys.argv) > 1 else str(
    HOME / "workspace/your_files/apocalipsis-capitulo-1-patmos-9x16.mp4")
PLAIN = sys.argv[2] if len(sys.argv) > 2 else str(
    HOME / "workspace/your_files/clip-vigilia-30s.mp4")
OUTPUT = sys.argv[3] if len(sys.argv) > 3 else str(
    HOME / "workspace/your_files/opencut-ia-prueba-estilo.mp4")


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
                return _payload(res)

            caps = await call("describe_capabilities")
            print(f"== describe_capabilities: {len(caps['operations'])} "
                  f"operaciones registradas ==")

            profile = await call("analyze_style", source=REFERENCE)
            print("\n== PERFIL DE ESTILO (referencia) ==")
            print(json.dumps(profile, indent=2, ensure_ascii=False))
            (REPO / "projects/perfil-referencia.json").write_text(
                json.dumps(profile, indent=2, ensure_ascii=False),
                encoding="utf-8")

            await call("create_project", name="prueba-estilo")
            await call("add_clip", source=PLAIN,
                       in_point=0.0, out_point=10.0)
            applied = await call(
                "apply_style",
                profile_json=json.dumps(profile, ensure_ascii=False))
            print("\n== ESTILO APLICADO ==\n"
                  + json.dumps(applied, indent=2, ensure_ascii=False))
            result = await call("export_video", preset="whatsapp",
                                output=OUTPUT)
            print("\n== EXPORTACIÓN CON ESTILO ==\n"
                  + json.dumps(result, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    asyncio.run(main())
