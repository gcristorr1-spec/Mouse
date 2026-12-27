# VAGÓN 0 — muestra v0.1.0 (2026-12-26)

Muestra jugable aprobada para construir: vagón 1 + transición piscina.
No apilar vagón 3 / vagón 0 / viejo hasta veredicto de Darrin.

## Contenido
- Vagón 1: 10 dormidos sentados respirando, rostros difuminados con velo
  de niebla (misterio), cristales con niebla densa (nada afuera), reloj 03:33.
- Objetos: nota 1 (ELENA), llave bajo asiento, maleta cerrada -> nota 2
  (03:33, agua roja), nota 3 (tres preguntas del viejo). Puerta abre con
  3 notas + maleta.
- Piscina: pasillo central, agua shader azul->roja en ciclo, sombras que
  nadan, 5 monstruos de pura neblina/humo (partículas) con dos ojos
  brillantes rojos y garras de humo; fuera del centro o lento con agua
  roja = te atrapan, humo y despiertas en vagón 1 (conservas objetos).
- Voz radio guía Abel (Kokoro em_santa + efecto radio ffmpeg): intro,
  nota, llave, puerta, piscina, atrapado, final. Subtítulos en pantalla.
- Fin de muestra en puerta VAGÓN 3.

## Capas / efectos (de FOBIA, sin descargar nada, sin pagar)
1. Escena procedural 1u=1m, cámara física, joystick+arrastre+botones.
2. PBR albedo/normal/roughness/AO, humedad specular sutil, óxido/telarañas.
3. Niebla, haces de luz, nubes volumétricas tras cristales, tonemap fílmico.
4. Colisiones Jolt, IA estados monstruos/dormidos, audio posicional agua.
5. Calidad BAJA/FLUIDA/ALTA autodetectada + red FPS, culling por distancia,
   partículas GPU escaladas, desenfoque de movimiento (FOV+velo; BAJA off).
Honesto: niebla volumétrica real no existe en GL Compatibility gama baja;
se usa niebla de profundidad + capas de humo, sin fingir.

## Verificación
- Autotest táctil real (Xvfb, joystick/toques inyectados, sin teletransporte
  en la ruta): 28/28 OK — menú, LUZ un toque=un cambio, giro, colisión
  pared, nota1/llave/maleta/nota2/nota3/puerta a pie, piscina corriendo
  por el centro, fin de muestra.
- APK firmado v2+v3 verificado, org.ministerio.vagon0 v0.1.0, 30 MB.
  Drive: https://drive.google.com/file/d/1S5e7CpmZ0wk6n7hHPbAvv6sBWB1QmsWn/view?usp=drivesdk
- Capturas reales: your_files/vagon0-{vagon1,dormidos,piscina,monstruo}.png
- Demo 18 s faststart desde capturas reales + voz radio:
  your_files/vagon0-demo-whatsapp.mp4 (render casa sin GPU; no es FPS teléfono)
- FPS real en Redmi/Tecno: SIN MEDIR. Espera veredicto de Darrin.

## v0.1.1 — intro + menú + logo + look concepto (2026-12-26 noche)
- Intro jugable 6,5 s saltable con un toque: 0 de neón rojo (como el logo)
  parpadea y enciende en la oscuridad, el tren sale del 0 hacia la cámara
  con faro y ventanas ámbar, ambos desaparecen, logo + VAGÓN 0, menú.
- Menú principal tras intro sobre el logo (tren/niebla): JUGAR, CALIDAD
  (BAJA/FLUIDA/ALTA), SONIDO (sí/no), SALIR. Un toque = una acción;
  calidad y sonido se guardan en user://ajustes.cfg.
- Logo de Darrin (locomotora en el 0 rojo) en intro, menú, icono APK y
  boot splash.
- Look imagen concepto: asientos verde oscuro, madera/metal cálido, luz
  ámbar, niebla azulada en vidrios.
- Desgaste visible: asientos rotos con espuma, óxido chorreando, pintura
  pelada, humedad brillante en suelo, arañazos.
- Vibración mínima del tren: cámara, dormidos y objetos (equipaje, maleta,
  notas) tambaleo sutil sincronizado 2,1 rad/s, sin marear.
- Autotest táctil real: 36/36 OK (intro, salto, menú, CALIDAD/SONIDO un
  toque, JUGAR, ruta completa, piscina, fin).
- APK firmado v2+v3 verificado, org.ministerio.vagon0 v0.1.1 (code 2),
  33.986.003 bytes. Drive:
  https://drive.google.com/file/d/1egTVosImly0WypQdDL3gdbmULU_CETTg/view?usp=drivesdk
