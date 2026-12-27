# FOBIA — FRENTE 2: auditoría de vagones 2–6 (índices 1–5) en papel/código

**Alcance:** solo lectura de código + dos arreglos dentro de las funciones de
construcción permitidas. NO se ejecutó Godot ni ninguna prueba (las corridas
van serializadas por el líder; la lista de corridas pedidas está al final).
**Fuentes:** PROYECTO.md §4, REGRESION.md (R-F1…R-F7), `scripts/juego.gd`
(construcción y cadena de puertas), `scripts/jugador.gd` (cápsula r=0,3 /
h=1,8, ojos a 1,62 de pie), `scripts/piedra.gd` (esfera r=0,045),
`scripts/autotest.gd` (expectativas de la fase 11, líneas 486–505).
Constantes: PASO=13,2 · LARGO=12,0 · N_VAGONES=6 · z0(v) = v·13,2.

Convención: «vagón N» = índice v = N−1. Las líneas citadas son las del
archivo ANTES de los dos arreglos de este frente (ambos quedan anotados).

---

## Resumen ejecutivo

- La cadena completa (cartel → 5 botones → puerta → siguiente vagón →
  cabina → freno) es **coherente en índices, metas y posiciones** en los
  vagones 2–6. `boton_pos()`, `puerta_abierta()` y los destinos z de la
  fase 11 cuadran con el código.
- **1 defecto CIERTO fuera de mi zona de arreglo** (D-1, en
  `_al_tocar_boton`): disparar a un botón de un vagón YA resuelto lee
  `SECUENCIAS[v][5]` fuera de rango. Necesita arreglo del frente dueño
  de esa función antes de la batería completa (la fase 11 no lo ejercita,
  un jugador humano sí).
- **2 defectos CIERTOS de construcción, ARREGLADOS en este frente**
  (D-2 palanca sin colisión, D-3 recogidas flotantes) — ver §6.
- **1 riesgo geométrico heredado** (R-2): los asientos de vagones 2–6
  conservan la construcción vieja de DOS cuerpos que el vagón 1 tenía
  antes de R-F7. Ninguna sonda la ha condenado fuera del punto del
  vagón 1; no se reconstruye desde el papel — se pide sonda (§7).
- La economía de piedras **no tiene softlock geométrico**: la piedra
  caída es recogible caiga donde caiga y ningún hueco del tren la deja
  salir ni la encierra (detalle en §4).

---

## 1. Puzzle del cartel por vagón — OK en los cinco

Constructor: `_construir_cartel_y_botones` (juego.gd:386). Por vagón se
crea el cartel (plano en pared derecha, x=1,385, z0+1,5) y su nodo
interactuable (1,1 / 1,5 / z0+1,5, tipo `cartel`) — juego.gd:390-396.
Cada botón i∈0..4: `simbolo = i` (el índice ES el símbolo de su placa,
juego.gd:411 y 449-454), Area3D capa 16 / máscara 8 (la piedra es capa 8
y su máscara incluye 16: contacto válido), esfera r=0,24 a y=1,45, con
meta `vagon=v`, `indice=i` (juego.gd:430-445). La piedra valida el golpe
(grupo `piedra`, velocidad ≥2,0) y compara `indice` contra
`SECUENCIAS[v][_progreso[v]]` (juego.gd:1051-1075).

Posiciones verificadas (y=1,45 en todos):

| Vagón (idx) | i=0 | i=1 | i=2 | i=3 | i=4 |
|---|---|---|---|---|---|
| 2–5 (v=1..4) | (−1,36, z0+2,6) | (+1,36, z0+4,5) | (−1,36, z0+6,4) | (+1,36, z0+8,3) | (−1,36, z0+10,2) |
| 6 cabina (v=5) | (−0,8, z0+11,9) | (−0,4, ·) | (0, ·) | (+0,4, ·) | (+0,8, z0+11,9) |

Fórmula del encargo: laterales x=±1,36, z = z0+2,6+i·1,9 (juego.gd:418-421)
✔; cabina: panel en z0+LARGO−0,10 = z0+11,9, x = −0,8+i·0,4
(juego.gd:423-425) ✔. La pared final de la cabina es sólida con cara
interior en z0+11,94: la malla del botón (cilindro h=0,07 en z0+11,9)
queda enrasada sin hundirse ✔.

`boton_pos(v, i)` (juego.gd:1439-1440) devuelve exactamente el `pos`
guardado al construir, y como `simbolo == i`, la llamada del autotest
`boton_pos(v, simbolo)` (autotest.gd:167) apunta al botón correcto ✔.

