# OpenCut IA

**Un editor de video que las IA pueden manejar.** OpenCut IA expone un
editor de línea de tiempo completo como **servidor MCP (Model Context
Protocol)**: cualquier IA compatible con MCP se conecta y crea
proyectos, corta y une clips, pone títulos y subtítulos, copia el
estilo de un video de referencia y exporta con presets — sin tocar un
editor gráfico. Es la pieza que la hoja de ruta del OpenCut original
promete (servidor MCP + render headless), construida y funcionando.

> Inspirado en [OpenCut](https://github.com/OpenCut-app/OpenCut)
> (MIT). El núcleo de OpenCut IA es código original escrito para este
> proyecto; no copia el código de OpenCut. Licencia MIT (ver
> [LICENSE](LICENSE)).

## La idea en una frase

El proyecto de edición es un **JSON** (pistas y clips). Las
operaciones son **herramientas MCP**. El render lo hace **ffmpeg**.
Y el **motor de estilo** mira un video de referencia —archivo o
enlace— y produce material nuevo *en ese estilo*.

## Instalación

Requisitos: Python 3.11+, ffmpeg (con libass, drawtext y loudnorm).

```bash
git clone <este-repo> opencut-ia
cd opencut-ia
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt   # mcp + yt-dlp
```

## Conectar una IA (MCP)

Configuración típica de cliente MCP (stdio):

```json
{
  "mcpServers": {
    "opencut-ia": {
      "command": "/ruta/a/opencut-ia/.venv/bin/python",
      "args": ["-m", "opencut_ia.server"],
      "env": {
        "PYTHONPATH": "/ruta/a/opencut-ia/src",
        "OPENCUT_IA_PROJECTS": "/ruta/a/opencut-ia/projects"
      }
    }
  }
}
```

Al conectar, la IA puede llamar primero a `describe_capabilities`
para descubrir las 23 operaciones registradas, los presets de
exportación y los presets de grado. **Añadir una operación nueva =
escribir una función con el decorador `@op(...)`** en
`src/opencut_ia/server.py`; el núcleo no se toca (registro de
operaciones, arquitectura «con esteroides»).

## Operaciones (herramientas MCP)

**Proyecto**: `create_project` · `open_project` · `list_project` ·
`describe_capabilities`

**Edición**: `add_clip` · `trim_clip` · `split_clip` ·
`add_text_overlay` · `add_audio` · `set_volume` · `add_subtitles`
(SRT o cues JSON, se queman al exportar)

**Esteroides**: `set_speed` (0.1×–8×) · `ken_burns` (zoom suave) ·
`set_transition` (`fade` / `crossfade` reales con xfade) ·
`set_grade` (presets `grabado`, `sepia`, `cine_calido`, `cine_frio`,
`vintage`, `blanco_y_negro`, `vivido`, o filtro ffmpeg libre) ·
`set_ducking` (la música baja bajo la voz, sidechain) ·
`normalize_loudness` (objetivo LUFS) · `add_watermark` (logo) ·
`reframe` (9:16 ↔ 16:9, `pad` o `crop`) · `extract_thumbnail`

**Estilo**: `analyze_style` · `apply_style`

**Exportar**: `export_video` con presets de la casa:

| Preset     | Lienzo    | Extras                        |
|------------|-----------|-------------------------------|
| `short`    | 1080×1920 | LUFS −14, faststart           |
| `whatsapp` | 720×1280  | faststart                     |
| `youtube`  | 1920×1080 | faststart                     |

Si el proyecto tiene un estilo aplicado, su lienzo y su objetivo LUFS
mandan sobre el preset.

## Motor de estilo: copiar el estilo, nunca el contenido

`analyze_style` acepta un **archivo** o una **URL** (se descarga con
yt-dlp solo para medirla) y devuelve un perfil JSON con:

- **Formato**: resolución, fps, aspecto, duración.
- **Ritmo**: detección de cortes de escena (cortes/min, duración
  media de plano).
- **Color**: paleta dominante, luminancia media, contraste,
  saturación, calor (R−B).
- **Audio**: sonoridad integrada LUFS, pico real, rango (loudnorm).
- **Texto**: presencia/posición probable de texto quemado
  (heurística de bandas, sin OCR — se declara como tal).
- **Derivado**: filtro de grado ffmpeg, lienzo y objetivo LUFS
  listos para aplicar.

`apply_style` adopta el perfil en el proyecto activo. Si el proyecto
ya tiene clips, el grado se calcula **relativo**: mide el primer clip
y corrige *hacia* la referencia (contraste, saturación, brillo y
calor relativos), que es como un colorista igualaría dos tomas.

**Ética y derechos**: se copia el *estilo* (medidas y parámetros),
nunca el contenido protegido de la referencia — ni su metraje ni su
música forman parte del perfil ni del resultado. La referencia
descargada por URL solo se mide; no se re-sube ni se redistribuye.

## CLI de respaldo

Las mismas operaciones sin MCP:

```bash
PYTHONPATH=src .venv/bin/python -m opencut_ia.cli create mi-proyecto
PYTHONPATH=src .venv/bin/python -m opencut_ia.cli add-clip projects/mi-proyecto.json video.mp4 --in 2 --out 14
PYTHONPATH=src .venv/bin/python -m opencut_ia.cli text projects/mi-proyecto.json "Título" 0 3
PYTHONPATH=src .venv/bin/python -m opencut_ia.cli analyze referencia.mp4
PYTHONPATH=src .venv/bin/python -m opencut_ia.cli export projects/mi-proyecto.json whatsapp salida.mp4
```

## Pruebas

- [`PRUEBA.md`](PRUEBA.md) — las dos pruebas de punta a punta,
  ejecutadas **solo con herramientas MCP**: (1) edición real de un
  video de la casa (recorte + título + subtítulos + preset whatsapp,
  salida verificada) y (2) motor de estilo (perfil de un corto estilo
  grabado aplicado a un clip plano, con medición antes/después).
- `examples/prueba_cliente_mcp.py` — cliente MCP de la prueba 1.
- `examples/prueba_estilo_mcp.py` — cliente MCP de la prueba 2.
- `examples/verificar_estilo.py` — medición comparativa de la 2.
- `examples/smoke_ops_mcp.py` — humo de las 23 operaciones.

## Límites honestos de la v1

- Una sola pista de video principal (las demás pistas son audio,
  texto y subtítulos); sin multicámara ni keyframes arbitrarios.
- El grado transferido es una aproximación paramétrica (eq +
  colorbalance): acerca el material al perfil medido, no reproduce
  LUTs ni looks fotograma a fotograma.
- La detección de texto quemado es heurística (densidad de bordes por
  bandas), no OCR.
- El ritmo del perfil (cortes/min) se reporta pero no se
  auto-aplica: re-cortar material ajeno al ritmo de otro video es
  una decisión editorial, no un filtro.
- loudnorm de una pasada: el resultado puede desviarse ~±0,5 LUFS
  del objetivo.
- Transporte MCP: stdio. (HTTP/streamable queda en la hoja de ruta.)

## Hoja de ruta

- Transporte HTTP del servidor MCP y render en segundo plano.
- OCR real para el tratamiento de texto del perfil.
- LUTs (.cube) como grado, además de eq/colorbalance.
- Aplicación del ritmo: sugerencia de puntos de corte.
- Interfaz web mínima de solo lectura para ver el proyecto JSON.

## Créditos

- Inspirado en **OpenCut** (https://github.com/OpenCut-app/OpenCut),
  editor open source con licencia MIT.
- Render: **ffmpeg**. Protocolo: **MCP** (SDK oficial de Python).
  Descarga de referencias: **yt-dlp**.
- Creado por **Darrin Rojas** con su equipo de agentes de IA.
