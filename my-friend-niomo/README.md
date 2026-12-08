# My Friend Ñiomo 🧝🍃

![Logo de My Friend Ñiomo](capturas/logo.png)

**Un juego de aventura HD-2D hecho en Godot 4.7.2, escrito a puro código** — sin assets externos: cada textura, sprite y sonido se generó por código en casa.

> ### ✍️ Creado por **Darrin Rojas**

---

## ¿De qué trata?

Eres **Ñiomo**, un elfo aventurero de orejas puntiagudas, gorro y túnica verdes, que recorre **10 mundos en un solo juego** conectados por puertas: enciende la **llama del farol** de cada mundo para abrir el paso al siguiente.

- 🔥 **Cadena de misiones:** las puertas no abren libres — la llama del mundo N desbloquea el mundo N+1. La flecha guía del HUD siempre te apunta al objetivo actual, y tocar una puerta cerrada te dice qué misión te falta.
- 🚂 **El pueblo respira:** un **tren** cruza la aldea cada 30–45 segundos, el **viento** pasa en ráfagas visibles que doblan la hierba y las copas, la ropa tendida se balancea y la hora dorada con lluvia va cayendo a la noche según enciendes llamas.
- 👹 **El trol gigante de Nieve Alta (mundo 4):** si te ve, te persigue. Escóndete en los **árboles huecos**: el trol busca, se rinde y **se duerme roncando bajo su pino** — esa es tu ventana para salir y encender la llama. Si te atrapa, es un «abrazo de trol»: vuelves a la entrada sin perder progreso.
- 👻 **Nunca pierdes de vista a Ñiomo:** casas, árboles y muros que se crucen entre la cámara y el elfo se vuelven transparentes.
- 🌅 Al encender la **10ª llama**, el juego celebra con luciérnagas y todos los faroles brillando.
- 🐦‍⬛🐿️🦗 **Cada mundo tiene sus criaturas (v1.2):** los **cuervos** del Desierto te persiguen en bandada mientras la lámpara esté apagada; las **ardillas** de Montaña Gris te hostigan para que no te detengas; los **saltamontes** del Lago de Niebla saltan tras de ti. Encender la lámpara de cada mundo los calma para siempre.
- 🌑 **El final — el Ñiomo Sombra (mundo 10):** una copia de Ñiomo hecha de sombra te caza en el Acantilado del Alba. Si te toca, la cinemática muestra cómo la sombra te alcanza… y el nivel reinicia sin perder tus llamas. Si enciendes la luz final, la sombra se deshace en humo y partículas: **victoria y créditos finales**.

## Los 10 mundos

| # | Mundo | Captura |
|---|-------|---------|
| 1 | Aldea Serena (el pueblo, con el tren) | ![](capturas/mundo-01-pueblo.png) |
| 2 | Bosque Verde | ![](capturas/mundo-02-bosque.png) |
| 3 | Playa Serena | ![](capturas/mundo-03-playa.png) |
| 4 | Nieve Alta (¡el trol!) | ![](capturas/mundo-04-nieve.png) |
| 5 | Desierto Cálido | ![](capturas/mundo-05-desierto.png) |
| 6 | Montaña Gris | ![](capturas/mundo-06-montana.png) |
| 7 | Lago de Niebla | ![](capturas/mundo-07-lago.png) |
| 8 | Bosque Otoñal | ![](capturas/mundo-08-otono.png) |
| 9 | Pradera Nocturna | ![](capturas/mundo-09-pradera.png) |
| 10 | Acantilado del Alba | ![](capturas/mundo-10-acantilado.png) |

Cada mundo se reconoce a simple vista: paleta, luz, niebla, clima y grado de color propios.

## 🎮 ¡Juégalo ya! (Android)

Descarga el APK (**v1.2.1**) e instálalo en tu teléfono Android — gratis, sin registro:

