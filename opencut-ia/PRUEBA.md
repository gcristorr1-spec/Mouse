# Pruebas de punta a punta — OpenCut IA v1

Fecha: 2026-12-08. Entorno: esta VM (Python 3.12, ffmpeg 8.1.2,
mcp 1.30.0). **Toda la edición se hizo llamando herramientas del
servidor MCP por stdio** (cliente oficial de MCP); nadie llamó a
ffmpeg a mano para editar. ffmpeg solo se usó después, para
*verificar* las salidas.

---

## Prueba 1 — Edición real por MCP

Cliente: `examples/prueba_cliente_mcp.py`

**Entrada**: `clip-vigilia-30s-whatsapp.mp4` (video real de la casa,
19,67 s, 720×1280).

**Operaciones MCP, en orden**:
1. `create_project` → `prueba-opencut-ia`
2. `add_clip` (clip completo)
3. `trim_clip` → in 2,0 s, out 14,0 s
4. `add_text_overlay` → «PRUEBA · OPENCUT IA», 0–3 s, arriba, 54 px
5. `add_subtitles` → 3 cues (0,5–4,0 / 4,5–8,0 / 8,5–11,5 s)
6. `list_project`
7. `export_video` → preset `whatsapp`

**Salida verificada**: `opencut-ia-prueba.mp4`
- Duración: **12,000 s** exactos (14 − 2 del recorte).
- Streams: video **H.264 720×1280** + audio **AAC**.
- Tamaño: 5.056.856 bytes.
- **Faststart: sí** (átomo `moov` en el byte 36, antes de `mdat`).
- Fotogramas extraídos a 1 s y 6 s: el título se lee completo arriba
  y los subtítulos aparecen quemados abajo, en su ventana de tiempo.

---

## Prueba 2 — Motor de estilo por MCP

Cliente: `examples/prueba_estilo_mcp.py` · Medición:
`examples/verificar_estilo.py`

**Referencia** (look fuerte): `apocalipsis-capitulo-1-patmos-9x16.mp4`
— corto estilo **grabado** de la casa, 1080×1920, 119 s.

**Perfil medido por `analyze_style`** (extracto):

| Medida | Valor |
|---|---|
| Formato | 1080×1920 · 9:16 · 30 fps |
| Paleta dominante | `#000000` 61,8 % · `#ffffaa` 8,4 % · `#555500` 8,0 % · `#aa5500` 3,8 % (duotono sepia/dorado sobre negro) |
| Luminancia media | 56,6 |
| Contraste (σ luma) | 66,3 |
| Saturación media | 0,661 |
| Calor (R−B) | +34,2 |
| Audio | −15,52 LUFS · pico −1,6 dB · LRA 4,2 |
| Ritmo | 0 cortes detectados (pieza continua, umbral de escena 0,35) |
| Texto quemado | no detectado (heurística de bandas, sin OCR) |

**Aplicación**: proyecto nuevo con un clip plano distinto
(`clip-vigilia-30s.mp4`, 0–10 s, metraje natural de la vigilia) →
`apply_style` (grado **relativo**, medido sobre el clip destino:
`eq=contrast=0.902:saturation=1.581:brightness=-0.100` +
colorbalance cálido; lienzo 1080×1920; objetivo −15,52 LUFS) →
`export_video` preset `whatsapp`.

**Salida**: `opencut-ia-prueba-estilo.mp4` — 10,0 s, 1080×1920,
H.264 + AAC, faststart sí. Fotograma a los 5 s: imagen visiblemente
más cálida, saturada y contrastada que la base.

**Medición antes/después** (mismo analizador para base y salida;
base = el mismo clip exportado con `whatsapp` SIN estilo):

| Eje | Referencia | Base | Con estilo | Distancia base → con estilo |
|---|---|---|---|---|
| Formato | 1080×1920 | 720×1280 | **1080×1920** | adoptado exacto |
| Luminancia | 56,6 | 103,5 | 78,1 | 46,9 → **21,5** ✅ |
| Contraste σ | 66,3 | 82,1 | 70,2 | 15,8 → **3,9** ✅ |
| Saturación | 0,661 | 0,435 | 0,742 | 0,23 → **0,08** ✅ |
| Calor R−B | +34,2 | −6,4 | +7,2 | 40,6 → **27,0** ✅ |
| LUFS | −15,52 | −15,23 | −15,85 | en objetivo (±0,35) ✅ |

5 de 6 ejes se acercaron al perfil; el formato se adoptó exacto.
El calor avanza en la dirección correcta sin llegar (el
colorbalance aplicado es conservador a propósito). La sonoridad
queda dentro de la tolerancia de loudnorm de una pasada.

Nota: con el grado *absoluto* (primera versión) el contraste se
alejaba, porque el clip base ya era más contrastado que la
referencia; por eso `apply_style` ahora calcula el grado *relativo*
midiendo el clip destino. Quedó registrado como decisión de diseño.

---

## Humo de operaciones (las 23)

`examples/smoke_ops_mcp.py` ejercita por MCP, sobre clips sintéticos
de 3 s: `split_clip`, `set_speed` (×1,5), `ken_burns` (1,0→1,3),
`set_transition` crossfade 0,5 s (la duración final 4,1 s cuadra con
5,0 − 2×0,5 de solape ≈ 4,0), `add_audio` + `set_ducking`,
`set_grade` por preset, `normalize_loudness`, `extract_thumbnail`,
`add_watermark`, `reframe`, `export_video` y `open_project`.
Resultado: **todas OK**, salida con audio y faststart.
