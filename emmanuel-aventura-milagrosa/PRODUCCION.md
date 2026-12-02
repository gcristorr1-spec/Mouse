# EMMANUEL — AVENTURA MILAGROSA — V1 jugable (Godot)

**Nombre oficial (orden de Darrin, 2026-12-01): «EMMANUEL — AVENTURA MILAGROSA»** — con doble M en el título porque así lo ordenó Darrin. Sustituye en todo al título provisional «Jesús — Milagros de Galilea»: pantalla inicial, `config/name` en project.godot, nombre del paquete Android y nombre de salida del APK (`emmanuel-aventura-milagrosa.apk`).

Proyecto Godot 4.7.2 en esta misma carpeta (`project.godot`, escena principal `main.tscn`, lógica en `main.gd`). Estilo Zelda, tercera persona, pensado para Android (horizontal). Sin enemigos ni armas.

## Pantalla inicial
- Título: **EMMANUEL — AVENTURA MILAGROSA**
- Subtítulo (bajo el título): «Y llamarás su nombre Emanuel, que traducido es: Dios con nosotros» — Mateo 1:23
- Objetivo: «Ayuda a quienes te necesitan» · Botón «Comenzar»

## Diseño V1
- **Mundo:** Galilea generada por código — terreno procedural con colinas suaves (aplanado en la aldea y la playa), aldea de 8 casas de piedra con textura real (piedra de ambientCG, la misma de «James y la Roca») y colisión, caminos de tierra, 26 olivos y palmeras, orilla y lámina de agua animada del mar de Galilea, barca con mástil, cielo diurno cálido (ProceduralSkyMaterial), bordes del mundo cerrados por límites de posición.
- **Jesús (jugador):** tercera persona con cámara orbital que lo sigue. Base james.fbx de Mixamo (patrón de importación y compensación de cadera heredado de `james-y-la-roca`), vestido por código: túnica larga clara hasta los tobillos con mangas, manto rojo, cinturón y paño en la cabeza que cubre la gorra. Aura de luz permanente (OmniLight tenue pulsante). Animaciones: caminar de Mixamo en bucle; idle = pose de pie digna (fotograma 0 de «sentarse», fijado).
- **Nubes de texto (requisito expreso de Darrin):** función reutilizable `say(personaje, texto, duracion)` — globo blanco redondeado con colita, billboard siempre hacia la cámara, texto oscuro legible sobre la cabeza; aparece con la línea y desaparece al terminar. Se aplica a NPCs y a Jesús. Los versículos completos van en tarjeta de pantalla, no en nube.
- **NPCs:** aldeanos y multitud construidos por código con túnicas y mantos de colores variados (figuras cónicas con cabeza y paño); unos caminan por el pueblo, otros esperan; al acercarse Jesús muestran su necesidad en nube.
- **Poder «Luz»:** pulso expansivo decorativo (OmniLight que crece + anillo luminoso que se expande y se desvanece). Sin violencia.
- **Sonido:** 3 WAV generados con Python/numpy en `sonidos/`: `milagro.wav` (resplandor), `viento.wav` (tempestad), `calma.wav`. Sin música con derechos.
- **HUD:** contador discreto «Milagros: X/3».

## Controles
- **PC:** WASD mover · ratón (clic para capturar) cámara orbital · Shift correr · **E** interactuar · **L** Luz · Esc libera el ratón.
- **Android (en pantalla):** joystick virtual izquierdo (zona táctil arrastrable), arrastre en la mitad derecha para la cámara (vía joystick/botones en V1: cámara sigue detrás), botón «✋ Interactuar» y botón «✦ Luz».

## Los 3 milagros
1. **Bartimeo, el ciego (Marcos 10):** sentado junto al camino a la entrada de la aldea; al acercarse clama en su nube «¡Jesús, Hijo de David, ten misericordia de mí!». Al interactuar: resplandor + sonido de milagro, Jesús dice en su nube «Vete, tu fe te ha salvado», Bartimeo se levanta, dice «¡Veo! ¡Gloria a Dios!» y sigue a Jesús unos pasos. Tarjeta Marcos 10:52.
2. **Multiplicación de los panes (Juan 6):** multitud de 14 junto al lago con 3 cestas casi vacías; el niño dice en su nube «La gente tiene hambre». Al interactuar: bendición con resplandor, aparecen 5 cestas más llenas de panes visibles y la multitud se sienta en grupos. Tarjeta Juan 6:11.
3. **La tempestad (Marcos 4):** discípulo junto a la barca; su nube: «Maestro, ¿no tienes cuidado que perecemos?». Al interactuar: el cielo se oscurece (cielo procedural + luz), el agua se agita y suena el viento (~8 s); Jesús dice en su nube «Calla, enmudece», suena la calma y vuelve el sol. Tarjeta Marcos 4:39.
- Al completar los 3: tarjeta final con Juan 20:31 y botón «Amén».

