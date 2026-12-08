# MY FRIEND ÑIOMO — Producción

Juego HD-2D para Android hecho en **Godot 4.7.2** (gl_compatibility, pensado
para el Redmi 14C de Darrin: render ~720p, texturas ligeras, sin assets
externos pesados). Nombre y diseño por orden de Darrin (2026-12-07): el
protagonista es **Ñiomo**, un elfo aventurero original — orejas puntiagudas,
gorro y túnica verdes, cinturón con hebilla dorada y botas marrones —
dibujado por código (pixel art programático en `paint_sprites.py`, 48×64,
9 fotogramas: frente/espalda/perfil × reposo/paso A/paso B). Diseño propio
«inspirado en» el arquetipo del héroe elfo; ningún activo de Nintendo.

## El juego

- **10 paisajes en un solo juego** (una sola escena; cada mundo es una isla
  separada 300 m en X, solo el activo es visible y procesa): 1 Aldea Serena
  (hub), 2 Bosque Verde, 3 Playa Serena, 4 Nieve Alta, 5 Desierto Cálido,
  6 Montaña Gris, 7 Lago de Niebla, 8 Bosque Otoñal, 9 Pradera Nocturna,
  10 Acantilado del Alba. Cada mundo se lee distinto a simple vista: paleta,
  luz, niebla, clima (lluvia, nieve, hojas, luciérnagas) y un hito propio
  (árbol gigante, faro, muñeco de nieve, la Mesa, torre en ruinas, faro del
  alba…) y **grado de color propio** en el post (tinte/contraste/saturación
  por mundo).
- **Objetivo:** encender la llama del farol de cada mundo (10 en total).
- **Cadena de misiones (las puertas se ganan):** las puertas no abren
  libres. La llama del mundo N desbloquea las puertas al mundo N+1. El HUD
  muestra siempre la misión actual («Misión: enciende la llama de…» /
  «viaja a…»); tocar una puerta cerrada avisa qué misión falta y la luz de
  la puerta se ve roja (azul si está abierta).
- **Puertas:** arcos de piedra, puertas de casa y troncos huecos con luz
  pulsante y partículas; cruzar = fundido y llegada junto a la puerta espejo.
- **El pueblo respira:** un **tren** cruza la aldea por su vía cada
  ~30–45 s (locomotora y 3 vagones por Path3D/PathFollow3D, humo, sonido
  sintetizado en casa — `audio/tren.wav`, sin licencias de terceros — y un
  área que aparta a Ñiomo de la vía, nunca lo atraviesa). **Viento** global
  con ráfagas: la hierba y las copas usan shaders con reloj de clima y fase
  por objeto, la ropa tendida y los banderines se balancean, la lluvia se
  inclina con el viento y trae salpicaduras en el suelo.
- **Día que cae:** en la aldea la hora dorada con lluvia va cediendo a la
  noche según se encienden llamas (la lluvia amaina); encender la 10ª llama
  dispara la celebración (luciérnagas y todos los faroles brillando).
- **Oclusión transparente:** lo que se ponga entre la cámara y Ñiomo
  (casas, árboles, muros…) se diluye con un fundido suave hasta ~16 % de
  opacidad y vuelve al salir: Ñiomo se ve siempre.
- **Horizontal obligatorio:** el juego se juega con la pantalla GIRADA
  (sensor landscape en el proyecto y landscape en el APK); menú, HUD,
  palanca y botón de correr están pensados para horizontal.

## El trol de Nieve Alta (mundo 4)

Un trol **gigante** (~3,1 m, con garrote, nariz grande y etiquetas «!» / «?»
/ «Zzz») patrulla el mundo nevado:

- Si ve a Ñiomo (distancia y línea de vista reales) lo **persigue** a
  4,35 m/s: más rápido que Ñiomo andando (3,6) y más lento que Ñiomo
  **corriendo** (5,2; botón CORRER en pantalla o Mayús).
- **Árboles huecos** (3, con su hueco oscuro en la cara sur): meterse en el
  hueco hace a Ñiomo invisible para el trol; el trol va al último punto
  donde lo vio, **busca** unos segundos mirando alrededor…
- …se rinde y **se va a dormir bajo su pino** (se tumba y ronca, «Zzz»
  flotante, ~20 s): esa es la ventana segura para salir y encender la llama.
  Correr junto a él dormido lo despierta; pasar andando, no.
- Si atrapa a Ñiomo: sacudida de cámara, vibración (si está activada) y
  Ñiomo reaparece en la entrada del mundo, **sin perder progreso**. Sin
  violencia: es un abrazo de trol.

