# «SOBERANÍA» — notas de producción

## Versión EXTENDIDA de 1 minuto (2026-12-02, orden de Darrin)

Darrin aprobó la muestra de 30 s y ordenó: escenas en el cartón animado
cinematográfico de la casa intercaladas, duración 1 minuto y transiciones
de película. La pieza de 30 s queda como espina intacta (se reutilizaron
los renders chunk1/chunk2, sin re-renderizar sus bloques); cada línea del
reinado se ilustra con su escena animada.

### Estructura final (59,37 s)
| Tramo | Bloque | Transición de entrada |
|---|---|---|
| 0,0–9,1 | S1 gancho + S2 héroe SOBERANÍA (MG) | — |
| 9,1–11,4 | Cinética «ÉL REINA SOBRE LOS CIELOS» (MG) | corte en movimiento (el del héroe) |
| 11,0–18,7 | ANIMADO cielos: trono de oro entre nubes, ángeles, push-in | **destello de luz** (fadewhite 0,45; elemento compartido: la luz del cielo) |
| 18,7–20,3 | Cinética «SOBRE LAS NACIONES» (MG) | corte en movimiento (match en el trono) |
| 20,3–28,0 | ANIMADO naciones: reyes de espaldas ante el trono radiante | corte en movimiento (match en las naciones) |
| 27,7–29,3 | Cinética «SOBRE LAS TORMENTAS» (MG) | **whip lateral** (slideleft 0,40 + whoosh) |
| 29,3–37,0 | ANIMADO tormenta: mar bravo → la luz irrumpe → calma | corte en movimiento (match en la tormenta/lluvia) |
| 36,6–38,8 | Cinética «SOBRE TU VIDA» (MG) — **fondo rehecho en la corrección** | **destello de luz** (fadewhite 0,45; la calma luminosa) |
| 38,8–46,6 | ANIMADO vida: familia orando; la casa bajo cúpula de luz dorada | corte en movimiento (match en la casa/luz) |
| 46,2–52,8 | S4 documento Salmo 103:19 (MG) | **destello de luz** (fadewhite 0,40) + whoosh |
| 52,8–59,4 | S5 cierre con llamado + sello + firma (MG) | la tarjeta llega en whip (diseño original) |

Sin fundidos cruzados por defecto: 4 transiciones de luz/whip con
significado y 5 cortes en movimiento con elemento compartido.

### Narración extendida (119 palabras, voz `avocado_v2:MAI_03`)
Se reutilizaron intactos n1, n2, n4 (versículo) y n5 (llamado). La línea
n3 se re-grabó como sus 4 frases verbatim («Él reina sobre los cielos,» /
«sobre las naciones,» / «sobre las tormentas,» / «y sobre tu vida.») para
respirar con las escenas, y se escribieron 4 líneas nuevas, una por escena:
cielos «Su trono está firme en los cielos, y desde allí lo gobierna todo
con poder.» · naciones «Los reyes pasan, las naciones se levantan y caen…
pero su reino permanece para siempre.» · tormentas «El viento ruge y el
mar se levanta… pero a su palabra todo se aquieta.» · tu vida «Y ese Rey
soberano también reina en tu casa: Él guarda tu vida y tu familia.»
Ritmo ≈2,3–2,5 palabras/s, la densidad de la muestra original (84 %).

### Clips animados (4/4 al primer intento, sin rechazos)
Generados 720×1280, 10 s, 24 fps; ventanas de 7,8 s, escalados a
1080×1920 (lanczos) y convertidos a 30 fps. En `clips/`.

### Incidencias y soluciones
1. **Cadena xfade de 9 etapas truncada a 29,17 s:** un offset flotante
   cayó más allá del fin cuantizado de una etapa y el filtro cerró el
   flujo en silencio (el contenido hasta ahí era correcto). Solución:
   grupos con cortes duros concatenados (5 grupos) y solo las 4
   transiciones de película como xfade, con offsets calculados de las
   duraciones medidas de cada grupo → 59,3667 s verificados.