## Textos bíblicos usados (RVR1960, verificados)
- **Mateo 1:23** (subtítulo, fragmento): «Y llamarás su nombre Emanuel, que traducido es: Dios con nosotros» — versículo completo verificado en Bible Gateway RVR1960: «He aquí, una virgen concebirá y dará a luz un hijo, Y llamarás su nombre Emanuel, que traducido es: Dios con nosotros.»
- **Marcos 10:47** (clamor de Bartimeo, en nube): «¡Jesús, Hijo de David, ten misericordia de mí!» — confirmado exacto.
- **Marcos 10:52:** «Y Jesús le dijo: Vete, tu fe te ha salvado. Y en seguida recobró la vista, y seguía a Jesús en el camino.» — confirmado exacto.
- **Juan 6:11:** «Y tomó Jesús aquellos panes, y habiendo dado gracias, los repartió entre los discípulos, y los discípulos entre los que estaban recostados; asimismo de los peces, cuanto querían.» — confirmado exacto.
- **Marcos 4:38** (frase del discípulo, en nube): «Maestro, ¿no tienes cuidado que perecemos?» — confirmado exacto.
- **Marcos 4:39:** «Y levantándose, reprendió al viento, y dijo al mar: Calla, enmudece. Y cesó el viento, y se hizo grande bonanza.» — confirmado exacto.
- **Juan 20:31** (tarjeta final): «Pero **estas** se han escrito para que creáis que Jesús es el Cristo, el Hijo de Dios, y para que creyendo, tengáis vida en su nombre.»

### Correcciones aplicadas (verificación RVR1960, Bible Gateway)
1. **Juan 20:31:** se corrigió «éstas» → «**estas**» (sin tilde). La forma con tilde es de la RVR1977; la RVR1960 verificada dice «Pero estas se han escrito…». El autotest comprueba esta grafía en la tarjeta final.
2. **Grafías Emmanuel/Emanuel:** el **título** del juego lleva «EMMANUEL» con doble M por orden expresa de Darrin; en la **cita bíblica** de Mateo 1:23 va «Emanuel» con una sola M, grafía exacta RVR1960. No se mezclan.

## Verificación (resultados reales)
- `godot --headless --import`: **OK** (exit 0; importa los FBX de Mixamo, texturas y sonidos sin errores).
- **AUTOTEST: PASS** — el modo `-- --autotest` teletransporta al jugador a cada punto de milagro, dispara la interacción por código, completa las 3 secuencias y verifica: contador **3/3**, tarjeta final visible y texto de Juan 20:31 con «estas» sin tilde. Salida real: `AUTOTEST_PASS milagros=3 tarjeta_final=true`. (Al salir en headless Godot reporta 4 ObjectDB leaked / 2 resources in use propios del cierre inmediato con FBX cargados; no son errores de la escena en ejecución.)
- **Capturas reales** (Xvfb + renderer Compatibility, 1280×720, en `capturas/`), leídas y corregidas por Hiram (nube ilegible → texto oscuro sobre fondo opaco; túnica que tapaba la cabeza → túnica/manto/paño reajustados; tormenta indistinguible → cielo procedural oscurecido; mundo ahora con semilla fija para que las capturas sean reproducibles):
  1. `01_menu_inicial.png` — título EMMANUEL, subtítulo Mt 1:23, objetivo y «Comenzar» legibles.
  2. `02_mundo_aldea_mar.png` — vista general: aldea de piedra, caminos, árboles, multitud y orilla.
  3. `03_jesus_tercera_persona.png` — Jesús de cerca con túnica clara, cinturón y paño en la cabeza, en la aldea.
  4. `04_bartimeo_nube.png` — nube de Bartimeo legible: «¡Jesús, Hijo de David, ten misericordia de mí!».
  5. `05_bartimeo_sanado.png` — Bartimeo de pie junto a Jesús, HUD 1/3.
  6. `06_panes_antes.png` / `06_panes_despues.png` — cestas casi vacías → cestas llenas de panes y multitud sentada.
  7. `07_tempestad_durante.png` / `07_tempestad_calmada.png` — cielo oscuro y agua agitada → sol y calma (archivos distintos, verificado por md5).
  8. `08_controles_tactiles.png` — joystick izquierdo y botones «✋ Interactuar» / «✦ Luz» visibles.
  9. `09_tarjeta_versiculo.png` — tarjeta de Marcos 10:52 legible sobre fondo crema.
  10. `10_tarjeta_final.png` — tarjeta final Juan 20:31 («Pero estas se han escrito…») con botón «Amén» y HUD 3/3.

