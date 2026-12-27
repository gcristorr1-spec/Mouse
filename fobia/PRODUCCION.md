# FOBIA — PRODUCCIÓN (registro de la casa)

Esqueleto creado por el Frente 4 (2026-12-09) a partir de PROYECTO.md
y REGRESION.md. ESDRAS mantiene este registro; el veredicto de la
batería final lo rellena el lead cuando corra el Frente 1.

**Cierre HIRAM ESTRICTO:** ninguna entrega cierra sin la batería
completa aprobada Y el reporte final entregado.

---

## 1. Resumen de diseño (según PROYECTO.md)

- **Qué es:** RPG de terror y acertijos en PRIMERA PERSONA dentro de
  un tren que nunca se detiene. Godot 4.7.2 · gl_compatibility ·
  horizontal · paquete `org.ministerio.fobia`.
- **Arranque:** despiertas solo en el vagón 1, con 5 piedras, una
  resortera (honda) y un palo roto. Sin nadie a la vista.
- **Progresión:** 6 vagones en línea (1 = despertar … 6 = cabina).
  Cada vagón 1–5 cierra su puerta con un acertijo: el cartel muestra
  5 símbolos EN ORDEN y hay que disparar con la resortera los 5
  botones de las paredes EN ESE ORDEN (5 botones → 5 puertas). Error
  = la secuencia se reinicia.
- **Sistemas:**
  - Apagón cada 120 s (18 s sin luz); linterna del móvil con batería
    escasa (el «2 %» ≈ 45 s de luz en total); pila escondida en el
    tren (en el botín construido tras R-F3: vagón 2; liga en el
    vagón 3 y horquilla en el vagón 4 — ver §3, R-F3).
  - Paradas del tren cada ~75 s con oleadas de ratas de ojos rojos;
    defensa con el palo roto (2 golpes).
  - Resortera con recarga (0,8 s) y mejoras: Liga reforzada (tiro más
    rápido, recarga 0,5 s) y Horquilla de acero (la piedra derriba
    ratas de un golpe).
  - **Maletín tipo Resident Evil 4:** retícula 8×5, objetos con
    tamaño propio, ordenar tocando objeto y celda destino, USAR
    consume lo usable (vendaje, pila, cartucho). Abrirlo pausa el
    mundo.
  - **Bucle de muerte:** al morir vuelves a levantarte en el asiento
    del vagón 1; se reinician puertas, piedras y salud; PERSISTEN el
    conocimiento (carteles leídos) y el número de bucles.
  - Final: resolver la cabina (vagón 6) desbloquea la palanca del
    freno de emergencia; al tirar de ella el tren se detiene y el
    bucle se rompe.
- **Presentación:** intro con el logo FOBIA en humo negro y garras que
  raspan la pantalla; menú (JUGAR · OPCIONES · CÓMO JUGAR · SALIR);
  pausa que congela; narrador con la voz de Abel y subtítulos.
- **Ley de arte (orden de Darrin):** todo el tren VIEJO Y DESCUIDADO
  (óxido, pintura pelada, asientos rotos, carteles amarillentos) y
  atmósfera tétrica. Bordes borrosos SIEMPRE: viñeta radial
  prerenderizada (`textures/vineta.png`), fuerza 0,80 en juego, 1,00
  en apagones, latido 0,90±0,10 en oleadas, 0,94 al despertar.
- **Ley de controles (esquema de la casa):** palanca virtual izquierda
  240×240, arrastrar a la derecha para mirar, pausa II arriba a la
  derecha, ACCIÓN contextual 150×150, HONDA en la esquina inferior
  derecha, PALO/LUZ/MALETÍN en la familia derecha.
- **Calidad real:** BAJA · FLUIDA · ALTA (escala de render
  0,55/0,70/1,00, partículas y luces medibles), autodetección por GPU
  con el Tecno Spark Go 2023 como suelo de gama baja, y red de
  seguridad FPS que baja la escala sin tocar el contenido.