- Video intro WhatsApp 6,7 s faststart: your_files/vagon0-intro-whatsapp.mp4
  Capturas: vagon0-intro-neon.png, vagon0-intro-tren.png, vagon0-menu.png
- FPS real en Redmi: SIN MEDIR. Espera veredicto de Darrin.

## v1.0.0 — juego completo + texturas Darrin + 12 técnicas (2026-12-27)
- Texturas de Darrin aplicadas PBR (albedo/normal/roughness/AO, tile sin
  costura por crossfade): panel verde pelado en paredes, tela patrón
  rojo/azul en asientos, cuero oscuro en maleta/equipaje/cajas vagón 0.
- Vagón 3: dormidos, letras tras asientos en orden = DESPIERTA, pantalla
  de claves táctil A-Z/Ñ (3 fallos = humo y reinicio en vagón 1).
- Vagón 0: oscuridad total (ambiente 0.06), linterna automática al entrar,
  obstáculos de cuero, puertas selladas con 0, lámpara y viejo en silla de
  madera con 3 preguntas/opciones (ELENA / 03:33 / agua roja, de las notas).
  Fallo = humo te consume y despiertas en vagón 1 conservando notas/clave.
  Acierto total = final DESPERTASTE + JUGAR OTRA VEZ.
- apply_all_12_techniques(mobile_safe=true): noise procedural, normal,
  roughness, AO, SSS aprox. shader/rim (Compatibility; SSS real Forward+),
  caustics, fresnel, emissive+bloom, sombras direccionales (ALTA),
  reflection probes vagón1/piscina (UPDATE_ONCE), fog, ACES. Reflejo
  planar SubViewport 256 solo piscina en ALTA. BAJA apaga bloom/sondas/dir.
- Voces radio nuevas: vagon3, claveok, vagon0oscuro (Kokoro em_santa).
- APK firmado v2+v3 verificado, org.ministerio.vagon0 v1.0.0 code 3,
  42.085.183 bytes. Drive:
  https://drive.google.com/file/d/1hDYoT-xfYd4jMM27cAKy_XaFx8ASsf3z/view?usp=drivesdk
- Capturas: vagon0-{vagon1,dormidos,piscina,monstruo,vagon3,clave,vagon0,viejo}.png
  Demo 18 s faststart: your_files/vagon0-demo-completo-whatsapp.mp4
- FPS real en Redmi: SIN MEDIR. Espera veredicto de Darrin.

## v1.0.1 — rostros glitch + cuerpos reales + objetos (2026-12-27)
- Aprobada por Darrin («Si») tras preview. Dormidos vagón 1 rostro pálido
  borroso glitch; vagón 3 dos rostros de grito alternando; viejo ojos rojos.
  Rostros recreados en casa al estilo de las referencias (sin copiar stock
  ni marcas de agua).
- Cuerpos reales sentados (torso/hombros/brazos/codo/manos con dedos/
  piernas/ropa), nada de cilindros.
- DESPERTAR cinético: rostro convulsionando glitch fuerte + sacudida de
  cámara del jugador, luego duerme.
- Cartas papel viejo cursiva legible sin caja de texto; llave y maletín
  grandes en pantalla, maletín se abre animado con la nota dentro.
- Letras DESPIERTA desgastadas tras asientos vagón 3.
- Viñeta de sueño: bordes blur/oscuros con pulso, centro nítido (BAJA
  viñeta barata sin blur de pantalla).
- Foto antigua exacta aprobada por Darrin (viejo junto al tren B/N,
  media-generation-...3dee5261...webp, verificada pixel a pixel contra
  textures/foto_viejo_tren.png) como objeto encontrable en vagón 3,
  pantalla completa al mirarla. Recaptura: your_files/vagon0-foto.png.
- Autotest táctil real ruta completa: 66/66 OK, 0 fallos (intro, menú,
  notas/llave/maletín, piscina corriendo, vagón 3, clave incorrecta y
  correcta táctil, vagón 0, viejo fallo+humo+reinicio, segunda vuelta,
  3 respuestas, final).
- APK firmado v2+v3 verificado, org.ministerio.vagon0 v1.0.1 code 4,
  50.507.256 bytes, instala encima. Drive:
  https://drive.google.com/file/d/15nkcDsDqlwAlI4zV-PT-xFHTsXU26uwI/view?usp=drivesdk
- Capturas: vagon0-{rostros,rostros3,despertar,carta,llave,maletin,viejo,foto}.png
- FPS real en Redmi: SIN MEDIR. Espera veredicto de Darrin.
