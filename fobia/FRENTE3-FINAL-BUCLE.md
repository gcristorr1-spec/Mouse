# FOBIA — FRENTE 3: auditoría de FINAL y BUCLE DE MUERTE (fases 11–12)

Auditoría SOLO LECTURA de código (sin editar .gd, sin ejecutar Godot).
Fuentes: `scripts/juego.gd` (1443 líneas, leído entero en las zonas
relevantes), `scripts/jugador.gd`, `scripts/piedra.gd`, `scripts/hud.gd`,
`scripts/autotest.gd` (fases 11–12, líneas 480–523), PROYECTO.md §1/§4,
REGRESION.md y `respuesta-gemini-fases11-12.md` (6 hallazgos).

**Veredicto corto:** las fases 11 y 12 deberían PASAR en lo que depende
del código auditado. R-F2, R-F4 y R-F5 están REALMENTE en el código (no
solo en el papel). Quedan 1 defecto menor real (rodeo fijado del jugador
no reiniciado — no lo caza la batería, sí el juego real) y varias notas
cosméticas/inocuas documentadas abajo. Ningún defecto encontrado rompe
una comprobación concreta de las fases 11–12.

---

## 1. FINAL (fase 11)

### 1.1 La palanca existe, está registrada y está donde la batería espera — PROVEN
- `juego.gd:488-514` `_construir_palanca_freno()`: nodo en
  `Vector3(0, 0, z0 + LARGO - 0.55)` con `z0 = 5 * 13.2 = 66` →
  **z = 77.45**, y se registra en `_interactuables` como
  `{"tipo": "palanca", "vagon": 5}` (última línea de la función).
  Coincide con la mira de la batería: camina a z=76.1 y apunta a
  `(0, 1.0, 77.45)` (autotest.gd:497-499).

### 1.2 La secuencia de cabina desbloquea el freno — PROVEN
- Botones de cabina en el panel del fondo (`juego.gd:416-419`:
  `bz = z0 + LARGO - 0.10 = 77.9`, x de −0.8 a 0.8, y=1.45), Areas en
  capa 16; la piedra tiene `collision_mask = 1|4|16` (piedra.gd:13) →
  el disparo los toca.
- `_al_tocar_boton` (juego.gd:1051-1074): al completar `_progreso[5] >= 5`
  llama `_abrir_puerta(5)`, cuya rama de cabina (juego.gd:1086-1093)
  pone **`_freno_listo = true`** (no hay puerta física en el vagón 6;
  `puerta_abierta(5)` devuelve `_freno_listo`, juego.gd:1110-1112 —
  exactamente lo que comprueba la batería en autotest.gd:496).

### 1.3 Prioridad de contexto: la palanca gana a las piedras caídas — PROVEN (R-F2 verificado en código)
- `_actualizar_contexto()` (juego.gd:1347-1388): primero puntúa SOLO
  los `_interactuables`; las piedras del grupo `piedra_suelo` solo
  reclaman la ACCIÓN en dos casos: (a) si el contexto ganador es un
  **cartel** (releerlo es un no-op), o (b) si **no hay** interactuable.
  Una piedra caída junto a la palanca NUNCA desplaza a la palanca ni a
  una recogida. El hallazgo 1 de Gemini está corregido tal como dice
  REGRESION R-F2.
- Geometría de la comprobación de la batería, calculada a mano: ojos
  del jugador de pie ≈ (0, 1.67, 76.1); el punto de contexto de la
  palanca es su nodo + (0, 0.2, 0) = (0, 0.2, 77.45) → distancia
  ≈ 2.00 m < límite 2.3 m, y el producto punto con la dirección de
  mira hacia (0, 1.0, 77.45) ≈ **0.93 > 0.45** (umbral inicial
  `mejor_punt`). Margen amplio.
- Ningún otro interactuable compite en ese punto: el cartel de cabina
  está en z=67.5 y el cartucho en z=68.2 (fuera de los 2.3 m).
- Con `_freno_listo = true`, el rótulo sale como **"TIRAR DEL FRENO"**
  (juego.gd:1385) — la cadena exacta que espera autotest.gd:501.

