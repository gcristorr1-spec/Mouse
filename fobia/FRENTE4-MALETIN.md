# FOBIA — FRENTE 4: auditoría de maletín/guardado, polish de captura y preparación de empaquetado

Fecha: 2026-12-09 · Alcance: SOLO lectura de código y documentos (sin
ejecutar Godot, sin editar `.gd`). Las correcciones de código quedan
serializadas a través del lead.

Fuentes contrastadas: `PROYECTO.md`, `REGRESION.md`,
`respuesta-gemini-maletin.md` (B2-H1..H7), `respuesta-gemini-captura.md`,
`scripts/maletin.gd`, `scripts/juego.gd`, `scripts/captura.gd`,
`export_presets.cfg`, `project.godot`.

---

## 1. AUDITORÍA MALETÍN / GUARDADO — disposición vs código actual

Resumen: **1 disposición CONTRADICHA por el código (B2-H1 / R-F6)**,
3 disposiciones con el resultado correcto pero el mecanismo citado
inexistente o distinto (B2-H4, B2-H5, B2-H6 parcial), 1 rechazada cuya
razón es parcialmente falsa (B2-H2), 1 correcta en efecto con nombre de
función equivocado (B2-H3) y 1 parcial correcta con alcance menor del
declarado (B2-H7).

### B2-H1 · Selección tras mover — ⚠️ DISPOSICIÓN CONTRADICHA (R-F6 NO está arreglado en el código de hoy)

- REGRESION.md (R-F6) afirma: «`mover_item()` deja el objeto movido AL
  FINAL del array; la selección sigue al objeto (último índice)».
- Código actual: `scripts/juego.gd:687-701` — `mover_item(i, cx, cy)`
  SOLO hace `it["x"] = cx; it["y"] = cy` (líneas 699-700) y devuelve
  `true`. **No quita ni re-añade el ítem: el array no se reordena.**
- `scripts/maletin.gd:183-188` — tras un movimiento con éxito, el
  maletín fuerza `_seleccion = juego.inventario.size() - 1` (línea 187),
  con el comentario «mover_item deja el objeto al final del array».
- **Consecuencia real hoy:** tras ordenar cualquier objeto que NO sea
  ya el último del array, la selección salta al ÚLTIMO objeto (que no
  se movió) y un USAR inmediato consume ESE objeto — el mismo síntoma
  de B2-H1, con el índice cambiado. Solo acierta por casualidad si el
  objeto movido ya era el último (o si el inventario tiene 1 objeto).
- Acción para el lead (una de dos, no ambas): (a) que `mover_item`
  re-añada el ítem al final del array de verdad, o (b) que
  `maletin.gd` NO toque `_seleccion` tras mover (el índice no cambia).
  La opción (b) es la de menor riesgo: `_ocupacion(excluir)` y los
  botones se construyen por índice en `maletin.gd:134-163`.

### B2-H2 · Cartucho y desborde de piedras — rechazo PARCIALMENTE falso

- REGRESION.md lo rechaza: «las piedras son un contador del jugador
  (tope 99), no pilas del maletín; sin espacio no se consume el
  cartucho».
- Código actual:
  - Las piedras SÍ viven en el maletín: una entrada
    `{"tipo":"piedra","cant":N}` de 1×1 (`scripts/juego.gd:640-643`,
    `TAM_ITEM`). `piedras_actuales()` (`juego.gd:703-707`) lee esa
    entrada.
  - **No existe tope 99 ni ningún clamp de cantidad** en todo
    `juego.gd`/`maletin.gd` (búsqueda de `99`/`clamp` sobre `cant`:
    sin resultados). `agregar_item` (`juego.gd:669-676`) y
    `_sumar_piedras` (`juego.gd:720-725`) suman sin límite. La premisa
    de Gemini (tope 10 por celda) tampoco existe: no hay cap alguno.
  - `usar_item` rama cartucho (`juego.gd:731-735`): llama
    `_sumar_piedras(6)` y luego `quitar_item(i)` SIN comprobar
    resultado. Si ya existe entrada de piedras, el +6 siempre entra
    (sin cap, nada se pierde). **Pero si NO existe entrada de piedras
    y la retícula está llena**, `_sumar_piedras` cae a
    `agregar_item("piedra", n)`, que devuelve `false` cuando
    `_hueco()` es `(-1,-1)` (`juego.gd:678-681`); el retorno se ignora
    y el cartucho se consume igual → **pérdida silenciosa real** en ese
    borde (sin piedras en el maletín + retícula llena + USAR cartucho).