**👉 [Descargar desde GitHub Releases — v1.2.1](https://github.com/gcristorr1-spec/Mouse/releases/tag/v1.2.1)** (el APK va adjunto a la Release)

**👉 [Descargar desde Google Drive (mismo APK)](https://drive.google.com/file/d/1BTY6PkE85l93u-BGbOLe31U2gAwN2Sfp/view)**

- Se juega en **horizontal** (gira la pantalla).
- Optimizado para teléfonos modestos (render ~720p, texturas ligeras).
- Se instala encima de la v1.1/v1.2 y **conserva tu progreso** (misma firma).

## Novedades

### v1.2.1 — Hotfix del mundo del gigante + tres calidades
- 🛠️ **Corregido el congelamiento de Nieve Alta (mundo 4):** en teléfonos modestos el juego se trababa y se cerraba al entrar al mundo del trol, por un racimo de costes de primera vez (la red de seguridad de FPS recorría los 10 mundos, la oclusión duplicaba los materiales del trol en plena caza y el audio se cargaba en caliente). Ahora la red solo toca el mundo activo, la oclusión no toca personajes y el audio va precargado desde el arranque. Verificado con sonda de estrés dedicada (3 ciclos completos de persecución, memoria plana).
- 📱 **Tres calidades para elegir según tu teléfono — BAJA · FLUIDA · ALTA** — en Opciones y en el menú de Pausa. La detección automática pone la recomendada: **BAJA** en los más modestos (Tecno Spark Go 2023 y su clase), **FLUIDA** en gama baja general (Redmi 14C y similares), **ALTA** con el look íntegro en teléfonos fuertes. FLUIDA corre ~20–26 % más ligera que ALTA sin quitar ni un solo objeto del escenario.

### v1.2 — Criaturas, el final y auditoría total
- Cuervos (mundo 5), ardillas (mundo 6) y saltamontes (mundo 7) que persiguen de verdad y se calman al encender cada lámpara.
- El **Ñiomo Sombra** en el mundo 10, con cinemática de derrota (la sombra te alcanza y te transforma), cinemática de victoria (la sombra se hace humo al encender la luz) y créditos finales.
- **Auditoría total: 275/275 chequeos OK** en los 10 mundos (colisiones —incluidas las dunas de arena, nieve y hojas—, llegadas, portales, faroles solo con ACCIÓN, trol, tren y oclusión), cero errores.

## Controles

**Táctil (en pantalla, estilo juego móvil):**
- 🕹️ Palanca virtual izquierda — moverse
- **CORRER** — mantener pulsado para correr (¡más rápido que el trol!)
- **SALTAR** — saltar
- **ACCIÓN** — encender llamas e interactuar (las antorchas SOLO se encienden con este botón)
- **II (pausa)** — menú de pausa: Continuar / Reiniciar misión / Sonido / Vibración / **Calidad (BAJA · FLUIDA · ALTA)** / Salir al menú

**Teclado (para pruebas en PC):** WASD o flechas para moverse · Mayús para correr

## Abrir el proyecto en Godot

1. Instala **Godot 4.7.2** (estable).
2. Importa esta carpeta como proyecto (`project.godot`).
3. La escena principal es `escenas/juego.tscn`. ¡A jugar!

## Notas técnicas

- **HD-2D a puro código:** los escenarios se construyen en tiempo de ejecución (`scripts/constructor.gd` + un `def()` por mundo en `scripts/mundos/`); las texturas y sprites se pintan con Python/PIL (`paint_textures.py`, `paint_sprites.py`, `paint_intro.py`) y los sonidos se sintetizan en casa (`sintesis_sfx.py`, carpeta `audio/`). **Ningún asset externo.**
- **Motor:** Godot 4.7.2, render `gl_compatibility` — el desenfoque de cámara (DOF) no existe en este modo, así que el look usa *tilt-shift* por bandas con mipmaps y empuje de emisivos para el brillo; cada mundo aplica su propia firma de color (tinte/contraste/saturación) en el mismo shader.
- **Viento global:** shaders con reloj de clima y fase por objeto, ráfagas que cruzan el mundo y sombras de nubes móviles.
- **Calidad verificada:** tres suites de autotest por la ruta táctil real (menú, salto, puertas por misión, oclusión, cadena completa del trol y cadena de mundos 1→10) con registros en cero errores antes de exportar el APK, más la auditoría de 275 chequeos de la v1.2 y la sonda de estrés permanente de la v1.2.1 (`scripts/sonda_estres.gd`). Ver `PRODUCCION.md` para el detalle completo de producción, `CONTRATO.md` para la arquitectura y `ORDENES-V1.2.md` para las órdenes de la v1.2.
- **Rendimiento por niveles (v1.2.1):** BAJA (escala 0,60, partículas ×0,35, sin MSAA ni glow) · FLUIDA (escala 0,70, partículas ×0,6, MSAA 2×, glow) · ALTA (escala 0,85, partículas ×1, look íntegro). Los niveles cambian el coste de dibujo —escala, partículas, atlas—, nunca el contenido: los mismos objetos y el mismo juego en los tres. Una red de seguridad por FPS recorta efectos antes de permitir un congelamiento.

## Créditos y atribuciones

- **Juego creado por Darrin Rojas** — diseño, nombre y dirección.
- Técnicas y recetas adaptadas de proyectos **MIT** (solo técnicas, **ningún asset tomado**): jeff-studio-scene © Jeff Studio · Sky3D © 2023-2026 Cory Petkovsek · GDQuest (código MIT) · Maujoe © 2017-2018 Jaccomo Lorenz · jess-hammer · ChaoticByte · ibra-Tuna · eisclimber · MenacingMecha · dougVanny · seehiong. Detalle en `INVESTIGACION-GITHUB-HD2D.md` y `PRODUCCION.md`.
