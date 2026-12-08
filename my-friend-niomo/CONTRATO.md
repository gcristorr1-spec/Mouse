# CONTRATO — «ALDEA SERENA» (10 mundos, 1 juego) — Godot 4.7.2, gl_compatibility

Proyecto: `~/workspace/equipo-blender-adobe/aldea-hd2d/` · Texturas en `textures/` (ya pintadas).
Paisaje 1280×720. Todo el mundo se construye POR CÓDIGO (sin escenas editadas a mano).

## Arquitectura
- UNA sola escena de juego (`escenas/juego.tscn`, raíz Node3D + `scripts/juego.gd`).
- Los 10 mundos viven en la misma escena, cada uno en su isla desplazada:
  `ORIGEN(id) = Vector3((id-1) * 300, 0, 0)`. Solo el mundo activo es `visible` y procesa.
- Cada mundo ≈ 44×32 m locales (x ∈ [-22,22], z ∈ [-16,16]). Cámara mira hacia -Z.
- Puertas: teletransporte con fundido (fade) al mundo destino, junto a su puerta espejo.

## Archivos y dueños
| Archivo | Dueño |
|---|---|
| `scripts/constructor.gd` | Coordinador (API fija, no tocar) |
| `scripts/juego.gd` | Coordinador (pegamento: estados, mundos, cámara de menú, fundidos) |
| `scripts/jugador.gd`, `scripts/palanca.gd`, `scripts/camara.gd` | Agente Jugador |
| `scripts/puerta.gd` | Agente Puertas |
| `scripts/hud.gd` (incluye menú) | Agente HUD |
| `scripts/ambiente.gd`, `scripts/tiltshift.gdshader` | Agente Ambiente |
| `scripts/mundos/mundo_XX.gd` | Un agente por mundo (01 = coordinador) |
| `scripts/autotest.gd` | Agente Autotest |

## API del Constructor (class_name Constructor, extends Node3D)
Se crea con `Constructor.new()`; el juego lo añade como hijo del nodo del mundo y
llama a los métodos del mundo con coordenadas LOCALES del mundo.
- `tex(nombre) -> Texture2D` — carga `res://textures/<nombre>.png`.
- `mat(tex_nombre, tint := Color.WHITE, emis := Color.BLACK, e := 0.0) -> StandardMaterial3D`
- `suelo(ancho, fondo, tex_nombre, tint, rep := 10.0)` — plano de suelo SIN colisión
  (la contención la dan `borde()` y los props; el jugador camina sobre y=0 y rampas).
- `borde()` — 4 muros invisibles StaticBody3D en el rectángulo del mundo (44×32).
- `caja(pos, tam, material, colision := true, ry := 0.0) -> MeshInstance3D`
- `cilindro(pos, radio, altura, material, colision := true) -> MeshInstance3D`
- `esfera(pos, radio, material, colision := false, aplastar := 1.0) -> MeshInstance3D`
- `casa(pos, ry, pared_tint, techo_tex, con_ventanas := true)` — casa completa con
  colisión: muros de entramado, techo a dos aguas, puerta y ventanas emisivas.
- `arbol(pos, tipo, esc := 1.0)` — tipo ∈ {"frondoso","pino","palma","otoñal",
  "nevado","seco","cerezo"}; con colisión en el tronco.
- `roca(pos, esc, tint := Color(0.62,0.6,0.58))` — con colisión.
- `cactus(pos, esc := 1.0)` — con colisión.
- `valla(pos, ry, largo := 3.0)` — cerca de madera con colisión.
- `farol_visual(pos)` — poste + linterna (la linterna usa el material compartido
  `mat_farol_apagado` / el juego cambia la emisión al encenderlo).
- `puerta_visual(pos, ry, estilo, letrero)` — estilo ∈ {"arco","casa","tronco"};
  arco de piedra o marco con puerta; añade Label3D con el letrero. SIN lógica.
- `agua(pos, ancho, fondo, tint)` — plano de agua semitransparente animado por el
  juego (material compartido `mat_agua`).
- `cartel(pos, texto, ry := 0.0)` — Label3D sobre poste pequeño.
- `sombra_suave(pos, radio)` — disco oscuro transparente (sombra falsa bajo sprites).