Secuencias (SECUENCIAS, juego.gd:22-23): las seis son permutaciones de
0..4 sin repeticiones ✔. Órdenes que debe disparar la fase 11:

- Vagón 2 (v=1): [3,1,4,2,0] ESTRELLA·CÍRCULO·CRUZ·CUADRADO·TRIÁNGULO
- Vagón 3 (v=2): [2,4,1,0,3] CUADRADO·CRUZ·CÍRCULO·TRIÁNGULO·ESTRELLA
- Vagón 4 (v=3): [4,3,0,1,2] CRUZ·ESTRELLA·TRIÁNGULO·CÍRCULO·CUADRADO
- Vagón 5 (v=4): [0,2,3,4,1] TRIÁNGULO·CUADRADO·ESTRELLA·CRUZ·CÍRCULO
- Cabina (v=5): [3,4,1,2,0] ESTRELLA·CRUZ·CÍRCULO·CUADRADO·TRIÁNGULO

Coinciden con la copia SECS del autotest (autotest.gd:229-230) ✔.
Línea de vista: los botones van a y=1,45 y el respaldo más alto llega a
1,195 — se dispara por encima de los bancos sin obstrucción ✔. La placa
del símbolo va a y=1,86 sobre cada botón ✔ (en i=0 coincide en z con la
ventana k=0: solape solo visual, la ventana es un plano sin colisión
sobre la pared).

## 2. Cadena de puertas — OK, con la excepción D-1 (§5)

- `_construir_puerta` (juego.gd:359): para v=1..4 crea nodo en
  z0+LARGO con panel 1,3×2,12 y su StaticBody (caja 1,3×2,12×0,1);
  `_puertas[v] = {nodo, abierta:false}` ✔. Para v=5 (cabina) NO crea
  puerta: appenda `{nodo:null, abierta:true}` (juego.gd:360-362) ✔.
- La pared del fondo (juego.gd:233-236) deja el hueco exacto del panel:
  segmentos en x ±(0,65..1,45) y dintel y 2,12..2,60 ✔.
- `_abrir_puerta(v)` (juego.gd:1086): v≥5 → `_freno_listo = true` y
  retorno (la «puerta» de la cabina es el freno) ✔; v<5 → marca
  `abierta`, guarda el Tween en el diccionario (parche R-F4) y desliza
  el nodo a x=1,36 en 1,15 s ✔. Solo se llama cuando `_progreso[v]`
  llega a 5 (juego.gd:1070-1071) ✔.
- `puerta_abierta(v)` (juego.gd:1110): v≥5 devuelve `_freno_listo`;
  v<5, el flag del diccionario ✔. Cuadra con la fase 11:
  `puerta_abierta(v)` para v=1..4 tras resolver, `puerta_abierta(5)`
  tras la cabina (autotest.gd:492-496) ✔.
- Destinos de avance de la fase 11, z=(v+1)·13,2+2,6 (autotest.gd:493):
  caen a 2,6 m dentro del vagón siguiente, en pasillo libre ✔.
- Nota benigna: en `_reiniciar_partida` el bucle de puertas salta el
  nodo nulo de la cabina y su `abierta:true` queda intacto en el
  diccionario; nadie lo lee (`puerta_abierta(5)` va por `_freno_listo`,
  que sí se reinicia). Sin efecto. No tocar.

## 3. Recorrido vagón a vagón — OK; un riesgo heredado (R-2)

Geometría vieja de asientos en vagones 2–6 (juego.gd:256-262), por
banco (zs = z0+2,2 / +5,6 / +9,0): base con cuerpo propio, caja
0,62×0,22×1,6 en x ±(0,77..1,39), tope y=0,22; respaldo con cuerpo
propio, caja 0,14×0,95×1,5 en x ±(1,23..1,37), y 0,245..1,195.

Huecos que el jugador (cápsula Ø 0,6; mínimo exigible 0,66) DEBE pasar:

| Paso | Medida | Veredicto |
|---|---|---|
| Pasillo central entre bases opuestas | 0,77−(−0,77) = **1,54 m** | ✔ |
| Puerta abierta (borde pared −0,65 → borde panel 0,71) | **1,36 m** | ✔ (tras el Tween de 1,15 s; la fase 11 espera 1,5 s) |
| Vestíbulo entre vagones (z0+12 → z0+13,2) | ancho completo 2,78, sin obstáculos | ✔ |
| Frente de la 1ª fila (z0 → z0+1,4) y tras la última (z0+9,8 → pared z0+12) | 1,4 m / 2,2 m | ✔ |
| Suelo continuo | losas de PASO completas, tope y=0, contiguas sin rendija | ✔ |