- Veredicto: el mecanismo de Gemini (cap 10) no existe; la razón del
  rechazo («tope 99», «sin espacio no se consume») tampoco es cierta.
  Queda un borde estrecho pero real para el lead.

### B2-H3 · Clics fuera de la retícula — efecto correcto, mecanismo citado inexistente

- REGRESION.md: «`mover_item` valida con `cabe_en`». **No existe
  ninguna función `cabe_en`** en el proyecto.
- Lo que sí existe: `mover_item` valida límites él mismo —
  `scripts/juego.gd:692-693`: `cx < 0 or cy < 0 or cx + w > 8 or
  cy + h > 5 → return false`, y ocupación con `_ocupacion(i)`
  (líneas 694-698). `maletin.gd:171-188` calcula `cx/cy` por división
  directa sin clamp propio y delega en esa validación.
- Veredicto: un clic en el borde es efectivamente un no-op (la
  disposición se sostiene en el resultado), pero la cita `cabe_en`
  debe corregirse en REGRESION.md. Nota: `int()` trunca hacia cero, así
  que una posición ligeramente negativa se mapearía a la celda 0 en
  vez de rechazarse; sin corrupción (la ocupación manda).

### B2-H4 · Mejoras multiplicativas — resultado correcto, mecanismo citado inexistente

- REGRESION.md: «`_aplicar_mejora` ASIGNA valores absolutos… y la carga
  reinicia la base antes de aplicar: idempotente».
- Código actual: **no existe `_aplicar_mejora`/`aplicar_mejora`** ni
  persistencia de mejoras. Las mejoras son booleanos `_liga` /
  `_horquilla` (`juego.gd:67-68`), activados en `_recoger`
  (`juego.gd:1030-1035`) y aplicados como ternarios absolutos al
  disparar (`juego.gd` en `ui_honda`: velocidad `27.0 if _liga else
  20.0`, recarga `0.5 if _liga else 0.8`). `_guardar`/`_cargar_guardado`
  ni siquiera guardan las mejoras; `_reiniciar_partida` las pone a
  `false` (`juego.gd:755+`).
- Veredicto: la deriva multiplicativa de Gemini es imposible en este
  diseño (la disposición de fondo se sostiene), pero la descripción
  del mecanismo en REGRESION.md no corresponde a ningún código actual.

### B2-H5 · Guardado con vida 0 — resultado correcto, mecanismo citado inexistente

- REGRESION.md: «la carga clampa la vida a [1,100] y no hay ruta de
  guardado en la muerte».
- Código actual: **la vida no se guarda en absoluto.** `_guardar`
  (`juego.gd:613-620`) serializa solo `carteles`, `bucles`, `calidad`,
  `narrador`, `sonido`, `fin`. `_cargar_guardado` (`juego.gd:622-638`)
  no lee ninguna clave de vida y **no existe clamp [1,100]** en la
  carga. La vida es variable de sesión (100 al reiniciar partida).
- Matiz: SÍ hay una ruta de guardado en la muerte — `_bucle()`
  (`juego.gd:1189-1191`) incrementa `bucles` y llama `_guardar()` antes
  de `_reiniciar_partida()` — pero es inocua porque la vida no forma
  parte del JSON. El softlock de Gemini es imposible por ausencia del
  dato, no por clamp.
- Ídem apagón/parada: `_en_apagon`, `_parada_activa`, batería,
  linterna, posición, progreso de secuencias, puertas e inventario
  **no se serializan**; cualquier `_guardar()` a mitad de apagón o de
  parada escribe solo conocimiento/ajustes. No hay estado corrupto
  posible, pero tampoco hay «continuar partida» real: el guardado es
  de conocimiento y ajustes (ver hallazgo N4).

### B2-H6 · JSON sin claves / versiones — mitad cierta, mitad falsa

- Cierto: `_cargar_guardado` (`juego.gd:622-638`) usa
  `.get(clave, defecto)` en los 6 campos, exige `datos is Dictionary`
  y acota los carteles con `mini(6, c.size())`. Una clave ausente no
  revienta la carga; un JSON inválido devuelve `null` y se ignora.
- **Falso: la afirmación «rechaza versiones distintas».** El guardado
  **no tiene campo `version`** (`juego.gd:613-620`) y la carga no
  comprueba ninguna versión. No hay migración ni puerta de versión:
  un cambio de esquema futuro entraría en silencio con los defectos
  de `.get`.
- Borde menor: si `carteles` llegara con un tipo que no sea Array, la
  asignación a la variable tipada `var c: Array` podría dar error de
  ejecución; no verificado en runtime (fuera del alcance de lectura).

### B2-H7 · Salir sin guardar — parcial correcto, alcance menor del declarado

