Aquí tienes la cacería de defectos en las rutas de la **Fase 11** y **Fase 12** antes de la ejecución de la batería de pruebas:

---

### HALLAZGO 1: Bloqueo del Freno por Prioridad Incondicional de `piedra_suelo` (Fase 11)
* **Archivo/Función:** `scripts/juego.gd` -> `_actualizar_contexto()`
* **Mecanismo del fallo:** Al disparar a los botones de la cabina (vagón 6), las piedras caen al suelo en `z ≈ z0 + LARGO - 0.10`. La palanca de freno está en `z ≈ z0 + LARGO - 0.55` (a menos de 45 cm). `_actualizar_contexto()` itera el grupo `"piedra_suelo"` en primer lugar y ejecuta un `return` incondicional si encuentra alguna piedra a menos de 2.3 m del jugador. Al acercarse a la palanca, `_contexto` se bloquea permanentemente en `"piedra_suelo"`. `ui_accion()` ejecuta la recogida de la piedra en lugar de `_tirar_freno()`, dejando la fase 11 atascada sin poder alcanzar el estado `"fin"`.
* **Prueba mínima:**
  ```gdscript
  juego._freno_listo = true
  var p = PiedraScript.new(); juego.add_child(p)
  p.add_to_group("piedra_suelo")
  p.global_position = juego._palanca_nodo.global_position + Vector3(0, 0.1, 0)
  juego.jugador.global_position = juego._palanca_nodo.global_position + Vector3(0, 0, -1.0)
  juego._actualizar_contexto()
  assert(juego._contexto.get("tipo") == "palanca", "FALLO: La piedra en el suelo bloqueó la interacción con la palanca")
  ```

---

### HALLAZGO 2: Discrepancia de Asignación de Mejoras en Vagones (Fase 11)
* **Archivo/Función:** `scripts/juego.gd` -> `_construir_recogidas()`
* **Mecanismo del fallo:** El diccionario `botin` asigna la `"liga"` a la clave `1` (vagón 2 en índice base 0) y la `"pila"` a la clave `2` (vagón 3). La especificación de la Fase 11 exige recoger la **liga reforzada en el vagón 3** (`v = 2`) y la **horquilla en el vagón 4** (`v = 3`). Al entrar al vagón 3, el botín interactuable generado es una pila y no la liga, provocando un fallo en la comprobación de inventario/resortera de la prueba.
* **Prueba mínima:**
  ```gdscript
  var item_v3 = ""
  for it in juego._interactuables:
      if it["tipo"] == "recogida" and it["vagon"] == 2 and it["item"] == "liga":
          item_v3 = it["item"]
  assert(item_v3 == "liga", "FALLO: El vagón 3 (índice 2) no contiene la liga reforzada")
  ```

---

### HALLAZGO 3: Reanimación de Puertas por Tweens no Cancelados tras el Bucle (Fase 12)
* **Archivo/Función:** `scripts/juego.gd` -> `_abrir_puerta()` y `_reiniciar_partida()`
* **Mecanismo del fallo:** `_abrir_puerta()` arranca un `Tween` de 1.15s sobre `nodo.position:x`. Si el jugador muere mientras una puerta se está abriendo, `_bucle()` invoca `_reiniciar_partida()`, que establece `position.x = 0.0` y `d["abierta"] = false`. Sin embargo, el `Tween` en ejecución NO se mata (`kill()`), por lo que continúa interpolateando `position.x` hasta `1.36` en segundo plano. La puerta se vuelve a abrir sola en el nuevo bucle a pesar de figurar como cerrada.
* **Prueba mínima:**
  ```gdscript
  juego._abrir_puerta(0) # Inicia Tween de 1.15s en puerta 0
  juego._bucle()         # Fuerza reinicio inmediato (position.x = 0.0)
  await get_tree().create_timer(1.2).timeout
  var nodo_puerta: Node3D = juego._puertas[0]["nodo"]
  assert(nodo_puerta.position.x == 0.0, "FALLO: El Tween activo abrió la puerta tras morir y reiniciar")
  ```

---

### HALLAZGO 4: Silencio Permanente del Tren tras Morir durante una Parada (Fase 12)
* **Archivo/Función:** `scripts/juego.gd` -> `_iniciar_parada()` y `_reiniciar_partida()`
* **Mecanismo del fallo:** Al activarse la parada de ratas, `_iniciar_parada()` ejecuta `_tren_player.stop()`. Si la rata mata al jugador durante la parada (escenario exacto de la Fase 12), `_bucle()` ejecuta `_reiniciar_partida()`, restableciendo `_parada_activa = false`, pero NUNCA vuelve a llamar a `_tren_player.play()`. El jugador despierta en el vagón 1 con el audio del tren completamente mudo.
* **Prueba mínima:**
  ```gdscript
  juego._iniciar_parada() # Detiene _tren_player
  juego._bucle()
  assert(juego._tren_player.playing, "FALLO: El audio ambiental del tren no se reactivó tras el bucle")
  ```

---

### HALLAZGO 5: Audio de Latido Persistente durante la Secuencia de Despertar (Fase 12)
* **Archivo/Función:** `scripts/juego.gd` -> `jugador_danado()` y `_reiniciar_partida()`
* **Mecanismo del fallo:** Al bajar la vida a 1, `_latido_player.play()` se activa. Al morir y dispararse `_bucle()`, `_reiniciar_partida()` restablece `vida = 100`, pero no ejecuta `_latido_player.stop()`. Como durante el estado `"desp"` no se procesa `_proceso_juego()`, el sonido de latido grave de agonía continúa reproduciéndose durante los 2.2 s de la animación de pestañeo del despertador a pesar de tener la vida al 100%.
* **Prueba mínima:**
  ```gdscript
  juego.jugador_danado(99, Vector3.ZERO) # Vida a 1, activa latido
  juego._bucle()
  assert(not juego._latido_player.playing, "FALLO: El latido cardíaco sigue sonando en el despertar a vida completa")
  ```

---

### HALLAZGO 6: Corrupción de Estado Lumínico por `await` en `_parpadeo_fuerte()` (Fases 11 y 12)
* **Archivo/Función:** `scripts/juego.gd` -> `_parpadeo_fuerte()` y `_al_tocar_boton()`
* **Mecanismo del fallo:** Tocar un botón fuera de orden llama a `_parpadeo_fuerte()`, que atenúa las luces a 0.2 y espera con `await get_tree().create_timer(0.16).timeout` a restaurarlas. Si durante esos 0.16 s el jugador muere o entra en apagón, la corrutina despierta *después* del cambio de estado y ejecuta `_restaurar_luces()`, forzando la energía de las luces a 1.15 en mitad de un apagón o alterando la luminosidad de la secuencia de despertar.
* **Prueba mínima:**
  ```gdscript
  juego._parpadeo_fuerte()
  juego.debug_acelerar_apagon()
  juego._actualizar_apagon(1.0) # Apagón activo: luces a 0.0
  await get_tree().create_timer(0.2).timeout # Expira el timer del parpadeo
  assert(juego._luces[0].light_energy == 0.0, "FALLO: _parpadeo_fuerte restauró luces en pleno apagón")
  ```