### 1.4 ACCIÓN → `_tirar_freno` → `_final` → estado "fin" — PROVEN
- `ui_accion()` (juego.gd:986-1008): tipo `"palanca"` → `_tirar_freno()`.
- `_tirar_freno()` (juego.gd:1043-1049): con `_freno_listo` llama
  `_final()`; sin él, aviso + sonido de fallo (no hay ruta falsa al
  final).
- `_final()` (juego.gd:1201-1213): `estado = "fin"`,
  `fin_alcanzado = true`, `_guardar()`, `jugador.activo = false`,
  frenazo, `_tren_player.stop()`, `_latido_player.stop()`,
  `narrar("final")`, `hud.set_modo("fin")` y texto de cierre con el
  número de bucles. La batería comprueba
  `estado_actual() == "fin" and fin_alcanzado` (autotest.gd:504) ✓.

### 1.5 Botón "VOLVER AL MENÚ" presente en estado "fin" y vuelta a "menu" — PROVEN
- `hud.gd:432-455` `_crear_fin()`: la capa de fin se construye SIEMPRE
  en `construir()` e incluye el botón **"VOLVER AL MENÚ"** conectado a
  `juego.ui_volver_menu()` (hud.gd:450-452). `set_modo("fin")`
  (hud.gd:457-463) la hace visible y oculta las demás.
- `ui_volver_menu()` (juego.gd:895-900) no exige estado previo: sale de
  pausa/maletín si hiciera falta y llama `_ir_a_menu()`
  (juego.gd:902-909): `estado = "menu"`, `hud.set_modo("menu")` y
  relanza el audio del tren si estaba parado (lo paró `_final`).
  La batería espera `estado == "menu"` (autotest.gd:508) ✓.
- Nota inocua: `_final()` no cierra una parada de ratas en curso ni
  vacía `_ratas_vivas`; es inalcanzable en la práctica (para tirar del
  freno hay que estar en "juego" resolviendo la cabina, y la siguiente
  entrada a partida pasa por `_reiniciar_partida`, que sí limpia
  ratas). Sin impacto en la batería.

---

## 2. BUCLE DE MUERTE (fase 12)

Ruta auditada: `debug_danar(200)` → `jugador_danado` (juego.gd:1178-1187,
guarda `estado == "juego"`, vida −200 → `_bucle()`) → `_bucle()`
(juego.gd:1189-1199): `bucles += 1`, `_guardar()`, `estado = "desp"`,
`_desp_t = 1.2`, `_reiniciar_partida(false)`, HUD en modo juego,
`narrar("bucle")`, objetivo del vagón 1.

### 2.1 Lo que la batería comprueba, punto por punto — PROVEN
- `estado == "desp"` y `bucles + 1` (autotest.gd:516): `_bucle()`,
  líneas arriba ✓. Ojo al orden de la fase: antes de morir, la batería
  pulsa JUGAR (`ui_jugar`, juego.gd:842-849), que llama
  `_reiniciar_partida` pero **no toca `bucles`** → el contador se
  conserva entre menú y partida, como debe ser.
- Despertar en el asiento del vagón 1, z < 3.5 (autotest.gd:517):
  `_reiniciar_partida` pone `jugador.global_position = _spawn()` y
  `_spawn()` = `(0, 0.05, 1.7)` (juego.gd:196-197, 792) → z = 1.7 ✓.
- `carteles_leidos` PERSISTE (autotest.gd:518): `_reiniciar_partida`
  **no toca** `carteles_leidos` en ninguna línea (755-805), y `_bucle`
  además lo guarda a disco antes de reiniciar ✓. Es el diseño de
  PROYECTO §4 («persisten el conocimiento y el número de bucle»).
- `_progreso` a 0 y puerta 0 cerrada (autotest.gd:519):
  `_progreso.fill(0)` (juego.gd:759) y puertas con `position.x = 0.0`,
  `abierta = false` (juego.gd:765-767) ✓.
- Volver a "juego" con ACCIÓN (autotest.gd:520-522): en estado "desp",
  `ui_accion()` deriva a `_terminar_despertar()` (juego.gd:986-988,
  1272-1284), que pone `estado = "juego"`, `sentado = false`,
  `activo = true` ✓.

### 2.2 `_reiniciar_partida` línea por línea (juego.gd:755-805) contra la lista pedida
REINICIA (probado):
- vida = 100 (755); inventario vaciado y repuesto: 5 piedras + 1
  vendaje (756-758).