- **Guardado:** `user://fobia_save.json` — en el código actual guarda
  carteles leídos, bucles, calidad, narrador, sonido y fin alcanzado
  (ver la discrepancia con PROYECTO.md §4 anotada en
  FRENTE4-MALETIN.md, hallazgo N4).

## 2. Cadena del equipo

- **BEZALEL** — supervisa y corrige (supervisor permanente).
- **HIRAM** — construye.
- **ZOROBABEL** — mide: batería de regresión y rendimiento.
- **ESDRAS** — registra: PROYECTO.md, este PRODUCCION.md y
  REGRESION.md; fidelidad de las órdenes.
- **Consultas externas (orden de Darrin, 2026-12-09):**
  - **Gemini** (vía API; respondió gemini-3.5-flash — Pro denegado por
    cupo): atasco R-F1 (`consulta-gemini-atasco.md` /
    `respuesta-gemini-atasco.md`), hallazgos B1 (fases), maletín B2-H1
    a B2-H7 (`respuesta-gemini-maletin.md`), captura B3
    (`respuesta-gemini-captura.md`) y reconstrucción
    (`respuesta-gemini-reconstruccion.md`). Disposiciones en
    REGRESION.md; auditoría del Frente 4 en FRENTE4-MALETIN.md.
  - **GLM-5.4** (vía Z.ai Chat): plano de referencia de la
    reconstrucción R-F7 (geometría del vagón 1 y configuración del
    jugador).

## 3. Casos de regresión destacados (detalle en REGRESION.md)

### R-F1 · El atasco de la esquina del banco (el «fantasma») — RESUELTO

- El jugador quedaba clavado junto a la esquina de un banco del
  vagón 1 ~(1,05, 10,2), posición bit-idéntica con la palanca sana.
- No había cuerpo fantasma: la consulta de forma en el punto solo
  solapaba el suelo. Causa raíz MEDIDA (A/B): GodotPhysics anula la
  componente tangencial del deslizamiento en empujes casi de frente
  con pequeña componente lateral (misma firma que Jeshua R15).
- Arreglo: deslizamiento asistido en `jugador.gd` (reaplicación
  tangencial contra las normales de contacto, rodeo con dirección
  fijada de gobierno, giros de esquina proyectados). Barrido libre
  36/36, tres corridas limpias.
- Gemini coincidió con su H1 (anulación tangencial del solver); su
  H2 (fuerza descendente + floor snap) fue REFUTADA por la sonda E3;
  su H3 quedó como agravante, no causa.

### R-F7 · Reconstrucción desde cero de la zona de asientos del vagón 1 — HECHA

- Orden de Darrin (2026-12-09 15:37): eliminar la parte y reconstruir
  desde cero, sin parches sobre la geometría vieja.
- Eliminado (solo vagón 1): el suelo por la función genérica de cajas
  y los dos cuerpos separados por asiento de la construcción vieja.
- Reconstruido con el plano de GLM-5.4: suelo = UN StaticBody3D + UNA
  BoxShape3D (tope exacto en y=0); cada asiento = UN StaticBody3D con
  DOS BoxShape3D (cojín tope 0,22; respaldo que solapa el cojín 1,5 cm,
  sin hueco); pasillos central 1,54 m · entre asientos 1,8 m · fondo
  2,2 m. Jugador: cápsula r=0,3 h=1,8, safe_margin 0,001, max_slides
  6, wall_min_slide_angle 0,0, floor_max_angle 50°, snap 0,1. El
  deslizamiento asistido se MANTIENE como red de seguridad.
- Prueba de la zona (sonda, corrida sola): intersect_shape en el
  punto del atasco = 1 cuerpo (el suelo). Casos con configuración de
  juego: A 9,27 m · B 3,49 m · C 4,80 m · D 2,16 m. BARRIDO LIBRE
  36/36 — BARRIDO_PASS.
- Honestidad del cierre: sin el asistido, el caso E2 sigue clavado
  (0,000 m): la anulación tangencial vive en el solver de
  GodotPhysics (R-F1) y ninguna geometría la elimina; el asistido es
  el override permanente del solver, patrón de la casa.

