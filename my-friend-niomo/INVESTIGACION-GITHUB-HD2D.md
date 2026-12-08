# Investigación GitHub — Godot HD-2D a puro código

**Misión:** explorar GitHub buscando cómo se trabaja HD-2D en Godot **a puro código** y traer
técnicas aplicables HOY a «Aldea Serena» (Godot 4.7.2, `gl_compatibility`, Redmi 14C).
**Regla de licencias aplicada:** solo se adaptan patrones de código de repos **MIT/CC0/dominio
público**. De repos sin licencia o con licencia no permisiva se extrae solo la *técnica*,
descrita con palabras propias, nunca el código.

> Contexto de nuestro proyecto (ver `CONTRATO.md`): ya construimos todo por código con un
> `Constructor` (API fija), mundos definidos por diccionario `def()` (paleta, cielo, sol,
> niebla, clima) y un `tiltshift.gdshader` propio. La buena noticia: **la arquitectura que
> usa el proyecto HD-2D open-source más completo de GitHub es prácticamente la misma**.
> Los hallazgos de abajo son mejoras concretas sobre esa base, no un cambio de rumbo.

---

## Tabla de repos explorados

| Repo | ★ | Licencia | Qué aporta a Aldea Serena |
|---|---|---|---|
| [jeffstudio-dev/jeff-studio-scene](https://github.com/jeffstudio-dev/jeff-studio-scene) | 70 | **MIT** | Plugin HD-2D completo: terreno, edificios y pueblos procedurales, personajes, cámaras, clima, ciclo día/noche. **La mina de oro de esta investigación.** |
| [TokisanGames/Sky3D](https://github.com/TokisanGames/Sky3D) | 976 | **MIT** (LICENSE.txt) | Ciclo día/noche atmosférico para Godot 4; incluye shader de cielo **variante Compat** (`SkyMaterial-Compat.gdshader`). |
| [gdquest-demos/godot-4-procedural-generation](https://github.com/gdquest-demos/godot-4-procedural-generation) | 1967 | **Código MIT** / arte CC BY 4.0 | Algoritmos de generación procedural: scatter de follaje con autómatas celulares, mundos por capas de ruido (altura + humedad → biomas). |
| [JaccomoLorenz/godot-simple-wind-shader](https://github.com/JaccomoLorenz/godot-simple-wind-shader) (Maujoe) | 58 | **MIT** | Shader de viento 3D clásico: fuerza con ráfagas senoidales ponderada por altura del vértice. Es de Godot 3 → hay que portar la sintaxis. |
| [jess-hammer/tree-and-foliage-wind-shader-godot](https://github.com/jess-hammer/tree-and-foliage-wind-shader-godot) | 24 | **MIT** | Viento 2D barato: rota los UV alrededor de un pivote con ruido muestreado en posición de mundo (copas que "respiran" sin mover geometría). |
| [ChaoticByte/godot-procedural-grass](https://github.com/ChaoticByte/godot-procedural-grass) | 3 | **MIT** | Hierba procedural generada por código (malla construida en GDScript) con viento por **uniforms globales** compartidos. |
| [ibra-Tuna/Godot-Rain-System](https://github.com/ibra-Tuna/Godot-Rain-System) | 1 | **MIT** | Lluvia 2D de **un solo nodo que construye todos sus hijos en runtime** (gotas + salpicaduras + colisionadores), con presets y `fade_in()/stop()`. Patrón de arquitectura reutilizable en 3D. |
| [eisclimber/DynamicDayNightCycles](https://github.com/eisclimber/DynamicDayNightCycles) | 42 | **MIT** | Ciclo día/noche por **fases con keyframes** que interpolan luz y ambiente. |
| [kS222138/TCA_Weather_System](https://github.com/kS222138/TCA_Weather_System) | 40 | **MIT** | Sistema de clima completo (cielo dinámico, agua, nubes). **Demasiado pesado para el Redmi** (nubes volumétricas); útil solo como referencia de máquina de estados de clima. |
| [MenacingMecha/godot-psx-style-demo](https://github.com/MenacingMecha/godot-psx-style-demo) | 745 | **MIT** | Colección de shaders retro: filtrado de texturas y *vertex snapping* — referencia para el look pixel-art nítido. |
| [dougVanny/NoClipBillboardSprite3D](https://github.com/dougVanny/NoClipBillboardSprite3D) | 8 | **MIT** | Sprite3D con shader que evita que el sprite se recorte contra paredes (problema clásico del HD-2D). |
| [seehiong/the-jade-crypt](https://github.com/seehiong/the-jade-crypt) | 9 | **MIT** | Juego 2.5D cuyas 30 cámaras se construyen desde **mapas de texto ASCII** — mundos definidos como datos puros. |
| [Chuanyin1202/mistpaw](https://github.com/Chuanyin1202/mistpaw) | 3 | **MIT** | ARPG con escenario inspirado en HD-2D y controles móviles — referencia de estructura de juego completo pequeño. |
| [GSansigolo/SimpleHD2D](https://github.com/GSansigolo/SimpleHD2D) | 64 | ⚠️ **Sin licencia** | El demo HD-2D más conocido (estilo Octopath). Solo técnica (ver §3): DOF real con `CameraAttributesPractical` y cámara en `SpringArm3D`. **No copiar código ni assets** (usa sprites de FF6). |
| [jeeve-javari/lantern-crossing-vita](https://github.com/jeeve-javari/lantern-crossing-vita) | 1 | ⚠️ Sin licencia | Demo HD-2D corriendo en **PS Vita**: tilt-shift, bloom, día/noche y luces dinámicas en hardware debilísimo. Prueba de que el look es viable en el Redmi; solo técnica. |
| [HenriMichelonEsimed/godot-exemple-path3d](https://github.com/HenriMichelonEsimed/godot-exemple-path3d) | 1 | ⚠️ Sin licencia | Ejemplo mínimo de `Path3D`/`PathFollow3D`. Solo confirma el patrón estándar del tren (§4). |
| [Zengkailin/parametric-topdown-pixel-architecture](https://github.com/Zengkailin/parametric-topdown-pixel-architecture) | 270 | ⚠️ NOASSERTION | Arquitectura pixel paramétrica (edificios desde parámetros). Solo la idea: edificios = función de parámetros. |

---

## 1) Construcción de mundos a puro código ⭐ (prioridad 1)

### 1.1 El patrón "receta → fábrica → escenario" (jeff-studio-scene, MIT)

Es el hallazgo estructural más importante. En ese proyecto **ningún mundo se edita a mano**:
todo nace de una *receta* (datos) que una *fábrica* convierte en nodos:

- `HD2DWorldMapRecipe.create_stage(recipe, variant)`: carga los datos preparados, crea el
  escenario con una fábrica (`HD2DFactory.create_stage(...)`), adjunta terreno, personaje,
  cielo, niebla, sol y **presentación** (post-proceso) fijando ~15 parámetros desde la receta.
- Los pasos de construcción están declarados como una lista ordenada y verificable:
  `["prepare","project","terrain","surface","layout","collision","environment","presentation","reference","verify"]`.
- El terreno y los edificios salen de **catálogos JSON** (`terrain/catalog.json`,
  `building_catalog.json` + atlas de texturas por bioma: desert, forest, nordic, harbor,
  gothic, machiya, steamworks…). Cambiar de bioma = cambiar el atlas y la paleta, no el código.
- Los edificios son **paramétricos por componentes** (`building_components.gd`,
  `building_architecture_v6.gd`, `building_roofs_v6.gd`): base + pisos + techo generados
  desde un perfil (diccionario), igual que nuestra `casa()` pero con más variantes.

**Por qué mejora nuestro juego:** nuestro `def()` de mundo + `Constructor` ya es este
patrón en pequeño. La evolución natural, sin tocar la API:

1. Mover las texturas de suelo/props a un **catálogo** (diccionario por bioma en un solo
   archivo de datos) para que `mundo_XX.gd` declare solo `"bioma": "bosque"` y herede
   texturas, tints de props y tipo de árbol por defecto.
2. Añadir a `casa()` 2–3 **perfiles** (ancho/alto/techo) elegidos por semilla: con la misma
   API, cada pueblo se ve distinto sin código nuevo por mundo.
3. Adoptar la lista de pasos con **verificación final** (su paso `"verify"`): nuestro
   `autotest.gd` puede comprobar tras construir que farol/puertas/spawn quedaron libres
   en un radio de 1.2 m (la regla del contrato) en los 10 mundos, automáticamente.

### 1.2 Scatter de vegetación con ruido (GDQuest, código MIT)

El demo `cellular_automata/01_foliage_generator` y los generadores de mundo
(`world_map`: capas de **altura + humedad** en texturas de ruido → mapa de biomas por shader)
dan el patrón estándar para poblar sin colocar a mano:

- Generar una rejilla sobre el mundo; en cada celda, muestrear un `FastNoiseLite` (semilla
  del mundo); si el ruido supera un umbral → plantar (árbol/hierba/roca según un segundo
  ruido); descartar celdas cercanas a caminos, puertas, farol y spawn.
- Para hierba densa: **una sola malla generada por código** (ChaoticByte, MIT: la hoja se
  define como arrays de vértices/tris en GDScript y se instancia con MultiMesh) en vez de
  cientos de nodos.

**Aplicación directa:** una función `esparcir(c, tipo, densidad, radio_libre)` en el
Constructor (o en cada `mundo_XX.construir()`) que use la `semilla` que el `def()` ya
declara. Mundos con la misma semilla = mismo mundo siempre (reproducible para el autotest).

### 1.3 Mundos como texto (the-jade-crypt, MIT)

Sus cámaras se construyen desde **mapas ASCII**: cada carácter es un tile/prop. Para
Aldea Serena no hace falta reescribir nada, pero es la forma más rápida de *diseñar* un
mundo nuevo: dibujar el layout en texto (casa `C`, árbol `a`, camino `.`, puerta `P`…) y
traducirlo a llamadas del Constructor. Útil para que los agentes de mundo trabajen en
paralelo sin pisarse: cada uno entrega su mapa + su `def()`.

---

## 2) Viento ⭐ (prioridad 2)

Hay tres niveles, combinables, todos con licencia limpia:

### 2.1 Viento en follaje 3D — desplazamiento en el shader (jeff-studio, MIT)

Su `mesh_foliage.gdshader` es exactamente lo que necesitan nuestros árboles/arbustos
hechos con `caja()`/mallas del Constructor:

- En `vertex()`: balanceo senoidal con **fase por posición del objeto**
  (`sin(tiempo*1.7 + origen.x*0.41 + origen.z*0.23)`) → cada árbol se mueve desfasado.
- La amplitud crece con la **altura local del vértice** (`max(VERTEX.y, 0.0)`) → la base
  no se mueve, la copa sí.
- El viento global llega por uniforms (`weather_wind`, `weather_clock`): **un solo
  reloj de clima** mueve todo el mundo a la vez y permite ráfagas coordinadas.
- Bonus: oscurece el follaje con una **textura de nubes en movimiento** muestreada en
  coordenadas de mundo (`world_position.xz * 0.023 + tiempo*0.003`) → pasan "sombras de
  nube" sobre el pueblo. Barato y da muchísima vida.

Esquema adaptado (nuestro, sobre esa idea) para un `follaje_viento.gdshader`:

```glsl
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D albedo_texture : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float sway_amount = 0.04;      // amplitud en la copa
uniform vec2 viento_dir = vec2(1.0, 0.3);
global uniform float reloj_clima;      // un solo reloj para todo el mundo

void vertex() {
    vec3 origen = MODEL_MATRIX[3].xyz;
    float fase = reloj_clima * 1.7 + origen.x * 0.41 + origen.z * 0.23;
    float balanceo = sin(fase) + 0.5 * sin(fase * 2.3);   // fundamental + armónico = ráfaga
    VERTEX.xz += normalize(viento_dir) * balanceo * max(VERTEX.y, 0.0) * sway_amount;
}

void fragment() {
    vec4 c = texture(albedo_texture, UV) * tint;
    if (c.a < 0.5) discard;
    ALBEDO = c.rgb;
    ROUGHNESS = 1.0;
}
```

Y en `ambiente.gd`: `RenderingServer.global_shader_parameter_set("reloj_clima", t)` una
vez por frame. Coste en el Redmi: despreciable (es matemática por vértice).

### 2.2 Ráfagas con fuerza variable (Maujoe, MIT — Godot 3, portar)

Su fórmula de fuerza es mejor que un seno puro: la fuerza oscila entre `minStrength` y
`maxStrength` con un intervalo largo (3.5 s), así el viento "respira" (calma → ráfaga →
calma). Patrón a portar a Godot 4: calcular esa fuerza en CPU una vez por frame y pasarla
como global `viento_fuerza`; el shader solo la aplica. También pondera por
`max(0, vertex.y - heightOffset)` — mismo truco de altura que 2.1.

### 2.3 Viento en sprites 2D sin tocar geometría (jess-hammer, MIT)

Para sprites planos (flores, carteles, el personaje entre hierba alta): rotar los **UV**
alrededor de un pivote (la base) con un ángulo sacado de una textura de ruido muestreada
en posición de mundo + `TIME`. La copa se inclina, la base queda clavada, coste cero de
geometría. Ideal si algún mundo usa decoración en `Sprite3D`.

### 2.4 Hierba que se dobla con el viento y translucidez (ChaoticByte, MIT)

Su shader de hierba usa **uniforms globales** (`wind_strength`, `wind_direction`,
`wind_noise`…) y dobla cada hoja con `pow(VERTEX.y, 1.2)` (más curva cuanto más alta),
además de aplanar la hierba bajo la cámara para que no tape al personaje. Si algún mundo
quiere pradera densa (p. ej. el de "pradera nocturna"), este es el camino: MultiMesh +
este patrón de shader, no nodos individuales.

---

## 3) DOF / tilt-shift y bloom en hardware modesto ⭐ (prioridad 3)

### Dato clave verificado (documentación oficial de Godot 4.x)

En el renderizador **Compatibility** (el nuestro):

- ❌ **DOF blur de cámara NO está soportado** (`CameraAttributesPractical` solo actúa en
  Mobile/Forward+). El DOF "de verdad" queda descartado en el Redmi.
- ✅ **Glow/bloom SÍ está soportado**, pero sin pipeline HDR (renderiza en sRGB
  tonemapeado): el bloom es más débil y hay que empujar la emisión de los materiales
  (faroles, ventanas) para que supere el umbral.
- ✅ Niebla por profundidad/altura, tonemapping y MSAA 3D: disponibles.

### La solución que usa la comunidad: tilt-shift falso por bandas (jeff-studio, MIT)

Su `presentation.gdshader` es un `canvas_item` de post-proceso que logra el look
Octopath **sin DOF de cámara**, y funciona en cualquier renderizador:

1. Lee la textura de pantalla **con mipmaps** (`hint_screen_texture, filter_linear_mipmap`)
   y muestrea con `textureLod(...)`: el nivel de mip elegido = cantidad de desenfoque.
2. El desenfoque depende solo de la **posición vertical en pantalla**: banda inferior
   (primer plano, `uv.y` → 1) muy borrosa (LOD hasta 2.7), banda superior (fondo) algo
   borrosa (LOD 1.25), **banda central nítida** donde vive el personaje. Eso ES el
   tilt-shift de Octopath.
3. En el mismo pase hace el grado completo: contraste (1.11), saturación (1.10), tinte
   cálido (1.03, 1.01, 0.95), viñeta (0.36) y un `pixel_size` opcional que **pixeliza**
   la imagen a la rejilla del pixel-art (look HD-2D instantáneo).

```glsl
// Esquema (adaptado, MIT — jeff-studio-scene): desenfoque por bandas con mipmaps
float cerca = smoothstep(0.79, 1.0, uv.y) * 2.7;        // primer plano: muy borroso
float lejos = (1.0 - smoothstep(0.27, 0.48, uv.y)) * 1.25; // fondo: algo borroso
vec3 c = textureLod(screen_texture, uv, max(cerca, lejos) * zone_blur).rgb;
```

**Para nosotros:** nuestro `tiltshift.gdshader` ya va por esta vía; conviene (a) subir el
desenfoque de la banda inferior (es lo que más "vende" el efecto en las referencias de
Darrin), (b) añadir el `pixel_size` configurable para probar el look pixelado a 2×, y
(c) mover contraste/saturación/viñeta a este mismo pase en vez de hacerlos en el
Environment (un solo pase = más barato). El proyecto ya renderiza a `scaling_3d/scale =
0.85` con MSAA 2: ese es el presupuesto correcto; NO subir a renderizado completo.

### Referencia de valores (SimpleHD2D — solo técnica, sin licencia)

Su demo usa DOF real con `CameraAttributesPractical`: `dof_blur_far_enabled`,
distancia ≈ 28.4, `dof_blur_amount = 0.09`, cámara montada en un `SpringArm3D` con
rotaciones de 90° por tween. Sirve como referencia de *cuánto* desenfoque se busca
(amount bajo, solo fondo) si algún día se prueba el renderizador Mobile en un teléfono
más fuerte; en Compatibility no aplica. Su `project.godot` confirma además el ajuste
base del pixel-art: `textures/canvas_textures/default_texture_filter=0` (Nearest).

---

## 4) El tren por el pueblo ⭐ (prioridad 4)

No existe un "sistema de trenes" open-source destacable para Godot (solo un ejemplo
mínimo de `Path3D`, sin licencia). No hace falta: el patrón estándar del motor es
sencillo, robusto y 100% código:

**Patrón (código propio, limpio):** un `Path3D` con `Curve3D` cerrado que rodea el
pueblo; la locomotora y cada vagón son `PathFollow3D` **hermanos** sobre la misma curva;
cada frame se avanza el `progress` de la cabeza y cada vagón sigue con un **offset fijo**
(distancia entre enganches). `PathFollow3D` orienta solo (`rotation_mode = ORIENTED`).

```gdscript
# tren.gd — extiende Node3D; hijos: Path3D "Via" + N PathFollow3D creados por código
var velocidad := 6.0            # m/s
var separacion := 4.2           # distancia entre enganches
var seguidores: Array[PathFollow3D] = []

func _process(delta: float) -> void:
    cabeza.progress += velocidad * delta
    for i in seguidores.size():
        seguidores[i].progress = cabeza.progress - separacion * float(i + 1)
    # con la curva en loop, los offsets negativos envuelven solos
```

Detalles que hacen que se vea "de verdad":

- **Vía por código:** dos raíles = la misma curva desplazada ±0.75 m (se pueden dibujar
  con `ImmediateMesh`/CSG o con una textura de vía sobre el suelo) y traviesas instanciadas
  cada 0.8 m de arco (`curve.sample_baked()`), todo generado en `_ready()`.
- **Humo:** un `GPUParticles3D` en la chimenea (cantidad baja, 24–32 partículas, textura
  suave) — barato incluso en el Redmi.
- **Sonido de paso y campana:** opcional; si entra, que sea un `AudioStreamPlayer3D`
  con atenuación por distancia.
- **Interacción con el juego:** la vía cruza un camino → paso a nivel con barrera simple
  que baja cuando el tren está cerca (`progress` dentro de una ventana). El tren **no**
  necesita colisión con el jugador si la vía va por el borde del pueblo; si cruza zonas
  caminables, un `Area3D` en la locomotora que empuje/avise basta para la demo.
- En nuestro contrato: el tren vive solo en el mundo 1 (hub). Se construye en
  `mundo_01.construir()` con la API actual (vía con `caja()` fina o textura de suelo) +
  un script `tren.gd` nuevo; al ser el mundo 1 el único visible al inicio, el coste es cero
  en los demás mundos.

---

## 5) Que cada mundo se lea distinto AL INSTANTE ⭐ (prioridad 5)

El truco de los juegos HD-2D no es más geometría: es **firma visual por mundo**. Tres
capas, todas ya compatibles con nuestro `def()`:

### 5.1 Firma por datos (lo que ya tenemos — exprimirlo)

Nuestro `def()` ya declara suelo, cielo, sol, niebla y ambiente por mundo. Del estudio
de jeff-studio se copian dos ideas:

- **Función pura de muestreo de ambiente** (`environment_cycle.gd`, MIT): una función
  estática `sample(stage, hour) -> Dictionary` que, dada la hora, devuelve cielo,
  horizonte, color/energía del sol, elevación, ambiente y niebla **ya interpolados**,
  incluyendo el tinte anaranjado de amanecer/atardecer
  (`horizon.lerp(Color("efaf7c"), amanecer*0.6)`) y los **modos de clima como tabla de
  tintes** (despejado/nublado/niebla/polvo/tormenta: cada uno con su `sky_tint`,
  factor de sol y densidad de niebla). Si mañana queremos ciclo día/noche o que la
  lluvia cambie la luz, `ambiente.gd` solo tiene que llamar a una función así en vez de
  tener valores fijos.
- **Cielo con variante Compat:** Sky3D (MIT) trae `SkyMaterial-Compat.gdshader`; si el
  cielo procedural por defecto se queda corto, esa es la referencia para un cielo con
  sol/luna/estrellas que sí corre en `gl_compatibility`.

### 5.2 Grado de color POR ZONA en el post-proceso (jeff-studio, MIT)

Su shader de presentación incluye uniforms `region_*` (saturación, contraste, gamma,
gain, tinte) mezclados por una máscara: **el mismo escenario se re-grada por regiones**
sin tocar materiales. Adaptado a nosotros: en vez de regiones espaciales, un único set
de uniforms por mundo en `tiltshift.gdshader` — al cambiar de mundo, `juego.gd` fija
`region_tint`/contraste/saturación desde el `def()`. Ejemplos de firma:

| Mundo | Tinte de grado | Contraste | Saturación | Niebla |
|---|---|---|---|---|
| Bosque Verde | verdoso fresco | 1.05 | 1.15 | verde, cerca |
| Desierto | cálido ámbar | 1.10 | 0.95 | polvo, lejos |
| Nieve | azul frío | 1.00 | 0.85 | blanca, muy cerca |
| Lago con niebla | gris azulado | 0.95 | 0.80 | densa |
| Pradera nocturna | azul profundo | 1.05 | 1.00 | oscura + luciérnagas |

Con la misma geometría y texturas base, el jugador distingue el mundo en <1 segundo:
eso es exactamente lo que pidió Darrin ("que se puedan notar a simple vista los mundos").

### 5.3 Catálogo de texturas por bioma (jeff-studio, MIT)

Sus atlas de terreno traen ~35 superficies (hierba, arena, nieve, lava, barro, piedra…)
y esquemas completos por bioma (`scheme_desert`, `scheme_snowland`, `scheme_coast`…).
Nuestro `paint_textures.py` puede pintar 2–3 variantes más por mundo (suelo con motas,
camino de piedra, nieve con brillo) siguiendo esa idea de catálogo: la variedad visual
sale de los datos, no de más código.

---

## 6) Sprites dentro del 3D sin artefactos

- **Billboard que no se recorta:** el problema clásico — el sprite del personaje se
  "mete" en las paredes al acercarse — lo resuelve jeff-studio con
  `character_upright.gdshader` (MIT): mantiene la silueta billboard en pantalla pero
  calcula la **profundidad** sobre el plano interior de la cápsula física del personaje,
  no sobre el plano central. La misma idea, en plugin suelto MIT, está en
  NoClipBillboardSprite3D. Si nuestro jugador (sprites por dirección) muestra recortes
  contra casas/vallas, este shader es la solución directa.
- **Sombra de contacto falsa:** disco oscuro bajo el sprite (ya está en el contrato:
  `sombra_suave()`); jeff-studio hace lo mismo con un shader dedicado. Mantenerla
  siempre: sin ella los sprites "flotan".
- **Filtrado pixel-art:** en materiales 3D usar `texture_filter = NEAREST` (o
  `NEAREST_WITH_MIPMAPS` para que el pixel no parpadee al alejarse — jeff usa
  `filter_nearest_mipmap` en shaders). Revisar que `Constructor.mat()` fije ese filtro
  en todos los materiales con textura: es EL ajuste que separa "pixel nítido" de
  "pixel borroso".

---

## 7) Ciclo día/noche y clima (para cuando se pida)

- **Sky3D (MIT, ★976):** el estándar open-source. Arquitectura: `TimeOfDay` (reloj) +
  `Sky3D` (aplica a luces y cielo) + shaders de dispersión. Pesado para el Redmi en su
  modo completo, pero trae variante Compat y su *diseño* (reloj separado de la
  aplicación) es el correcto.
- **DynamicDayNightCycles (MIT):** más ligero: fases con keyframes (amanecer, mediodía,
  atardecer, noche) e interpolación de `DirectionalLight3D` + `Environment`. Para
  nuestro `ambiente.gd` es el patrón más simple de adoptar si se quiere ciclo.
- **Clima con suelo mojado:** el `weather_controller.gd` de jeff-studio (MIT) coordina
  emisores `GPUParticles3D`, un `GPUParticlesCollisionHeightField3D` (las gotas chocan
  con el suelo de verdad), salpicaduras y un parámetro de "humedad" que oscurece el
  suelo progresivamente. Nuestra lluvia actual puede crecer hacia ahí por pasos:
  primero salpicaduras (un segundo emisor), después humedad del suelo vía uniform.
- **Lluvia de un solo nodo (ibra-Tuna, MIT):** aunque es 2D, su arquitectura es la
  lección: **un nodo que en `_ready()` construye gotas + salpicaduras + colisionadores,
  con presets (`LIGHT_RAIN…STORM`), `intensity` 0–1 y `fade_in()/stop()` con tween**.
  Ese mismo API en 3D (`GPUParticles3D`) es lo que `ambiente.gd` debería exponer para
  que cada `def()` de mundo declare solo `"clima": "lluvia", "intensidad": 0.7`.

---

## Plan de aplicación sugerido (en orden, mapeado al CONTRATO)

| # | Mejora | Archivo que toca | Esfuerzo |
|---|---|---|---|
| 1 | Filtro `NEAREST_WITH_MIPMAPS` en `Constructor.mat()` + subir blur de banda inferior y `pixel_size` opcional en el post | `constructor.gd`, `tiltshift.gdshader` | Bajo |
| 2 | Uniforms de grado por mundo (`region_tint`, contraste, saturación) fijados desde `def()` al cambiar de mundo | `tiltshift.gdshader`, `juego.gd` | Bajo |
| 3 | Shader de follaje con viento (global `reloj_clima` + fase por objeto + sombra de nubes) aplicado a árboles/arbustos | nuevo `follaje_viento.gdshader`, `ambiente.gd`, `constructor.gd` (`arbol()`) | Medio |
| 4 | `esparcir()` con `FastNoiseLite` + semilla del `def()` para vegetación reproducible | `constructor.gd` o cada `mundo_XX.gd` | Medio |
| 5 | Tren del pueblo: `tren.gd` con `Path3D`/`PathFollow3D`, vía y traviesas por código, humo ligero | nuevo `scripts/tren.gd`, `mundo_01.gd` | Medio |
| 6 | Perfiles de casa por semilla (2–3 variantes en `casa()`) | `constructor.gd` | Medio |
| 7 | Lluvia: salpicaduras + API de presets/intensidad en `ambiente.gd` | `ambiente.gd` | Medio |
| 8 | (Si aparece) shader billboard anti-recorte para el jugador | `jugador.gd` + shader nuevo | Bajo |

## Atribuciones si se adapta código

- jeff-studio-scene (MIT) — Copyright de Jeff Studio / colaboradores; conservar aviso.
- Sky3D (MIT) — Copyright (c) 2023-2026 Cory Petkovsek y contribuyentes.
- GDQuest demos (código MIT; arte CC BY 4.0 — no usar su arte sin atribución).
- Maujoe wind shader (MIT) — Copyright (c) 2017-2018 Jaccomo Lorenz.
- jess-hammer, ChaoticByte, ibra-Tuna, eisclimber, MenacingMecha, dougVanny, seehiong (MIT).

*Investigación realizada el 2026-12-07 vía API y web de GitHub. No se modificó ningún
archivo del proyecto salvo este informe.*