## Menú interactivo

La aldea vive detrás del menú (cámara cinematográfica, tren que pasa,
lluvia y viento activos), título con pulso animado, botones con vida al
pasar el dedo y al pulsar, panel **CÓMO JUGAR** y **OPCIONES** con
interruptores de **sonido** y **vibración**.

## Controles

- Táctil: palanca virtual izquierda para moverse, botón **CORRER**
  (mantener) abajo a la derecha. Todo en horizontal.
- Teclado (pruebas): WASD / flechas + Mayús para correr.

## Cómo está hecho

- **Un agente por cosa** (orden de Darrin): constructor de mundos, jugador,
  puertas, HUD, ambiente/clima, y un constructor por cada mundo, coordinados
  por un contrato escrito (`CONTRATO.md`). Todo el escenario se genera por
  código (`scripts/constructor.gd` + `scripts/mundos/mundo_XX.gd` con
  `def()` + `construir(c)`); las texturas y los sprites se pintan con
  Python/PIL (`paint_textures.py`, `paint_sprites.py`), sin assets externos.
- **Investigación aplicada** (`INVESTIGACION-GITHUB-HD2D.md`, solo repos
  MIT/CC0): (1) filtro NEAREST_WITH_MIPMAPS en texturas pixel; (2) tilt-shift
  por bandas con `textureLod` + grado de color por mundo en el mismo shader
  (el DOF de cámara no existe en gl_compatibility: verificado); (3) viento en
  el follaje con reloj global y fase por objeto + sombras de nubes móviles;
  (4) dispersión por ruido con semilla por mundo (`esparcir`); (5) tren por
  Path3D/PathFollow3D; (6) perfiles de casa por variantes de escala;
  (7) salpicaduras de lluvia con API de intensidad de clima; (8) el brillo
  (glow) se apoya en emisivos empujados porque en compatibility no hay HDR.
  **Atribuciones MIT:** jeff-studio-scene © Jeff Studio; Sky3D © 2023-2026
  Cory Petkovsek; GDQuest (código MIT); Maujoe © 2017-2018 Jaccomo Lorenz;
  jess-hammer, ChaoticByte, ibra-Tuna, eisclimber, MenacingMecha, dougVanny,
  seehiong (MIT). Solo se adaptaron técnicas/recetas, nunca assets.

## Autotest (ruta táctil real, `Input.parse_input_event`)

Tres suites que tocan los controles de verdad (botón JUGAR, palanca con
toque+arrastre, botón CORRER mantenido):

- **autotest.tscn** — horizontal 1280×720 · menú y controles · la orilla del
  arroyo bloquea sin puente (z = 4,22) · el arroyo se cruza SOLO por el
  puente · la puerta al mundo 2 está **cerrada por misión** y avisa ·
  llama del hub → desbloqueo → mundo 2 → su llama → retorno · **oclusión**:
  tras una casa, la casa se diluye y al salir se restaura.
- **autotest2.tscn** — cadena del trol (con preparación documentada: llamas
  1-3 por API de depuración para entrar al mundo 4): puerta a Nieve Alta ·
  el trol ve a Ñiomo y lo persigue · Ñiomo corre a un árbol hueco y se
  esconde · el trol busca, se rinde y **se duerme** · Ñiomo sale y enciende
  la llama 4.

Resultados v1.0 (2026-12-07): **suite 1 PASS y suite 2 PASS, logs limpios
(0 ERROR)**, por la ruta táctil real. APK 1.0 exportado y verificado
(paquete `org.ministerio.aldeahd2d`, firma de depuración).

- **autotest3.tscn** (v1.1) — la cadena de misiones completa 1→2→…→10:
  cada puerta se exige abierta (portal vivo) antes de cruzarla, cada
  cruce y cada llegada junto a la puerta espejo son por tacto real; las
  piernas 1→2 y 3→4 se juegan enteras (llama con ACCIÓN). Detalle
  pierna a pierna en la sección v1.1.

## Límites declarados

- La VM de producción renderiza con CPU (llvmpipe): los autotest se corren
  con el post desactivado para no frenar la física; el juego en el teléfono
  corre con todo activado.
- El trol usa navegación directa con colisiones (sin pathfinding): en
  Nieve Alta el terreno es abierto y funciona; no es un sistema general.
- La voz/sonido del juego es solo el tren sintetizado y el ambiente visual;
  no hay música (decisión de alcance de esta entrega).

---

# v1.1 — Ronda de correcciones de Darrin (2026-12-08)

