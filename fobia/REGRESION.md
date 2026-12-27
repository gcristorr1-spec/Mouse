# FOBIA — REGRESIÓN (batería de fallos conocidos; se corre contra TODO)

Cadena: Hiram construye → Zorobabel mide → Esdras verifica → Bezalel
supervisa y corrige. Ninguna entrega cierra sin la batería completa en
verde (AUTOTEST_PASS en UNA corrida, 0 errores del código del juego).

## R-F1 · El atasco de la esquina del banco (el «fantasma») — RESUELTO
- **Síntoma:** el jugador quedaba clavado junto a la esquina de un banco
  del vagón 1 ~(1,05, 10,2), posición bit-idéntica con la palanca sana.
- **Cuerpo fantasma:** NO había cuerpo. La consulta de forma en el punto
  (1,042, 0,85, 10,157) solo solapa el suelo; cast_motion: −Z libre 0,036
  (frente del banco) y +X libre 0,027 (pared).
- **Causa raíz (medida, A/B):** GodotPhysics ANULA la componente
  tangencial del deslizamiento en empujes casi de frente con pequeña
  componente lateral (misma firma que Jeshua R15). Caso C: un solo
  contacto, normal reportada PURA (0,0,1), velocidad deseada
  (0,37, 0, −3,08) → real (0, −0,35, 0): la tangencial desaparece.
  Sin asistido: caso B 0,005 m, caso C 0,148 m. Con asistido: B 3,49 m,
  C 4,87 m. Barrido libre 36/36 (6 puntos feos × 6 vagones), tres
  corridas limpias.
- **Arreglo:** deslizamiento asistido en `jugador.gd` — reaplicación
  tangencial contra todas las normales de contacto, rodeo con dirección
  FIJADA de gobierno (sin intercalar el movimiento normal, que
  re-encajaba al jugador 3,5 cm contra la pared cada frame), giros de
  esquina muerta crudos Y proyectados sobre el plano de contacto.
- **Hipótesis descartadas con prueba:** pausa del árbol, entrada de la
  palanca, controles decorativos comiendo toques, cuerpo fantasma,
  cuña/rampa, caja baja + margen, cápsula→cilindro, y la H2 de Gemini
  (fuerza descendente −0,6 + floor snap): la sonda E3 con velocity.y=0
  y snap=0 siguió clavada (0,150 m). La prueba Jolt de Gemini quedó
  INCONCLUSA (sin evidencia de que el motor cambiara; el atasco se
  reprodujo idéntico).
- **Consulta Gemini (orden de Darrin, 2026-12-09):** Pro denegado —
  gemini-3.1-pro-preview 429 cupo libre 0; gemini-2.5-pro 404 (retirado
  para usuarios nuevos). Respondió **gemini-3.5-flash** (dossier
  completo en `consulta-gemini-atasco.md`, respuesta en
  `respuesta-gemini-atasco.md`): su H1 (anulación tangencial del solver)
  COINCIDE con lo medido; su H2 REFUTADA por la sonda E3; su H3
  (oscilación de esquina) confirmada como agravante del caso B, no
  causa; su «normal contaminada» refutada por las trazas (normal pura).

## R-F2 · La piedra caída secuestra la ACCIÓN (hallazgo Gemini) — RESUELTO
`_actualizar_contexto()` miraba las piedras del suelo ANTES que los
interactuables: una piedra a <2,3 m de los ojos bloqueaba la palanca de
freno (y carteles/recogidas). Arreglo: la piedra solo reclama la ACCIÓN
si ningún interactuable la pide. Verificado por lectura de código; la
fase 11 de la batería lo ejercita (dispara 5 botones en la cabina y
acciona la palanca con piedras caídas alrededor).

## R-F3 · La liga estaba en el vagón equivocado — RESUELTO
El botín ponía la liga reforzada en el vagón 2 (índice 1) y la batería
(el contrato) la exige en el vagón 3 (índice 2). Intercambiadas
liga↔pila: vagón 2 (índice 1) lleva pila; vagón 3 (índice 2), liga;
horquilla en el vagón 4 (índice 3), como estaba.