2. **Deriva de loudnorm de una pasada** (−15,63 en vez de −14,5) y un
   intento de ganancia+alimiter con TP en −0,88: se resolvió con la
   cadena calibrada de la casa (loudnorm lineal con medidas → +1,13 dB →
   +0,55 dB con limitador): máster **−14,74 LUFS / TP −2,00**; en el AAC
   final −14,76 / −1,85.
3. **Filtro de público, ronda 1: Público 2 NO APROBÓ** (5 puntos) y el
   Público 1 aprobó señalando el mismo punto débil. Corrección aplicada:
   el beat «SOBRE TU VIDA» (único punto donde coincidieron ambos) se
   re-renderizó solo, con fondo nuevo de grabado (casa de piedra con
   ventanas encendidas bajo la columna de luz; `assets/img/bg_vida2.png`,
   composición `extend/beatvida/`), conservando tiempos y animación de la
   línea. Los otros 4 puntos se respondieron con evidencia medible
   (empuje de cámara 1,07→1,205; versículo leído a resolución completa;
   arco de la tormenta 30 s vs 35,5 s; G3 del cierre). **Ronda 2: Público
   2 APROBÓ**, retirando las 5 objeciones tras verificar el archivo.

### Puertas G0–G5 (corte extendido corregido)
- **G0 PASS** — 59,37 s (meta ~60), 1080×1920, 30 fps, audio presente,
  −14,76 LUFS, faststart (moov en el byte 36).
- **G1 PASS con observación heredada** — tamaños MG idénticos a la muestra
  aprobada; versículo y llamado bajo la referencia 0,04 H pero legibles en
  la prueba de miniatura (270 px) y a resolución completa (ambos Públicos
  lo leyeron palabra por palabra). Las escenas animadas no llevan texto.
- **G2 PASS** — sin rachas planas en 18 fotogramas muestreados + los de
  transición; hasta el fotograma más luminoso del destello (11,2 s)
  resuelve la imagen entrante.
- **G3 PASS** — cierre llega en movimiento; sostenimiento puro ~1,3 s;
  bloque final 22 % del total (≤25 %).
- **G4 PASS** — un héroe por fotograma en la muestra.
- **G5 PASS** — cero cromo de página; solo sello y firma de la casa.

### Filtro de público (versión extendida)
- **Público 1 (creyente): APROBADO** (ronda 1). La progresión
  cielo→naciones→tormentas→mi casa edifica; su momento más emotivo: la
  familia orando (42 s) y la casa bajo la cúpula (45,5 s); agradece que el
  trono se vea vacío y radiante, sin inventar un rostro para Dios.
  Observaciones menores: gancho largo sobre una silueta, tarjeta «tu vida»
  pálida (corregida) y cierre de ~6,4 s.
- **Público 2 (espectador nuevo): NO APROBADO en ronda 1 → APROBADO en
  ronda 2** tras la corrección del beat «TU VIDA» y las respuestas con
  evidencia (ver incidencias). Su juicio final: «la segunda mitad ya no
  tiene el bache visual que la hundía… me quedo hasta el final».

### Archivos finales extendidos (verificados)
- `~/workspace/your_files/soberania-extendida-9x16.mp4` — 1080×1920,
  59,37 s, 67.329.470 bytes, −14,76 LUFS / TP −1,85, faststart (byte 36).
- `~/workspace/your_files/soberania-extendida-whatsapp.mp4` — 720×1280,
  59,37 s, 12.615.992 bytes, −14,80 LUFS, faststart (byte 36).
- Material de trabajo en `extend/` (segmentos, grupos, máster de audio,
  composición del beat corregido) y fotogramas QA en `frames_ext2/`.

Muestra de motion graphics (30,0 s · 1080×1920 · 30 fps) que aplica las skills
`motion-graphics-calidad` y `motion-graphics-tecnicas` sobre la base grabado.
Sin karaoke, sin cama musical. Cierre con llamado + firma del ministerio.

