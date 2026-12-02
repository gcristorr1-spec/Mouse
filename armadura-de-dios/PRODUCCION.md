# ARMADURA DE DIOS — Producción (juego Godot 2D pixel art)

Encargo de Darrin (orden #18, 2026-12-02). Plataformas 2D pixel art, tema Efesios 6.
Título de trabajo: «ARMADURA DE DIOS» (renombrable). Paquete: org.ministerio.armaduradedios.

## Textos RVR1960 VERIFICADOS en Bible Gateway (2026-12-02, Efesios 6:13-17)
- 6:13 «Por tanto, tomad toda la armadura de Dios, para que podáis resistir en el día malo, y habiendo acabado todo, estar firmes.»
- 6:14 «Estad, pues, firmes, ceñidos vuestros lomos con la verdad, y vestidos con la coraza de justicia,»
- 6:15 «y calzados los pies con el apresto del evangelio de la paz.»
- 6:16 «Sobre todo, tomad el escudo de la fe, con que podáis apagar todos los dardos de fuego del maligno.»
- 6:17 «Y tomad el yelmo de la salvación, y la espada del Espíritu, que es la palabra de Dios;»

## Diseño fijado
- 3 mundos: 1 Bosque, 2 Ruinas del castillo, 3 Montaña de fuego. Dragón jefe al final de cada uno (3 variantes; el 3º es el gran dragón).
- Piezas: M1 → Escudo de la fe (bloqueo real). M2 → Coraza de justicia + Yelmo de la salvación (+1 corazón, sprite con armadura). M3 → Cinturón de la verdad + Calzado del evangelio de la paz + victoria con Ef 6:13.
- Enemigos: esqueletos, duendes, murciélagos. Sin sangre (destello al caer).
- Sistemas: menú principal (Jugar / Continuar si hay partida / Créditos), guardado en user:// (autoguardado por mundo + Guardar en pausa), pausa real (get_tree().paused), game over, victoria.
- Controles: teclado + táctil; los botones táctiles actúan sobre las MISMAS acciones Input (lección Emmanuel: pruebas por el camino real, sin teletransportes).
- Orientación Sensor Landscape; stretch canvas_items, aspect expand.

## Contrato de assets (sprites/, PNG con nearest)
Caballero 32x32 por frame, tiras horizontales:
- knight_a_idle.png(2f) knight_a_run.png(4f) knight_a_jump.png(2f) knight_a_attack.png(3f) knight_a_block.png(1f) knight_a_hurt.png(1f)  [sin coraza]
- knight_b_* mismas tiras [con coraza dorada + yelmo]
- skeleton.png(2f, 24x32) goblin.png(2f, 24x28) bat.png(2f, 24x16)
- dragon1.png dragon2.png dragon3.png (2f alas, ~128x96)
- fireball.png(16x16) coin.png(2f, 12x12) heart.png(14x14) heart_empty.png(14x14)
- icon_cinturon.png icon_coraza.png icon_calzado.png icon_escudo.png icon_yelmo.png icon_espada.png (24x24)
- tile_bosque.png tile_ruinas.png tile_fuego.png (48x16: [superficie, relleno, plataforma])
- bg_bosque_lejos.png bg_bosque_cerca.png bg_ruinas_lejos.png bg_ruinas_cerca.png bg_fuego_lejos.png bg_fuego_cerca.png (480x270)
Audio (audio/): sword.wav hit.wav coin.wav jump.wav fire.wav hurt.wav victory.wav click.wav music.wav (bucle chiptune)

## Estado
- [x] Arte pixel art
- [x] Audio
- [x] Código del juego
- [x] Autotest (camino real de entrada) — AUTOTEST_PASS (2026-12-02): f guardar/cargar (monedas=37, escudo, mundo 2) OK; a derecha dx=110px; b salto sale y cae; c enemigo terrestre muere a espadazos; d escudo bloquea fireball sin daño; e pausa on/off por evento de entrada real; g bot llega a la arena del dragón en 25,4 s (<90 s); h espadazo reduce vida del dragón 6→5.
- [x] Capturas revisadas (menu.png, mundo1_hud.png, pausa.png, tarjeta_escudo.png, dragon1.png en capturas/, 960x540) — corregidos: botones táctiles derechos con texto cortado (ensanchados, fuente 11) y barra del dragón sin porcentaje.
- [x] Exportación Android + verificación aapt2/apksigner

## Entrega (2026-12-02)
- APK: ~/workspace/your_files/armadura-de-dios.apk (copia en la carpeta del proyecto), 28.693.346 bytes (~28 MB), MD5 00a5ed821f180ad4e2613512b3c811c4.
- aapt2 dump badging: paquete org.ministerio.armaduradedios, etiqueta «Armadura de Dios», sdkVersion 24, native-code arm64-v8a; manifiesto screenOrientation=11 (landscape). apksigner verify: Verifies (v2 y v3, firma debug androiddebugkey).
- Jugable: menú (Jugar/Continuar/selector de mundo/Créditos), 3 mundos procedurales (~3.680 px c/u) con parallax, enemigos (esqueleto/duende/murciélago), dragón jefe por mundo (vida 6/9/14, fireballs), piezas con habilidades reales (escudo bloquea — Ef 6:16; coraza+yelmo = 4 corazones y sprite b; cinturón+calzado y victoria con Ef 6:13), guardado JSON con autoguardado por mundo y Guardar en pausa, game over, controles teclado + táctiles por el mismo camino Input, música en bucle -18 dB y efectos.

## Límites honestos
- Firma debug (no de publicación); icono por defecto de Godot.
- Los huecos del suelo son zanjas de 1 tile (no fosos sin fondo) para que el recorrido sea siempre completable.
- El dragón vuela bajo (alcanzable con la espada, con salto si hace falta); su arena se cierra al entrar.
- Niveles generados por datos procedurales (filas de texto generadas en código), no diseñados a mano tile a tile.