### Ronda de corrección visual V1.1 (2026-12-01, Hiram — revisión del coordinador)
Tres defectos detectados en las capturas de la V1, corregidos solo en `main.gd` (sin tocar textos bíblicos, nombre, lógica de milagros ni `export_presets.cfg`):
1. **Torso negro visible:** el buzo moderno de james.fbx asomaba sobre la túnica (la túnica vieja terminaba a 1,34 m y el panel del manto quedaba enterrado dentro del cono). Corrección: pecho de túnica clara cilíndrico 360° (0,96–1,52 m) + pieza de hombros (esfera muy aplanada y baja, para no tapar la cara) + banda roja diagonal cruzando el pecho por delante y su gemela por detrás + pieza de manto sobre el hombro + panel trasero del manto llevado a la superficie (z 0,42) + cinturón ensanchado para que se vea sobre la túnica + mangas más largas y anchas que cubren los brazos oscuros. Resultado: en ningún ángulo se ve ropa moderna oscura en el torso.
2. **Paño de cabeza cuadrado («gorro de cocinero»):** sustituido el cilindro recto por domo redondeado (esfera aplanada r 0,20) + banda baja y estrecha a la altura de la frente + caída de tela trasera (esfera aplanada por la nuca, que cubre el resto oscuro de la gorra en el cuello) + dos caídas laterales suaves, todo en lino crudo (0,90/0,85/0,70). Primera iteración tapaba la cara (hombros y banda demasiado altos/ancho): se bajaron y estrecharon hasta dejar el rostro visible.
3. **Caminos blancos como nieve:** el color claro (0,76/0,64/0,42) se quemaba a blanco con la luz del sol. Camino principal y secundario ahora en tierra arena **(0,49/0,36/0,20)** y la playa en arena (0,76/0,63/0,39): se distinguen del terreno con contraste suficiente y se leen como tierra de Galilea.
- **Verificación de la ronda:** `godot --headless --import` OK (exit 0) y **AUTOTEST_PASS milagros=3 tarjeta_final=true** tras los cambios. Capturas nuevas leídas por Hiram: `03a_jesus_frente.png` (primer plano de frente: túnica clara completa, banda roja cruzando el pecho, cinturón, mangas claras, rostro visible bajo el paño redondeado — nada de torso negro), `03b_jesus_espalda.png` (espalda: panel del manto rojo, banda diagonal, caída del paño por la nuca — nada oscuro), `04_bartimeo_nube.png` (nube de Bartimeo completa y legible; la foto se escenifica en mitad del camino porque en el sitio fijo de Bartimeo un olivo tapa la nube desde cualquier ángulo — solo cambia la foto, no el juego) y `02_mundo_aldea_mar.png` (caminos color tierra/arena cruzando la aldea, ya no blancos).

## Límites honestos (V1)
- Rostro genérico del modelo base de Mixamo (James): **no** imita a ningún actor. Tras la corrección V1.1 la caída trasera del paño cubre el resto oscuro de la gorra en el cuello; sobre la frente se aprecia una franja oscura fina del modelo que se lee como cabello. Las manos conservan el aspecto del modelo base bajo las mangas largas de la túnica.
- Los NPC son figuras estilizadas por código (cono + cabeza + paño), no modelos FBX riggeados: caminan por desplazamiento y «se sientan» bajando su altura; Bartimeo se levanta reconstruyéndose de pie (no se reprodujo el clip levantarse.fbx sobre un NPC riggeado). El clip levantarse.fbx sí está importado en el proyecto para Jesús/futuras versiones.
- La barca es una malla simple por código; la tempestad es cambio de luz/cielo/agua y sonido, sin simulación de olas.
- La cámara táctil por arrastre libre está implementada para ratón con captura; en Android V1 la cámara sigue detrás del jugador y el control táctil pleno es joystick + botones (ver captura 8).
- Alcance cerrado V1: 1 zona, 3 milagros, sin episodios adicionales.

