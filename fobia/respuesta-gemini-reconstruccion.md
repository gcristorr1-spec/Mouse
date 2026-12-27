http: 200
El plan de reconstrucción es una mejora sustancial respecto al parche anterior: simplifica drásticamente el árbol de física, elimina mallas cóncavas y aprovecha primitivas puras (`BoxShape3D`), lo cual es óptimo para `gl_compatibility` en Android.

A continuación se analizan los riesgos, los ajustes recomendados y la batería de pruebas requerida.

---

## 1. Riesgos de la reconstrucción (Ordenados de mayor a menor gravedad)

### 🔴 Riesgo 1 (CRÍTICO): `safe_margin = 0.001` combinado con esquinas ortogonales (90°) en Android a bajo FPS
* **El problema:** Un `safe_margin` tan estrecho (0,001 m = 1 mm) es excelente en escritorio a 60+ FPS constante, pero en dispositivos móviles de gama baja con caídas de framerate (30 FPS o menos), el paso de física (`delta`) aumenta. El jugador puede penetrar la cara del `BoxShape3D` más allá del margen de seguridad antes de que `move_and_slide()` detecte la colisión.
* **Resultado:** Si el empuje es diagonal hacia una esquina a 90° del asiento, la normal devuelta por GodotPhysics oscilará o perderá su componente tangencial, **recreando exactamente el atasco histórico**.

### 🟠 Riesgo 2 (MEDIO-ALTO): Costuras internas ("Internal Edge Bug") si se usan múltiples `StaticBody3D` adyacentes
* **El problema:** Definir "cada asiento en su propio `StaticBody3D`" significa que si dos asientos están juntos o si un asiento toca la pared del vagón, habrá dos `StaticBody3D` cuyos `BoxShape3D` estarán alineados cara con cara.
* **Resultado:** GodotPhysics a veces detecta la arista de separación entre dos `StaticBody3D` independientes como un "muro vertical obstáculo", haciendo que el jugador se frene en seco mientras camina pegado al lateral de los asientos.

### 🟡 Riesgo 3 (MEDIO): Escalón frontal de 0,22 m y respuesta de la cápsula
* **El problema:** La base de la cápsula está en $y=0$ y la cara superior del cojín a $y=0,22$. Si el jugador camina de frente contra el cojín, la cápsula colisiona contra una pared vertical de 22 cm.
* **Resultado:** Con `floor_stop_on_slope = true` y sin configuración explícita de escalones (Step Height), el jugador no subirá al asiento (lo cual suele ser deseado), pero si el empuje tiene un ángulo leve (~5° a 15° respecto a la perpendicular), GodotPhysics puede anular el deslizamiento lateral por fricción numérica contra la arista viva del cojín.

### 🟢 Riesgo 4 (BAJO): Solape cojín-respaldo (1–2 cm)
* **El problema:** El solape entre el cojín y el respaldo **NO genera problemas de física** si ambos `BoxShape3D` pertenecen al mismo `StaticBody3D` (el motor los trata como una sola unión cóncava/convexa). El único riesgo es si la cara inferior del respaldo sobresale hacia afuera creando una solapa expuesta donde el jugador pueda "enganchar" la cabeza al agacharse.

---

## 2. Ajustes y recomendaciones ANTES de construir

1. **Subir el `safe_margin` a `0.005` (o mínimo `0.003`):**
   * *Por qué:* En Android gama baja, 0,001 deja cero margen para fluctuaciones de framerate. 0,005 es el estándar de Godot 4 para `CharacterBody3D` y previene penetraciones en primitivas `BoxShape3D`.

2. **Agrupar asientos contiguos en el mismo `StaticBody3D`:**
   * En lugar de 1 `StaticBody3D` por cada asiento individual, usa **un solo `StaticBody3D` por bloque/fila de asientos** (conteniendo los 2 `BoxShape3D` de cada asiento de esa fila). Esto elimina las costuras internas entre asientos adyacentes.

3. **"Inset" ligero de las cajas de colisión respecto a la malla (1 cm):**
   * Haz que las `BoxShape3D` de los asientos sean **1 o 2 cm más estrechas** que la malla visual en los bordes que dan al pasillo. Esto evita que el colisionador de la cápsula choque contra la arista viva antes de que el jugador sienta visualmente que ha tocado el banco.

4. **Capas de colisión (Collision Layers):**
   * Asignar el Suelo y Asientos a la Layer 1 (`World`).
   * Asegurarse de que las mallas visuales tengan `Use Collision` desactivado por completo y no tengan nodos de colisión hijos residuales.

---

## 3. Batería de Pruebas de Validación (Protocolo)

Para dar la zona por validada de forma definitiva, ejecuta las siguientes 4 pruebas en editor y en build de Android:

### Prueba 1: Empuje en arista trampa (El caso del atasco histórico)
* **Posición:** Tpe al punto `(1.05, Y, 10.2)` pegado a la esquina del banco.
* **Acción:** Mantener presionado el joystick/teclado en empuje diagonal (45°) contra la esquina donde se unen el frontal y el lateral del cojín.
* **Resultado esperado:** El jugador debe deslizarse suavemente hacia el pasillo sin quedarse vibrando o congelado en el sitio.

### Prueba 2: Prueba de estrés a bajo FPS (Fuerza bruta)
* **Configuración:** Activar en Godot `Engine.max_fps = 25` (para simular caída extrema en Android).
* **Acción:** Caminar rozando a máxima velocidad toda la fila de bancos de ida y vuelta, pegado completamente al lateral.
* **Resultado esperado:** Cero micro-tirones o bloqueos ("stuttering" de física) en las uniones entre asientos o con las paredes.

### Prueba 3: Roce en ángulo agudo "Pared-Respaldo"
* **Posición:** En el espacio entre el respaldo del asiento y la pared lateral del vagón.
* **Acción:** Caminar hacia la cuña/esquina interior que forman el respaldo y la pared.
* **Resultado esperado:** La cápsula debe ser rechazada gradualmente hacia afuera y no quedar "atrapada" en el vértice cóncavo.

### Prueba 4: Caída libre sobre arista
* **Acción:** Saltar desde la parte superior del respaldo hacia el suelo cayendo justo en el borde del cojín ($y=0,22$).
* **Resultado esperado:** Caída limpia al suelo ($y=0$) sin engancharse en el solape cojín-respaldo ni quedar flotando sobre la arista del cojín.