Huecos que NO son paso y tampoco trampa (inaccesibles a cápsula y a
piedra Ø 0,09): canal respaldo↔pared = 1,39−1,37 = **0,02 m**; rendija
vertical base↔respaldo = 0,245−0,22 = **0,025 m**; bajo el banco = 0
(la base apoya en el suelo). Nada puede colarse ni quedar atrapado ahí.

El panel abierto se desliza DENTRO del segmento de pared derecho
(x 0,71..2,01 contra pared 0,65..1,45): solape de cuerpos estáticos
fuera del paso, sin efecto jugable (solo la malla se ve recortada por
la pared, que es el comportamiento buscado de «puerta corredera»).

**R-2 · Riesgo (no defecto cierto):** cada banco de vagones 2–6 son DOS
StaticBody3D separados (base y respaldo), el mismo patrón de costura
que el vagón 1 tenía antes de la reconstrucción R-F7 — y la cápsula SÍ
puede montar la base de 0,22 (borde menor que su radio 0,3: la
hemisfera inferior rueda sobre el canto), quedando sobre una franja de
0,46 m (x 0,77..1,23) frente al respaldo, una esquina cóncava
base/respaldo/extremos de fila. El deslizamiento asistido de
`jugador.gd` es global (no por vagón) y es la mitigación vigente;
R-F7 dejó escrito que ninguna sonda condenó esta construcción fuera
del punto del vagón 1. **No se reconstruye desde el papel**: se pide la
sonda de la §7-2 para condenar o absolver con medida.

## 4. Botín y economía de piedras — OK (con nota documental)

`_construir_recogidas` (juego.gd:457-485). Tabla construida vs contrato
(PROYECTO §4 según corrección R-F3):

| Vagón (idx) | Construido | Contrato | ✔/✘ |
|---|---|---|---|
| 2 (1) | cartucho (−1,08, z0+2,2) · pila (+1,08, z0+5,6) | cartucho + pila | ✔ |
| 3 (2) | liga (−1,08, z0+5,6) · cartucho (+1,08, z0+9,0) | liga reforzada (+ cartucho extra) | ✔ |
| 4 (3) | horquilla (−1,08, z0+2,2) · cartucho (+1,08, z0+5,6) | horquilla | ✔ |
| 5 (4) | vendaje (−1,08, z0+9,0) · cartucho (+1,08, z0+2,2) | (sin contrato; vendaje útil pre-cabina) | ✔ |
| 6 (5) | cartucho (+1,08, z0+2,2) | (sin contrato) | ✔ |

Cada recogida se registra en `_interactuables` con tipo/item/vagón
(juego.gd:484) y se restaura visible en el bucle ✔.

**Posiciones alcanzables:** todas caen EXACTAMENTE sobre un banco
(x=±1,08 = centro de la base; z = fila 2,2/5,6/9,0). El jugador no
necesita subir: el contexto de ACCIÓN mide distancia ojos→nodo+0,2 con
límite 2,3 m (juego.gd:1347ss). Peor caso, de pie en el borde del
pasillo (x=∓0,47, ojos y=1,62) mirando al objeto (±1,08, 0,63):
distancia ≈ **1,12 m**, inclinación ≈ −57° (dentro del pitch ±77°) ✔.

**Economía:** salida con 5 piedras; **un cartucho por vagón en los
cinco vagones** (+6 piedras al USARlo) = +30 potenciales en la cadena;
ningún vagón de la cadena queda sin reposición ✔. Y la red de fondo:
la piedra disparada se vuelve recogible **caiga donde caiga**
(piedra.gd:41-50, grupo `piedra_suelo`) y su recogida por contexto es
solo por distancia ≤2,3 m, sin cono de mirada cuando no compite con un
interactuable. Destinos posibles de una piedra lanzada a un botón:
suelo del pasillo, **tope de la base del banco** (los botones en
z-relativa 2,6 y 8,3 caen sobre las filas 1,4–3,0 y 8,2–9,8) o tope del
respaldo (1,195) — el peor caso (sobre la base, pegada a la pared)
queda a ≈1,5 m de los ojos desde el pasillo ✔ recogible. **Ninguna
salida del área de juego:** techo, paredes laterales de PASO completo,
pared trasera del vagón 1, pared sólida de cabina, dintel de puerta
(2,12–2,60, sin hueco al techo) y panel cerrado sellan el tren; con la
puerta abierta la piedra solo puede pasar AL SIGUIENTE vagón, que es
área de juego ✔. Sin softlock geométrico.

