"""Verificación de la prueba de estilo: mide referencia, base sin
estilo y salida con estilo con el MISMO analizador y compara
distancias al perfil (formato, sonoridad y paleta)."""

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
from opencut_ia import style as style_mod  # noqa: E402

REPO = Path(__file__).resolve().parents[1]
ref = json.loads((REPO / "projects/perfil-referencia.json")
                 .read_text(encoding="utf-8"))
base = style_mod.analyze_style("/tmp/base-sin-estilo.mp4")
styled = style_mod.analyze_style(
    str(Path.home() / "workspace/your_files/opencut-ia-prueba-estilo.mp4"))


def row(name, p):
    c, a, f = p["color"], p["audio"] or {}, p["format"]
    return (f"{name:<12} {f['width']}x{f['height']:<6} "
            f"luma={c['luma_mean']:<6} contraste={c['luma_std_contrast']:<6} "
            f"sat={c['saturation_mean']:<6} calor={c['warmth_r_minus_b']:<6} "
            f"LUFS={a.get('integrated_lufs')}")


print(row("REFERENCIA", ref))
print(row("BASE", base))
print(row("CON ESTILO", styled))

print("\nDistancia a la referencia (menor = más cerca del estilo):")
for key, get in [
    ("luma_mean", lambda p: p["color"]["luma_mean"]),
    ("contraste", lambda p: p["color"]["luma_std_contrast"]),
    ("saturacion", lambda p: p["color"]["saturation_mean"]),
    ("calor_R-B", lambda p: p["color"]["warmth_r_minus_b"]),
    ("LUFS", lambda p: (p["audio"] or {}).get("integrated_lufs")),
]:
    target = get(ref)
    if target is None:
        continue
    d_base = abs(get(base) - target)
    d_styled = abs(get(styled) - target)
    moved = "SE ACERCÓ" if d_styled < d_base else "sin mejora"
    print(f"  {key:<12} base={d_base:7.2f}  con-estilo={d_styled:7.2f}  "
          f"-> {moved}")
print(f"\nFormato: base={base['format']['width']}x{base['format']['height']}"
      f" -> con estilo={styled['format']['width']}x"
      f"{styled['format']['height']} "
      f"(referencia {ref['format']['width']}x{ref['format']['height']})")