## Recuperación (2026-12-02)

El coordinador anterior murió sin reportar tras la verificación de fotogramas
de la primera mitad (frames hasta 16,5 s). Diagnóstico al retomar:

- Composiciones s1–s5, arte, voces (n1–n5) y SFX completos y correctos.
- El `check` de la raíz fallaba por múltiples composiciones raíz
  (index/render1/render2) → el diseño ya preveía render por chunks
  (chunk1 = 0–16,8 s, chunk2 = 16,8–30,0 s) con carpetas y enlaces simbólicos.
- Bloqueos del render y soluciones: /tmp tmpfs de 512 MB sin espacio →
  `TMPDIR` en disco principal; HyperFrames rechazaba la caché por permisos
  del home → `HYPERFRAMES_CACHE_DIR=/var/tmp/hf-cache` (privada);
  composiciones enlazadas fuera del proyecto → `--include-outside-files`.
- Corrección aplicada: el versículo del documento decía «y su reino…» con
  minúscula; se corrigió a «Y su reino domina sobre todos.» para coincidir
  letra por letra con RVR1960 (Bible Gateway) y se regeneró con build.py.

## Renders

- chunk1.mp4: 16,800 s · 19,4 MB · render 3 m 45 s (delivery, software GPU).
- chunk2.mp4: 13,200 s · 12,0 MB.
- Unión por concat (mismos parámetros) → 30,02 s; mezcla medida −15,30 LUFS →
  loudnorm a −14,5 + corrección fina de −1,11 dB → **−14,52 LUFS, TP −2,54**.
- Finales en ~/workspace/your_files/: soberania-9x16.mp4 (1080×1920, 30,02 s,
  32,4 MB, faststart verificado: moov en el byte 36) y soberania-whatsapp.mp4
  (720×1280, 30,00 s, 1,78 MB, −14,50 LUFS, faststart verificado).

## Corrección tras el filtro de público (fotograma 1)

Público 2 aprobó con la observación de verificar el fotograma de arranque.
Verificado en el MP4: el fotograma 0 mostraba el gancho recortado por la
máscara («¿QUIÉN MANDA» partido a media altura) — en movimiento se resuelve
en 7 fotogramas, pero como miniatura/primer cuadro se lee como error.
Corrección mínima: la máscara de la línea 1 queda `overflow: visible`, así la
línea nace a mitad de gesto (45 %) completa y legible, sin recorte. Se
re-renderizó solo el chunk 1 y se re-ensambló todo (unión, mezcla, versiones).

## Puertas G0–G5 (filtro previo)

- **G0 PASS** — archivo final decodifica, 900 fotogramas, duración 30,02 s
  (planeada 30,0; +0,02 s de relleno AAC), audio presente, LUFS y faststart medidos.
- **G1 PASS con observación** — héroe SOBERANÍA 186 px = 0,097 H y 0,81 W de
  tarjeta-documento; gancho 0,061 H; líneas cinéticas 0,060–0,073 H. El
  versículo (47 px = 0,024 H) y el llamado (63 px = 0,033 H) quedan bajo la
  referencia 0,04 H de la tabla fuente, pero superan la prueba de miniatura:
  se leen en las hojas de contacto a 270 px de ancho. Observación registrada.
- **G2 PASS** — sin rachas de fotogramas planos; el tramo más vacío es la
  entrada del documento (~0,45 s de fondo con textura, golpe de cámara y
  deriva: hay mundo y movimiento, no fotograma muerto).
- **G3 PASS** — tarjeta final llega en movimiento (whip); asentamiento total
  a los 28,7 s; sostenimiento puro 1,3 s (rango 0,6–1,4); plano final = 22 %
  del video (≤25 %).