**Nota documental para ESDRAS (no es defecto de código):** el texto de
PROYECTO.md §4 sigue diciendo «Liga reforzada (vagón 2)» y «pila
escondida (vagón 3)»: es el estado ANTERIOR a R-F3. El código cumple
R-F3 (pila en vagón 2, liga en vagón 3), que es lo que la batería
exige. Conviene corregir el §4 para que el papel no contradiga al
código.

## 5. Defectos

### D-1 · CIERTO · fuera de mi zona de arreglo — disparar a un vagón ya resuelto rompe el índice
- **Dónde:** `scripts/juego.gd:1063`, en `_al_tocar_boton` (función de
  lógica, NO de construcción: este frente no la toca por encargo).
- **Mecanismo:** al completarse una secuencia, `_progreso[v]` queda en
  5 para siempre (solo lo reinicia el bucle). Si otra piedra en vuelo
  (velocidad ≥2,0) entra en CUALQUIER Area3D de botón de ese vagón —
  p. ej. el jugador practica, dispara a las ratas junto a la pared, o
  una piedra rebota a un botón tras abrirse la puerta — la función lee
  `SECUENCIAS[v][_progreso[v]]` = `SECUENCIAS[v][5]`: **índice fuera de
  rango** (error de runtime en el log; la puerta de la batería exige 0
  errores del código del juego) y, al evaluar el `else`, **resetea
  `_progreso[v]` a 0** con aviso «Orden roto» y parpadeo fuerte, aunque
  la puerta ya esté abierta. La puerta no se cierra (el flag `abierta`
  es independiente), pero el estado queda sucio: el objetivo del HUD
  vuelve a pedir la secuencia y en la cabina el progreso visual se
  pierde con `_freno_listo` ya activo.
- **Por qué la fase 11 no lo caza:** resuelve cada vagón una sola vez
  y recoge las piedras antes de avanzar; nunca dispara a un vagón
  completado. Un jugador humano sí lo hará.
- **Arreglo concreto (para el frente dueño de la función):** primera
  línea útil de `_al_tocar_boton`, tras leer `v`:
  `if _progreso[v] >= 5: return` — antes de calcular `esperado`.
  Sonda de regresión pedida en §7-4.

### D-2 · CIERTO · ARREGLADO en este frente — la base de la palanca no tenía colisión
- **Dónde:** `_construir_palanca_freno` (juego.gd:488-518, antes del
  arreglo): la base (0,5×0,9×0,3) y el mango eran solo MeshInstance3D,
  sin StaticBody3D — contra el «Físicas y colisiones en todo» de
  PROYECTO §1. El jugador atravesaba el pedestal del freno (el objeto
  final del juego) y las piedras podían quedar dormidas DENTRO de su
  malla (recogibles por distancia, pero visualmente tragadas).
- **Arreglo aplicado (solo construcción):** StaticBody3D capa 1 con
  BoxShape3D idéntica a la malla (0,5×0,9×0,3, centro y=0,45) como hijo
  de `_palanca_nodo`. Seguridad frente a la fase 11: su caminar final
  para en z=76,1 (la cápsula llega a 76,4) y la cara frontal del
  pedestal queda en z=77,30 — 0,90 m de margen; el contexto del freno
  es por distancia/punto, sin raycast, no se ve afectado. El mango
  (cilindro Ø 0,06 inclinado) queda sin cuerpo a propósito: fino y alto,
  recorte solo cosmético si la cámara lo roza.

### D-3 · MENOR · ARREGLADO en este frente — las recogidas flotaban sobre el cojín
- **Dónde:** `_construir_recogidas` (juego.gd:473, antes del arreglo):
  nodo a y=0,48 → la malla quedaba con la base a 0,40 (cartucho) /
  0,42 (resto) sobre un cojín visual cuyo tope es 0,35: **flotaba
  0,05–0,07 m** en el aire.
- **Arreglo aplicado:** y 0,48 → **0,43**: el cartucho apoya exacto
  (base a 0,35) y el resto queda a 0,02, inapreciable en la penumbra.
  Sin efecto en el contexto (el blanco es nodo+0,2, se mueve igual).
- **Residual cosmético, sin arreglar:** la malla del cartucho
  (ancho 0,34, x hasta ±1,25) roza 0,02 m dentro de la cara del
  respaldo (x desde ±1,23) en los vagones 2, 4 y 6. Invisible en
  juego; se deja constancia por si el Supervisor Visual lo caza en
  captura.

## 6. La cabina (v=5) — OK salvo D-2 (arreglado)

