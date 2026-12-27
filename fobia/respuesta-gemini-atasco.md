Aquí tienes el análisis técnico de física basado en el dossier y la telemetría proporcionada.

---

### 1. Hipótesis de causa raíz (ordenadas por probabilidad)

#### Hipótesis 1 (PROBABILIDAD ALTA ~65%): Fallo de proyección tangencial en `GodotPhysics3D` por penetración profunda y normal degenerada de `CylinderShape3D`
* **Mecanismo exacto:** El solver de `GodotPhysics3D` (el motor de física por defecto, no Jolt) procesa las colisiones cilindro-caja en varias pasadas de depenetración y proyección. En el **Caso C**, la penetración es de **0,020 m** (justo igual al `safe_margin=0,02`). Cuando el cuerpo ya está dentro de la superficie, la matemática de `move_and_slide()` calcula el vector de deslizamiento proyectando la velocidad sobre el plano tangente: $\vec{v}_{slide} = \vec{v} - (\vec{v} \cdot \vec{n})\vec{n}$. Sin embargo, debido a cómo `GodotPhysics` calcula las normales de contacto en las aristas/caras del `CylinderShape3D`, la normal devuelta no es un vector puro $(0,0,1)$, sino que incluye una componente espuria en $X$ o $Y$ provocada por la penetración en la base del cilindro. Si el solver interpreta que cualquier movimiento en $+X$ incrementará la penetración en la arista, el solver **cancela por completo la velocidad tangencial**.
* **Evidencia a favor (demoledora):** 
  - **Caso C:** Un solo contacto con la pared ($n=(0,0,1)$). Deseada: $(0.37, 0, -3.08)$. Real: $(0, -0.35, 0)$. ¡La velocidad tangencial en $+X$ ($0.37$ m/s) desapareció por completo teniendo una sola pared libre a un lado! Esto prueba que no es un problema de esquina o rincón, sino de resolución de un solo plano en `GodotPhysics`.
* **Evidencia en contra:** Ninguna dentro del dossier.

#### Hipótesis 2 (PROBABILIDAD MEDIA ~25%): Trampa de gravedad continua + Floor Snap en el borde del suelo/banco ("Micro-hundimiento")
* **Mecanismo exacto:** Al estar en el suelo (`is_on_floor() = true`), aplicas `velocity.y = -0.6` en cada frame para mantener al jugador pegado. Esto mete el cilindro **$-0,006$ m bajo la cota $y=0$** (como confirma tu sonda). Al ejecutar `move_and_slide()`, el solver intenta resolver dos contactos simultáneos: el suelo ($y=0$, normal subiendo) y la caja baja del banco ($y=0.11\text{ a }0.22$). La esquina inferior del cilindro se encuentra *atrapada por debajo del borde superior del suelo/banco*. La proyección combinada de la normal del suelo + la normal de la caja crea una cuña virtual cuyo espacio libre de solución para el movimiento horizontal es nulo.
* **Evidencia a favor:** 
  - El temblor vertical medido ($y = -0,006$).
  - Ocurre específicamente en cajas de colisión bajas (bancos con tope a $y=0.22$).
* **Evidencia en contra:** Si fuera solo esto, la re-forma a cilindro o el ajuste de cajas habría al menos mitigado el problema en el punto exacto, pero solo lo desplazó.

#### Hipótesis 3 (PROBABILIDAD BAJA ~10%): Bucle de oscilación por despenetrador en esquinas cóncavas (Caso B específico)
* **Mecanismo exacto:** En una esquina de 90° (Pared + Banco), el marco de física intenta depenetrar de la Pared A proyectando hacia $+X$. Al proyectar hacia $+X$, el cuerpo se introduce $0,035$ m en la Pared B. En el siguiente frame, depenetra de la Pared B proyectando hacia $+Z$, re-encajándolo en la Pared A. El `safe_margin` de $0,02$ m es del mismo orden de magnitud que la penetración ($0,020$ m), creando un atractor caótico en el solver.
* **Evidencia a favor:** **Caso B:** Oscilación de $3,5$ cm detectada donde el movimiento del frame deshacía la salida del anterior.
* **Evidencia en contra:** Explica el Caso B, pero **no explica el Caso C** (donde hay una sola pared y ningún rincón). Por tanto, es una consecuencia o agravante, no la causa raíz primaria.

---

### 2. Pruebas concretas para confirmar o descartar

#### Prueba 1: Intercambio de motor de física (Para confirmar Hipótesis 1)
* **Qué medir:** Cambia temporalmente el motor de física del proyecto a **GodotJolt** (o activa Jolt 3D en Godot 4.x). Ejecuta los casos B y C **sin el script de arreglo asistido**.
* **Criterio de parada:** Si con Jolt los casos B y C se resuelven al 100% de forma nativa, la causa raíz es **un bug/limitación matemática del solver `GodotPhysics3D`** al resolver tangentes con `CylinderShape3D`.