Darrin jugó la v1.0 y pidió cuatro correcciones, un añadido visual
(portales vivos) y el crédito de autor en la intro. Todo probado por la
ruta táctil real; las tres suites cierran en **PASS con logs limpios
(0 líneas ERROR)** antes de exportar.

## 1. «A veces se queda pegado» — causas encontradas y corregidas

La sonda de atascos 2 (24 llegadas + rajas + deslices + cuerpo del trol)
marcó 11 fallos; el diagnóstico con sondas nuevas (`sonda_llegadas`,
`sonda_leg8`) separó lo real de los falsos positivos:

- **Causa real A — llegadas dentro de las casas del hub.** La fórmula de
  llegada (2,1 m desde la puerta hacia el centro) dejaba a Ñiomo
  rozando la casa oeste al volver del mundo 4 y **dentro de la casa
  azul** al volver del mundo 8 (medido con consulta física de solape
  de la cápsula en las 22 llegadas del juego). Corrección: las puertas
  m04 y m08 del def de Aldea Serena llevan aterrizaje propio
  (`llegada`: (−9,9, −11,0) y (9,9, −11,0), el hueco libre junto a su
  casa) y `_cambiar_mundo` lo respeta. Tras la corrección, la sonda de
  llegadas no encuentra **ningún solape con casas** en las 22 llegadas
  (solo el contacto normal con el suelo).
- **Causa real B — las puertas cerradas no tenían cuerpo.** La hoja era
  solo visual: se atravesaba el arco cerrado y uno podía cuñarse
  detrás de la fila de puertas contra los postes. Corrección: cada
  puerta cerrada tiene ahora **hoja sólida** (colisionador fino en el
  vano); al abrirse el portal, la colisión se apaga.
- **Red de seguridad (jugador.gd).** Si empujando la palanca Ñiomo
  avanza menos del 30 % de lo esperado durante 0,5 s, la red actúa en
  dos escalones: primero desvía el empuje ±40° (contra un muro se
  desliza, no lo salta: los muros de 0,52 m siguen bloqueando, probado
  en la orilla del arroyo, z = 4,22) y solo si ni así sale añade un
  mini-salto bajo (0,45 de impulso), alternando el lado.
- **Tren seguro.** El empuje del tren ya no teletransporta la posición
  (podía incrustar a Ñiomo en una valla): ahora usa `move_and_collide`
  del propio cuerpo.
- **Caso en la suite 1:** Ñiomo se mete en la raja entre la orilla y el
  puente y sale solo (avance 4,65 m, red ×2); y contra la puerta
  cerrada m05: no la atraviesa y se aleja sin pegarse.

## 2. Botón de pausa

Botón «II» arriba a la derecha (visible solo en juego) y panel con
**Continuar · Reiniciar misión · Sonido · Vibración · Salir al menú**,
con `get_tree().paused`; botón y panel funcionan con el árbol en pausa
(`PROCESS_MODE_ALWAYS`). Reiniciar misión devuelve a Ñiomo a la entrada
del mundo actual y al trol a su patrulla (nuevo `troll.reiniciar()`),
conservando las llamas. Prueba en suite 1: pausa → **mundo congelado**
(ni Ñiomo ni el reloj del juego se mueven en 90 frames) → CONTINUAR
reanuda. (Nota de arnés: la suite fija el juego como PAUSABLE, como en
la app real, para que la herencia de proceso del arnés no mienta.)

## 3. La antorcha SOLO con ACCIÓN

Causa confirmada: cada farol tenía un Area3D (r = 1,7 m) que encendía
por proximidad. Eliminada por completo: la llama solo se enciende desde
`_interactuar()` (botón ACCIÓN o tecla E, ≤ 2,8 m), y el botón ACCIÓN
**brilla** cuando Ñiomo está junto a una llama apagada. Pruebas
reforzadas: suite 1 espera 50 frames a **0,8 m** de la llama del hub
(dentro del radio viejo) sin que se encienda, y lo mismo en el mundo 2
(1,2 m); suite 2 espera 50 frames **sobre** la llama de Nieve Alta
(0 m) durante la siesta del trol: no se enciende hasta pulsar ACCIÓN.

## 4. Flecha guía tras cada misión

Flecha en el HUD con la distancia en metros. El objetivo se calcula con
BFS sobre el grafo real de puertas (el hub conecta con todos; atajos
3↔7 y 4↔6): si la misión está en el mundo actual apunta a su llama; si
no, a la puerta del siguiente salto. El ángulo sale de la proyección de
la cámara real. Pruebas en suite 1 en dos cambios de misión: tras la
misión 1 apunta a la puerta del mundo 2 (ángulo −2,95 rad, 21 m) y en
el mundo 2 a su llama (−1,90 rad, 16 m), con tolerancia de 0,06 rad
contra la proyección independiente de la propia suite.