## R-F4 · Tween de puerta huérfano tras el bucle — RESUELTO
`_abrir_puerta()` lanzaba un Tween de 1,15 s; si el jugador moría en esa
ventana, `_reiniciar_partida()` ponía la puerta en x=0 pero el Tween la
reabría sola. Arreglo: el Tween se guarda en el diccionario de la puerta
y se mata (`kill()`) al reiniciar. (Hallazgo Gemini B1-H3.)

## R-F5 · Tren mudo y latido eterno tras morir en parada — RESUELTO
`_iniciar_parada()` detiene el audio del tren; morir en la parada dejaba
el tren en silencio tras el bucle, y el latido de agonía (vida ≤30)
seguía sonando durante el despertar a vida 100. Arreglo:
`_reiniciar_partida()` relanza el tren si está parado y detiene el
latido. (Hallazgos Gemini B1-H4 y B1-H5.)

## R-F6 · La selección del maletín apuntaba al objeto viejo — RESUELTO (con corrección)
La redacción original de esta entrada era FALSA (la desmintió la
auditoría del Frente 4, 2026-12-09): `mover_item()` NO reordena el
array — solo cambia `x`/`y` del mismo diccionario, el objeto queda en
el MISMO índice — y el «arreglo» de entonces (`_seleccion =
inventario.size() - 1` tras mover) RECREABA el síntoma: USAR consumía
el ÚLTIMO objeto en vez del ordenado. Arreglo real: la selección no se
toca al mover (el índice sigue siendo el del objeto). Además (N1 del
Frente 4): tras USAR, la selección se limpia (`_seleccion = -1`) para
que un segundo USAR no gaste otro objeto por el índice viejo.
(Hallazgo original Gemini B2-H1; corrección: Frente 4 + Frente 1.)

## R-F8 · Disparo tardío contra un vagón ya resuelto rompía la secuencia — RESUELTO
`_al_tocar_boton` leía `SECUENCIAS[v][_progreso[v]]` sin guardar el
caso `_progreso[v] == 5` (vagón resuelto): una piedra rápida que
entrara después en cualquier botón de ese vagón leía fuera de rango
(error de código, rompe la puerta de «0 errores») y caía en la rama
«orden roto», reseteando un progreso ya completado (la puerta quedaba
abierta, pero el estado mentía). Arreglo: retorno temprano si
`_progreso[v] >= 5`. (Frente 2, defecto D-1.) La fase 11 no lo
ejercitaba; un jugador humano sí.

## R-F9 · Cartucho perdido en silencio y pila gastada a batería llena — RESUELTO
(a) `usar_item("cartucho")` sumaba piedras ignorando el `false` de
`agregar_item` (sin entrada de piedra y maletín lleno) y consumía el
cartucho igual: pérdida silenciosa. Arreglo: `_sumar_piedras` devuelve
bool y el cartucho solo se consume si las piedras entraron; si no,
aviso «No cabe en el maletín». (b) La pila se consumía también con la
batería al máximo (45), a diferencia del vendaje, que sí se protege.
Arreglo: mismo guard que el vendaje. (Frente 4, B2-H2 real y N2.)

## R-F10 · El rodeo del deslizamiento asistido sobrevivía a la muerte — RESUELTO
`_reiniciar_partida()` no limpiaba el estado del rodeo del jugador
(`_seguir_dir/_seguir_entrada/_seguir_t`) ni su velocidad: morir a
mitad de rodeo dejaba una dirección fija viva hasta ~4 s tras
despertar. Arreglo: velocidad a cero y rodeo limpio en el reinicio.
(Frente 3, defecto D1.) Verificado además contra la lista QA de
GLM-5.3: la doble muerte en un fotograma NO puede ocurrir
(`jugador_danado` sale si `estado != "juego"` y el primer golpe ya
pone «desp»); el reinicio no usa `get_tree().paused` (la pausa es solo
del menú, y `jugador_danado` también sale en pausa); las piedras y
ratas huérfanas ya se liberan en el reinicio; la piedra vuela con CCD
activado (sin tunelado a 27 m/s); las señales se conectan una sola vez
en la construcción (el reinicio no reconecta nada).