- **G4 PASS** — un solo héroe por fotograma en los 17 fotogramas muestreados.
- **G5 PASS** — sin cromo de página: ni etiquetas de esquina, ni contadores,
  ni barras, ni texto mecanografiado. Solo sello y firma de la casa al cierre.

## Filtro de público (corte completo corregido)

- **Público 1 (creyente de la casa): APROBADO** con observaciones menores.
  Mensaje claro y edificante; el aterrizaje personal «SOBRE TU VIDA» es el
  momento más emotivo; versículo legible y exacto; cierre reglamentario
  completo. Su observación del rectángulo vacío al entrar la tarjeta final
  quedó verificada en el MP4: es el whip de llegada de ~0,3 s y a los
  24,15 s ya se lee la primera palabra — paso de animación, no frame muerto.
- **Público 2 (espectador nuevo de redes): APROBADO** con observaciones
  menores. Gancho efectivo desde el fotograma 1; su señalamiento del
  fotograma 0 recortado motivó la corrección aplicada (ver arriba) y el
  fotograma 1 final se lee completo: «¿QUIÉN MANDA». Observaciones no
  bloqueantes que quedan para futuras piezas: el rótulo «ÉL REINA» y la firma
  final son los textos más pequeños; el plano de naciones es el más oscuro.

## Textos para publicar

**Feed / WhatsApp:**
👑 ¿Quién manda en el cielo… y en la tierra?
La Biblia lo resume en una sola palabra: SOBERANÍA.
Él reina sobre los cielos, sobre las naciones, sobre las tormentas… y sobre tu vida.
«Jehová estableció en los cielos su trono, Y su reino domina sobre todos.» — Salmo 103:19
Si quieres más, comparte y sigue esta cuenta para más 🙏
Ministerio Tiempo de Avivamiento

**Historia / Estado:**
👑 SOBERANÍA — Él reina sobre todo, también sobre tu vida. Salmo 103:19 🙏

## Mapa de técnicas (segundo → técnica nueva)

- 0,0 — gancho en pantalla desde el fotograma 1, nace a mitad de gesto (45 %).
- 0,0–4,6 — deriva viva + luz pulsante; parallax 2,4× (fondo 10 px / nubes 24 px).
- 0,30 — entrada por desplazamiento (12 f) + blur 5 px + opacidad ayudante (5 f).
- 0,95 — palabra clave MANDA salta sobre su sílaba tónica (0,4 s).
- 2,07 — golpe de cámara de 1 fotograma + cola softLand (0,5 s).
- 4,15 — salida accelExit solapada con la escena siguiente.
- 7,55 — héroe SOBERANÍA desde sobreescala 3,2× con snapSettle (24 f), blur 14 px que se aclara en 7 f.
- 8,35 — EL ÚNICO RESORTE del video: popOver +5 % al asentarse el héroe.
- 9,1–16,8 — interrupciones de patrón cada 1,6–2,3 s desiguales, golpe de cámara en cada fondo.
- 10,9 / 12,65 / 14,25 / 15,6 — palabras clave (CIELOS, NACIONES, TORMENTAS, TU VIDA) saltan en su sílaba tónica; líneas por máscara en 12 f; salidas accelExit de 4 f.
- 12,9–14,5 — lluvia diagonal viva durante el golpe de la tormenta.
- 16,8 — golpe de cámara de 1 f (razón 0,77) + cola softLand al documento.
- 17,25 — cascada pastilla → tarjeta (desfase 3 f); tarjeta sube softLand + blur.
- 17,95 — versículo-documento completo en dos líneas por máscara (desfase 5 f; sin karaoke).
- 23,65 — tarjeta de cierre llega en movimiento (whip), no por fundido.
- 23,95–26,7 — palabras del llamado guiadas por la voz, huecos ensanchados (8–10 f).
- 28,15 — sello rojo con snapSettle SIN resorte (la disciplina del resorte único) + golpe sonoro.
- 28,3 — firma sube softLand; sostenimiento final diseñado de 1,3 s.