## Definición de mundo (scripts/mundos/mundo_XX.gd)
```gdscript
extends RefCounted
static func def() -> Dictionary:
    return {
      "id": 2, "nombre": "Bosque Verde", "semilla": 1234,
      "suelo_tex": "grass", "suelo_tint": Color(0.8, 1.0, 0.75), "suelo_rep": 12.0,
      "cielo_top": Color(...), "cielo_horizonte": Color(...),
      "sol_color": Color(...), "sol_energia": 1.0, "sol_rot": Vector3(-38, -30, 0),
      "niebla": Color(0.7, 0.8, 0.7, 1), "niebla_ini": 18.0, "niebla_fin": 60.0,
      "ambiente_color": Color(...), "ambiente_e": 0.5,
      "clima": "lluvia",            # lluvia | nieve | hojas | luciernagas | ninguno
      "spawn": Vector3(0, 0, 10),
      "farol": Vector3(6, 0, -6),
      "puertas": [
        {"tag": "hub", "pos": Vector3(0, 0, 13.5), "ry": 0.0, "estilo": "arco",
         "destino": 1, "destino_tag": "m02", "letrero": "Aldea Serena"},
      ],
    }
static func construir(c) -> void:   # c = Constructor ya situado en el mundo
    # decoración y props con colisión usando SOLO la API del Constructor.
    # NO construir: suelo (lo pone el juego desde def), farol (def.farol),
    # puertas visuales (def.puertas). Sí: casas, árboles, rocas, vallas, agua...
```
Reglas: el farol y las puertas los instancia el JUEGO desde `def()` (posición exacta
garantizada). `construir()` no debe poner nada a menos de 1.2 m del farol ni de las
puertas ni del spawn. Todo prop sólido usa los helpers con colisión (ley de Darrin).

## Jugador (scripts/jugador.gd) — class_name Jugador, extends CharacterBody3D
- `var entrada := Vector2.ZERO` (x: derecha, y: abajo en pantalla; el juego la rellena)
- `var activo := false`
- `func teletransportar(pos: Vector3, mirando_yaw: float) -> void`
- Velocidad 3.6; gravedad; `floor_snap_length = 0.35`; colisión cápsula r=0.32 h=1.0.
- Hijo visual: AnimatedSprite3D (billboard Y, pixel_size 0.0125, altura sprite 48px
  → 0.6 m) con SpriteFrames construidos en código desde textures/char_*.png:
  animaciones `down_0..2` → "walk_down" (frames 1,0,2,0 a 7 fps), "idle_down" (0),
  igual up/side; `flip_h` para izquierda. Sombra suave bajo el sprite.
- En `_physics_process`: si activo, velocity desde entrada (mapeo: mundo -Z = arriba
  en pantalla), move_and_slide, elegir animación según dirección dominante.

## Palanca (scripts/palanca.gd) — extends Control
Joystick táctil como el de Balde Water Go: `var valor := Vector2.ZERO`; responde a
InputEventScreenTouch/Drag por `_gui_input` (posiciones LOCALES) y a ratón para
pruebas. Dibujo con `_draw` (base + pomo). Tamaño 240×240.

## Cámara (scripts/camara.gd) — class_name Camara, extends Camera3D
- `func seguir(objetivo: Vector3, delta)` — offset fijo (0, 8.4, 7.8), look_at al
  objetivo + (0, 0.2, -1.2), suavizado exp(-4·delta); posición x/z limitada a
  [origen_mundo ± (14, 9)] para no salir del mundo activo.
- `func fijar_origen(o: Vector3)` — centro del mundo activo para el clamp.
- `func menu_pos(t: float) -> void` — paneo cinematográfico lento para el menú.

## Puerta (scripts/puerta.gd) — class_name Puerta, extends Area3D
- `var tag := ""`, `var destino := 0`, `var destino_tag := ""`
- `static func crear(p_def: Dictionary) -> Puerta` — CollisionShape3D caja
  1.6×2.2×1.0; monitoring; capa 4 (layer=4, mask=2 para detectar al jugador capa 2).