- Correcto: `ui_salir` (`juego.gd:851-854`) llama `_guardar()` si
  `estado == "juego"` antes de `get_tree().quit()`. Los autoguardados
  existen en puertas (`_abrir_puerta`, `juego.gd:1108`), carteles
  (`_leer_cartel`, `juego.gd:1019`), bucle (`juego.gd:1191`), final
  (`juego.gd:1204`), calidad y ajustes de narrador/sonido.
- Límites no declarados en REGRESION.md:
  1. Lo que `ui_salir` guarda es solo el subconjunto de B2-H5:
     inventario, mejoras, batería, vida y vagón alcanzado **no se
     guardan por ninguna ruta** — «no perder lo andado» es parcial.
  2. `ui_volver_menu` (`juego.gd:895-900`) **no llama `_guardar()`**:
     volver al menú desde pausa deja el progreso al último
     autoguardado.
  3. **No hay `_notification` / `NOTIFICATION_WM_CLOSE_REQUEST`** en
     ningún script (búsqueda en `scripts/`: sin resultados). Cerrar
     por el SO (o matar la app en Android) sigue perdiendo lo jugado
     desde el último autoguardado — el gancho que Gemini pedía sigue
     sin existir; lo cubierto es solo el botón SALIR.

### Hallazgos NUEVOS del Frente 4

- **N1 · `_seleccion` obsoleta tras USAR (prima de B2-H1).**
  `maletin.gd:91-94`: el botón USAR llama `juego.usar_item(_seleccion)`;
  `usar_item` consume con `quitar_item(i)` y llama
  `maletin.refrescar()` (`juego.gd:751-752`), pero **nadie reinicia
  `_seleccion`**. Si el objeto consumido era el último, `_seleccion`
  queda == `inventario.size()`: `refrescar` no lo resalta (sin crash)
  pero deja USAR habilitado (`_btn_usar.disabled = _seleccion < 0`,
  `maletin.gd:163`) apuntando fuera del array — pulsar de nuevo es un
  no-op seguro por la guarda de `usar_item` (`juego.gd:727-729`). Si
  el consumido NO era el último, `_seleccion` pasa a apuntar al objeto
  que se desplazó a ese índice: un segundo USAR consume OTRO objeto
  sin que el jugador lo haya elegido.
- **N2 · USAR pila a batería llena la desperdicia.** Rama `pila` de
  `usar_item` (`juego.gd:743-746`): `bateria = minf(45.0, bateria +
  40.0)` y `quitar_item(i)` sin comprobar si la batería ya está a
  45.0. La rama `vendaje` SÍ protege el caso lleno («Ya estás entero»,
  retorno sin consumir, `juego.gd:737-740`); la pila no tiene la
  guarda equivalente.
- **N3 · USAR con el maletín lleno — comportamiento por tipo.**
  Cartucho: ver B2-H2 (único caso con pérdida posible). Vendaje/pila
  no necesitan hueco (se consumen en el sitio). Piedra/liga/horquilla
  en USAR son solo avisos (`juego.gd:747-750`), sin consumo: seguros.
- **N4 · PROYECTO.md promete «vagón alcanzado» en el guardado; el
  código no lo guarda.** PROYECTO.md §4: «Guardado: vagón alcanzado,
  conocimiento, bucles, calidad y ajustes». `_guardar`
  (`juego.gd:613-620`) no incluye ninguna clave de vagón/posición.
  Al reabrir, la partida siempre renace con `_reiniciar_partida` en
  el asiento del vagón 1 (el conocimiento persiste, que es el diseño
  del bucle) — pero el documento y el código no dicen lo mismo; debe
  corregirse uno de los dos (decisión del lead/Esdras).
- **N5 · Código muerto en `agregar_item`.** `juego.gd:669-671`:
  `if tipo == "piedra" or tipo == "cartucho": pass` — rama vacía sin
  efecto. Inofensiva; candidata a limpieza cuando el lead toque la
  función por B2-H2.
- **N6 · Apilado asimétrico.** Solo `piedra` fusiona cantidades en su
  entrada existente (`juego.gd:672-676`). `cartucho`, `vendaje`,
  `liga`, `horquilla` (2×1) y `pila` (1×1) ocupan siempre un hueco
  nuevo vía `_hueco()` aunque ya exista otra entrada del mismo tipo
  con `cant` 1. Con retícula 8×5 = 40 celdas y tamaños 1×1/2×1
  (todos h=1, `TAM_ITEM` en `juego.gd:640-643`), el llenado realista
  es holgado; el borde de B2-H2 exige además no tener piedras.
