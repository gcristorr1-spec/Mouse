# AUDITORÍA DE SINCRONÍA LABIAL — Episodio 2 «la luz» (Juan 8:12)
### Agente de Sincronía Labial (Senior / Jefe de Sincronía) — 2026-12-02

**Material auditado:** `build/final-v1.mp4` (1080×1920, 30,08 s, 24 fps)
**Método:** fotograma a fotograma contra los tiempos Whisper palabra por palabra.
Tiempos S1 y S3 medidos en esta auditoría con `verify/whisper_words.py`
(venv `~/workspace/whisper-env`); tiempos S2, S4 y S5 tomados del encargo
y contrastados con el corte final. Muestreo: S1 cada 0,1 s en el inicio;
S2 cada 0,1 s en «dijo»; S3 y S5 cada 0,25 s; S4 cada 0,4 s. Contact sheets
de evidencia en `frames/sincronia/`.

**Criterio aplicado (declarado antes de auditar):**
- **CORREGIR:** boca cerrada ≥ 0,5 s durante habla continua, o boca abierta
  en un silencio ≥ 0,5 s.
- **Observación leve:** desajuste de un solo fotograma (≤ 0,25 s) o dip
  breve que a velocidad real se lee como pausa natural entre palabras.
- La sincronía perfecta por fonema NO es exigible a clips generados por IA;
  lo exigible es que la boca se mueva acompañando la voz: abierta mientras
  habla, cerrada en los silencios, sin tramos largos de desajuste.

**Rasgo fijo verificado en TODOS los fotogramas revisados:** boca pequeña
rosada, SIN dientes en ningún fotograma. La regla fija de Pan se cumple.

---

## Veredicto global: NO APROBADO — 2 escenas a corrección (S1 y S3)

El corte NO pasa a publicación en su estado actual. Dos planos no
concuerdan y se devuelven a corrección con el segundo exacto (ver abajo).
S2, S4 y S5 acompañan bien, con observaciones leves. Si el Director decide
publicar aceptando los defectos como limitación conocida de la IA, que lo
deje por escrito; mi veredicto como Jefe de Sincronía es no publicar así,
porque el defecto de S1 cae sobre el saludo de apertura («¡Hola!») y el de
S3 sobre las palabras clave («luz», «or»).

---

## S1 — Presentación (0,0–4,5 s) — ⛔ CORREGIR

Voz (Whisper): «¡Hola!» 0,00–0,26 · «yo» 0,68–0,80 · «soy» 0,80–1,00 ·
«Pan» 1,00–1,26 · «y» 1,26–1,86 · «la palabra de hoy es…» 1,86–3,80 ·
«luz» 3,80–4,06. Silencio 0,26–0,68 y cola 4,06–4,50.

| Tiempo (video) | Voz | Boca | |
|---|---|---|---|
| 0,0–0,7 (cada 0,1 s) | «¡Hola!» + inicio de «yo» | **CERRADA en los 8 fotogramas** | ⛔ |
| 1,0–4,0 | «soy Pan… la luz» | Abierta, acompaña | ✓ |
| 4,06–4,5 | Silencio (cola) | Cerrada | ✓ |

**Defecto:** la boca está cerrada durante los primeros ~0,9 s del vídeo:
el saludo «¡Hola!» (0,00–0,26) y «yo» (0,68–0,80) se dicen con la boca
cerrada. La boca no abre hasta ~0,9–1,0 s («soy / Pan»). Es el primer
fotograma del episodio y la palabra de saludo: el desajuste se ve.

**Por qué no basta un re-corte:** el clip crudo `s1.mp4` (10 s) solo tiene
la boca abierta de forma continua entre 1,5 y 5,0 s (~3,5 s) para una
línea de 4,06 s. El segmento usado (clip 5,5–10,0) empieza cerrado; un
re-corte a clip 1,5–6,0 arreglaría el saludo pero dejaría «luz» (3,80–4,06)
con la boca cerrándose (clip 5,3–5,6). No hay tramo del clip que cubra
toda la línea con la boca abierta.

**Corrección devuelta:** regenerar el clip S1 con la boca abierta desde el
primer fotograma y moviéndose durante toda la línea (o, como mínimo,
abierta en 0,0–0,3 s para «¡Hola!»). Alternativa rápida solo si el
Director la acepta: re-cortar a clip 1,5–6,0 sabiendo que «luz» quedaría
en riesgo; re-auditar después.

## S2 — El versículo (4,5–11,2 s) — ✅ APROBADO (observación leve)

