# «LA JOVEN DEL PUENTE» — Registro de producción (2026-12-02)

Historia de Darrin: rescate y esperanza en un puente sobre un mar violento.
Estilo: película clásica dibujada a mano (registro «Anastasia»/Don Bluth),
vertical 9:16. Coordinación: todos los equipos (producción de video +
animación de personaje; Asaf en el pulido de voz; Magister en el arranque).

## Estado: PRE-PRODUCCIÓN COMPLETA — clips pendientes de generación

### Hecho y verificado
- **Guion** (`GUION.md`): 9 líneas de narración con diálogo narrado (diseño
  expreso de Darrin), fichas de movimiento por escena del Agente de
  Movimiento y Expresión, y regla de dignidad (sin caída, sin impacto, sin
  sensacionalismo: la cámara vive en el viento, la lágrima, la mano y el
  abrazo).
- **Versículo VERIFICADO** palabra por palabra en Bible Gateway (RVR1960):
  **Hebreos 10:12** — «Pero Cristo, habiendo ofrecido una vez para siempre
  un solo sacrificio por los pecados, se ha sentado a la diestra de Dios.»
  Elegido sobre Heb 10:10 y Rom 5:8: es el texto del sacrificio ÚNICO y
  espejo exacto de la historia (ella no debe sacrificarse: Él ya hizo el
  único sacrificio).
- **Línea de esperanza APROBADA por Darrin** (2026-12-02) en la tarjeta de
  cierre, junto al versículo y antes de los créditos: «Si estás pasando por
  esto: no estás solo. Él te ama, y hay una nueva vida para ti». Sin
  teléfonos ni datos inventados.
- **Diseños de personaje** (`disenos/`, verificados a ojo por Dirección):
  ella — hoja completa (3/4, frente, perfil, espalda, estudio de expresiones
  triste/pensativa/decidida, paleta); él — hoja completa (abrigo camel-oliva,
  bufanda, estudio de manos abiertas y expresiones calma/consuelo/
  preocupación). Registro fiel a la película clásica pedida.
- **Narración GRABADA** (`audio/l1–l9.mp3`, voz `avocado_v2:MAI_03`) y
  MEDIDA: L1 12,60 · L2 7,88 · L3 13,96 · L4 15,64 · L5 12,28 · L6 11,64 ·
  L7 17,84 · L8 10,96 · L9 13,12 = **115,92 s** (≈2,26 palabras/s).
- **Prompts de los 6 clips** escritos con el marco de rescate y la escalera
  de variantes preparada (`notas/prompts-clips.md`).
- Generador de tarjetas heredado de «Mientras Oraban» animado en `build/`
  (título, tarjeta versículo+esperanza y créditos rodantes por adaptar).

### Mapa de tiempos (pausas de 0,7 s entre líneas)
0,0–12,6 L1 (C1) · 13,3–21,2 L2 (C1→C2) · 21,9–35,9 L3 (C2) · 36,6–52,2 L4
(C3) · 52,9–65,2 L5 (C4) · 65,9–77,5 L6 (C3/C5) · 78,2–96,1 L7 (C5) ·
96,8–107,7 L8 (C5→C6) · 108,4–121,5 L9 (C6) · 121,5–128,5 tarjeta
versículo+esperanza · 128,5–138,5 créditos. **Total ≈ 138 s.**

### Pendiente (en orden)
1. **Generar los 6 clips** (C1–C6) — ver la nota de cupo en el informe al
   coordinador general.
2. Auditoría de Movimiento y Expresión clip a clip contra las fichas;
   tarjetas y créditos con `build/gen_tarjetas.py` adaptado.
3. Ensamble por segmentos, mezcla con la cadena calibrada de la casa
   (medición + ganancia fija + limitador → −14/−15 LUFS), subtítulos de la
   narración (sin karaoke), +faststart, versiones principal y WhatsApp en
   `~/workspace/your_files/la-joven-del-puente-9x16.mp4` y
   `la-joven-del-puente-whatsapp.mp4`.
4. Puertas G0–G5 + Supervisor Visual + Públicos 1 y 2 sobre el corte
   completo; corrección y re-filtro si alguno falla. → HECHO (v1 filtrado;
   correcciones de post aplicadas en v2; detalle en la bitácora al final).