- El juego conecta `body_entered`; la Puerta solo expone datos + un leve brillo
  (OmniLight3D tenue + partículas si es barato) — la VISUAL la pone el Constructor.

## HUD + Menú (scripts/hud.gd) — class_name HUD, extends CanvasLayer (layer=5)
- Señales: `jugar`, `salir`, `seguir_explorando`.
- `func mostrar_menu(nombre_juego)`, `ocultar_menu()`
- `func set_llamas(n: int, total: int)` — estrellas ★/☆ + texto "Llamas n/total".
- `func set_objetivo(t: String)`, `func aviso(t: String)` (mensaje temporal 2.5 s).
- `func mostrar_victoria()`, `ocultar_victoria()` — panel "¡Las 10 llamas brillan!"
  con botón SEGUIR EXPLORANDO.
- `var palanca: Control` — instancia de palanca.gd anclada abajo-izquierda,
  visible solo en juego (el juego la lee: `hud.palanca.valor`).
- Botones grandes táctiles (min 64 px), fuente por defecto con tamaños grandes.
- Título del menú: «ALDEA SERENA» + subtítulo «Diez paisajes, diez llamas».

## Ambiente (scripts/ambiente.gd) — class_name Ambiente, extends Node
- `func crear_entorno() -> WorldEnvironment` — Environment con ProceduralSkyMaterial,
  glow (bloom) activado, tonemap ACES, ajustes (saturación 1.12, contraste 1.05),
  niebla activada (depth), luz ambiental desde cielo.
- `func aplicar(env_node, sol, def: Dictionary, progreso: float)` — interpola los
  colores del cielo/sol/niebla/ambiente entre el mood de `def` y su versión
  "profunda" (atardecer→noche en la aldea: el juego pasa progreso = llamas/10;
  en el resto de mundos progreso empuja un 25% hacia tonos más cálidos/oscuros).
- `func crear_clima(tipo: String) -> Node3D` — GPUParticles3D configurado:
  lluvia (900 gotas, textura rain.png), nieve (500 copos lentos), hojas (120),
  luciernagas (60 puntos emisivos que derivan), ninguno (nodo vacío).
  `func set_clima_intensidad(nodo, f: float)` — amount_ratio.
- `scripts/tiltshift.gdshader` — canvas_item: desenfoque por bandas (arriba/abajo)
  leyendo `hint_screen_texture`, viñeta suave. El juego lo monta en CanvasLayer
  layer=2 con un ColorRect a pantalla completa (debajo del HUD layer=5).

## Juego (scripts/juego.gd) — lo escribe el coordinador
Estados MENU/JUEGO/VICTORIA; construye los 10 mundos con Constructor + mundo_XX;
instancia faroles (Area3D de proximidad r=1.6 + luz) y Puertas desde def();
fundido CanvasLayer layer=8; cambio de mundo: fade → ocultar mundo viejo, mostrar
nuevo, teletransportar jugador junto a la puerta espejo, fade in.
Victoria al encender la 10ª llama: celebración (todas las luces + luciérnagas en la
aldea) + hud.mostrar_victoria().

## Capas físicas
- 1: mundo estático · 2: jugador · 4: áreas (puertas y faroles).
- Jugador: collision_layer=2, mask=1. Puerta/Farol Area3D: layer=4, mask=2.

## Autotest (scripts/autotest.gd) — ruta táctil REAL
Escena `escenas/autotest.tscn` (raíz Node + autotest.gd) que instancia la escena de
juego y: pulsa JUGAR con InputEventScreenTouch vía Input.parse_input_event sobre la
posición real del botón; conduce con la palanca (press+drag reales, corrigiendo
rumbo cada 0.2 s hacia el objetivo); comprueba: cruce del puente en la aldea (z del
jugador pasa el arroyo SOLO por x del puente), entrada por puerta a mundo 2,
regreso al hub, ≥2 llamas encendidas en mundos distintos, y un choque contra una
casa (la posición no penetra). Imprime líneas `AUTOTEST ...` y al final
`AUTOTEST_PASS` o `AUTOTEST_FAIL <motivo>`, y sale con código 0/1.