- `_progreso.fill(0)` (759).
- Puertas: **Tween matado** (`d["tween"].kill()` si existe y es válido,
  762-763) + x=0 + cerrada (765-767) → **R-F4 verificado en código**
  (el Tween se guarda en el diccionario en `_abrir_puerta`,
  juego.gd:1100-1102). La muerte llega de forma síncrona dentro de
  `jugador_danado`, antes del siguiente paso del Tween: no hay ventana
  para que reabra la puerta.
- `_recarga_t = 0`, `_palo_cd = 0` (768-769) — los dos cooldowns que
  la tarea preguntaba: SÍ se reinician.
- **Mejoras: `_liga = false`, `_horquilla = false` (770-771) → NO
  persisten; se REINICIAN.** Coherente con PROYECTO §4 (solo persisten
  conocimiento y bucles) y sin trampa: las recogidas reaparecen
  (`tomado = false`, `visible = true`, 788-791), así que la liga
  (vagón 3, ver §4.2) y la horquilla (vagón 4) se pueden recoger otra
  vez en el nuevo bucle.
- `_freno_listo = false` (772) → tras morir, hay que resolver la
  cabina de nuevo; y tras el FINAL, JUGAR también pasa por aquí: el
  freno no queda libre de regalo.
- Batería/linterna: `bateria = 45.0`, `linterna_on = false`, luz del
  jugador a 0 (773-775).
- Relojes: `_t_apagon = 0`, `_en_apagon = false` (776-777);
  `_t_parada = 75.0`, `_parada_activa = false` (778-779);
  `_aviso_bateria = false`, `_mitad_dicha = false` (780-781).
- Ratas: `queue_free()` a todo el grupo "rata", `_ratas_vivas = 0`,
  `_ratas_cola.clear()` (782-785).
- **Piedras de la partida anterior: `queue_free()` a todo el grupo
  "piedra" (786-787). NO sobreviven.** Todo PiedraScript entra en el
  grupo "piedra" en su `_ready` (piedra.gd:11) — disparadas y las que
  sueltan las ratas al morir (rata_muerta, juego.gd:1170-1176) — así
  que el suelo queda limpio por diseño, no es un defecto. El
  `queue_free` es diferido (fin del frame), pero tras `_bucle` el
  estado es "desp" y `_actualizar_contexto` solo corre en "juego":
  ninguna piedra moribunda puede reclamar la ACCIÓN durante el
  despertar.
- Jugador: posición `_spawn()`, rotación (0, PI, 0) mirando al tren,
  `pitch = 0`, `cabeza.rotation.x = 0`, `sentado = true`,
  `activo = false` (792-797).
- **R-F5 verificado en código** (800-802, con comentario que cita
  B1-H4/B1-H5): si el tren estaba parado (muerte durante parada,
  `_iniciar_parada` lo detuvo en juego.gd:1139) se relanza
  `_tren_player.play()`, y `_latido_player.stop()` siempre. Además la
  vía normal también relanza el tren al cerrar la oleada
  (`_fin_parada`, juego.gd:1161-1165).
- Luces restauradas según estado (`_restaurar_luces`, 803) y HUD
  refrescado (804-805).

NO REINICIA — análisis de cada hueco:
- **`jugador._seguir_dir` / `_seguir_entrada` / `_seguir_t` (rodeo
  fijado del deslizamiento asistido, jugador.gd:22-24): DEFECTO MENOR
  REAL.** `_reiniciar_partida` no los toca y no existe ningún método
  de reinicio en el jugador. Si el jugador muere acorralado por ratas
  mientras el asistido tiene un rodeo fijado, al despertar el rodeo
  sigue «vigente»: `_seguir_t` no envejece durante el despertar
  (jugador.gd `_physics_process` sale antes si `not activo`), y en el
  primer frame de juego, si la palanca apunta en una dirección con
  producto punto ≥ 0.3 contra la entrada vieja, el jugador se mueve en
  la dirección fijada antigua hasta que deje de desplazar, pierda la
  pared o pasen los 4 s. **La batería NO lo caza** (en la fase 12 no
  hay entrada de palanca tras la muerte: con `dir ≤ 0.05` el propio
  jugador.gd pone `_seguir_dir = ZERO` en el primer frame activo).
  En juego real es un tirón de rumbo de hasta unos segundos tras
  despertar. *Arreglo propuesto (para el lead, no aplicado):* en
  `_reiniciar_partida`, tras recolocar al jugador, poner
  `jugador._seguir_dir = Vector3.ZERO`, `jugador._seguir_t = 0.0` y
  `jugador.velocity = Vector3.ZERO` (o un `jugador.reiniciar()` que lo
  encapsule).
