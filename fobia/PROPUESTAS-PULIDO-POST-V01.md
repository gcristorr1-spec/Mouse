# FOBIA — Propuestas de pulido POST-v0.1 (consulta A a GLM-5.3, Z.ai Chat)

**Estado: VEREDICTO DE DARRIN (2026-12-09 18:14): «Ninguna, está bien
así» — TODAS rechazadas; la v0.1 queda como está. Nada se implementa.**

**Estado anterior: PROPUESTAS para el veredicto de Darrin. NADA de esto está
implementado.** Varias ideas CAMBIAN el diseño aprobado por Darrin
(su especificación fija el ciclo de apagón 120 s/18 s y los puzzles
«el cartel muestra el orden»), así que no se toca diseño en silencio:
se archivan aquí y Darrin decide tras la v0.1.

1. **Director de tensión de apagones irregulares** — variar el ritmo
   de los apagones para que no sean predecibles. ⚠️ Cambia el ciclo
   fijo 120 s/18 s de la especificación de Darrin.
2. **Personalidad de la linterna** — parpadeo, encendido lento, cono
   que se estrecha con la batería. (Pulido visual/sonoro; no cambia
   reglas.)
3. **El cartel como memoria** — reforzar el cartel como portador de
   la historia/conocimiento entre bucles. ⚠️ Toca el sistema de
   puzzles aprobado.
4. **Ratas que salen de agujeros visibles** — que las oleadas emerjan
   de puntos visibles del vagón en vez de aparecer. (Pulido de
   presentación.)
5. **Final del freno en 3 actos** — estructurar la secuencia de la
   palanca en tres momentos crecientes. (Pulido de presentación del
   final; no cambia la mecánica.)
6. **Ayuda de puntería (aim assist)** — asistencia suave al apuntar
   con la honda en pantalla táctil. (Pulido de control; evaluar con
   cuidado en gama baja.)
7. **Piedra de lástima anti-bloqueo (pity stone)** — red de seguridad
   si el jugador se queda sin piedras alcanzables. **Única excepción
   autorizada a evaluar ya:** solo si la batería muestra un camino
   real de bloqueo suave (softlock). La auditoría del Frente 2 no
   encontró ninguno (la carcasa del tren es estanca y todo punto de
   caída de piedra queda dentro del alcance de recogida de 2,3 m).

Fuente: consulta A a GLM-5.3 (Z.ai Chat, esfuerzo Max, 2026-12-09;
GLM-5.4 estaba saturado). La lista QA de la consulta B vive en
`QA-GLM-Fases-11-12.xlsx`; la revisión de la reconstrucción
(consulta C) quedó registrada en REGRESION.md (R-F7): sus pruebas de
aceptación (pasadas a tres desplazamientos laterales, roce diagonal
30–45°, giro 360° en el punto más estrecho, caminata aleatoria con
detector de atasco) quedan como sonda posterior a la batería, y su
aviso sobre `wall_min_slide_angle = 0` en superficies suaves de los
vagones 2–6 queda como chequeo de regresión pendiente de esa misma
sonda.