- Cartel y secuencia propios ✔ (§1); al completar, `_abrir_puerta(5)`
  pone `_freno_listo = true` (juego.gd:1087-1094) ✔ y
  `puerta_abierta(5)` lo refleja ✔.
- Palanca en (0, 0, 5·13,2+12−0,55) = **z=77,45** (juego.gd:489-492) ✔,
  registrada como interactuable tipo `palanca` ✔. Coincide con la
  expectativa de la fase 11 (camina a z=76,1 y apunta a (0, 1,0, 77,45),
  autotest.gd:498-501): distancia ojos→palanca ≈1,96 m < 2,3 ✔.
- **Prioridad de contexto R-F2 verificada en la cabina:** en
  `_actualizar_contexto` (juego.gd:1347ss) la piedra del suelo solo
  sustituye a un contexto `cartel` o rellena un contexto vacío; si el
  mejor interactuable es la palanca, la piedra NO la roba ✔. Las
  piedras de la secuencia de la cabina caen junto a la pared final
  (z≈77,85), detrás de la palanca respecto a la entrada: al acercarse
  a tirar del freno están a ~2,2 m de los ojos, dentro del radio de
  piedra, pero la regla anterior las mantiene por debajo de la palanca
  ✔. La fase 11 lo ejercita tal cual (dispara los 5 botones de la
  cabina y acciona la palanca con las piedras caídas alrededor).

## 7. Corridas que pido encolar al líder (NO ejecutadas por este frente)

1. **Batería completa** (escena del autotest, ruta táctil real bajo
   Xvfb, sin sondas en paralelo — regla 1 de REGRESION): foco en la
   fase 11 tras el arreglo D-2 — caminar final a z=76,1, contexto
   «TIRAR DEL FRENO» y FINAL deben seguir en verde con la colisión
   nueva del pedestal.
2. **Sonda de bancos 2–6 (para R-2):** réplica del barrido libre de
   R-F7 (36 puntos) ampliada con puntos SOBRE la base de los bancos
   (x=±0,95, tope y=0,22, fila central de cada vagón 2–6, empujes
   diagonales contra respaldo y extremos de fila), con la configuración
   de juego completa (asistido activo). Criterio: ningún punto clavado
   >0,5 s. Si alguno clava, la corrección es reconstruir los bancos
   2–6 con `_asiento_reconstruido`, como el vagón 1.
3. **Sonda de economía:** en cada vagón 2–6, disparar su secuencia
   dejando caer las piedras donde caigan (sin recoger entre disparos)
   y verificar que TODAS entran en `piedra_suelo` y se recogen desde
   el pasillo con ACCIÓN (casos clave: botones z-relativa 2,6 y 8,3,
   que caen sobre los bancos, y el panel de la cabina, z≈77,85).
4. **Sonda D-1 (solo tras el arreglo del frente dueño):** resolver el
   vagón 2, disparar una piedra extra a cualquier botón del vagón 2 ya
   abierto y verificar: 0 errores en el log, `progreso_secuencia(1)`
   sigue en 5 y `puerta_abierta(1)` sigue true. Repetir en la cabina:
   `puerta_abierta(5)` (freno listo) no debe degradarse.
5. **Chequeo de recogidas:** de pie en el pasillo junto a cada recogida
   de los vagones 2–6, mirándola hacia abajo, el rótulo de ACCIÓN debe
   ofrecer «RECOGER» (distancia calculada ≈1,12 m en el peor caso).

## 8. Veredicto por vagón

| Vagón | Puzzle | Puerta | Recorrido | Botín | Veredicto |
|---|---|---|---|---|---|
| 2 (idx 1) | ✔ | ✔ puerta a vagón 3 | ✔ (riesgo R-2) | ✔ cartucho+pila | **OK** |
| 3 (idx 2) | ✔ | ✔ puerta a vagón 4 | ✔ (riesgo R-2) | ✔ liga+cartucho | **OK** |
| 4 (idx 3) | ✔ | ✔ puerta a vagón 5 | ✔ (riesgo R-2) | ✔ horquilla+cartucho | **OK** |
| 5 (idx 4) | ✔ | ✔ puerta a cabina | ✔ (riesgo R-2) | ✔ vendaje+cartucho | **OK** |
| 6 cabina (idx 5) | ✔ panel | ✔ sin puerta; freno por `_freno_listo` | ✔ | ✔ cartucho | **OK** (D-2 arreglado) |

**Pendiente antes de dar la cadena por cerrada:** el arreglo de D-1
(fuera de la zona de este frente) y las corridas 1–5 de la §7.
