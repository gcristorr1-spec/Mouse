# Video «Presentación de Abel» — notas de producción

Encargo libre de Darrin (2026-12-02): video propio de Abel para que Darrin lo publique.
NO publicado por el equipo: la publicación es de Darrin.

## Concepto visual (3 líneas)
Base grabado bíblico (5 clips generados: amanecer sobre el valle, gran salón-taller del Edificio,
escriba con pluma, mano con teléfono luminoso, peregrino hacia el amanecer) con trama diagonal,
duotono sepia-dorado, viñeta y pulso de luz; encima, tipografía cinética del estándar de la casa.
Abel aparece EN PANTALLA como presentador con su rostro fiel (autorizado por Darrin): tarjeta
enmarcada en la apertura, ventana con sus loops «trabajando»/«creando» en el Edificio, y medallón
circular en la tarjeta de cierre — el personaje nunca se altera; el tratamiento va en el marco.

## Datos verificados del archivo final
- `~/workspace/your_files/presentacion-abel-9x16.mp4` — 66,600 s · 720×1280 · 30 fps ·
  44.047.433 bytes (42,0 MiB) · **−14,85 LUFS / TP −1,37** · +faststart VERIFICADO (moov antes de mdat) ·
  decodificación completa sin errores (1998 fotogramas). (Cifras de la v2, tras la ronda de corrección.)
- `~/workspace/your_files/presentacion-abel-whatsapp.mp4` — 66,600 s · 720×1280 · 30 fps ·
  11.986.190 bytes (11,4 MiB) · −15,09 LUFS / TP −1,45 · +faststart verificado.
- Narración: narracion-rafael.mp3 (Rafael, ElevenLabs, 63,32 s) SIN regenerar ni reemplazar;
  normalizada en dos pasadas loudnorm dinámicas (la lineal era imposible: TP de entrada −5,00
  con ganancia necesaria +10,95 dB) a −14,99 LUFS; mezcla final con 3 golpes de sonido colocados
  a mano (whoosh 0,5 s y 47,9 s; impact en la tarjeta 63,35 s), sin cama musical.
- Duración total = narración 63,32 s + tarjeta de cierre 3,28 s = 66,60 s.

## Estructura por escenas (sincronía medida con whisper, palabra por palabra)
- S1 0,00–7,90 «Hola, soy Abel» — medallón-tarjeta de Abel + héroe SOY ABEL (aterriza 0,85 s).
- S2 7,90–25,30 Edificio del Equipo — ventana de Abel (trabajando → creando a los 18,8 s),
  chips de roles en cascada al ritmo de la narración (Guionistas 15,24 · Diseñadores 16,24 ·
  Animadores 17,26 · Voces 18,30 · Editores 19,06 · Públicos 20,36).
- S3 25,30–41,50 «¿Qué hago?» — escriba; lista de proceso que entra con cada frase.
- S4 41,50–55,10 «¿Cómo se me usa?» — teléfono luminoso; héroe SE PONE EN MARCHA (47,95 s).
- S5 55,10–63,32 peregrino al amanecer; SOY ABEL regresa (58,05 s, eco de la apertura).
- S6 63,32–66,60 tarjeta de cierre: medallón circular de Abel, ABEL, cargo, ministerio y llamado.

## Decisiones del coordinador (libertad creativa de Darrin)
- Llamado de la casa INCLUIDO en la tarjeta («Si quieres más, comparte y sigue esta cuenta
  para más»): es la publicación de presentación del canal y el llamado sirve al ministerio.
- Un solo resorte visible en todo el video (el nombre ABEL de la tarjeta, popOver 1,08);
  el resto entra con snapSettle/softLand y sale acelerando, según motion-graphics-calidad.
- Sin karaoke: solo frases clave como subtítulo de línea, sincronizadas por palabra.
- Clips generados: 5 de 6 autorizados (C1–C5), cero rechazos; el sexto quedó de reserva.

## Puertas G0–G5 (autochequeo medido)
- G0 PASS: decodifica completo, 1998 fotogramas, duración = plan, audio presente sin cola muda,
  LUFS/faststart medidos del archivo final.
- G1 PASS: textos héroe ≥ 0,07 H (SOY ABEL 120 px = 0,094 H); Abel llena ≥0,55 W en su tarjeta.
- G2 PASS: ningún fotograma vacío; cada escena trae clip en movimiento + pulso de luz.
- G3 PASS con nota de la casa: la tarjeta llega en movimiento (última entrada 64,75 s) y se
  sostiene ~1,5 s de lectura del llamado antes del corte final — tiempo de lectura, no relleno.
