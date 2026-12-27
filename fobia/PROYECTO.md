# FOBIA — Diseño del juego (órdenes de Darrin, 2026-12-09)

**Plataforma:** Godot 4.7.2 · gl_compatibility · horizontal · paquete
`org.ministerio.fobia` · RPG de terror y acertijos en PRIMERA PERSONA,
dentro de un tren que nunca se detiene.

**Equipo (ley de la casa):** BEZALEL supervisa y corrige · HIRAM construye ·
ZOROBABEL mide (batería y rendimiento) · ESDRAS registra (este documento,
PRODUCCION.md y REGRESION.md). **Cierre HIRAM ESTRICTO:** ninguna entrega
sin la batería completa aprobada Y el reporte final.

**Referencia de estilo:** Darrin apuntó a un pin de Pinterest
(https://pin.it/6pdXJmZZF). El enlace NO pudo resolverse desde esta
máquina (la lectura falló); se adopta el ambiente descrito por Darrin —
oscuridad, luz que parpadea, terror — y la dirección de arte de abajo.
No se inventa lo que el pin muestra.

---

## 1. La orden de Darrin (sustancia fiel)

- Primera persona dentro de un tren andando que NO para. Todo comienza en
  un vagón: las luces parpadean, tus ojos se abren, te levantas del asiento
  y no ves nada ni a nadie: solo estás tú en un tren en marcha.
- Empiezas SOLO con **5 piedras y una resortera** (honda), y un **palo roto**
  para defenderte cuerpo a cuerpo.
- Las piedras sirven para **presionar los botones de las paredes laterales**
  disparándolos con la resortera: **5 botones abren las 5 puertas** del
  tren; se avanza vagón a vagón hasta el ÚLTIMO vagón.
- **Acertijos:** imágenes extrañas en los CARTELES del tren indican qué pasó
  allí y por qué el tren no para; hay que interpretarlos para resolver cada
  vagón.
- **Cada 2 minutos se apaga la luz** de los vagones: hay que encender la
  luz del MÓVIL, que tiene solo **2 % de batería** (recurso escaso).
- Cada vez que el tren se para, **oleadas de RATAS** (ojos rojos, chillidos)
  atacan; se defienden con el palo roto (sonidos de golpe de palo y de tubo).
- La resortera se **CARGA** (recarga tras cada tiro) y se **MODIFICA**
  (mejoras que se encuentran en el tren).
- **MALETÍN** tipo Resident Evil 4: un apartado donde se abre el maletín y
  se guardan y ORDENAN todas las cosas (piedras, cartuchos, objetos).
- **Bucle:** hasta que no llegues al último vagón y completes los
  acertijos, al morir/fallar **vuelves a levantarte en el principio**
  (asiento del vagón 1).
- **Intro tenebrosa:** el logo FOBIA aparece como **HUMO NEGRO** sobre fondo
  oscuro, a toda pantalla, y **garras raspan la pantalla**.
- **Sonido:** tren en marcha, disparo de resortera, golpe de palo, golpe de
  tubo, chillido de ratas de ojos rojos. **Voz narradora** (la de Abel).
- **Menú** (JUGAR · OPCIONES · CÓMO JUGAR · SALIR), **pausa** que congela,
  guardado. **Calidad BAJA · FLUIDA · ALTA** elegible en Opciones y Pausa.
- Físicas y colisiones en todo; es un **RPG**.

## 2. LEY DE ARTE (orden de Darrin, 2026-12-09)

«Textura vieja y descuidada, tétrico y terrorífico.»

- TODO el tren se ve **VIEJO Y DESCUIDADO**: óxido y oxidación en el metal,
  pintura pelada, asientos manchados y rotos, paredes rayadas, suciedad y
  polvo, carteles amarillentos y rasgados.
- La atmósfera es **TÉTRICA**: la decadencia ES el terror. Nada limpio ni
  nuevo dentro de ese tren.
- La ley aplica a texturas, props, grado de luz (luces viejas que
  parpadean, tonos amarillentos enfermizos) y al arte de los carteles.
- **BORDES BORROSOS (nota visual de Darrin, 2026-12-09):** «quiero que los
  bordes se vean borrosos» — la vista en primera persona lleva SIEMPRE una
  viñeta de bordes borrosos y oscuros con el centro nítido, en el mismo
  lenguaje de su video «La flagelación de Jesús». Se implementa BARATO
  (ley de gama baja): una textura radial prerenderizada
  (`textures/vineta.png`) sobre la vista, sin pase de blur en tiempo
  real; cuesta lo mismo en BAJA, FLUIDA y ALTA. La fuerza es 0.80 en
  juego normal, sube a 1.00 en los APAGONES (momentos de linterna) y
  late 0.90±0.10 durante las OLEADAS DE RATAS (pánico); 0.94 al despertar.

## 3. LEY DE CONTROLES (aclaración de Darrin, 2026-12-09)

«Los botones como los que ya manejamos» — el esquema táctil es EL DE LA
CASA (Ñiomo/Jeshua), mismo idioma en todos sus juegos:

- **Palanca virtual izquierda** para moverse: anclada abajo-izquierda,
  240×240, margen 28 (la `palanca.gd` de la casa, sin cambios).
- **Arrastrar en la mitad derecha** para mirar/apuntar.
- **Botón II (pausa)** arriba a la derecha, 72×72, offsets (−86, 14, −14, 86).
- **Botón ACCIÓN** 150×150 abajo a la derecha, offsets (−352, −196, −202,
  −46), con su rótulo contextual encima — es EL verbo (leer cartel, recoger,
  palanca…), solo con ACCIÓN, nunca por proximidad.
- El botón de la esquina inferior derecha (160×160, offsets −190/−30, donde
  en Jeshua va CORRER) es **HONDA** (disparar la resortera).
- Las acciones propias de FOBIA se mapean sobre ese esquema: **PALO**
  (120×120 sobre el racimo derecho), **LUZ** y **MALETÍN** (72×72 bajo el
  botón de pausa, en la misma familia visual).
- Estilo visual de botones: el de la casa (StyleBoxFlat azul oscuro
  translúcido, radio 14, borde dorado suave; presionado naranja).

## 4. Diseño construido (cómo se cumple cada orden)

- **Cadena de vagones:** 6 vagones en línea (1 = despertar … 6 = cabina).
  Cada vagón 1–5 tiene su puerta al fondo, cerrada por su acertijo.
- **El acertijo de cada vagón:** el cartel extraño muestra 5 símbolos EN
  ORDEN; en las paredes laterales hay 5 botones, cada uno con un símbolo.
  Hay que disparar los botones EN EL ORDEN DEL CARTEL. Error = la
  secuencia se reinicia, la luz parpadea y suena el fallo. Al completar:
  la puerta se abre (5 botones → 5 puertas).
- **Los carteles cuentan la historia:** cada cartel trae su texto (qué
  pasó: el conductor, el sellado, las ratas, la luz, las cinco verdades).
  Leerlos (ACCIÓN) es el «conocimiento» que PERSISTE entre bucles.
- **Piedras:** empiezas con 5 en el maletín. La piedra disparada es un
  cuerpo físico: cae y se puede RECOGER con ACCIÓN (nada de quedarse sin
  salida). En los vagones hay paquetes de piedras y **cartuchos** (+tiros).
- **Recarga y modificación:** tras cada disparo la resortera tarda en
  cargar (0,8 s). Mejoras escondidas: **Liga reforzada** (vagón 2: tiro
  más rápido y recarga 0,5 s) y **Horquilla de acero** (vagón 4: la piedra
  también derriba ratas de un golpe). [Nota de registro, 2026-12-09:
  por el arreglo R-F3 el botín real es — vagón 2: cartucho + pila;
  vagón 3: liga reforzada; vagón 4: horquilla de acero; hay además un
  cartucho en cada vagón 2–6. Donde arriba diga otra cosa («liga
  vagón 2», «pila vagón 3»), manda esta nota y el código.]
- **Apagón:** cada 120 s las luces mueren 18 s. La linterna del móvil se
  enciende con LUZ; su batería (el «2 %») rinde ~45 s de luz en total:
  cada segundo encendida cuenta. Hay una **pila** escondida (vagón 3).
- **Paradas y ratas:** cada ~75 s el tren «se para» (frenazo, la
  ambientación se detiene) y sube una oleada de ratas de ojos rojos que
  corren a morder. El palo roto las detiene (2 golpes; suenan palo/tubo).
  Si te matan → **bucle**: despiertas en el asiento del vagón 1; se
  reinician puertas, piedras y salud; **persisten el conocimiento** (los
  carteles ya leídos quedan marcados y sus secuencias conocidas) y el
  número de bucle — porque el terror de FOBIA es repetir sabiendo más.
- **La cabina (vagón 6):** su propio cartel y su secuencia final; al
  resolverla se desbloquea la **palanca del freno de emergencia**: ACCIÓN
  y el tren, por fin, se detiene → final (el bucle se rompe) → menú.
- **Maletín (RE4):** retícula 8×5; cada objeto ocupa sus celdas; se toca
  un objeto y luego la celda destino para ORDENARLO; con un objeto
  seleccionado, USAR lo consume (vendaje cura, pila carga el móvil,
  cartucho da piedras). Abrir el maletín pausa el mundo.
- **Guardado:** `user://fobia_save.json` — conocimiento (carteles
  leídos), bucles, calidad y ajustes, y si el final fue alcanzado.
  [Corrección del Frente 4, 2026-12-09: el «vagón alcanzado» NO se
  guarda — por diseño del bucle cada partida arranca en el vagón 1;
  tampoco se guardan vida, progreso, puertas ni inventario.]
- **Calidad real (patrón de la casa):** BAJA/FLUIDA/ALTA cambian escala de
  render (0,55/0,70/1,00), partículas y luces medibles; autodetección por
  GPU (suelo: Tecno Spark Go 2023 → BAJA). Red de seguridad FPS: si el
  rendimiento cae, baja la escala de render por pasos sin tocar el
  contenido.
- **Narrador:** voz de Abel (`avocado_v2:ronan`) pregrabada y precargada,
  con subtítulos; guía el despertar, los carteles, el apagón, las ratas,
  el bucle y el final.

## 5. Verificación (Zorobabel)

Autotest por la **RUTA TÁCTIL REAL** (InputEventScreenTouch/Drag vía
`Input.parse_input_event`, ventana real bajo Xvfb — nunca headless para
toques): intro→menú→calidades medidas→despertar→moverse y mirar→leer
cartel→disparar la secuencia de los 5 botones→puerta→apagón a los 2:00 +
linterna + drenaje→oleada de ratas + muerte de rata a palos→maletín
abrir/ordenar/usar→pausa que congela→bucle tras la muerte→cabina y final.
Puerta: todo PASS y **0 errores de código de juego** (REGRESION.md).