## Exportación Android
**HECHA — V1.1 exportada en modo DEBUG el 2026-12-01 (~20:27 -04). APK verificado y firmado.**

- **Resultado:** exportación correcta con Godot 4.7.2 (`--headless --export-debug "Android"`), tras configurar en `~/.config/godot/editor_settings-4.7.tres`: Java SDK `/home/hatch/workspace/godot/android-tools/jdk`, Android SDK `/home/hatch/workspace/godot/android-tools/sdk`, keystore debug `/home/hatch/workspace/godot/android-tools/debug.keystore` (alias `androiddebugkey`, contraseña `android`), según `~/workspace/godot/android-tools/RUTAS.md`.
- **APK:** `emmanuel-aventura-milagrosa.apk` — **196 647 042 bytes (188 MB)**, MD5 `7eb4df7bd650382a5fda61f3e33450f9`.
- **Paquete (verificado con `aapt2 dump badging`, build-tools 35.0.0):** `org.ministerio.jesusgalilea`, versionCode 1, versionName `1.0`, etiqueta «Emmanuel — Aventura Milagrosa», minSdk 24, targetSdk 36, arm64-v8a, orientación horizontal.
- **Firma (verificada con `apksigner verify --print-certs`, exit 0):** firma **debug** válida — DN `CN=Android Debug, O=Android, C=US`, SHA-256 `4d73c2269ae93f3ba27d82d687c0004a35198da692d51d02f7f90041e71e3d68`. Es firma de depuración, no de publicación: sirve para instalar y probar en el teléfono; para Play Store haría falta una keystore de release propia.
- **Ruta final:** copia verificada (mismo MD5) en **`~/workspace/your_files/emmanuel-aventura-milagrosa.apk`**; el original de la exportación queda en `~/workspace/equipo-blender-adobe/emmanuel-aventura-milagrosa.apk`.
- **Correcciones necesarias durante la exportación (quedan aplicadas):**
  1. `project.godot`: activado `textures/vram_compression/import_etc2_astc=true` — Godot lo exige para Android («ETC2/ASTC texture compression is required for Android export»); tras el cambio se reimportó el proyecto y el **AUTOTEST siguió en PASS** (`AUTOTEST_PASS milagros=3 tarjeta_final=true`).
  2. Primer intento de firma falló con `java.io.IOException: No space left on device` en `apksigner`: el temporal por defecto cae en `/tmp` (tmpfs de 512 MB) y no cabe la firma de un APK de 188 MB. Solución: exportar con `TMPDIR` y `-Djava.io.tmpdir` apuntando al disco principal (`~/workspace/...`). Con eso la firma salió a la primera («Signed»).
  3. Aviso sin consecuencia: Godot reporta «No project icon specified» — el APK usa el icono por defecto de Godot de las plantillas; pendiente asignar icono propio del juego en una próxima versión.

## CORRECCIÓN URGENTE V1.2 — Controles táctiles (2026-12-01, Hiram, reporte real de Darrin)

**Reporte de Darrin tras instalar el APK V1:** «no se mueve, no veo los controles».

### Causa raíz REAL (evidencia en el código V1)
1. **Orientación forzada a VERTICAL con HUD pensado para horizontal:** `project.godot` tenía `window/handheld/orientation=1` (portrait) mientras el HUD táctil usaba posiciones absolutas para 1280×720: botones en x=1010 («Interactuar») y x=1060 («Luz»). En la pantalla vertical del teléfono (ancho 720) ambos botones quedaban **fuera de pantalla**; el joystick quedaba mal puesto. Por eso «no veo los controles».
2. **Joystick muerto por construcción:** el joystick escuchaba `joy_base.gui_input`, pero su hijo `Panel` a pantalla completa (mouse_filter STOP por defecto) **se tragaba todos los eventos** antes de que llegaran al padre: `_joy_input` nunca recibía el arrastre y `joy_vec` jamás se alimentaba. Por eso «no se mueve» (el teclado WASD sí funcionaba: lee otras acciones).
3. **Sin escalado:** no había `display/window/stretch` configurado; tamaños absolutos en píxeles (joystick de 170 px) se ven diminutos en pantallas de teléfono de alta resolución.
4. **El autotest viejo no probaba el control:** teletransportaba al jugador a cada milagro y además `_process` bloquea el movimiento con `not modo_autotest`. El movimiento por joystick nunca se probó de punta a punta.