Voz: «Jesús dijo» 4,50–5,14 · «yo soy la luz del mundo» 5,58–6,92 ·
«el que me sigue, no andará en tinieblas» 7,16–9,46 ·
«Juan ocho, doce» 9,64–10,82. Silencios: 5,14–5,58 · 6,92–7,16 ·
9,46–9,64 · cola 10,82–11,20.

| Tiempo (video) | Voz | Boca | |
|---|---|---|---|
| 4,5–4,8 | «Jesús» | Entreabierta | ✓ |
| 4,8–5,14 | «dijo» | **CERRADA (verificado cada 0,1 s: 4,8–5,4)** | ⚠ leve |
| 5,14–5,58 | Silencio | Cerrada | ✓ |
| 5,58–6,92 | «yo soy la luz del mundo» | Abierta | ✓ |
| 6,92–7,16 | Silencio | Abierta (fotograma t=7,0) | ⚠ leve |
| 7,16–9,46 | «el que me sigue…» | Abierta, acompaña | ✓ |
| 9,46–9,64 | Silencio | Entreabierta | ✓ |
| 9,64–10,82 | «Juan ocho, doce» | Abierta | ✓ |
| 10,82–11,2 | Silencio (cola) | Cerrada | ✓ |

**Observaciones leves (no bloquean):** «dijo» se dice con la boca cerrada
(~0,35 s, una sola palabra); la boca queda abierta en el hueco de 0,24 s
entre «mundo» y «el que me sigue» (un fotograma). A velocidad real ambos
se leen como micro-pausas. No se devuelve a corrección.

## S3 — Etimología (11,2–15,1 s) — ⛔ CORREGIR

Voz (Whisper): «En» 11,20–11,40 · «hebreo» 11,40–11,92 · «luz» 11,98–12,26 ·
«se» 12,26–12,58 · «dice» 12,58–12,80 · «or» 12,80–13,24 ·
«y» 13,24–13,68 · «en» 13,68–13,82 · «griego» 13,82–14,24 ·
«fos» 14,24–14,78. Silencio en cola 14,78–15,10.

| Tiempo (video) | Voz | Boca | |
|---|---|---|---|
| 11,2–11,45 | «En / hebreo» | Abierta | ✓ |
| 11,7–13,2 | «hebreo» (cola), «luz», «se», «dice», «or» | **CERRADA durante ~1,5 s seguidos** | ⛔ |
| 13,45–14,7 | «y en griego, fos» | Abierta, acompaña | ✓ |
| 14,95 | Silencio (cola) | Cerrada | ✓ |

**Defecto:** el tramo más largo de desajuste del episodio. Entre 11,7 y
13,2 s la voz habla sin pausa («hebreo… luz… or») y la boca de Pan
permanece cerrada en sonrisa. Son las palabras clave del episodio
(«luz», «or») dichas con la boca cerrada. La segunda mitad (13,45–14,7)
sí acompaña bien.

**Por qué no basta un re-corte simple:** el clip crudo `s3.mp4` tiene la
boca cerrada entre 0,5 y 2,0 s (el tramo usado). Su segunda mitad
(4,5–8,0 s) sí muestra la boca abierta en los fotogramas muestreados,
pero la cámara va cerrando el plano y la boca baja hasta el borde
inferior del cuadro, con riesgo de quedar tapada por la tarjeta de
etimología.

**Corrección devuelta:** regenerar el clip S3 con la boca moviéndose desde
el inicio de la línea. Alternativa rápida solo con verificación de
encuadre obligatoria: re-cortar con clip 4,5–8,37 y comprobar que la boca
queda visible y abierta en 11,7–13,2 s y que la tarjeta no la tapa;
re-auditar después.

## S4 — Contexto histórico (15,1–22,4 s) — ✅ APROBADO (observaciones leves)

Voz: «En los tiempos de la Biblia, las casas se alumbraban con lámparas
de aceite» 15,10–19,26 · «y en el templo ardía la menorá de oro»
19,26–22,20. Habla continua, sin huecos internos.

| Tiempo (video) | Voz | Boca | |
|---|---|---|---|
| 15,1–15,5 | «En los tiempos…» (inicio) | Cerrada | ⚠ leve |
| 15,9–17,5 | «…de la Biblia, las casas…» | Abierta, acompaña | ✓ |
| 17,9–18,3 | «alumbraban con lámparas» | Cerrada (~0,4–0,8 s) | ⚠ leve |
| 18,7–19,9 | «…de aceite, y en el templo…» | Abierta | ✓ |
| 20,3–20,7 | «ardía la menorá» | Cerrada (~0,4 s) | ⚠ leve |
| 21,1–21,9 | «…de oro» | Abierta | ✓ |
| 22,3 | Silencio (voz terminó 22,20) | Levemente abierta (0,1 s) | ✓ |