### Resto de la batería conocida (resumen; detalle en REGRESION.md)

- R-F2 · La piedra caída secuestraba la ACCIÓN — RESUELTO (la piedra
  solo reclama ACCIÓN si ningún interactuable la pide).
- R-F3 · La liga estaba en el vagón equivocado — RESUELTO
  (intercambiadas liga↔pila en el botín).
- R-F4 · Tween de puerta huérfano tras el bucle — RESUELTO (el Tween
  se guarda en la puerta y se mata al reiniciar; hallazgo Gemini
  B1-H3).
- R-F5 · Tren mudo y latido eterno tras morir en parada — RESUELTO
  (hallazgos Gemini B1-H4 y B1-H5).
- R-F6 · Selección del maletín — la auditoría del Frente 4
  (FRENTE4-MALETIN.md §1, B2-H1) demostró que la disposición original
  era falsa y RECREABA el síntoma; corrección aplicada por el Frente
  1 (la selección no se toca al mover; se limpia tras USAR — N1) y
  registrada en REGRESION.md. Con ella cayeron también R-F8 (botón
  tardío en vagón resuelto, Frente 2 D-1), R-F9 (cartucho que se
  perdía en silencio con el maletín lleno; pila gastada a batería
  llena) y R-F10 (el rodeo del asistido sobrevivía a la muerte,
  Frente 3 D1). El pedestal de la palanca ganó su colisión (Frente 2
  D-2: era malla sin cuerpo, contra la ley «colisiones en todo»).
- Hallazgos Gemini rechazados con evidencia y reglas permanentes de
  la batería: ver REGRESION.md (la auditoría del Frente 4 matiza las
  razones de B2-H2 a B2-H6 sin cambiar la mayoría de los resultados).

## 4. Estado de la batería

**AUTOTEST_PASS 60/60 — BATERIA_FOBIA_PASS** (corrida final del
Frente 1, 2026-12-09, SOLA en la VM, ruta táctil real en todo):
- 60/60 chequeos: arranque/menú/calidades medidas, despertar,
  cartel, secuencia del vagón 1 por disparos reales, puerta, maletín
  completo (recoger, elegir, USAR +6, ordenar, vendaje), apagón +
  linterna + batería, oleada de ratas a palos, pausa real, fase 11
  ENTERA (vagones 2–6 resueltos por disparos reales, puertas,
  avances a pie entre vagones, cabina → freno libre → contexto →
  FINAL → volver al menú) y fase 12 (muerte → bucle: despierta en el
  asiento del vagón 1, el conocimiento persiste, puertas y progresos
  a cero en TODOS los vagones, sin velocidad residual — chequeos QA
  de GLM-5.3 incluidos) + guardado persistente.
- Errores: **0 SCRIPT ERROR y 0 errores del código del juego** (las
  2 líneas ERROR del log son ruido del motor al arrancar/cerrar:
  ERR_CANT_OPEN de audio y «resources still in use at exit»).
- Camino hasta el verde (todo en REGRESION.md): R-F8 (guard de
  vagón resuelto), R-F9 (cartucho/pila), R-F10 (rodeo tras morir),
  R-F6 corregido de verdad (selección del maletín), R-F11 (la puerta
  nunca estuvo bloqueada: el arnés orbitaba el objetivo — sonda de
  puerta con cruces en 0,6–1,8 s desde tres desplazamientos y pegado
  a la jamba), R-F12 (la cascada del final: oleada activa que mataba
  en la ventana de la recogida + el crash del arnés en
  `autotest.gd:301`; blindaje: postergación por ciclo y retiro limpio
  de oleadas en el gancho de depuración).
- Log de la corrida: `bateria-ultima.log` en esta carpeta.

## 5. Entregables (checklist)