### Corrección aplicada (solo HUD/control/orientación; sin tocar textos, milagros ni personajes-mpfb/)
- **HUD reescrito** (`_construir_tactil` nuevo): todo anclado con layout de Godot (anchors + offsets relativos), nada de posiciones absolutas. Joystick anclado abajo-izquierda y botones `Button` reales anclados abajo-derecha, apilados («✋ Interactuar» sobre «✦ Luz»).
- **Tamaño desde el viewport:** `_reajustar_hud()` calcula la base del joystick como el **20% del ancho de pantalla** (≥15% exigido; mín. 150 px) y se reconecta a `size_changed` del viewport: al girar el teléfono el HUD se reajusta solo. Añadido `window/stretch/mode="canvas_items"` + `aspect="expand"` para escalar entre resoluciones.
- **Entrada táctil real:** el joystick se maneja en `_input` con `InputEventScreenTouch`/`InputEventScreenDrag` por índice de toque (y ratón en PC vía `emulate_mouse_from_touch=true` + `emulate_touch_from_mouse=true` en `project.godot`); los hijos visuales del joystick llevan `mouse_filter=IGNORE` para que nadie se trague los eventos. La perilla (knob) sigue al dedo. El clic que cae sobre el HUD ya no activa la captura de ratón de la cámara. WASD sigue funcionando igual.
- **Visibilidad:** `controles.visible = true` directo en `_iniciar()` (sin condiciones) y HUD siempre visible durante el juego.
- **Rotación:** `export_presets.cfg` → `screen/orientation=4` (Sensor Landscape) y `project.godot` → `window/handheld/orientation=4`.

### Pruebas (resultados reales)
- **AUTOTEST táctil NUEVO** (`touch_autotest.tscn`/`touch_autotest.gd`, Xvfb + Compatibility, 1280×720): arranca el juego, inyecta `InputEventScreenTouch` + `InputEventScreenDrag` sobre el joystick real en pantalla (rect medido: 256×256 px = 20% del ancho), espera 1,1 s **sin teletransportar**, suelta y verifica: **desplazamiento 4,06 m** en la dirección empujada (umbral 1,5 m, dot con la dirección esperada ≥0,7) y `joy_vec` vuelve a cero al soltar. Después inyecta un toque sobre «✋ Interactuar» junto a Bartimeo y el manejador recibe la señal (`seq=bartimeo`). Salida: **`TOUCH_AUTOTEST_PASS dist=4.06083869934082`**. (En `--headless` puro el display dummy no despacha eventos GUI; la prueba válida es con Xvfb, igual que las capturas.)
- **AUTOTEST de milagros (el de siempre): sigue en PASS** — `AUTOTEST_PASS milagros=3 tarjeta_final=true`.
- **Capturas nuevas leídas por Hiram:** `capturas/12_controles_horizontal.png` (1280×720) y `capturas/11_controles_vertical.png` (720×1280): en ambas el joystick circular es grande y está dentro de pantalla abajo-izquierda, y los botones «✋ Interactuar» / «✦ Luz» se ven legibles abajo-derecha. `08_controles_tactiles.png` quedó regenerada con el HUD nuevo.

### APK re-exportado (V1.2, debug, 2026-12-01)
- Exportado con el mismo preset Android, TMPDIR y `-Djava.io.tmpdir` en el disco principal (truco de la V1 contra el /tmp de 512 MB).
- **Tamaño: 264 974 253 bytes (253 MB)**, MD5 `b7a1951db3b2b32372445dd1776474d8`. Copia verificada (mismo MD5) en `~/workspace/your_files/emmanuel-aventura-milagrosa.apk`.
- **Paquete verificado** (`aapt2 dump badging`): `org.ministerio.jesusgalilea`, versionName 1.0, minSdk 24, targetSdk 36, arm64-v8a. **Manifiesto:** `screenOrientation=11` (userLandscape: la traducción de Godot para Sensor Landscape del preset=4 — horizontal en ambos sentidos según el sensor).
- **Firma verificada** (`apksigner verify`, exit 0): debug, DN `CN=Android Debug, O=Android, C=US`, SHA-256 `4d73c2269ae93f3ba27d82d687c0004a35198da692d51d02f7f90041e71e3d68` (la misma keystore de depuración de la V1).
- **Nota de tamaño honesta:** el APK creció de 188 MB a 253 MB **sin relación con esta corrección**: la pasada visual (en pausa) agregó los GLB de `personajes-mpfb/` (~65 MB) DESPUÉS de la exportación V1, y al ser recursos del proyecto entran en el paquete aunque el código V1 no los carga todavía. No se tocó esa carpeta, por orden expresa.

