# Registro de producción — «EL NIÑO QUE NO VEÍA»

## Directiva de voz (2026-12-02)

Por orden posterior de Darrin, la narración final será **Rafael (ElevenLabs)**. El texto cerrado está en `NARRACION-FINAL.md`. La coordinación principal generará la toma por la ruta web y depositará `narracion-rafael.mp3` en este proyecto; el ensamble final se sincronizará a su duración real.

Antes de recibir esta directiva se habían generado unas pruebas con la voz habitual de la casa; quedaron apartadas en `audio/descartada-voz-casa/` y **no forman parte del corte final**. El avance visual se ensambla sin voz.

## Generación de clips (2026-12-02) — 6/6 al primer intento, CERO rechazos

Todos 10,0 s · 720×1280 · 24 fps, en `clips/`:
- C1 escuela · C2 orfanato · C3 mendicidad · C4 el cruce · C5 la mano · C6 los ojos se abren (color).

### Auditoría de Movimiento y Expresión + corrección POV en post

El generador encuadró varias escenas en sobre-hombro/perfil en vez de POV puro (desviación detectada fotograma a fotograma, hojas en `build/frames/dense/`). Como el cupo de esta fase es 6/6, la corrección se hizo en MONTAJE, sin regenerar:
- **Recortes POV por segmento** que excluyen el rostro/perfil del niño y dejan como sujeto sus propias manos, la lata, la acera, las siluetas y la mano del Sanador (detalle en `build/ensamblar_sin_voz.sh`).
- **Caídas simuladas en post** (rotación breve con recuperación) en S1 (~20 s) y S3 (~12 s), porque los clips no traían la caída literal; el latido «cae y se levanta» queda visualmente cumplido sin violencia.
- El **negativo monocromo** (inversión + desenfoque + viñeta) unifica además la deriva de vestuario entre clips (verde/azul/rojo pasan a la misma sombra), igual que el grado unificó cortes anteriores de la casa.
- C6 cumple el diseño: abre en manos (POV) y florece a color; el epílogo en tercera persona muestra al niño siguiendo al Sanador. Deriva menor declarada: en C6 el niño se ve algo menor (~6 años) que en los planos de origen (~9) y el Sanador se muestra de perfil en el epílogo (reverente, sin plano barato de revelación).

### Ensamble sin voz (avance)

Segmentos S1–S8 en `build/segmentos/`, unidos en `build/video_sin_audio.mp4`: historia POV en negativo (S1–S5), transición a color (S6), tarjeta Marcos 10:52 + línea de esperanza EN BORRADOR (S7) y créditos rodantes (S8). Tiempos provisionales de la lectura de prueba; al llegar `narracion-rafael.mp3` se re-sincronizan segmentos, subtítulos (`build/subs_provisional.ass`) y mezcla (−14/−15 LUFS) y se producen los dos entregables finales en `~/workspace/your_files/`.

### Avance sin voz — verificado

- `build/video_sin_audio.mp4`: **129,458 s** · 720×1280 · 24 fps · H.264 · 29.778.138 bytes · sin pista de audio (por diseño de esta etapa).
- Mapa provisional: S1 escuela 0–27,48 · S2 orfanato 27,48–47,00 · S3 mendicidad 47,00–67,38 · S4 cruce 67,38–81,64 · S5 la mano 81,64–94,34 · S6 color 94,34–109,48 · S7 tarjeta 109,48–117,48 · S8 créditos 117,48–129,48.
- Verificación visual del avance (hojas `build/frames/final/contact-final.jpg` y `contact-extra.jpg`): el mundo ciego lee como ordenó Darrin — siluetas blancas borrosas sobre oscuridad, POV en manos/lata/acera —; el fotograma de ~83 s (la mano del Sanador descendiendo a la mano pequeña sobre el paso de cebra, en negativo) es el plano firma; a los ~96 s las manos florecen a color y el epílogo (100–109 s) muestra al niño siguiendo al Sanador. Tarjeta con Marcos 10:52 exacto y créditos completos con el llamado de la casa.
- **Pendiente para el corte final (coordinación principal):** depositar `narracion-rafael.mp3`, medir su duración real por párrafos, re-sincronizar segmentos y subtítulos, mezclar a −14/−15 LUFS, aplicar +faststart verificado y producir `~/workspace/your_files/el-nino-ciego-9x16.mp4` y `el-nino-ciego-whatsapp.mp4`.

## Filtros sobre el avance mudo v1 (129,458 s) — veredictos