- [x] Capturas de presentación (6 PNG 1280×720 vía `scripts/captura.gd`):
  `fobia-cap-logo.png`, `fobia-cap-despertar.png`,
  `fobia-cap-cartel.png`, `fobia-cap-apagon.png`,
  `fobia-cap-ratas.png`, `fobia-cap-maletin.png` en
  `~/workspace/your_files/` (+ el logo aprobado `fobia-logo.png`).
- [x] Demo jugada: `fobia-demo.mp4` (1280×720, 31,4 s, con audio del
  juego, faststart verificado) y `fobia-demo-whatsapp.mp4`
  (854×480, faststart) en `~/workspace/your_files/`.
- [x] APK Android: `~/workspace/your_files/fobia.apk` (30.014.457 B;
  verificado con aapt2: paquete `org.ministerio.fobia`, versionCode
  1, versionName «0.1», etiqueta FOBIA, solo arm64-v8a; SIN ningún
  archivo del arnés dentro — autotest/sondas/diag/captura/intro
  excluidos por el preset y comprobados en el listado).
- [x] Subida a Google Drive (anyone-with-link):
  https://drive.google.com/file/d/1PfJvSBnOggHnIBzpfhE3jlInIfCJHLey/view
- [ ] Prueba de Darrin en su teléfono — PENDIENTE (la confirmación
  final es suya, en su Redmi 14C).
- [x] **v0.1.1 (2026-12-09):** APK con los sonidos de Darrin (§8),
  batería 60/60 de nuevo, Drive actualizado en el mismo enlace.

## 7. Límites honestos y backlog post-v0.1