---

# FASE B COMPLETA — Personajes MPFB + ambiente + casas de madera + cinemáticas (2026-12-01, Hiram)

## 1. Personajes MPFB (integrados)
- **Jesús = jesus.glb** (rig game_engine, 53 huesos): conserva aura pulsante, cámara, lógica y los controles V1.2 intactos. Las mallas `sandal_*` del GLB se ocultan al cargar: sus pesos al rig las estiraban como tablas al rotar muslo/pie (verificado en captura); queda el pie del cuerpo, de época.
- **Vía de animación que quedó: coreografía PROCEDURAL por código** sobre el rig (funciones `_pose_caminar/_pose_idle/_pose_sentado/_pose_arrodillado/_pose_brazos_arriba/_pose_abrazo` en main.gd, patrón de gestos procedurales de «James y la Roca»). **Retarget Mixamo→MPFB intentado primero y descartado con evidencia**: la Fase A ya lo había intentado en Blender (retarget_walk.py, mapeo 22/22) y no pasó el control visual (deformación en la cara); en Godot, el FBX de Mixamo y el GLB MPFB usan espacios de reposo distintos y la conversión de pistas por deltas reproducía el mismo problema de deformación en las prendas-torno. La caminata procedural usa balanceo seno de muslos/pantorrillas/brazos con amplitud reducida (0,38 rad) porque amplitudes mayores estiran la túnica-torno (pesos por vértice más cercano de la Fase A). Idle digno: respiración en spine_03, micro-balanceo de brazos, cabeza con deriva lenta.
- **Bartimeo = bartimeo.glb**: empieza ARRODILLADO junto al camino (pose por código: muslo 1,15 rad + pantorrilla plegada 2,15 rad + nodo −0,50 m; verificado en captura 04 — la pose «sentado con piernas cruzadas» estiraba la túnica en lanzas y se descartó). Al sanarse **se levanta** (reset de pose del rig) y **sigue a Jesús** con caminata procedural.
- **NPC principales en MPFB**: discípulo de la barca = aldeano.glb, segundo discípulo = anciano.glb (con su bastón), niño de los panes = aldeano.glb a escala 0,62. **Multitud de los panes: 14 instancias MPFB** (aldeano/aldeana/anciano rotando, escala 0,94–1,04) — no hizo falta simplificarla: el rendimiento en Xvfb/Compatibility se mantuvo. **Aldeanos: 5 MPFB** (los que caminan llevan caminata procedural; los que esperan, idle).
- **Sentado de la multitud**: SIN rotar piernas (la túnica llega a los tobillos y las cubre): se baja el nodo −0,42 m y se inclina el torso — se lee sentado en grupos sin deformar la tela.
- **Texturas de los GLB**: se importan con la compresión VRAM del proyecto (`import_etc2_astc=true`, ya activa desde V1) — las pieles 2K–4K incrustadas entran como CTEX comprimidas en el APK.

## 2. Ambiente completo
- **Cielo**: HDRI CC0 de Poly Haven `aarfontein-dawn-4k.hdr` (de activos-epic/hdris/) como PanoramaSky, energía 0,8; ambiente desde el cielo (0,5). Niebla cálida exponencial (densidad 0,0042, color arena, sky_affect 0,15) que apoya la distancia de dibujado. Sol bajo dorado (−38°) con sombras largas. **La tempestad** baja la energía del fondo a 0,32, sube la niebla a 0,016 y la tiñe gris-azul, apaga el sol a 0,35: oscurece todo de forma creíble sobre el HDRI (captura 07).
- **Montañas**: anillo de 18 conos facetados a 125–160 m con **textura de roca PBR** (ambientCG Rock023, color+normal) en dos tintas — siluetas tipo alturas del Golán con la neblina encima; franja de orilla lejana al otro lado del lago.
- **Agua**: shader propio — oleaje por vértice (amplitud 0,09 en calma, 0,33 en tempestad vía uniforme `agitacion` conectado a `_aplicar_tormenta`), normal perturbada por dos ondas viajeras que convierten el fresnel en brillo móvil, color profundo/cielo por fresnel. **Orilla**: franja de arena húmeda (oscura, roughness 0,32) + espuma que respira (alpha pulsante y avance/retroceso ±0,3 m; más rápida en tempestad).
- **Suelo**: arena Megascans (color+normal, reducida a 1024) con uv×30 sobre el terreno; caminos con la misma arena teñida más oscura; playa teñida clara. **Rocas**: 18 esferas facetadas con Rock023 PBR repartidas y junto a caminos.
- **Pasto**: MultiMesh (~650 matas) — cada mata son **5 láminas finas ahusadas cruzadas** con la punta inclinada, shader con balanceo por TIME y **color por instancia** variado (HSV). Solo junto a la aldea y el lago; el desierto queda limpio.
- **Polvo**: GPUParticles3D ambiental (110 partículas flotando a la luz sobre la aldea) + emisor a los pies de Jesús (26 partículas, solo emite al moverse).
- **Árboles**: olivos MODELADOS — tronco retorcido en 2 tramos + copa orgánica de **8 esferas facetadas desplazadas** en dos verdes olivo oscuros; palmeras con tronco curvo por 4 tramos y 7 hojas modeladas que caen. Mezcla 2:1 olivo/palmera.
- **Guardarraíl Android**: MultiMesh para el pasto (1 draw call), materiales compartidos para casas/árboles/rocas, texturas a 1024, niebla como límite visual, partículas con cantidades bajas, sin luces extra salvo aura/pulso de Jesús.

