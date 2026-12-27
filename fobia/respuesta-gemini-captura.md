Aquí tienes la revisión técnica y de dirección de fotografía para `captura.gd`:

---

### 1. Riesgos de Capturas Vacías, Desenfoque y HUD

*   **Riesgo de congelamiento por Pausa (`SceneTree.paused`):**
    *   **Problema:** `create_timer(s)` respeta la pausa por defecto. Si la UI/intro pausa el árbol (`get_tree().paused = true`), el `await` se congelará indefinidamente.
    *   **Arreglo:** Usar `get_tree().create_timer(s, true, false, true)` (parámetro `process_always = true`).
*   **Captura 2 (Despertar) sin encuadre:**
    *   **Problema:** Se llama a `ui_jugar()` sin definir la orientación de la cámara. Puede tomar la foto mirando al techo/suelo según el estado inicial de la escena.
    *   **Arreglo:** Llamar a `_mirar_a(jug, Vector3(0, 1.2, 3.0))` antes del `_foto` para asegurar un plano medio del interior del vagón.
*   **Captura 5 (Ratas a oscuras sin linterna):**
    *   **Problema:** En la Captura 4 apagas la linterna con el segundo `juego.ui_luz()`. En la Captura 5 las ratas quedan en penumbra total; si sus ojos rojos no emiten suficiente luz, la captura saldrá negra.
    *   **Arreglo:** Dejar la linterna encendida para la foto de las ratas o colocar una luz tenue de ambiente puntual al soltarlas.
*   **Captura 6 (HUD y Retícula sobre el Maletín):**
    *   **Problema:** `ui_maletin()` abre la UI. Si la retícula central de disparo sigue visible en la capa superior del CanvasLayer, ensucia el plano del inventario.
    *   **Arreglo:** Ocultar la retícula (`juego.hud.reticula.hide()`) antes de la foto del maletín.

---

### 2. Riesgos de `await` y Bucles

*   **Tiempos muertos en bucles `while`:**
    *   **Problema:** Si `en_apagon_activo()` o `ratas_vivas()` no responden por un fallo de estado, el bucle consume los 4-5 s de tiempo límite sin forzar el estado.
    *   **Arreglo:** Tras el bucle `while`, forzar explícitamente la condición (ej. `if not juego.en_apagon_activo(): juego.debug_acelerar_apagon()`).

---

### 3. Mejoras de Encuadre y Narrativa de la Demo (~60 s)

Actualmente la demo dura **~38 s** y realiza cortes de cámara muy bruscos. Para alcanzar los 60 s con pulso cinematográfico:

1.  **Giro de cámara instantáneo en Vagón 2:**
    *   *Problema:* `jug.rotation.y = PI` hace un "teleport" de ángulo que rompe la fluidez en `--write-movie`.
    *   *Arreglo:* Interpolar la rotación horizontal (vía `Tween` de 0.6 s) antes de avanzar.
2.  **Luz en el combate de ratas:**
    *   *Problema:* El jugador combate a las ratas a ciegas.
    *   *Arreglo:* Encender la linterna justo al escuchar las ratas (`ui_luz()`). El barrido de luz buscando siluetas en el suelo aporta tensión visual.
3.  **Ajuste del arco narrativo (Pacing ~60 s):**
    *   **Intro/Despertar (0-12 s):** Dar 2 s de pausa visual con párpados a medio abrir mirando la iluminación parpadeante del techo.
    *   **Cartel y Disparos (12-28 s):** Al enfocar los botones, realizar un pequeño *pitch* suave de cámara antes de disparar.
    *   **Apagón y Emboscada (28-48 s):** Activar la linterna, mantener 2 s de silencio y tensión antes de soltar la oleada de ratas.
    *   **Escape al Vagón 2 (48-60 s):** Abrir la puerta, mirar brevemente el pasillo oscuro del vagón 2, y avanzar hacia el fondo mientras los créditos/logo de cierre entran en pantalla.