- `jugador.velocity` no se pone a cero en el reinicio: inocuo —
  `jugador._physics_process` lo fuerza a `Vector3.ZERO` en cada frame
  físico mientras `activo = false`, y el reinicio pone `activo =
  false` antes de cualquier movimiento. Se incluye su limpieza en el
  arreglo propuesto por higiene.
- `_t_apagon_rest` (segundos de apagón restantes) queda con el valor
  viejo: inocuo — solo se lee con `_en_apagon = true`, y al entrar el
  siguiente apagón se fija a 18.0 (juego.gd:1125-1127).
- `_rata_spawn_t` queda viejo: inocuo — `_iniciar_parada` lo pone a
  0.0 al abrir cada oleada (juego.gd:1149).
- `_contexto` no se vacía: inocuo para la batería (en "desp", ACCIÓN
  va a `_terminar_despertar` sin mirar el contexto, y al volver a
  "juego" el primer `_proceso_juego` lo recalcula antes de cualquier
  ACCIÓN útil). Cosmético en juego real: el rótulo de ACCIÓN anterior
  a la muerte puede seguir visible durante el despertar, porque
  `_bucle` pone el HUD en modo "juego". Sin impacto funcional.
- `_ajuste_seguridad` / contadores FPS no se reinician: por diseño
  (red de seguridad de rendimiento, PROYECTO §4), no estado de
  partida.
- `_palo_t` y el balanceo de cabeza del jugador: cosméticos, se
  autocompletan en ≤ 0.28 s / por lerp. Sin impacto.
- Tweens de brillo de botón (`_iluminar_boton`): no se matan, pero se
  autocompletan en 0.58 s devolviendo la emisión a 0.7. Sin impacto.
- `en_pausa` / `_maletin_abierto` / `get_tree().paused` no se fuerzan:
  probado seguro por las guardas — `jugador_danado` ignora daño en
  pausa (juego.gd:1179) y con el maletín abierto el árbol está pausado
  y las ratas congeladas; no existe ruta de muerte con ninguno activo.

---

## 3. GUARDADO: ¿puede un guardado viejo resucitar progreso? — PROVEN que no

- `_guardar()` (juego.gd:613-620) escribe SOLO: `carteles`, `bucles`,
  `calidad`, `narrador`, `sonido`, `fin`. **Jamás** escribe progreso
  de secuencias, puertas, vagón, vida ni inventario → no existe dato
  con el que resucitar avance.
- `_cargar_guardado()` (juego.gd:622-638) se llama UNA sola vez, en
  `_ready` (juego.gd:106), y carga exactamente esos mismos campos
  (con `.get(clave, defecto)` y clamp de carteles a 6).
- JUGAR nunca «continúa» una partida a medias: `ui_jugar()`
  (juego.gd:842-849) siempre pasa por `_reiniciar_partida(false)` —
  partida nueva con el conocimiento (carteles) y los bucles cargados.
  Tras el FINAL igual: volver al menú y JUGAR reinicia todo salvo
  conocimiento/bucles/ajustes; `fin_alcanzado` cargado es solo un
  registro (ninguna lógica de juego lo consulta para saltarse nada).
- Corrección a la premisa de la tarea: `_guardar()` **no** se llama al
  recoger objetos. Los llamadores reales son: lectura de cartel por
  primera vez (1019), apertura de puerta (1108), `_bucle` (1191),
  `_final` (1204), salir en partida (853), y cambios de
  calidad/narrador/sonido (860/873/878). Las recogidas no se persisten
  en absoluto — coherente con que el bucle las reinicia. Sin defecto.
- Orden en `_bucle`: `bucles += 1` → `_guardar()` → reinicio
  (juego.gd:1189-1193): lo guardado ya lleva el bucle nuevo y los
  carteles vigentes. Sin ventana de guardado con vida 0 (la carga ni
  siquiera lee vida).

---

## 4. Hallazgos Gemini fases 11–12: estado de los 6