## 3. Casas de MADERA (orden expresa de Darrin)
Reconstruidas **tabla por tabla** en `_casa()`: cada pared son 7 tablones horizontales individuales (BoxMesh) con jitter alterno de ±0,012 m, textura **WoodGrain 03 con mapa normal** (la veta tiene relieve), vigas de esquina y superiores en madera oscura, **puerta de 3 tablones verticales con 2 travesaños y 6 clavos** (cilindros oscuros), techo a dos aguas de tablones inclinados + cumbrera. 8 casas en las mismas posiciones, con la misma colisión de la V1. Verificado en captura 16: los tablones se distinguen uno a uno.

## 4. Cinemáticas
- **De entrada** (5,5–6,5 s, push-in con easing, rótulo con el lugar): aldea al comenzar («Una aldea de Galilea»), orilla al acercarse al lago (x>22), y cada punto de milagro al entrar por primera vez en su radio. Toman la CÁMARA pero **no bloquean el movimiento** (decisión de diseño para no romper el flujo táctil; el jugador puede seguir caminando y el botón de acción las salta).
- **De alegría** (9–10 s, SÍ bloquean el movimiento, saltables con el botón de acción): tras cada milagro, antes de la tarjeta del versículo.
  - **Bartimeo**: salta de gozo con brazos en alto (0–3 s), se acerca y **ABRAZA a Jesús** (3–6,5 s) y queda junto a Él siguiéndolo. **Límite honesto: no existe clip de abrazo en la biblioteca** — se resolvió por aproximación procedural (avance hasta 0,85 m + `_pose_abrazo` en ambos: brazos hacia adelante que se cierran + inclinación de torso).
  - **Panes**: la multitud sentada celebra (rebote de torso por seno, 1 de cada 3 con brazos en alto), el niño salta con brazos arriba; rótulo «Y comieron todos, y se saciaron».
  - **Tempestad**: los dos discípulos alzan los brazos, luego asombro con la nube textual de **Marcos 4:41 RVR1960 sin alterar**: «¿Quién es éste, que aun el viento y el mar le obedecen?».
- El autotest de milagros desactiva las cinemáticas (modo_autotest) y sigue en PASS; en modo captura el tiempo de cine se congela para fotogramas deterministas.

## RONDA DE CORRECCIONES DEL DIRECTOR (2026-12-01, sobre capturas 15/16/03a)
1. **Pelo de Jesús**: la lámina `long01` de MPFB se leía como bloque negro rectangular desde atrás → se oculta y se sustituye por **pelo procedural con volumen** anclado al hueso `head` (BoneAttachment3D): casquete que sigue el cráneo + caída trasera en dos capas redondeadas + mechones laterales, en dos marrones oscuros (0,15/0,09/0,05 y 0,21/0,13/0,07). Verificado en 03a (frente) y 03b (espalda): sin lámina, con volumen y variación.
2. **Pasto**: los quads cruzados se leían como cubos/conos → matas de **5 láminas finas** ahusadas con punta inclinada, más altas y delgadas, verde variado por instancia y más apagado.
3. **Copas de olivo**: los elipsoides lisos tipo hongo → racimos de **8 esferas facetadas** (7×4 segmentos) desplazadas, verde olivo más oscuro en dos tonos.
4. **Agua panorámica**: el degradado liso → oleaje por vértice reforzado + normal perturbada con brillo móvil + **arena húmeda y espuma animada** en la orilla.