## R-F11 · La puerta del vagón 1 NO estaba bloqueada: el arnés ORBITABA el objetivo — RESUELTO (arnés)
La batería sola (28/34) falló en «se camina hasta el vagón 2» y el
jugador apareció en (0,562, 11,649), contra la jamba derecha de la
puerta — parecía el atasco R-F1 mudado de sitio. La sonda de puerta
(`diag_puerta.gd`, puerta abierta con la función del juego, ruta
táctil real, traza del asistido) lo desmintió: los cruces desde la
derecha (la salida exacta de la batería), el centro y pegado a la
jamba cruzaron en 0,6–1,8 s. El fallo real: `caminar_hasta` avanzaba
con pulsos fijos de 0,3 s ≈ 0,9 m por ciclo y una tolerancia de
0,35 m — el jugador cruzaba a vagón 2, rebotaba entre paredes
orbitando el objetivo (la sonda lo vio salir de vuelta a vagón 1) y
el tope lo pilló contra la jamba. Arreglo del arnés: pulso y arrastre
escalados por la distancia (pasos finos al acercarse). La puerta, su
hueco de 1,3 m y el panel que se retira a x=1,36 quedan absueltos
con medición; en un teléfono a 60 fps el ciclo de dirección es de
~5 cm y esta órbita no existe.

## R-F12 · El final caía en cascada: DOS sospechosos, separados y cerrados (2026-12-09)
Baterías 55/60 y 56/60: los vagones 2–6 caían por disparos reales y
la fase del bucle pasaba, pero la cadena del final (48–51) fallaba
entera. Había dos sospechosos y se juzgan por separado:

**(1) El desbloqueo del freno (sospecha de juego) — ABSUELTO con
medición.** La etiqueta «TIRAR DEL FRENO» SOLO se dibuja si
`_freno_listo` es true (`_actualizar_contexto`), y esa etiqueta SÍ se
vio durante la recogida de la cabina en las corridas fallidas: el
desbloqueo SÍ disparó al caer el quinto botón. Lo que lo borraba
después era un BUCLE: una oleada de ratas ya activa (encendida entre
llamadas a postergar, que solo movían el reloj) mataba al jugador en
la ventana larga de la recogida, y el reinicio — el bucle
funcionando como fue diseñado — devolvía `_freno_listo` a falso. La
corrida instrumentada lo cerró: con la ventana protegida,
`freno=true, progreso5=5, bucles constantes` de la secuencia al
chequeo, y la cadena 48–51 verde. El contexto «vacío» posterior era
el jugador ya despertado en el vagón 1, no un freno fantasma.

**(2) El SCRIPT ERROR de `autotest.gd:301` (bug del ARNÉS, no del
juego) — RESUELTO.** `_recoger_piedras` guardaba la piedra elegida y,
tras las esperas, llamaba `mejor.get_instance_id()` sin validar: si
un bucle liberaba todas las piedras en medio, la línea explotaba
(«Cannot call method get_instance_id on a previously freed
instance») — era a la vez la huella de la muerte del punto (1) y un
defecto propio del arnés. Arreglo: `is_instance_valid(mejor)` antes
de pedir el id.

**Blindaje del arnés (la causa raíz de la ventana mortal):**
`debug_postergar_eventos()` ahora también RETIRA una oleada activa
por la salida limpia (`_fin_parada`: ratas liberadas, cola vacía,
audio del tren restaurado, reloj a 75) — la parada se sigue probando
aparte en su fase con `debug_parada_tren`. Y postergar SOLO al entrar
en la recogida NO bastó (corrida siguiente: bucle 32→33 medido dentro
de la recogida de la cabina — una recogida entera pasa de los 75 s
del reloj y la oleada caza al jugador mientras apunta quieto a las
piedras): la postergación se aplica ahora POR CICLO dentro de
`caminar_hasta` y por piedra dentro de `_recoger_piedras`, que es
donde viven las ventanas largas. Y el chequeo «el bucle vuelve a
jugar» esperaba 0,4 s fijos contra un despertar de 1,2 s de juego
(a ~7 fps, más en real): ahora espera por sondeo hasta 6 s. Dato de
contexto de la corrida instrumentada: la batería absorbió 31 bucles
en las fases 1–10 (las paradas castigan cualquier espera larga sin
postergar; los chequeos relativos no lo notaban).