- **Público 1 (creyente): APROBADO.** «La Mano me apretó el pecho… ese niño es un héroe digno, no una víctima para dar pena. Lo compartiría sin dudarlo». Observaciones menores: la escuela es el tramo más pesado en silencio; un rostro adulto algo definido en el orfanato (~0:40); pide confirmar con la voz que la frase de sanación caiga sobre el resplandor de las manos.
- **Público 2 (espectador nuevo): CORREGIR.** El negativo «se lee roto» en los primeros 3 s sin texto-gancho; valles en orfanato (0:27–0:47) y mendicidad (0:55–1:07); cierre largo para feed. Confirma que la mano (1:22–1:34) y el color «pagan la espera». Pidió: texto-gancho en el fotograma 1, podar el medio 15–20 s, uniformar el desenfoque, acortar el cierre.
- **Supervisor Visual: CORREGIR** con 4 correcciones, todas de post: (1) rostro definido de la niña que señala en S1 ~6–13 s (violación de la ley «sin rostros definidos»); (2) suelo muerto 6–7 s tras las caídas de S1 y S3 — recortar 2–3 s en cada una; (3) resto sobre-hombro quemado al cierre de S2 (~44–47 s) — disolver en niebla; (4) la línea de esperanza de la tarjeta sigue en BORRADOR: la aprueba Darrin o la tarjeta final va solo con el versículo. Verificó además: cero color antes de la sanación, transición mano→cielo→rostros en el orden mandado, Marcos 10:52 exacto palabra por palabra en la tarjeta, dignidad intacta en todo el metraje.

## Ronda de corrección — avance v2 (122,458 s)

Aplicadas en post, sin regenerar clips (cupo 6/6 intacto):
1. **S1 5,5–13,5 s:** desenfoque fuerte localizado (sigma 22 con ventana temporal) — la niña que señala queda como silueta borrosa sin rostro ni ojo definido (verificado en fotograma `build/frames/v2/f_9b.jpg`).
2. **Caídas:** recortados 2,5 s de suelo en S1 (23,5→26) y 2,5 s en S3 (15,5→18) — el latido cae-se-levanta queda más breve.
3. **S2 16–19,6 s (local):** desenfoque sigma 12 — el resto sobre-hombro se disuelve en la niebla del negativo.
4. **Texto-gancho** (Público 2): «Nació ciego. Así era su mundo.» sobre los primeros 3,5 s, para que el dispositivo se entienda incluso en silencio.
5. **Créditos:** rodaje ajustado a 10 s (ritmo de «La joven del puente»). La poda mayor del medio que pidió Público 2 (15–20 s) se difiere a la re-sincronización con Rafael: los tiempos finales los manda la duración real de su narración, y allí se aplican las proporciones corregidas.
- **Pendiente que no decide producción:** la línea de esperanza (corrección n.º 4 del Supervisor) — la aprueba Darrin o se retira de la tarjeta en el corte final.
- Mapa v2: S1 0–25,00 · S2 25,00–44,50 · S3 44,50–62,38 · S4 62,38–76,64 · S5 76,64–89,34 · S6 color 89,34–104,48 · S7 tarjeta 104,48–112,48 · S8 créditos 112,48–122,46. Archivo: `build/video_sin_audio_v2.mp4` (122,458 s · 720×1280 · 24 fps · sin audio por diseño).

## Línea de esperanza — APROBADA POR DARRIN (2026-12-02, 19:11)

Darrin aprobó la línea **tal cual**: «Si el mundo te ha hecho sentir invisible: Dios sí te ve. Él puede abrir tus ojos y darte una vida nueva». Va en la tarjeta final como **segmento propio** (tras la tarjeta del versículo y antes de los créditos), intercambiable sin tocar el resto del montaje. Flag actualizado también en `GUION.md` y `textos-publicacion.md` (versión vigente de publicación: la A, con la línea).

## Ensamble final con voz (2026-12-02) — ENTREGADO

Narración: `narracion-rafael.mp3` (Rafael, ElevenLabs; 130,77 s; 9 párrafos). Sincronía medida con faster-whisper (palabras, `build/transcripcion.json`) + silencedetect sobre la toma real; la voz entra con offset +0,30 s. Como la narración resultó MÁS LARGA que el montaje mudo (122,46 s), los segmentos se **extendieron** por relojes de velocidad (×0,92–×1,36) en vez de aplicar la poda diferida del medio: la voz manda los tiempos.