1. **H1 piedra secuestra la palanca → R-F2: CORREGIDO y verificado**
   (§1.3, juego.gd:1362-1376).
2. **H2 liga en el vagón equivocado → R-F3: CORREGIDO y verificado.**
   El `botin` de `_construir_recogidas` (juego.gd:459-466) pone la
   **pila en el índice 1 (vagón 2)** y la **liga en el índice 2
   (vagón 3)**, horquilla en el índice 3 (vagón 4) — lo que pide la
   batería y PROYECTO §4.
3. **H3 Tween de puerta huérfano → R-F4: CORREGIDO y verificado**
   (§2.2, juego.gd:1100-1102 + 762-763).
4. **H4 tren mudo tras morir en parada → R-F5: CORREGIDO y
   verificado** (§2.2, juego.gd:800-801).
5. **H5 latido eterno en el despertar → R-F5: CORREGIDO y verificado**
   (§2.2, juego.gd:802; refuerzo en `_proceso_juego`: si vida > 30 y
   el latido suena, se detiene, juego.gd:1330-1331).
6. **H6 `_parpadeo_fuerte` restaura luces en apagón → RECHAZADO
   (B1-H6) y el motivo se verifica en el código, con un matiz de
   nombre.** `_parpadeo_fuerte()` (juego.gd:1254-1257) baja las luces
   a 0.2, espera 0.16 s y llama a **`_restaurar_luces()`** — no a un
   valor fijo. `_restaurar_luces()` (juego.gd:806-808) recalcula
   desde el estado vigente en ese frame: `0.0 if _en_apagon else
   1.15`. Si el apagón (o la muerte) llegó durante la espera, al
   despertar la corrutina deja las luces en 0.0: el mecanismo de
   Gemini no puede ocurrir. REGRESION dice que tras el await se llama
   «`_actualizar_apagon(0.0)`»; el código real llama directamente a
   `_restaurar_luces()`, que es la función que produce el mismo
   efecto (y es la que `_actualizar_apagon` invoca al cambiar de
   estado): la conclusión del rechazo es correcta, la cita del nombre
   es imprecisa. Matiz residual sin impacto en la batería: si el botón
   erróneo se toca YA dentro de un apagón, las luces suben a 0.2
   durante esos 0.16 s antes de volver a 0.0 — un destello cosmético,
   no la corrupción de estado que describía Gemini (la fase de apagón
   de la batería no dispara botones erróneos).

Ningún hallazgo de Gemini fases 11–12 queda sin cubrir: H1–H5 están
corregidos en código (R-F2/R-F3/R-F4/R-F5) y H6 está neutralizado por
diseño, verificado.

---

## 5. Defectos y notas (resumen para el lead)

| # | Severidad | Qué | ¿Rompe fase 11/12? |
|---|-----------|-----|--------------------|
| D1 | Menor, juego real | Rodeo fijado del jugador (`_seguir_dir` etc.) no se reinicia en `_reiniciar_partida` → posible rumbo fijado erróneo unos segundos tras despertar si se murió rodeando un obstáculo | No (la batería no da entrada de palanca tras la muerte) |
| N1 | Cosmética | Rótulo de ACCIÓN viejo visible durante el despertar (`_contexto` no se vacía) | No |
| N2 | Cosmética | Destello de 0.2 durante 0.16 s si se falla un botón ya en apagón | No |
| N3 | Inocua | `_t_apagon_rest`, `_rata_spawn_t`, `velocity` no reiniciados — todos neutralizados por sus consumidores (ver §2.2) | No |

## 6. Corridas que pido encolar a través del lead (yo no ejecuto Godot)
1. Batería completa en UNA corrida limpia (sin sondas en paralelo,
   regla 1 de REGRESION) — es la que debe dar AUTOTEST_PASS con las
   fases 11 y 12 en verde.
2. Si se aplica el arreglo D1: repetir SOLO la fase 12 + una sonda
   corta de despertar con palanca empujada tras morir con rodeo
   activo (morir pegado a un banco del vagón 1 empujando en diagonal)
   para verificar que el jugador despierta sin rumbo fijado.
3. Sonda opcional del H6: botón erróneo y apagón forzado dentro de la
   ventana de 0.16 s, comprobando `light_energy == 0.0` tras la
   espera — confirmación empírica de lo probado aquí por lectura.