## Nota de corrida · Batería del Frente 1 interrumpida sin veredicto (2026-12-09)
La primera corrida completa tras la reconstrucción se perdió por un
reinicio del entorno a los ~25 min: el archivo de resultados vivía en
`/tmp` (tmpfs) y desapareció con él; sin veredicto recuperable. La
corrida se repite con el timeout del arnés subido de 1500 s a 3300 s
(el pase completo a ~7 fps de la VM necesita más aire) y con los
arreglos R-F8/R-F9/R-F10 aplicados.

## CIERRE · BATERÍA VERDE (2026-12-09)
Tras R-F11 y R-F12 y el blindaje por ciclos: **AUTOTEST_PASS 60/60,
BATERIA_FOBIA_PASS, 0 SCRIPT ERROR y 0 errores del código del
juego**, en corrida sola, ruta táctil real (log:
`bateria-ultima.log`). Es la segunda corrida 60/60 del día (la
primera destapó la fragilidad de la ventana de la recogida; la
segunda la trae blindada). Con la batería verde se exportó el APK
v0.1 y se cerró la entrega (ver PRODUCCION.md §4–§5 y §7 para los
límites honestos).

## R-F7 · Reconstrucción desde cero de la zona de asientos del vagón 1 — HECHA
- **Orden (Darrin, 2026-12-09 15:37):** «Elimina esa parte y vuelve a
  reconstruirlo desde cero» — nada de parches sobre la geometría vieja
  de la zona del atasco (R-F1).
- **Eliminado (solo vagón 1):** el suelo construido con la función
  genérica de cajas (un cuerpo por caja, grosor 0,12) y, por asiento,
  los DOS cuerpos separados de la construcción vieja (base metálica
  con caja tope 0,22 y respaldo con cuerpo y caja propios).
- **Reconstruido (plano de referencia de GLM-5.4, vía Z.ai Chat):**
  suelo del vagón 1 = UN StaticBody3D + UNA BoxShape3D (2,9×0,2×PASO,
  tope exacto en y=0), sin trimesh/cóncavo; cada asiento = UN
  StaticBody3D con SOLO DOS BoxShape3D (cojín tope 0,22; respaldo base
  0,205 que solapa el cojín 1,5 cm, sin hueco), escala (1,1,1),
  one_way desactivado, visuales sin colisión. Pasillos de la zona:
  central 1,54 m · entre asientos 1,8 m · al fondo 2,2 m (todo >
  0,66 m del plano). Constructores dedicados `_suelo_reconstruido` y
  `_asiento_reconstruido` en `juego.gd`; los vagones 2–6 conservan la
  construcción anterior (ninguna sonda la condenó fuera del punto).
- **Jugador (configuración de referencia GLM-5.4):** cápsula r=0,3
  h=1,8 con la base en el suelo (sustituye al cilindro r=0,32),
  safe_margin 0,001 (sustituye al 0,02), max_slides 6,
  wall_min_slide_angle 0,0, floor_max_angle 50°, floor_snap_length
  0,1, floor_stop_on_slope true, slide_on_ceiling false. El
  deslizamiento asistido se MANTIENE como red de seguridad (ver abajo).
- **Consulta Gemini (misma orden):** dossier en
  `consulta-gemini-reconstruccion.md`, respuesta en
  `respuesta-gemini-reconstruccion.md` (gemini-3.5-flash). Sus riesgos
  2 (costuras entre cuerpos adyacentes) y 4 (solape) no aplican: los
  asientos no se tocan entre sí ni con la pared (huecos ≥ 1,8 m y
  2 cm) y el solape es dentro del mismo cuerpo. Su riesgo 3 (empuje
  rasante contra el escalón de 0,22) es justo el dominio del
  deslizamiento asistido. Su sugerencia de safe_margin 0,005 contra el
  0,001 del plano: se sigue el PLANO (orden de Darrin); el 0,005 queda
  como alternativa documentada si una sonda futura lo pide.
- **Prueba de la zona (sonda, corrida sola, 2026-12-09):**
  intersect_shape en el punto del atasco: 1 cuerpo (el suelo) — sin
  fantasma en la zona reconstruida. Casos con la configuración de
  juego (asistido activo): A 9,27 m · B 3,49 m · C 4,80 m · D 2,16 m.
  BARRIDO LIBRE 36/36 — BARRIDO_PASS.