- **N7 · Ocupación y `_hueco` — sanos.** `_ocupacion(excluir)`
  (`juego.gd:645-654`) reconstruye la retícula desde x/y/w/h;
  `_hueco` (`juego.gd:656-667`) barre y-major y devuelve `(-1,-1)` sin
  hueco; `mover_item` excluye al propio ítem al validar, así que
  moverse sobre sus propias celdas es legal. Sin hallazgos aquí.

---

## 2. POLISH DE CAPTURA — checklist para la corrida del lead

Fuente: `respuesta-gemini-captura.md` vs `scripts/captura.gd` actual.
Sin ediciones de código; el lead decide y ejecuta.

| # | Propuesta Gemini | Estado en `captura.gd` | Nota para la corrida |
|---|---|---|---|
| C1 | Encuadre del despertar con `_mirar_a` antes de la foto | ✅ HECHO | `captura.gd:51` — `_mirar_a(jug, Vector3(0.3, 1.6, 9.0))` antes de `fobia-cap-despertar.png`; comentario cita «Gemini B3». Es lo único que REGRESION.md aceptó de B3. |
| C2 | Timers inmunes a la pausa: `create_timer(s, true, false, true)` | ⏳ PENDIENTE (forma explícita) | `captura.gd:13-14` usa `create_timer(s)` a secas; se apoya en el defecto de Godot, no en la forma de 4 argumentos pedida. Relevante en la foto 6: el maletín pone `get_tree().paused = true` (`juego.gd:911-920`) y `_espera(0.6)` precede a la foto (`captura.gd:91-92`). Verificar en la corrida que la foto del maletín no se congela. |
| C3 | Foto de ratas con luz (linterna encendida o luz tenue) | 🔶 RESUELTO POR OTRA VÍA (diseño) | La linterna NO se deja encendida: tras la foto de apagón se apaga (`captura.gd:74`), se fuerza el fin del apagón (`_t_apagon_rest = 0.1`, línea 75) y las ratas se fotografían con las LUCES DEL VAGÓN encendidas (`captura.gd:78-85`). Coincide con el rechazo B3 de REGRESION.md («la foto de ratas es con luces encendidas, no en penumbra»). El lead solo debe verificar visualmente que los ojos rojos se leen en la captura. |
| C4 | Ocultar la retícula antes de la foto del maletín | ⏳ PENDIENTE / probablemente N/A | `captura.gd:89-93` no oculta nada antes de `fobia-cap-maletin.png`. En el código NO existe nodo de retícula/mira central: `scripts/hud.gd` no define ninguna variable `reticula` (solo viñeta, botones, etiquetas y zona de mirada). Si en la corrida la captura sale limpia, cerrar como N/A; si se ve algún elemento central del HUD, el lead decide el ocultado. |
| C5 | Tras los `while` con límite, forzar la condición (apagón/ratas) | ⏳ PENDIENTE | `captura.gd:65-68` (apagón, capturas) y `captura.gd:128-131` (demo): si el `while` agota los 4 s sin apagón, el flujo sigue y la «foto de apagón» saldría con luz. Ídem bucle de ratas de la demo (`captura.gd:139-142`, 5 s, sin forzado posterior). El lead puede vigilar los `print` y repetir la toma si una foto sale «con luz». |
| C6 | Demo: giro a vagón 2 interpolado (Tween 0,6 s) en vez de teletransporte | ⏳ PENDIENTE | `captura.gd:166` sigue siendo `jug.rotation.y = PI` instantáneo. |
| C7 | Demo: encender la linterna al llegar las ratas | ⏳ PENDIENTE | En la demo la linterna se apaga tras el apagón (`captura.gd:134`) y el combate a palos (líneas 138-156) es sin linterna. |
| C8 | Demo: pacing cinematográfico ~60 s (pausas, pitch suave, silencio previo a ratas, cierre con logo) | ⏳ PENDIENTE | La demo conserva su estructura y tiempos actuales (`captura.gd:99-173`); ninguna de las pausas/ajustes de arco de Gemini está aplicada. REGRESION.md no aceptó estos puntos: quedan a criterio del lead si la demo se regraba. |

---

## 3. PREPARACIÓN DE EMPAQUETADO — `export_presets.cfg`

Verificado por lectura (NO se exportó nada):