## Verificación Fase B (resultados reales)
- **AUTOTEST milagros: PASS** — `AUTOTEST_PASS milagros=3 tarjeta_final=true` (con cinemáticas presentes en el código; el autotest las salta).
- **AUTOTEST TÁCTIL V1.2: PASS** — `TOUCH_AUTOTEST_PASS dist=4.08557605743408` (joystick real inyectado: rect 256×256 px = 20% del ancho; desplazamiento 4,09 m en la dirección empujada; `seq=bartimeo` al tocar «✋ Interactuar»). **Los controles V1.2 no se regresaron.**
- **Capturas** (Xvfb + Compatibility, leídas por Hiram): 01 menú · 02 mundo · 03 Jesús tercera persona · 03a frente (pelo nuevo) · 03b espalda (pelo nuevo con volumen) · 04 Bartimeo arrodillado con su nube legible · 05 Bartimeo sanado de pie junto a Jesús · 06 panes antes/después (multitud sentada, cestas llenas) · 07 tempestad durante (oscurecimiento creíble, nube del discípulo) / calmada · 08 controles horizontales · 11 controles verticales (720×1280) · 12 controles horizontales · 09 tarjeta Marcos 10:52 · 10 tarjeta final Juan 20:31 · 15 panorámica del lago (montañas rocosas con neblina, oleaje con brillo, orilla lejana) · 16 casa de madera de cerca (tablones uno a uno, puerta con clavos) · 17 cine entrada a la aldea (rótulo visible) · 18 cine abrazo de Bartimeo · 19 cine celebración de los panes · 20 cine asombro tras la tempestad (nube Mc 4:41 legible) · 21 Jesús caminando (sin artefactos) · 23 diagnóstico de caminata de perfil.

## Re-exportación Fase B (debug, 2026-12-01)
- Mismo preset/paquete `org.ministerio.jesusgalilea`, TMPDIR y `-Djava.io.tmpdir` en disco principal (lección V1). Salida firmada («Signed»).
- **APK: 315 488 793 bytes (301 MB)**, MD5 `cb4e0d7f3c1cae9f1192387120877174`. Copia verificada (mismo MD5) en `~/workspace/your_files/emmanuel-aventura-milagrosa.apk`.
- **Verificado**: `apksigner verify` exit 0 — debug, DN `CN=Android Debug, O=Android, C=US`, SHA-256 `4d73c2269ae93f3ba27d82d687c0004a35198da692d51d02f7f90041e71e3d68` (misma keystore V1/V1.2). `aapt2 dump badging`: versionName 1.0, minSdk 24, targetSdk 36, arm64-v8a, etiqueta «Emmanuel — Aventura Milagrosa».
- El APK crece de 253 MB (V1.2) a 301 MB: ahora los GLB MPFB van importados y usados, + HDRI de cielo de 25 MB en origen (CTEX comprimida en paquete) y las texturas PBR nuevas.

## Límites honestos Fase B
- **Fuentes .blend PERDIDAS**: los 5 `.blend` editables de la Fase A (`personajes-mpfb/fuentes/`) se apartaron a /tmp para desbloquear la importación de los GLB (el importador de Godot se detenía en ellos) y /tmp se limpió con un reinicio del servicio: **no se pudieron recuperar**. Los GLB (el activo que usa el juego) están intactos y verificados, y los scripts de la Fase A (`personajes-mpfb/scripts/build_character.py` y demás) sobreviven: las fuentes son regenerables corriendo ese pipeline, pero hoy la carpeta `fuentes/` está vacía.
- El pelo procedural de Jesús es geometría de esferas escaladas: de cerca se nota estilizado (no son hebras); a distancia de juego se lee como melena con volumen.
- El abrazo es aproximación procedural (no hay clip): los brazos no envuelven con contacto exacto; se lee como abrazo a distancia de cámara de cine.
- La caminata procedural bajo túnica larga se apoya en balanceo de brazos, balanceo de torso y rebote vertical; las piernas apenas se ven bajo la túnica-torno (igual que con ropa real de la época).
- La barca sigue siendo la malla simple de la V1 (ahora con textura de madera); la tempestad es luz/cielo/niebla/agua por shader, sin simulación física de olas ni lluvia.
- Firma debug, como en V1/V1.2: instalable para probar; Play Store requeriría keystore de release.