**Mapa final párrafo → escena (tiempos del archivo entregado):**
- P1 (0,30–16,24) + P2 (16,73–30,98) → F1 intro+escuela 0,00–32,50. La caída escolar cae a los ~26,0 s, sobre «Él caía…» (26,90–27,38).
- P3 (31,88–46,50) → F2 orfanato 32,50–50,42 (P4 arranca a los 46,98 sobre la cola del orfanato: «Un día, también aquel lugar quedó atrás»).
- P4 (46,98–58,43) + P5 (59,14–74,60) → F3 mendicidad 50,42–74,80. La caída callejera (rotación ~66,8–67,3) cae entre «empujaban» (66,06) y «caía» (67,06).
- P6 (75,26–91,40) → F4 el cruce 74,80–91,26 (la súplica «Por favor…» 84,81–87,98 con la mano extendida en cuadro).
- P7 (91,70–106,72) → F5 la mano 91,26–107,06. **PUNTO CRÍTICO CUMPLIDO:** «Tus pecados te son perdonados; eres sano» suena 102,85–106,72; el fundido a blanco de las manos corre 106,43–107,06 y el **COLOR abre a los 107,06**, sin un píxel de color antes.
- P8 (107,33–124,16) → F6 color 107,06–122,34 («Y la oscuridad se abrió» entra con las manos ya en color; orden mano → cielo → rostros verificado en fotogramas).
- P9 llamado (124,38–130,94) → sobre la cola del color y la tarjeta del versículo, como en «La joven del puente».
- F7 tarjeta Marcos 10:52 (solo el versículo) 122,34–129,34 · F8 tarjeta esperanza (segmento propio, línea aprobada) 129,34–134,34 · F9 créditos rodantes completos 134,34–140,34.

**Subtítulos:** 39 frases (`build/subs_final.ass`), partidas en las pausas reales de la toma, sin karaoke; las 6 frases largas se dividieron en su silencio interno para que ninguna se salga del cuadro (la de la súplica se verificó completa en fotograma). Tras el filtro del Público 2 se reforzaron borde (3) y sombra (2) y la caja de fondo para los planos negativos claros.

**Mezcla:** la toma de Rafael es de nivel bajo con picos calientes (−27,74 LUFS / TP −2,81); la normalización lineal a −14,5 era matemáticamente imposible sin recorte. Ruta aplicada: compresor suave (2,5:1) → loudnorm dinámico en dos pasadas con valores medidos → WAV normalizada medida a −14,50 LUFS / TP −0,98. Archivo final medido: **−14,52 LUFS integrados · TP −0,80**.

**Entregables verificados (cifras medidas del archivo final):**
- `~/workspace/your_files/el-nino-ciego-9x16.mp4` — **140,340 s** · 720×1280 · 24 fps · **31.375.434 bytes** · −14,52 LUFS · TP −0,80 · +faststart verificado (moov en byte 36, antes de mdat) · decodificación completa sin errores.
- `~/workspace/your_files/el-nino-ciego-whatsapp.mp4` — **140,352 s** · 720×1280 · **13.358.815 bytes** · +faststart verificado · decodificación completa sin errores.

**Filtros sobre el corte final con voz:**
- **Supervisor Visual: APROBADO.** «El niño ciego ve por primera vez exactamente cuando debe ver, y ni un segundo antes.» Verificó: cero color antes de la sanación, orden mano → cielo → rostros, sus 4 correcciones de la ronda anterior resueltas, Marcos 10:52 exacto, dignidad intacta. Dos observaciones menores no bloqueantes (contorno adulto muy difuminado al fondo del orfanato ~45 s; deriva de edad del niño en el epílogo, ya declarada en producción).
- **Público 1 (creyente): APROBADO.** Su condición (la frase de sanación sobre el resplandor de las manos) quedó confirmada con tiempos: «No antes, no después… primero fue perdonado, fue tocado con ternura, y después vio». Lo compartiría «a alguien que se siente invisible en su propia casa».
- **Público 2 (espectador nuevo): CORREGIR → correcciones aplicadas → queda APROBADO según su propio criterio.** (1) El subtítulo que vio cortado a los 85 s correspondía a la hoja de la primera quema; en el archivo ya estaba partido y completo — y además se reforzó la legibilidad (borde/sombra/caja). (2) Cierre recortado en post: versículo 8→7 s, esperanza 7→5 s, créditos reconstruidos para rodar completos en 6 s; total 146,34 → **140,34 s**. Su observación de fondo (el nombre de Jesús solo se confirma en la tarjeta del versículo) es de guion: corregirla exigiría regrabar la voz — **límite declarado**, no se tocó (cupo de generación agotado 6/6 y la narración es final por directiva).