## 5. Portales vivos en las puertas abiertas (añadido visual)

Al cumplirse la misión, la puerta cambia **en el acto**: el vano muestra
un destello del mundo destino (shader animado teñido con **sus** colores
de cielo: gradiente, resplandor de horizonte, vetas y remolino de luz),
con **arcos eléctricos** en el marco (emisión que parpadea con picos),
luz que titila y **chispas eléctricas** (26 partículas rápidas que
caen). Cerrada: hoja sólida y plain, luz roja tenue, como antes. Todo
en el presupuesto del Redmi: un quad con shader + 3 cajas emisivas +
una luz y un emisor por puerta, solo en el mundo activo. Pruebas:
suite 1 exige puerta plain antes de la misión 1 y portal vivo visible
después; la suite 3 exige el portal abierto antes de **cada** cruce.

## 6. Crédito en la intro

«Creado por Darrin Rojas» en la esquina inferior izquierda de la capa
de la intro, visible durante toda la presentación y desvaneciéndose
con ella. Capturas entregadas a Darrin el 2026-12-08:
`intro-con-credito.png` (1280×720, logo asentado con el crédito) y el
clip `intro-con-credito.mp4` (7,0 s, faststart verificado, con el
sonido de cristal en los tres toques reales de la intro).

## Prueba de la cadena de misiones, mundo por mundo (suite 3)

Requisito de Darrin: completar la misión N debe dejar PASAR de verdad
al mundo N+1. Cada cruce y cada llegada son por tacto real (palanca),
sin teletransportes; cada llegada quedó a **0,10 m** del punto exacto
junto a la puerta espejo. Las llamas 1 y 3 se encienden jugando
(ACCIÓN); las demás con la preparación por depuración documentada (la
misma del autotest 2) — el cruce, nunca.

| Pierna | Cómo se probó |
|---|---|
| 1 → 2 | Puerta **plain** al inicio · llama 1 **jugada** (ruta por el puente, espera sin encendido, ACCIÓN) · puerta se abre como portal vivo · cruce real · llegada junto a la puerta espejo de Bosque Verde |
| 2 → 1 | Llama 2 por depuración · cruce real de vuelta a la aldea |
| 1 → 3 | Portal 1→3 abierto · cruce real a Playa Serena |
| 3 → 4 | Llama 3 **jugada** (ruta por la playa hasta el muelle, ACCIÓN) · cruce 3→1 real · portal 1→4 abierto · cruce real a Nieve Alta |
| 4 → 1 | Llama 4 por depuración · cruce real con CORRER (zona del trol) |
| 1 → 5 | Portal abierto · cruce real al Desierto Cálido |
| 5 → 1 | Llama 5 por depuración · cruce real |
| 1 → 6 | Portal abierto · cruce real a Montaña Gris |
| 6 → 1 | Llama 6 por depuración · cruce real |
| 1 → 7 | Portal abierto · cruce real al Lago de Niebla |
| 7 → 1 | Llama 7 por depuración · cruce real |
| 1 → 8 | Portal abierto · cruce real rodeando la casa azul · llegada por el aterrizaje nuevo de m08 |
| 8 → 1 | Llama 8 por depuración · cruce real |
| 1 → 9 | Portal abierto · cruce real a Pradera Nocturna |
| 9 → 1 | Llama 9 por depuración · cruce real |
| 1 → 10 | Portal abierto · cruce real al Acantilado del Alba |

**CADENA COMPLETA 1→2→3→4→5→6→7→8→9→10 — PASS.**

## Exportación v1.1

- `export_presets.cfg`: versión **1.1 (código 2)**; excluidas también
  las escenas/scripts de autotest3 y de las sondas de diagnóstico.
- APK: `my-friend-niomo.apk`, **30 195 048 bytes** medidos, paquete
  `org.ministerio.aldeahd2d`, minSdk 24, arm64, horizontal. Verificado
  con aapt: versionCode 2, versionName «1.1»; y en el ZIP: **ningún**
  archivo de prueba/sonda dentro.
- Firma: la exportación headless dejó el APK sin firmar (en ese
  entorno Godot no encontró el keystore de release); se firmó con
  `apksigner` y el `debug.keystore` documentado en
  `android-tools/RUTAS.md`. Certificado resultante **idéntico al de la
  v1.0** (SHA-256 `4d73c2269ae93f3b…`), así que la v1.1 **se instala
  encima de la v1.0 conservando el progreso**.
