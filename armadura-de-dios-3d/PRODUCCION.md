# ARMADURA DE DIOS 3D — PRUEBA CORTA (producción)

Orden #19 de Darrin (2026-12-02). Prototipo jugable de UN nivel en 3D pixel art
con cámara diagonal, para aprobar el estilo antes del juego completo.
Paquete: org.ministerio.armaduradedios3d · Etiqueta: «Armadura de Dios 3D — Prueba».
Proyecto 2D de referencia: ~/workspace/equipo-blender-adobe/armadura-de-dios/.

## Alcance fijado (solo la prueba)
- Claro de bosque 3D: movimiento en el plano X/Z, árboles y rocas en bloques,
  3 plataformas a distinta altura, camino a una arena final.
- Estilo 3D pixel art: modelos low-poly por código + texturas pixel art por
  código (PIL, nearest). Caballero = el mismo de la 2D (armadura azul/plata,
  yelmo con penacho rojo, espada y escudo) recreado en 3D.
- Cámara diagonal fija: yaw 45°, pitch 40°, sigue suave al caballero.
- Mecánicas: (1) movimiento + salto, (2) espadazo, (3) GUARDIA con la espada
  (bloquea cuerpo a cuerpo frontal), (4) ESPADA LANZADA que vuelve (daña ida y
  vuelta), (5) ESCUDO de la fe desde el inicio (bloquea bolas de fuego).
- Enemigos: 4 esqueletos patrulla/ataque + 1 dragón pequeño (fuego cada ~2 s,
  10 de vida) en la arena.
- HUD mínimo: 3 corazones, iconos de espada/escudo, vida del dragón, pantalla
  «¡Prueba superada!». SIN menú/guardado/pausa (ya probados en la 2D).
- Controles: WASD/flechas (plano, relativos a cámara), Espacio salto, J espada,
  K lanzar, L guardia, C escudo + táctiles (joystick + 5 botones) sobre las
  MISMAS acciones Input.

## Estado
- [x] Texturas pixel art generadas (generar_texturas.py, 18 PNG)
- [x] Código: mundo, caballero, esqueleto, dragón, bola de fuego, espada lanzada, joystick, HUD
- [x] Autotest por el camino real de entrada — AUTOTEST_PASS
- [x] Capturas leídas y corregidas (alas del dragón, etiqueta de vida, encuadres)
- [x] Clip demo grabado (--write-movie): capturas/demo.mp4 (26,3 s)
- [x] APK exportado y verificado (aapt2/apksigner)

## Resultados reales (2026-12-02)
- AUTOTEST_PASS (Xvfb + Compatibility, camino real de entrada, sin teletransportes):
  movimiento 3,74 m en 0,6 s · salto de 1,75 m con regreso al suelo · guardia con
  la espada bloqueó el golpe de un esqueleto sin perder corazón · el esqueleto
  cayó a espadazos · la espada lanzada dañó a un esqueleto y VOLVIÓ a la mano ·
  el escudo de la fe bloqueó bolas de fuego reales sin daño de fuego · el dragón
  recibió daño de la espada lanzada a la ida Y a la vuelta (vida 10 → 8).
- Capturas en capturas/: 01_general.png (vista diagonal), 02_guardia.png,
  03_espada_vuelo.png (icono de espada atenuado en el HUD mientras vuela),
  04_dragon.png (escudo alzado, bola de fuego en vuelo, «🐉 Dragón: 10/10»).
- Clip: capturas/demo.mp4 — 26,3 s, 960×540, partida automática del bot de
  pruebas (juega de forma imperfecta: pierde corazones; es evidencia, no tráiler).
- APK: ~/workspace/your_files/armadura-de-dios-3d-prueba.apk — 28.773.217 bytes,
  MD5 714677cdc539e0286fde44394fbe60ae. aapt2: paquete
  org.ministerio.armaduradedios3d, etiqueta «Armadura de Dios 3D — Prueba»,
  minSdk 24, arm64-v8a, orientación Sensor Landscape (preset = 4, misma cadena
  verificada de la 2D). apksigner: firma DEBUG válida (CN=Android Debug).
  Nota: la exportación debe hacerse con --export-debug; con --export-release
  Godot busca un keystore de release inexistente y firma mal.
- Incidencias corregidas en el camino: alas del dragón reducidas/oscurecidas
  (se leían como losas magenta); etiqueta de vida del dragón con referencia
  directa (find_child no la encontraba al ser nodo creado en tiempo de
  ejecución) y color legible sobre el cielo.

## Límites de la prueba
- Sin menú, guardado ni pausa (a propósito: ya están probados en la versión 2D).
- Sin música ni efectos de sonido; sin versión dorada de la armadura.
- Animación procedural sencilla (balanceo de piernas, brazos por código).
- El dragón es estático en su arena (gira la cabeza y escupe fuego); los
  esqueletos patrullan rutas fijas. Un solo nivel corto.
- Firma debug e icono por defecto de Godot.