| Comprobación | Resultado |
|---|---|
| Preset Android presente y `runnable=true` | ✅ `export_presets.cfg` preset.0, `platform="Android"` |
| Paquete `org.ministerio.fobia` | ✅ `package/unique_name="org.ministerio.fobia"` |
| Versión code 1 / name «0.1» | ✅ `version/code=1`, `version/name="0.1"` |
| Solo arm64 | ✅ `architectures/arm64-v8a=true`; `armeabi-v7a`, `x86`, `x86_64` en `false` |
| Ruta de salida | `export_path="../../your_files/fobia.apk"` (relativa al proyecto → `~/workspace/your_files/fobia.apk`) |
| `icono.png` existe | ✅ `icono.png` en la raíz del proyecto, PNG 192×192 RGB |
| `project.godot` apunta al icono | ✅ `config/icon="res://icono.png"` (project.godot:14) y escena principal `res://escenas/juego.tscn` |
| Icono del preset Android | ✅ `launcher_icons/main_192x192="res://icono.png"` |
| Iconos adaptativos | ⚠️ `adaptive_foreground_432x432`, `adaptive_background_432x432` y `adaptive_monochrome_432x432` están vacíos — el launcher usará el icono clásico; sin bloqueo, a criterio del lead. |

### Cobertura del `exclude_filter` contra el arnés presente en disco

`exclude_filter` actual:
`escenas/autotest.tscn, scripts/autotest.gd, escenas/captura.tscn, scripts/captura.gd, escenas/sonda.tscn, scripts/sonda.gd, escenas/diag11.tscn, scripts/diag11.gd, escenas/diagglm.tscn, scripts/diag_glm.gd, escenas/diagwalk.tscn, scripts/diag_walk.gd, escenas/intro.tscn, scripts/captura_intro.gd, escenas/diagshot.tscn, scripts/diag_shot.gd`

| Archivo de arnés en disco | ¿Excluido? |
|---|---|
| `escenas/autotest.tscn` + `scripts/autotest.gd` | ✅ |
| `escenas/captura.tscn` + `scripts/captura.gd` | ✅ |
| `escenas/sonda.tscn` + `scripts/sonda.gd` | ✅ |
| `escenas/diag11.tscn` + `scripts/diag11.gd` | ✅ |
| `escenas/diagglm.tscn` + `scripts/diag_glm.gd` | ✅ (ojo: la escena es `diagglm` y el script `diag_glm.gd`; el filtro usa ambos nombres correctos) |
| `escenas/diagwalk.tscn` + `scripts/diag_walk.gd` | ✅ |
| `escenas/diagshot.tscn` + `scripts/diag_shot.gd` | ✅ |
| `escenas/intro.tscn` + `scripts/captura_intro.gd` | ✅ |

**Ninguna escena ni script de arnés presente en `escenas/` o
`scripts/` queda fuera del filtro.**

Observaciones menores para el lead (sin verificación posible sin
exportar, que este frente no hace):

- Los `.gd.uid` de arnés (`scripts/autotest.gd.uid`,
  `scripts/captura.gd.uid`) no figuran en el `exclude_filter` (los
  demás scripts de arnés no tienen `.uid` en disco). Son archivos de
  texto mínimos; conviene que el lead confirme tras la primera
  exportación que no viaja ningún resto del arnés en el PCK.
- En la raíz del proyecto hay archivos de trabajo no-recurso
  (`regresion.sh`, `paint_fobia.py`, `sintesis_fobia.py`,
  `consulta-*.md`, `respuesta-*.md`, este propio informe): no están en
  el `exclude_filter`. Godot normalmente solo empaqueta recursos
  importados/conocidos en el PCK, pero la confirmación definitiva es
  inspeccionar el APK/PCK tras exportar — queda como paso del lead.

---

## 4. Qué necesita el lead (resumen accionable)

1. **B2-H1 / R-F6: la corrección registrada no coincide con el
   código** — decidir (a) re-añadir en `mover_item` o (b) no tocar
   `_seleccion` en `maletin.gd`; y corregir la redacción de R-F6.
2. Corregir en REGRESION.md las razones de B2-H3 (`cabe_en` no
   existe), B2-H4 (no hay `_aplicar_mejora`), B2-H5 (no hay clamp; la
   vida no se guarda) y B2-H6 (no hay campo ni rechazo de versión);
   matizar B2-H2 (sin tope 99; pérdida posible solo sin entrada de
   piedras y retícula llena).
3. Nuevos bordes a criterio del lead: N1 (selección obsoleta tras
   USAR), N2 (pila desperdiciada a batería llena), N4 (PROYECTO.md
   promete vagón alcanzado que el guardado no incluye).
4. Captura: checklist de la §2 — C1 hecho; C3 resuelto por diseño;
   C2/C4/C5 a verificar en la corrida; C6–C8 solo si se regraba la
   demo con el pacing de Gemini.
5. Empaquetado: preset listo en lo verificado; tras exportar,
   inspeccionar el PCK por restos de arnés (`.gd.uid`, archivos de
   trabajo de la raíz).