#### Prueba 2: Eliminación de fuerza descendente y Snap (Para aislar Hipótesis 2)
* **Qué medir:** En la posición de atasco del Caso C, fuerza por código `velocity.y = 0.0` (sin el $-0.6$) y pon `floor_snap_length = 0.0` durante 1 segundo.
* **Criterio de confirmación:** Si el jugador instantáneamente desliza en $+X$ a $0,37$ m/s, el atasco lo provoca el empaquetado de la gravedad negativa contra el borde del suelo/caja.

#### Prueba 3: Inspección vectorial de la normal devuelta (Para diagnosticar la falla del solver)
* **Qué medir:** En el Caso C, imprime en consola `get_slide_collision(0).get_normal()` frame a frame.
* **Criterio:** Si el banco es una pared pura alineada en $Z$, la normal debería ser estricta $(0, 0, 1)$. Si la consola imprime valores como $(0.12, -0.05, 0.98)$, la normal está contaminada por la colisión de la arista base del cilindro, explicando matemáticamente por qué la velocidad tangencial en $X$ se anula.

---

### 3. Juicio del Arreglo Medido ("Deslizamiento Asistido")

#### ¿Esconde el síntoma o ataca la causa?
**Esconde el síntoma a nivel de motor, pero es la solución pragmática correcta a nivel de producción.** 
La causa raíz real está en el código C++ del solver de `GodotPhysics3D`. A menos que recompiles el motor o cambies a Jolt, no puedes "arreglar la causa" desde GDScript. Tu script actúa como un *steering controller* o *custom solver override* para esquinas muertas.

#### Riesgos detectados en el arreglo
1. **Riesgo de atravesar paredes (Tunneling/Ghosting):** Al aplicar manualmente la componente tangencial empujando contra las normales sin pasar por el filtro de fricción/respuesta estándar de `move_and_slide()`, si el jugador encuentra una pared en ángulo agudo (< 90°), la proyección asistida podría meter al jugador dentro de una geometría fina.
2. **"Efecto Imán" o Bloqueo de Control (State Lockout):** Mantener la dirección fijada por hasta **4 segundos** (condición 2) es un tiempo infinitamente largo en un FPS. Si el jugador intenta alejarse intencionadamente de la pared en el segundo 1, pero la entrada se interpreta dentro de la ventana de rodeo, sentirá que el control "flota" o no responde.
3. **Costo de CPU en móviles (Gama baja):** Re-calcular proyecciones tangenciales contra *todas* las normales de contacto más giros crudos/proyectados ($\pm 0,7, \pm 1,5$ rad) añade múltiples llamadas a la API de física por frame solo cuando se detecta el atasco. Si entra en bucle de intento/fallo, genera micro-stuttering en Android.

#### Mitigaciones y prueba adicional de blindaje

* **Mitigación 1 (Reducción de Timeout):** Reduce el tiempo máximo de rodeo guiado de **4,0 s a 0,3 - 0,5 s**. En FPS, cualquier asistencia de deslizamiento debe ser imperceptible (micro-impulsos).
* **Mitigación 2 (Validación con `test_motion`):** Antes de aplicar el movimiento asistido de forma definitiva, valida el vector con `CharacterBody3D.test_motion()`. Si `test_motion()` reporta una colisión con profundidad de penetración mayor a $0,01$ m en la trayectoria asistida, **aborta el rodeo** para evitar traspasar geometrías.

#### Prueba adicional para blindar el arreglo (La "Prueba del Vaciado"):
* **Escenario:** Pon al jugador en una esquina interior aguda (un rincón de 45° entre un mueble y la pared).
* **Acción:** Presiona la palanca exactamente hacia la arista del rincón y mantén durante 5 segundos.
* **Verificación:** Revisa que el sistema asistido no alterne infinitamente entre las dos paredes ni termine "traspasando" el vértice hacia el exterior del vagón.

---

### 4. Apuesta por UNA Causa Raíz

Si tengo que apostar todo a una sola causa: **Apuesto a la Hipótesis 1: La degradación del cálculo de normales de `CylinderShape3D` en `GodotPhysics3D` bajo penetración activa.**

**Por qué:** 
El **Caso C** es la prueba matemática irrefutable. En un entorno físico sano, una velocidad deseada en diagonal $(0,37, 0, -3,08)$ contra una superficie única cuya normal es $(0,0,1)$ **DEBE** derivar en una velocidad resultante de $(0,37, 0, 0)$. El componente $X$ es absolutamente ortogonal a la normal de la pared; ningún rozamiento o proyección vectorial válida puede convertir $0,37$ en $0,00$. 

La única razón por la que $X$ se vuelve cero en `GodotPhysics` es porque la arista inferior de la forma cilindro (que no tiene bisel o *bevel* nativo) se hunde $0,020$ m en el suelo/cara del banco. El algoritmo SAT (*Separating Axis Theorem*) del motor genera una normal de contacto **errada y contaminada** en el plano $X$. El solver interno cree que el jugador se está empujando *hacia dentro* de la pared cuando intenta moverse en $+X$, anulando el movimiento por seguridad. Tu script asistido funciona justamente porque anula la normal contaminada del motor y fuerza la matemática vectorial correcta desde fuera.