### Charla de arranque del Magister (resumen)
«La pieza más importante del día no se mide en segundos sino en una vida
que puede estar mirando. Plan: guion y diseños primero, narración medida,
clips con marco de rescate, filtros sin atajos. Excelencia Y a tiempo:
cada etapa deja su registro para que cualquiera continúe.»

## FASE DE GENERACIÓN Y ENSAMBLE — bitácora (2026-12-02)

### Nueva orden creativa incorporada (Darrin, vía agente principal)
La película ABRE EN PRIMERA PERSONA: C1 se generó como plano subjetivo (manos de ella en la baranda, mar violento abajo, viento) que se retira a tercera persona; además se construyó en postproducción la máscara de párpados (96 PNG a 24 fps: apertura 0–0,95 s, parpadeos a 1,75 s y 2,95 s, disolución 3,4–4,0 s) sobre los primeros 4 s. La narración no cambió.

### Clips (6/6 generados al primer intento, CERO rechazos; la escalera no hizo falta)
Todos 10,0 s, 720×1280, 24 fps, en `clips/`:
- C1 POV apertura · C2 el hombre llega · C3 dos planos · C4 el Rey (trono/cruz) · C5 la lágrima · C6 el rescate.
- Auditoría de Movimiento y Expresión (por fotogramas): los 6 cumplen su movimiento de ficha; dignidad intacta en el 100 % (ella siempre en la acera segura, aferrada a la baranda; sin caída/salto/impacto en ningún fotograma).

### Desviaciones honestas detectadas
1. **C4:** el generador añadió una silueta sin rostro de un cuerpo en la cruz a contraluz (el prompt pedía cruz sin figuras). Sin rostro, sin violencia gráfica, lejana y reverente. El Supervisor la clasificó MENOR, no bloqueante.
2. **Deriva de personajes (la seria):** ella lleva el vestido azul en C1/C6 pero abrigo morado en C2/C3 (atenuado con grado suave en el ensamble); su cabello pasa a cobrizo en los primeros planos y aparecen accesorios nuevos (horquillas, pulsera, pendiente) en C5/C6; él aparenta edades distintas entre clips (mayor/canoso en C2/C6, más joven con barba oscura en C3). Sin cupo de regeneración en esta fase (6/6 usados).

### Ensamble (por segmentos, como manda la casa)
10 segmentos (build/segmentos/): C1+parpadeo · C1 cola · C2 · C3 · C4 (destellos de luz en las transiciones) · C3 retorno · C5 · C6 · tarjeta versículo+esperanza (7 s) · créditos rodantes sobre negro (10 s). Cadena de audio calibrada de la casa: narración medida −22,47 LUFS → +8,5 dB + limitador 0,70 → máster −14,91 LUFS.

### Archivos finales verificados
- `~/workspace/your_files/la-joven-del-puente-9x16.mp4` — 138,458 s · 720×1280 · 24 fps · **−14,95 LUFS / TP −2,20** (medido del archivo final) · +faststart verificado (moov byte 36) · decodificación completa OK.
- `~/workspace/your_files/la-joven-del-puente-whatsapp.mp4` — 138,458 s · 14,1 MB · +faststart verificado.

### Puertas G0–G5 (corte v2)
- G0 PASS: decodifica, duración = plan (138,5 s), audio presente, LUFS y faststart medidos.
- G1 PASS con observación: el versículo de la tarjeta a 35 px ≈ 0,027 H (bajo la referencia 0,04 H) pero legible en la prueba de miniatura 270×480; mismo precedente que SOBERANÍA.
- G2 PASS: muestreo de luma cada 2 s varía en todo el filme; la caída a ~21 a los 2 s es el parpadeo diseñado; sin tramos muertos en la historia.
- G3/G4/G5 PASS en fotogramas: un héroe por plano, tarjeta sostenida 7 s por diseño de lectura, cero cromo de página.