- **Honestidad del cierre:** SIN el asistido, el caso E2 (diagonal de
  esquina) sigue clavado (0,000 m) y E1/E3 avanzan ~0,31 m: la
  anulación tangencial vive en el solver de GodotPhysics (causa raíz
  medida en R-F1; también fue la H1 de Gemini) y ninguna geometría la
  elimina. El asistido no es un parche de la geometría vieja: es el
  override permanente del solver, patrón de la casa (Jeshua R15), y
  con la configuración de juego completa la zona queda probada.

## Hallazgos Gemini RECHAZADOS con evidencia (no tocar)
- B1-H6 (parpadeo restaura luces en apagón): neutralizado por diseño —
  tras el await se llama `_actualizar_apagon(0.0)`, que recalcula la
  energía desde el estado en el mismo frame.
- B2-H2 (cartucho desborda pilas del maletín): las piedras son un
  contador del jugador (tope 99), no pilas del maletín; sin espacio no
  se consume el cartucho.
- B2-H3 (clics fuera de la retícula corrompen): `mover_item` valida con
  `cabe_en`; un clic en el borde es un no-op.
- B2-H4 (mejoras multiplicativas): `_aplicar_mejora` ASIGNA valores
  absolutos (recarga 0,5) y la carga reinicia la base antes de aplicar:
  idempotente.
- B2-H5 (guardado con vida 0): la carga clampa la vida a [1,100] y no
  hay ruta de guardado en la muerte.
- B2-H6 (JSON sin claves revienta): la carga usa `.get(clave, defecto)`
  en todos los campos y rechaza versiones distintas.
- B3 (capturas): timers con `process_always` por defecto no se
  congelan en pausa; la foto de ratas es con luces encendidas (no en
  penumbra). Aceptado solo el encuadre del despertar.
- B2-H7 PARCIAL: salir sin guardar — aceptado un guardado al salir en
  partida (`ui_salir`); el juego ya autoguardaba en puertas y carteles.

## Reglas permanentes que salen de esta batería
1. Ninguna sonda larga corre en paralelo con la batería: la contención
   de CPU en esta VM falsea fases (corrida contaminada del 2026-12-09:
   26/34 con la fase 5 caída; la misma fase, sola, es otro juego).
2. Toda sonda en estado «juego» debe postergar eventos y limpiar ratas:
   una rata (capa 4) bloquea con el cuerpo y parece un atasco.
3. El contexto de ACCIÓN jamás lo gana un objeto del suelo sobre un
   interactuable de la historia.

## R-F13 · `loop_begin`/`loop_end` NO existen en AudioStreamOggVorbis (Godot 4.7) — RESUELTO (v0.1.1)
La conexión de los sonidos de Darrin asignó `loop_begin`/`loop_end`
a los OGG (patrón traído de AudioStreamWAV) y el motor respondió
«Invalid assignment of property or key 'loop_begin'»: en Godot
4.7.2 el OggVorbis solo expone `loop` (bool) y `loop_offset`
(segundos). Peor: el error ABORTA `_crear_audio()` a mitad — el
tren quedó sin stream, el latido sin crear y su `.stop()` posterior
explotó sobre null (cascada). Lo cazó la sonda de audio ANTES de la
batería (para eso son las sondas). Arreglo: solo `loop = true` y
`loop_offset = 0.0` en los OGG; el WAV conserva su patrón. Regla de
la casa: **los puntos de bucle de un OGG se cosen en el archivo
(fundido cruzado) y en código solo se enciende `loop`** — verificado
con la sonda de envoltura acelerada (LOOP_OK en tren 30 s y
fondo 50 s).

## CIERRE · v0.1.1 (2026-12-09)
Con los tres sonidos de Darrin conectados (chillidos extraídos de
su clip, su tren en `_tren_player` con la lógica R-F5 intacta y su
fondo permanente a −18 dB): **AUTOTEST_PASS 60/60,
BATERIA_FOBIA_PASS, 0 errores del código del juego**, corrida sola
(log `bateria-ultima.log`). APK v0.1.1 (versionCode 2) exportado
con la misma firma y Drive actualizado en el mismo archivo/enlace.
Detalle completo en PRODUCCION.md §8.
