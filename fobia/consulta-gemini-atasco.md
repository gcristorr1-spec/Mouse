# Consulta a Gemini — el atasco del vagón 1 de FOBIA (dossier completo)

Actúas como consultor experto en física de Godot Engine. Te paso el dossier
COMPLETO de un bug real ya investigado con sondas; quiero (1) tus hipótesis
de causa raíz ORDENADAS por probabilidad con el porqué, (2) pruebas concretas
para confirmar o descartar cada una, y (3) tu juicio sobre la explicación y
el arreglo que ya medimos (abajo, «EVIDENCIA DE SONDAS» y «ARREGLO MEDIDO»):
¿la explicación se sostiene frente a alternativas (floor snap, depenetración,
iteraciones del solver, contacto en reposo de la forma, motion mode)? ¿Qué
riesgos le ves al arreglo? ¿Qué prueba adicional harías para blindarlo?

## Contexto
- Godot 4.7.2, render gl_compatibility, física GodotPhysics, Android/móvil.
- Jugador en PRIMERA PERSONA: CharacterBody3D, capa 2, máscara 1|4.
- Forma: CylinderShape3D r=0,32, h=1,7 (centro a y=0,85). safe_margin=0,02.
- Movimiento: cada frame de física se fija velocity.x/z desde la palanca
  (dirección × 3,1 m/s), velocity.y = -0,6 si is_on_floor() o gravedad
  18·delta si no; UN move_and_slide() por frame. Sin floor_snap cambiado
  (defecto 0,1), motion_mode por defecto (grounded).
- El escenario: interior de un vagón de tren; bancos laterales con caja de
  colisión BAJA (base: centro y=0,11, tamaño 0,62×0,22×1,6, tope 0,22) y
  respaldo (centro x=±1,30, tamaño 0,14×0,95×1,5). Pared lateral en x=±1,39
  (cara interior). Suelo: caja con tope en y=0.

## El fallo (reproducible)
- El jugador queda CLAVADO junto a la esquina de un banco del vagón 1,
  ~(1,05, 10,2): posición BIT-IDÉNTICA durante segundos empujando con la
  palanca; la entrada está verificada sana (valor=(0,−1) sostenido llega
  al código de movimiento).
- Hay un leve temblor vertical: la y baja a valores negativos pequeños
  (−0,006) — sospecha inicial: pelea de depenetración.
- Las distancias analíticas en el punto dicen que NO hay cuerpo al alcance
  salvo el suelo… y aun así no se mueve.

## Tres arreglos que NO lo resolvieron (cada uno solo movió el punto)
1. Colisión del banco en cuña/rampa.
2. Caja baja (tope 0,22) + respaldo acortado + safe_margin 0,02.
3. Forma del jugador: cápsula → cilindro.

## EVIDENCIA DE SONDAS (medido después, en la misma máquina)
- Consulta de forma (intersect_shape) en el punto exacto (1,042, 0,85,
  10,157) con el cilindro del jugador y máscara completa: SOLO solapa el
  suelo. cast_motion: +Z libre 1,000; −Z libre 0,036 (frente del banco);
  +X libre 0,027 (pared); −X libre 1,000.
- Caso A (caminar estilo «ir a un blanco» desde el punto al cartel):
  SIN atasco, 8,6 m recorridos.
- Caso B (diagonal pura 45° contra la esquina pared+frente de banco,
  desde (1,10, 10,05)): CLAVADO, desplazamiento 0,005 m en 2 s. Contactos
  simultáneos: frente del banco n=(0,0,1) prof=0,020 y pared n=(−1,0,0)
  prof=0,004.
- Caso C (casi de frente contra el frente del banco desde (0,85, 10,30),
  valor (0,12, −1) → velocidad deseada (0,37, 0, −3,08)): CLAVADO,
  0,149 m y stop. UN solo contacto (frente del banco, n=(0,0,1),
  prof=0,020); velocidad real (0, −0,35, 0): la componente TANGENCIAL
  (+X, 0,37 m/s) desaparece por completo.
- Caso D (roce a lo largo del frente del banco): sin atasco.
- Dato clave del caso B ya con arreglo parcial: el movimiento normal de
  cada frame re-encajaba al jugador +0,035 m contra la pared (la rendija
  hasta el muro contaba como «avance» en get_real_velocity) y deshacía la
  salida del frame anterior: oscilación de 3,5 cm para siempre.

## ARREGLO MEDIDO (funciona)
«Deslizamiento asistido» (patrón que ya nos salvó en otro juego, R15):
tras move_and_slide(), si hay entrada, hay pared y la velocidad real
horizontal < 40 % de la deseada: (1) se reaplica la componente tangencial
de la velocidad deseada contra TODAS las normales de contacto, midiendo
éxito por desplazamiento real ≥ 50 % del paso; (2) la dirección que
desplaza queda FIJADA como dirección de gobierno (rodeo) mientras dure el
rodeo — el movimiento normal NO se intercala — y se suelta si deja de
desplazar, si el jugador cambia de rumbo o a los 4 s; (3) esquina muerta:
giros de la deseada (±0,7, ±1,5 rad) intentados CRUDOS y PROYECTADOS
sobre el plano de cada contacto (el giro crudo también moría: su
componente normal redisparaba la anulación dentro del propio intento).
Resultados: caso B 0,005 → 3,49 m; caso C 0,149 → 4,87 m; caso A 8,60 m;
barrido libre de 36 puntos feos (bolsillos y frentes de banco de los 6
vagones): 36/36 sin atasco. 0 errores de script.

## SUPLEMENTO — sondeo multiplicado (posterior al dossier)
- Barrido libre repetido en las 6 cabinas (36 puntos: bolsillos de esquina
  y frentes de banco a ambos lados, caminando al centro del pasillo):
  36/36 libres con el arreglo, 0 errores.
- La normal del contacto del caso C, impresa frame a frame en las trazas:
  EXACTAMENTE (0,0,1), pura, en todas las muestras — y aun así la
  tangencial se anulaba (esto ya responde a una «inspección de normal»:
  la normal REPORTADA por get_slide_collision es limpia).
- En el barrido apareció un falso positivo instructivo: en la cabina 5 dos
  puntos «fallaron» porque el bucle de eventos del juego soltó RATAS
  (CharacterBody3D capa 4, dentro de la máscara del jugador) que bloquearon
  con el cuerpo al jugador durante la sonda — artefacto del arnés,
  confirmado y neutralizado (en partida la rata se mata a palos).
- Pruebas A/B nuevas ya instrumentadas (interruptor del asistido y modo
  sin fuerza descendente/snap en la sonda) para correr tus tests en local.

## Lo que te pido, en orden
1. Hipótesis de causa raíz ordenadas por probabilidad, cada una con su
   mecanismo exacto en el solver de GodotPhysics y qué evidencia la apoya
   o la contradice de este dossier.
2. Para las 2–3 primeras: la prueba concreta (qué medir, con qué API o
   ajuste) que la confirmaría o la mataría.
3. Juicio del arreglo: ¿esconde el síntoma o ataca la causa? Riesgos
   (¿puede romper el deslizamiento normal, colarse por rendijas, costar
   CPU en gama baja?) y cómo mitigarlos.
4. Si tuvieras que apostar por UNA causa raíz: ¿cuál y por qué?
Responde en español, técnico y directo, sin rodeos.
