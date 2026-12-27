# Consulta a Gemini — Reconstrucción desde cero de la zona de asientos del vagón 1 (FOBIA, Godot 4.7.2)

## Contexto
FOBIA es un juego de terror en primera persona (Godot 4.7.2, gl_compatibility, Android gama baja). El jugador (CharacterBody3D) sufrió un atasco histórico junto a la esquina de un banco del vagón 1 ~(1.05, 10.2): posición bit-idéntica con entrada sana. Causa medida: GodotPhysics anula la componente tangencial del deslizamiento en empujes casi frontales con componente lateral pequeña; se parcheó con deslizamiento asistido en el script del jugador y con geometría provisional (caja baja tope 0,22 + respaldo acortado + cilindro en vez de cápsula + safe_margin 0,02).

## La orden nueva (Darrin, 2026-12-09)
NADA de parches: ELIMINAR la sección de asientos del vagón 1 (asientos y toda su construcción de colisión) y RECONSTRUIRLA DESDE CERO con el plano de referencia de GLM-5.4:

- **Suelo del vagón 1:** un StaticBody3D + una sola BoxShape3D, tope en y=0, grosor 0,2, escala (1,1,1), one_way desactivado. Nada de trimesh/cóncavo en suelo transitable.
- **Cada asiento:** su propio StaticBody3D con SOLO DOS BoxShape3D — cojín (tope 0,22) y respaldo (base 0,22, solapando el cojín 1–2 cm para que no haya hueco) — escala (1,1,1) en todo, one_way desactivado, SIN colisión generada desde la malla, sin formas heredadas ni duplicadas. Los visuales quedan igual (mallas sin colisión).
- **Pasillos:** todo hueco transitable > 2×radio del jugador + 2×safe_margin + 0,05 (con radio 0,3 y margen 0,001 → > 0,66 m); chaflán o espacio libre en las esquinas de los asientos para que no se forme trampa cóncava. (En nuestro plano: pasillo central 1,54 m, huecos entre asientos 1,8 m, hueco al fondo 2,2 m.)
- **Jugador (configuración de referencia):** cápsula radio 0,3, altura 1,8, base exactamente en el suelo; safe_margin 0,001; max_slides 6; wall_min_slide_angle 0,0; floor_max_angle 50°; floor_snap_length 0,1; floor_stop_on_slope true; slide_on_ceiling false.
- Se MANTIENE el deslizamiento asistido del jugador como red de seguridad (solo actúa si el avance real muere contra una pared; patrón probado en otro juego de la casa).

## Lo que se elimina
En el vagón 1: el suelo compartido construido con la función genérica de cajas (cuerpo propio por caja, grosor 0,12), y por cada asiento DOS cuerpos separados (base metálica con caja tope 0,22 y respaldo con su propio cuerpo/caja), reemplazados por la construcción nueva dedicada.

## Preguntas
1. ¿Qué riesgos ves en este plano de reconstrucción? ¿Algo que pueda REINTRODUCIR un atasco o crear uno nuevo (p. ej. la cápsula con margen 0,001 en esquinas asiento/pared, el solape cojín-respaldo, el suelo de 0,2 bajo una cápsula que cae)?
2. ¿Alguna alternativa o ajuste que recomiendes ANTES de construir (valores, orden de construcción, capas/máscaras)?
3. ¿Qué pruebas concretas harías TÚ para dar la zona por probada (casos, posiciones, direcciones de empuje)?
Responde en español, concreto y ordenado por riesgo.