**Observaciones leves (no bloquean):** la boca se mueve en ritmo de habla
durante casi toda la escena (plano de perfil, Pan señalando las lámparas).
Tres dips de boca cerrada durante la voz: inicio 15,1–15,5 (~0,5 s),
17,9–18,3 y 20,3–20,7 (~0,4 s cada uno). Ninguno llega a 1 s; a velocidad
real se leen como pausas naturales entre palabras. Si S1/S3 se regeneran,
aprovechar para desplazar el inicio del segmento S4 +0,5 s (clip 0,5–7,82)
y que la boca ya esté abierta al arrancar la voz; re-verificar después.

## S5 — Cierre (22,4–28,2 s) — ✅ APROBADO (observación leve)

Voz: «¡Jesús es la luz que alumbra tu vida!» 22,40–24,54 ·
«Si quieres más, comparte y sigue esta cuenta para más» 24,82–27,86.
Silencio 24,54–24,82 y cola 27,86–28,20.

| Tiempo (video) | Voz | Boca | |
|---|---|---|---|
| 22,4–24,4 | «¡Jesús es la luz…!» | Abierta (sonrisa amplia) | ✓ |
| 24,65 | Hueco entre frases (24,54–24,82) | Abierta (un fotograma) | ⚠ leve |
| 24,9–27,15 | «Si quieres más, comparte…» | Abierta, acompaña | ✓ |
| 27,4–27,86 | «…para más» (final de la línea) | **Cerrada (~0,4 s antes de que termine la voz)** | ⚠ leve |
| 27,9–28,15 | Silencio (cola) | Cerrada | ✓ |

**Observación leve (no bloquea):** la mejor escena en acompañamiento
general — la boca está abierta durante casi toda la línea. Dos detalles:
queda abierta en el hueco de 0,28 s entre frases (se lee como sostener la
sonrisa) y cierra ~0,4 s antes de que termine la voz, de modo que la
palabra final «más» se dice con la boca cerrada. La boca se mantiene muy
abierta y con poca variación (sonrisa amplia sostenida más que
articulación por fonemas), aceptable para el estilo anime, pero es el
techo de este clip: acompaña, no articula.

---

## Resumen por escena

| Escena | Ventana | Veredicto | Tramo a corregir |
|---|---|---|---|
| S1 Presentación | 0,0–4,5 s | ⛔ CORREGIR | 0,0–0,9 s: boca cerrada en «¡Hola!» y «yo» |
| S2 Versículo | 4,5–11,2 s | ✅ APROBADO (leve) | — («dijo» 4,8–5,14, leve) |
| S3 Etimología | 11,2–15,1 s | ⛔ CORREGIR | 11,7–13,2 s: boca cerrada en «hebreo… luz… or» |
| S4 Contexto | 15,1–22,4 s | ✅ APROBADO (leve) | — (dips 15,1–15,5 · 17,9–18,3 · 20,3–20,7) |
| S5 Cierre | 22,4–28,2 s | ✅ APROBADO (leve) | — («más» final 27,4–27,86, leve) |

**Nivel logrado:** 3 de 5 escenas acompañan bien; 2 no concuerdan en tramos
de 0,9 s (S1) y 1,5 s (S3). Los silencios entre líneas y al final de cada
línea sí se respetan (boca cerrada en las colas). La sincronía por fonema
no existe en ningún plano — los clips generan un movimiento de boca
genérico de «hablar», no articulación real —, pero en S2, S4 y S5 ese
movimiento coincide con la voz lo suficiente para el formato.

**Devolución a corrección:**
1. **S1 (0,0–0,9 s):** regenerar el clip con la boca abierta desde el
   primer fotograma. El re-corte no cubre la línea completa.
2. **S3 (11,7–13,2 s):** regenerar el clip con la boca moviéndose desde el
   inicio; o re-cortar con clip 4,5–8,37 con verificación de encuadre
   obligatoria (la boca no debe quedar tapada por la tarjeta).

Tras la corrección, re-auditar S1 y S3 antes de publicar. El resto del
corte queda aprobado en sincronía.
