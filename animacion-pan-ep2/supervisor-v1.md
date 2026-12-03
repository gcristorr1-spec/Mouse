# INFORME DEL SUPERVISOR VISUAL — PAN ep. 2 «la luz» (Juan 8:12)
**Corte auditado:** `build/final-v1.mp4` (1080×1920, 30,08 s, 24 fps)
**Fecha de auditoría:** 2026-12-02, ~20:20 (America/Caracas)
**Método:** extracción de 60 fotogramas del video final (cada 0,5 s), 5 hojas de recortes de boca a resolución completa (todas las escenas), 8 hojas de fotogramas completos, y zoom ×3 de la boca en los 4 instantes sospechosos. Se auditó el VIDEO FINAL, no solo los clips de origen, con el mapeo de ventanas de `build/assemble.sh` (S1 = clip s1 5,5–10,0 · S2 = clip s2b 0–6,67 · S3 = clip s3 0–3,87 · S4 = clip s4 0–7,32 · S5 = clip s5 0–7,64). Referencia: `../clips/referencia-pan.png`.

---

## VEREDICTO: ⛔ CORREGIR — NO SE PUBLICA

La regla fija G1 (lección del ep. 1) está incumplida: **Pan muestra banda blanca de dientes en S1, S2 y S4**. Ni el re-corte de S1 a la ventana 5,5–10,0 ni la regeneración de S2 (s2b) eliminaron el defecto: los dientes aparecen en todo el metraje cada vez que la boca se abre en sonrisa amplia. El resto del corte está bien (ver §3), pero un solo fotograma con dientes ya bloquea la publicación según la regla fija.

---

## 1. DEFECTOS BLOQUEANTES — G1: banda blanca de dientes

La boca de Pan debe ser pequeña, rosada y SÓLIDA, sin dientes, ni siquiera con la boca abierta. En los instantes siguientes la boca abierta muestra una banda blanca horizontal clara (dientes superiores) sobre el rosa, verificada con zoom ×3 a resolución completa:

### S1 — Presentación (final 0,0–4,5 · clip s1 5,5–10,0)
| Instante final | Instante en clip s1 | Evidencia |
|---|---|---|
| t ≈ 1,0 s | 6,5 | hoja de bocas 1: sonrisa abierta con banda blanca |
| **t ≈ 2,0 s** | 7,5 | **zoom verificado** → `supervisor/evidencia-dientes-s1-t2.0.jpg` (banda blanca ancha, inconfundible) |
| t ≈ 2,5 s | 8,0 | hoja de bocas 1: banda blanca |
| t ≈ 3,5 s | 9,0 | hoja de bocas 1: banda blanca |

Limpios en S1: t ≈ 0,0 / 0,5 (sonrisa de labios cerrados), t ≈ 1,5 / 3,0 / 4,0 (boca abierta rosa sólida). El defecto es recurrente, no un fotograma aislado: aparece siempre que la sonrisa se abre del todo.

### S2 — El versículo (final 4,5–11,2 · clip s2b 0–6,67)
| Instante final | Instante en clip s2b | Evidencia |
|---|---|---|
| t ≈ 7,0 s | 2,5 | hoja de bocas 2: banda blanca |
| **t ≈ 7,5 s** | 3,0 | **zoom verificado** → `supervisor/evidencia-dientes-s2-t7.5.jpg` |
| **t ≈ 10,5 s** | 6,0 | **zoom verificado** → `supervisor/evidencia-dientes-s2-t10.5.jpg` |

Limpios en S2: t ≈ 4,5–6,0 (plano medio, boca cerrada/pequeña), t ≈ 6,5 / 8,0 / 8,5 / 9,0 / 9,5 / 10,0 (rosa sólida o labios cerrados). **Conclusión: la regeneración s2b ("sonrisa de labios cerrados") NO corrigió el defecto** — el generador vuelve a dibujar dientes al abrir la boca.

### S4 — Contexto histórico (final 15,1–22,4 · clip s4 0–7,32)
| Instante final | Instante en clip s4 | Evidencia |
|---|---|---|
| **t ≈ 16,0 s** | 0,9 | **zoom verificado** → `supervisor/evidencia-dientes-s4-t16.0.jpg` (boca de perfil con el interior casi todo blanco) |

Limpios en S4: t ≈ 16,5–22,0 (boca de perfil rosa sólida o sonrisa cerrada). El defecto en S4 es puntual (un instante muestreado), pero basta para bloquear.

### S3 y S5 — LIMPIOS
- **S3 (11,2–15,1):** todas las muestras (12,0–15,0) con boca rosa sólida o labios cerrados. Sin banda blanca.
- **S5 (22,4–30,0):** todas las muestras (22,5–29,5) con boca rosa sólida, incluso en las sonrisas más abiertas (t ≈ 24,0–26,5). Sin banda blanca.

**Nota sobre el material de verificación previo:** los recortes `frames/scan/boca-s2b-*.png` venían desalineados (la boca quedaba fuera del recorte o cortada por el borde), por eso no detectaron el defecto. La auditoría se hizo sobre el video final, que es lo que se publica.

---

## 2. QUÉ HAY QUE CORREGIR (orden de trabajo)