- G4 PASS: un héroe por fotograma (Abel o la frase héroe, nunca dos paneles rivales).
- G5 PASS: sin cromo de página: ni etiquetas, ni contadores, ni barras, ni titulares mecanografiados.

## Veredictos de los filtros (sobre la v1) y ronda de corrección
- **Público 1 (creyente): APROBADO.** «Se entiende clarito desde el primer momento: Abel no es
  una persona, es la inteligencia artificial que coordina los equipos creativos del Ministerio.»
  «El que más me llegó fue el cierre… "Estoy aquí para servir a la obra de Dios, junto a ti". Ahí
  ya no suena a tecnología fría, suena a servicio.» «Lo compartiría sin vergüenza en mi grupo de
  WhatsApp y lo mostraría en la iglesia.»
- **Público 2 (espectador nuevo): CORREGIR.** Señaló: primer fotograma con Abel «fantasma» en su
  fundido de entrada; la tarjeta blanca le «choca» sobre el grabado; la escena del escriba le
  pareció repetitiva; lenguaje interno («Edificio del Equipo», «Darrin») sin contexto para un
  recién llegado; y creyó ver cortado el nombre del ministerio en la tarjeta.
- **Supervisor Visual: CORREGIR** — 1 bloqueante + 1 necesaria + 4 menores. Frase suya: «El video
  está casi listo: Abel se ve fiel y el estilo grabado aguanta las seis escenas, pero no lo entrego
  con el cargo de Abel escrito de dos maneras distintas en el mismo minuto.»

### Correcciones APLICADAS (v2, verificadas en fotograma)
1. **BLOQUEANTE:** la apertura decía «Coordinadora de los equipos creativos» y el cierre
   «Coordinador» → unificado a **«Coordinador»** en todo el video.
2. **NECESARIA:** «MINISTERIO TIEMPO DE AVIVAMIENTO» iba de borde a borde (no cortado, pero sin
   zona segura) → reducido (28 px, tracking 2) con margen real a ambos lados.
3. Apertura: el medallón de Abel ahora entra a los 0,05 s y está pleno a los 0,5 s (antes se veía
   «fantasma» a los 0,5 s); «SOY ABEL» aterriza a los 0,55 s.
4. Menores del Supervisor: píldoras de roles y línea de los públicos un punto más grandes;
   «Narrado con la voz que él eligió para mí» bajada y con velo superior más fuerte; el blanco
   puro de las tarjetas de Abel atenuado a crema cálido SOLO en el telón de estudio (el personaje
   no se recolorea); fondo de la tarjeta de cierre más oscuro para que respire limpia.

### Lo que NO se corrigió, y por qué (límites honestos)
- Las objeciones de fondo del Público 2 (gancho con pregunta, acortar a 40–45 s, explicar quién
  es Darrin, quitar el lenguaje interno) son de GUION, y el guion fue aprobado por Darrin con la
  narración de Rafael ya grabada y pagada: cambiarlo exigiría regenerar la voz, fuera del encargo.
  Quedan registradas como su veredicto disidente para que Darrin decida si algún día quiere una
  versión «para feed frío» con otro guion.
- La tarjeta blanca de Abel es el tratamiento que el propio encargo fijó (rostro fiel, sin alterar
  al personaje, integrado por el marco): quitar el fondo blanco exigiría recortar el peluche y
  dañar su borde de pelo. Se atenuó a crema, no se eliminó.
- Con las correcciones 1 y 2 el Supervisor dejó dicho: «Corrigiendo el cargo y el margen del
  cierre, este video queda aprobado por el Supervisor Visual». La v2 cumple ambas y sus menores.

## Incidencias honestas de producción
- El primer intento de fondos con `loop`+`trim=end_frame` produjo un archivo de 358 s
  (el trim no limitó tras el loop infinito) y un render con zoompan a 1440×2560 resultó
  demasiado lento en esta VM; se reconstruyó con ping-pong en archivo intermedio + `-t`
  duro y push-in en el compositor. Verificado por conteo de fotogramas (240/540/510/420/270/120).
- La versión WhatsApp necesitó limitador (−2,2 dB) porque el AAC subía el pico real a −0,06;
  quedó en TP −1,45 con −15,09 LUFS (copia de mensajería; la máster va a −14,84/−1,37).