- **El pin de Pinterest** (https://pin.it/6pdXJmZZF) nunca pudo
  resolverse: su contenido exacto no se conoce; el arte se construyó
  desde la descripción de Darrin (tren viejo y tétrico), no desde la
  referencia.
- **Sin el deslizamiento asistido, el solver sigue clavando** el caso
  extremo E2 (0,000 m): es un límite de GodotPhysics, no de la
  geometría; el asistido es el override permanente (patrón R15).
- **Pruebas de aceptación de GLM-5.3 (consulta C) parcialmente
  plegadas:** cruces rectos a tres desplazamientos laterales y roce
  diagonal contra la jamba — HECHOS en la sonda de puerta (3/4
  salidas cruzaron al instante; la cuarta cruzó y lo que falló fue el
  asentamiento del arnés, R-F11). Pendientes como sondas post-v0.1:
  giro 360° en el punto más estrecho, caminata aleatoria de 5–10 min
  con detector de atasco, barrido de techos de asiento en vagones
  2–6 (riesgo R-2 del Frente 2: la construcción vieja de dos cuerpos
  sigue allí; ninguna sonda la ha condenado y la batería atravesó los
  seis vagones a pie tres veces) y el chequeo de
  `wall_min_slide_angle = 0` en superficies suaves (el tren no tiene
  rampas: todos los suelos son cajas planas).
- **Propuestas de pulido de GLM-5.3 (consulta A):** archivadas en
  `PROPUESTAS-PULIDO-POST-V01.md` para el veredicto de Darrin; nada
  implementado (varias cambian su diseño aprobado). La «piedra de
  lástima» no hizo falta: la auditoría del Frente 2 probó que no hay
  camino de bloqueo suave (carcasa estanca, toda caída de piedra
  dentro del alcance de recogida).
- La batería absorbió ~31–33 bucles por corrida en las fases 1–10:
  en juego real eso es el terror funcionando (las paradas castigan
  quedarse quieto); el arnés aísla los eventos solo donde la mecánica
  bajo prueba lo exige.

## 6. Documentos del proyecto

- `PROYECTO.md` — diseño y órdenes de Darrin.
- `REGRESION.md` — batería de fallos conocidos y disposiciones.
- `FRENTE4-MALETIN.md` — auditoría de maletín/guardado, checklist de
  captura y verificación de empaquetado del Frente 4.
- `consulta-gemini-*.md` / `respuesta-gemini-*.md` — dossiers y
  respuestas de las consultas a Gemini (atasco, fases 11-12, maletín,
  captura, reconstrucción).

## 8. v0.1.1 — Los sonidos de Darrin (2026-12-09)

**Orden de Darrin (18:19–18:21):** «quiero que modifique FOBIA,
agrega estos sonidos que te voy a pasar». Envió tres archivos por
WhatsApp y asignó cada uno en mensajes separados. La v0.1.1 los
integra sin tocar ninguna mecánica; el diseño sonoro sintetizado
queda de reserva donde aplica.

### Los tres archivos y su análisis

| Archivo de Darrin | Asignación | Análisis (espectrograma + niveles + Whisper) |
|---|---|---|
| `upload-f2509458.m4a` (13,03 s, AAC 44,1 kHz) | «para las ratas» | **Coincide.** 7 estallidos de chillidos con barridos tonales de 3,5–7,5 kHz sobre ruido de banda ancha, separados por silencios; sin estructura de voz (Whisper: texto vacío). |
| `upload-39429081.m4a` (74,58 s) | «para el tren» | **Coincide.** Rumbo continuo de banda ancha con traqueteo rítmico y armónicos de maquinaria; arco de llegada/alejamiento: sube 0–20 s, pleno 20–60 s, decae 60–74,5 s (medido por ventanas de 3 s). Whisper: un fragmento «I» (alucinación sobre ruido), sin habla real. |
| `upload-9aa88af4.m4a` (63,09 s) | «de fondo para siempre, en el juego y el intro» | **Coincide como ambiente** (rumbo grave continuo con eventos de banda ancha: textura oscura, apta para terror). Whisper: vacío. Ojo de ingeniería: el archivo trae un **fundido de salida de ~6 s** al final (57–63 s caen a silencio); un bucle crudo dejaría ~6 s de silencio por vuelta, así que el loop se construyó de la zona activa 0–56 s. |

Los auto-transcritos de WhatsApp («Thank you, we'll be right back»,
«AVAILABLE NOW») eran alucinaciones del transcriptor sobre ruido:
la transcripción local (faster-whisper, modelo small) de los tres
archivos devolvió vacío o un fragmento sin sentido. Ningún archivo
contiene voz.

### Tratamiento y conexión (todo en `scripts/juego.gd`, `_crear_audio`)

- **Ratas → `audio/sfx/chillido_darrin{1,2,3}.ogg`** (OGG Vorbis
  44,1 kHz): de las 7 regiones de chillido detectadas (envolvente
  > −30 dB) se extrajeron las **3 de mayor pico** como one-shots
  (1,65 s / 0,97 s / 2,49 s, con 80 ms de aire y fundidos de 20 ms),
  compresión suave del cuerpo (4:1) y normalización a pico −3 dB
  (RMS −15,1/−17,9/−17,4 dB; referencia de los sintetizados:
  RMS −13,3, pico −3,5). `sonar_chillido()` elige al azar entre los
  tres por la MISMA ruta de siempre (pool 3D, disparos de `rata.gd`
  cada 2,5–5 s y al atacar); los sintetizados `chillido1/2.wav`
  quedan de reserva si faltaran los de Darrin.
- **Tren → `audio/tren_darrin.ogg`**: loop de **30,00 s** de la zona
  estable (24–54 s del original) con **fundido cruzado de 4 s**
  cosido en el propio archivo (salto en la costura 0,09, por debajo
  del salto interno máximo 0,37; RMS a ambos lados −15,5/−15,4 dB:
  sin clic). RMS −17,8 dB (el sintetizado: −16,5). Suena en
  `_tren_player` al MISMO volumen (−13 dB) y con TODA la lógica de
  siempre intacta: se detiene en las paradas y en el final, se
  relanza al terminar la parada y tras el bucle (R-F5 verificado
  por la batería). Si el OGG faltara, cae al `tren_loop.wav`.
- **Fondo → `audio/fondo_darrin.ogg`**: loop de **50,00 s** (zona
  0–50 s con el fundido final cosido fuera) con **fundido cruzado
  de 6 s** (costura 0,14 < 0,20 interno; RMS −23,4/−23,7 dB),
  compresor 3:1 + limitador al procesar (RMS −21,5 dB, pico
  −7,5 dB). Nuevo `_fondo_player` a **−18 dB**: nivel efectivo
  medio ≈ −39,5 dB y picos ≈ −25,5 dB, frente al narrador
  (−2 dB de reproductor, medio efectivo ≈ −25 dB, picos ≈ −9 dB):
  el fondo queda 14–16 dB por debajo y **nunca enmascara** la
  narración ni las claves de ratas/tren. Arranca en `_ready` junto
  al tren y suena en el logo, el menú y el juego; **nunca se
  detiene** (ni en el bucle de muerte ni en la pantalla de fin —
  «para siempre») y hereda la pausa del árbol igual que el tren
  (process_mode por defecto), así que pausa y maletín lo congelan
  como a todo el mundo sonoro. El interruptor de sonido de
  opciones silencia el bus maestro: lo cubre igual que al resto.
- **Verificación de bucles (sonda temporal, borrada tras su uso):**
  con el juego arrancado — stream del tren = `tren_darrin.ogg`
  sonando; `_fondo_player` = `fondo_darrin.ogg` sonando a −18 dB;
  los 3 chillidos cargados; y con pitch acelerado ambos streams
  **envolvieron** (LOOP_OK ×2) sin SCRIPT ERROR. La sonda destapó
  R-F13 (ver REGRESION.md) antes de la batería.
- **Prueba en los renders:** intro v2 (0–2 s) sube +4,4 dB total y
  +3,7 dB en graves frente a la intro v0.1 (fondo+tren presentes
  desde el logo); en la demo v2, la ventana de la pelea de ratas
  (20–27 s) mide −17,6 dB medios en la banda 3–8 kHz contra
  −40,7 dB de una ventana tranquila: los chillidos suenan en juego.

### Batería y entrega v0.1.1

- **AUTOTEST_PASS 60/60 — BATERIA_FOBIA_PASS** (corrida sola, ruta
  táctil real, 2026-12-09; 0 errores del código del juego — la
  única línea ERROR es el ruido del motor al cerrar). Log:
  `bateria-ultima.log`; la corrida verde de la v0.1 se conserva en
  `bateria-v01.log` (+ su `.resultado`).
- **APK:** `~/workspace/your_files/fobia.apk` (reemplazado) y copia
  `fobia-v011.apk` — **31.080.516 B** (+1.066.059 sobre la v0.1 ≈
  los 1.075.929 B de los cinco OGG). Verificado con aapt2:
  `org.ministerio.fobia`, **versionCode 2, versionName «0.1.1»**,
  etiqueta FOBIA, solo arm64-v8a; **misma firma** que la v0.1
  (SHA-256 del certificado idéntico: instala encima conservando el
  progreso); dentro van los 5 recursos nuevos y **ningún** archivo
  del arnés (comprobado en el listado del paquete).
- **Drive:** el archivo `1PfJvSBnOggHnIBzpfhE3jlInIfCJHLey` se
  reemplazó vía `files update`: el enlace público de siempre ya
  sirve la v0.1.1 (tamaño 31.080.516 y MD5
  `31e1c28f420d81bc2e5d52c7e4023471`, idéntico al local verificado).
- **Renders de prueba:** `fobia-intro-v2.mp4` (1280×720, 10,87 s) +
  `fobia-intro-v2-whatsapp.mp4` (854×480) y `fobia-demo-v2.mp4`
  (1280×720, 31,40 s) + `fobia-demo-v2-whatsapp.mp4`, todos con
  faststart verificado (moov en el byte 36) y las duraciones
  exactas de sus versiones v0.1.
- **GitHub:** la release nueva `fobia-v0.1.1` queda **PENDIENTE del
  lead** (esta frente no toca GitHub); la release pública vigente
  sigue siendo `fobia-v0.1` hasta que el lead la actualice.
- Prueba de Darrin en su teléfono: sigue pendiente (ahora sobre la
  v0.1.1).

### PARTE 2 — FOBIA II: la estación abandonada (2026-12-13/14)
- Botón de menú «PARTE 2: LA ESTACIÓN». Estación vieja oxidada con
  telarañas, cartel «ESTACIÓN SIN NOMBRE», tripofobia en paredes.
- Mecánicas de Darrin: arañas de ojos rojos que bajan y roban piedras;
  murciélagos daño reducido + mordida → falta de aire → respirador de
  oxígeno junto a la taquilla; sin sanar, alucinación de tripofobia
  pulsante y reinicio del nivel. Cucarachas en enjambre desmayan.
  Cuervos de ojos tenebrosos que miran y graznan. Polillas tapan la
  linterna. Ratas guiño. Vagón inundado contrarreloj: acertijo de
  válvulas CUADRADO·TRIÁNGULO·CÍRCULO. Claustrofobia: paredes se
  encogen, rompecabezas 3×3, pieza bajo el banco (cerca pero lejos).
  Final: el conductor y su nota.
- Audios de Darrin: murciélagos, cucarachas, mordido/alucinación,
  fondo parte 2 loop permanente + tren parte 1, agua del vagón,
  rompecabezas. Logo FOBIA II humo/garras, II rojo iridiscente.
- Batería: AUTOTEST_PASS 72/72 (bateria-parte2.log), 0 errores de juego.
- APK v0.2.0 code 3 org.ministerio.fobia en Drive (mismo enlace) y
  your_files/fobia.apk. Capturas fobia2-*.png + demo WhatsApp faststart.
- **Corrección logo/nombre (2026-12-14):** Darrin pidió que dijera
  claramente «FOBIA II». Logo regenerado con
  `herramientas/logo_fobia2.py`: humo negro con borde hueso, II rojo
  brillante iridiscente (no morado), garras en esquinas sin tapar el
  texto; icono nuevo FOBIA/II. Intro, menú y splash usan
  `logo_fobia2.png`; nombre de proyecto y etiqueta Android «FOBIA II».
  APK v0.2.1 code 4, build release firmado (v2/v3) y zipalign OK,
  32.525.068 B, MD5 `7dad8f12ed86a54ae90d1e97af7b97a8`, actualizado
  en el mismo enlace de Drive y verificado descargándolo íntegro
  (MD5 idéntico al local) tras el aviso «paquete no válido».
- **Corrección polillas (2026-12-14):** Darrin: «se ven muy grandes»,
  luego «casi como si fuera una espora — diminutas». Envergadura
  ~25 cm → **2,6 cm**, cuerpo r 0,005, órbita a 0,9 m de los ojos,
  aleteo rápido, color gris-pardo (no blanco), luz velada a 1,35
  (antes 0,85: molestan sin cegar). Nueva comprobación en batería
  (envergadura ≤ 3 cm) y espera de rótulo en válvulas del autotest.
  Batería **AUTOTEST_PASS 73/73**, 0 errores de juego
  (bateria-polillas3.log; dos corridas previas 69/73 por la espera
  del rótulo de válvula, corregida en el autotest).
  APK **v0.2.2 code 5**, etiqueta «FOBIA II», firmado v2/v3,
  34.340.246 B, MD5 `9196003f753443e785e570255cc9cc97`, actualizado
  en el mismo enlace de Drive y verificado por md5Checksum remoto.
  Demo nuevo 10 s: your_files/fobia2-demo-polillas.mp4 (faststart,
  aclarado solo el video) + captura fobia2-polillas.png renovada.

### v0.2.3 — Los 6 efectos (2026-12-26)
- Orden de Darrin: geometría procedural, texturas PBR, dispersión
  atmosférica, nubes volumétricas, partículas GPU y desenfoque de
  movimiento. Todo en `scripts/efectos.gd` (nuevo), escalado por
  `scripts/calidad.gd` (perfiles con geo/pbr/niebla/nubes/haces/
  motion_blur; suelo Tecno Spark Go 2023 = PowerVR GE8300 → BAJA;
  Mali-G52 del Redmi 14C → FLUIDA) y red FPS en escalera que apaga
  efectos antes que contenido (1: sin blur, nubes a la mitad; 2: +
  sin haces, sin geo extra, partículas a la mitad; 3: + sin normales
  PBR), además de la bajada de escala que ya existía.
- Adaptación honesta al interior nocturno y a gl_compatibility:
  1. Geometría procedural (semilla fija, MultiMesh): 392 escombros,
     30 telarañas de hilos (radiales + arcos), 122 manchas de óxido,
     34 tablones y 32 colisiones nuevas (montones y tablones) en los
     6 vagones y la estación; borde interior mínimo 0,89 m: el
     pasillo nunca se bloquea. La capa «extra» se esconde en BAJA.
  2. PBR: 14 mapas en `textures/pbr/` (normal/roughness ≤512,
     metallic en óxido y puerta) generados proceduralmente desde los
     albedos existentes con `herramientas/generar_pbr.py` (Sobel sobre
     luminancia); 13 materiales registrados (pared, suelo, techo,
     asiento, puerta, metal y óxido de la estación). Normales fuera
     en BAJA.
  3. Dispersión: fog de profundidad del Environment (la niebla
     volumétrica real no existe en gl_compatibility, solo Forward+;
     no se finge) + 20 haces de luz de ventana/estación aditivos con
     degradado. La niebla se oscurece en el apagón.
  4. Nubes: 42 capas suaves con ruido fbm en shader tras los
     cristales y bancos bajo el techo de la estación (billboards
     baratos, no raymarching); visibles BAJA 13 < FLUIDA 25 < ALTA 42.
  5. Partículas GPU: 22 emisores GPUParticles3D (polvo/humo/chispas
     por vagón y estación, sustituyen el polvo CPU), amount total
     BAJA 324 < FLUIDA 555 < ALTA 932, emitiendo solo cerca del
     jugador, fixed_fps 30.
  6. Motion blur: post-proceso de pantalla de 5 muestras según la
     velocidad angular de la mirada, en capa bajo el HUD (botones
     nítidos, toques intactos); solo FLUIDA/ALTA, BAJA apagado y sin
     coste (rect invisible = sin copia de pantalla).
- Batería: **AUTOTEST_PASS 84/84 — BATERIA_FOBIA_PASS**
  (bateria-efectos2.log; 11 chequeos nuevos de efectos por la ruta
  táctil real, incluido mirar rápido con el dedo → fuerza 0,10; la
  primera corrida dio 83/84 por el tramo del conductor, reforzado
  con reintento humano + DIAG en el arnés, sin tocar el juego).
  0 SCRIPT ERROR, 0 errores del código del juego.
- Capturas antes/después con la misma cámara:
  `fobia-efectos-antes-{tren,ventana,estacion}.png` y
  `fobia-efectos-despues-{tren,ventana,estacion,blur}.png` en
  your_files. Demo 10 s: `fobia-efectos-demo.mp4` (1280×720) +
  `fobia-efectos-demo-whatsapp.mp4` (854×480), faststart verificado
  (moov en el byte 36).
- APK **v0.2.3 code 6**, etiqueta «FOBIA II», solo arm64-v8a,
  firmado v2/v3 con el mismo certificado de siempre (SHA-256
  4d73c226…e3d68: instala encima conservando progreso), zipalign OK,
  33.683.088 B, MD5 `f3fe38384586a115a9cca5ffd1fa3d69`, sin arnés ni
  herramientas dentro (comprobado en el listado). Actualizado en el
  mismo enlace de Drive y verificado por md5Checksum remoto
  idéntico al local. GitHub: no tocado.
- Límite honesto: FPS en teléfono real sin medir (la VM renderiza por
  software); la red FPS y los perfiles están para eso, y el veredicto
  final es de Darrin en su Redmi 14C.