1. **S1 — regenerar (no basta re-cortar).** Los dientes están distribuidos por todo el clip s1 en la ventana 5,5–10,0 (clip 6,5 / 7,5 / 8,0 / 9,0); no queda ninguna sub-ventana de 4,5 s limpia. Regenerar el clip con el prompt reforzado ("boca pequeña rosa sólida, labios cerrados o sonrisa rosa sin dientes, nunca banda blanca") y re-auditar con muestreo denso antes de ensamblar. Si el generador insiste, alternativa: pedir la escena con la boca en sonrisa de labios cerrados durante toda la presentación.
2. **S2 — regenerar s2b.** Mismo motivo: dientes en clip 2,5 / 3,0 / 6,0. El plano medio inicial (clip 0–1,5, boca cerrada) está limpio, pero el primer plano con el libro no. Regenerar el primer plano con boca rosa sólida.
3. **S3 — sin cambios.** Limpio.
4. **S4 — corregir el instante t ≈ 16,0 (clip 0,9).** Opciones: regenerar el clip, o re-cortar S4 empezando en clip ≈ 1,2 (verificar que el resto del clip no tenga más dientes con muestreo denso; en el muestreo actual 16,5–22,0 está limpio). Es el único defecto de S4.
5. **S5 — sin cambios.** Limpio.
6. **Re-auditoría obligatoria:** tras el re-ensamblaje, repetir el muestreo de bocas cada 0,5 s en S1, S2 y S4. Sin mi aprobación del v2 no se publica.

---

## 3. LO QUE ESTÁ BIEN (no tocar)

- **G2 cumplido — la tarjeta final NUNCA tapa la boca.** En t = 25,0–30,0 la boca queda siempre visible por encima de la tarjeta (verificado en t26 y t29 y en todo el muestreo 25,0–29,5).
- **Tarjetas legibles y correctas.** Versículo 4,5–10,0 («Yo soy la luz del mundo…» — Juan 8:12 · RVR1960, texto completo y exacto); etimología 10,0–15,1 (hebreo `or` אוֹר y griego `fos` φῶς, ambos bien escritos); tarjeta final 25,0–30,0 («Si quieres más, comparte y sigue esta cuenta para más» + «Ministerio Tiempo de Avivamiento»).
- **Subtítulos en TODAS las líneas, sin karaoke, sin solapes tarjeta-subtítulo.** Las líneas de S2/S3 usan el estilo AboveCard y quedan justo encima de la tarjeta, sin tocarla. Texto verificado en `build/subtitulos.ass` y en los fotogramas.
- **Correspondencia escena-guion.** S1: Pan saluda y se presenta en la cocina. S2: Pan junto al libro antiguo luminoso, señalándolo. S3: Pan explica con ambas manitas, letras luminosas flotando. S4: casa antigua de noche, lámparas de aceite de barro y menorá de oro de siete brazos con siete llamas (parcial por el borde a t ≈ 16–17, completa desde t ≈ 18,0). S5: Pan cerca de cámara, ambas manitas levantadas, destellos dorados, despide saludando.
- **Consistencia de Pan.** Misma forma de rebanada, mismo dorado, ojos marrones grandes, rubor, brazos y piernas en S1–S3 y S5; el perfil de S4 es coherente con la misma rebanada. Estilo anime cinematográfico en todo el corte.
- **Técnica.** 1080×1920, 30,08 s; +faststart verificado (moov en byte 36, antes de mdat) en `final-v1.mp4` y en `pan-whatsapp-v1.mp4` (720×1280, 30,08 s).

## 4. OBSERVACIONES MENORES (no bloquean, para la próxima)

- **Parpadeos de un fotograma:** S3 t ≈ 11,5 y S4 t ≈ 15,5 / 17,5 / 20,5 muestran a Pan con los ojos semicerrados o cerrados en un solo muestreo (parpadeo del clip generado). En S4 el clip arranca con los ojos cerrados (t ≈ 15,5). No bloquea; si se regenera S4 por los dientes, pedir que arranque con los ojos abiertos.
- **S2 sin libro al inicio:** el libro aparece a partir de t ≈ 6,0; en t ≈ 4,5–5,5 Pan está en plano medio sin libro visible. Aceptable (el libro domina el resto de S2), pero en la regeneración pedir el libro visible desde el inicio de S2.
- **S3 t ≈ 14,0–15,0:** un glifo luminoso pasa rozando la cara de Pan (cerca de la boca). Es un efecto de luz breve, no tapa la boca de forma sostenida. Aceptable.
- **Manos en planos lejanos:** en t ≈ 11,5 la mano levantada se ve como "mitón" sin dedos definidos. Propio del generador; no bloquea a esta escala.
- **S2 t ≈ 5,0–5,5:** el subtítulo se superpone sobre el cuerpo de Pan (plano medio). Normal en subtítulos; legible.

---

## 5. ARCHIVOS DE EVIDENCIA
- Zooms de boca con dientes (×3, resolución completa): `supervisor/evidencia-dientes-s1-t2.0.jpg`, `supervisor/evidencia-dientes-s2-t7.5.jpg`, `supervisor/evidencia-dientes-s2-t10.5.jpg`, `supervisor/evidencia-dientes-s4-t16.0.jpg`.
- Hojas de trabajo de la auditoría (fotogramas cada 0,5 s del video final): `/tmp/ep2audit/sheet-boca-1..5.jpg` y `/tmp/ep2audit/sheet-full-1..8.jpg` (temporales; el informe y los zooms quedan en el proyecto).

**Firma:** Supervisor Visual — 2026-12-02.