### Filtros — corte v1
- **Público 1 (creyente): APROBADO.** Mensaje claro y edificante; lo movieron la apertura POV, la llegada cuidadosa, el giro de ~1:32, las manos y el abrazo, el trono y la cruz; elogió la dignidad («ella decide tomarla»); la tarjeta ministra; lo compartiría en persona y en la iglesia. Observaciones: diálogo central visualmente repetitivo (~0:48–1:25) y la deriva de personajes («¿es el mismo?»).
- **Público 2 (espectador nuevo): NO APROBADO.** Abandona típico 0:25–0:35, definitivo 1:40–2:02. 🔴 La deriva de personajes a los 0:25–0:35 se lee como PERSONAS DISTINTAS. Gancho sin rostro ni pregunta en 3 s; tramos lentos (0:10–0:20, 1:00–1:15, 1:20–1:35, 1:40–2:00); tarjeta+créditos ~17 s post-historia y el llamado enterrado al final de los créditos. Lo retuvieron: la pregunta dramática, la llegada del hombre (0:20–0:25), el corte a la cruz (0:55–1:00, «el mejor corte»), el llanto de ella (1:15–1:25).
- **Supervisor Visual: CORREGIR.** Aprobados sin reservas: dignidad (ley), apertura POV, tarjeta (versículo RVR1960 exacto palabra por palabra + línea de esperanza), créditos completos, subtítulos. Bloqueantes: **B1** él son tres hombres distintos; **B2** ella cambia vestuario/cabello/accesorios; **B3** en E6 el abrazo llegaba ANTES que la mano y se duplicaba. Menores: M1 luz diurna prematura en E5; M2 ficha de movimiento de E2 no cumplida por el clip; M3 trono lavado ~53 s. Juicio especial: la silueta de C4 = MENOR no bloqueante.

### Correcciones aplicadas en postproducción (corte v2, sin regenerar)
- **B3 RESUELTO por re-montaje:** L8 corre ahora sobre el primer plano de la lágrima (C5, plano cerrado); L9 corre sobre el arco completo y en orden de C6 (mano → la toma → abrazo único con la luz al final, ~117–121,5 s). Verificado en fotogramas v2_100/110/120.
- **M1 atenuado:** grado de tormenta (desaturación, −brillo, balance frío) en ambos usos de C5.
- **M3 atenuado:** contraste/saturación subidos en el segmento de la cruz.
- **B1, B2 y M2 NO corregibles en post:** exigen regenerar C2, C3 y C5 (y unificar C6) usando las hojas de diseño de `disenos/` como imágenes de referencia del generador. **Fuera de la autorización de esta fase (6 videos, 6/6 usados).** Queda como decisión del agente principal / Darrin: autorizar una ronda de corrección (3 clips) o aceptar el corte con la deriva declarada.
- Re-filtro del Supervisor sobre el v2: solicitado al cierre de esta fase (veredicto en el reporte final).

### Textos de publicación
Borradores en `textos-publicacion.md` (versión Feed/WhatsApp y versión Historia/Estado), construidos sobre Hebreos 10:12 y la línea de esperanza aprobada. Sin datos inventados.

### Re-filtro del Supervisor (corte v2) y toques finales (corte v3)
- **B3: RESUELTO** (verificado fotograma a fotograma: lágrima → mano → abrazo único continuo ~114,5–121,5 s, en sync con L8/L9).
- **M3: MEJORADO** en el re-filtro; después se recortó el arranque del segmento D (entra en C4 a 1,0 s) y el fotograma de 53,5 s ya muestra el trono dorado definido (verificado por el coordinador en `frames/final/v3_53.5.png`).
- **M1: IGUAL** en el re-filtro (grado suave imperceptible); después se aplicó un grado de tormenta FUERTE a ambos usos de C5 (saturación 0,60, brillo −0,11, balance frío, viñeta): el plano ya lee nublado/oscuro en vez de mediodía despejado (verificado en `frames/final/v3_88.png` y `v3_100.png`). La corrección de origen sigue siendo regenerar C5 en tormenta.
- **Veredicto global del Supervisor tras el re-filtro: SIGUE EN CORREGIR** — B1+B2 bloquean la entrega; la única vía es regenerar C2, C3 y C5 con la hoja de personaje como referencia fija y re-montar sobre la estructura actual (que ya es correcta). Pendiente de autorización fuera de esta fase.
- Archivos finales v3: máster 138,458 s · 63,65 MB · −14,95 LUFS / TP −2,20 · faststart ✓ (moov byte 36); WhatsApp 138,458 s · 13,83 MB · faststart ✓.
