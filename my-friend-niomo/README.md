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

Descarga el APK (v1.1) e instálalo en tu teléfono Android:

**👉 [Descargar My Friend Ñiomo (APK)](https://drive.google.com/file/d/1BTY6PkE85l93u-BGbOLe31U2gAwN2Sfp/view)**

- Se juega en **horizontal** (gira la pantalla).
- Optimizado para teléfonos modestos (render ~720p, texturas ligeras).

## Controles

**Táctil (en pantalla, estilo juego móvil):**
- 🕹️ Palanca virtual izquierda — moverse
- **CORRER** — mantener pulsado para correr (¡más rápido que el trol!)
- **SALTAR** — saltar
- **ACCIÓN** — encender llamas e interactuar (las antorchas SOLO se encienden con este botón)
- **II (pausa)** — menú de pausa: Continuar / Reiniciar misión / Sonido / Vibración / Salir al menú

**Teclado (para pruebas en PC):** WASD o flechas para moverse · Mayús para correr

## Abrir el proyecto en Godot

1. Instala **Godot 4.7.2** (estable).
2. Importa esta carpeta como proyecto (`project.godot`).
3. La escena principal es `escenas/juego.tscn`. ¡A jugar!

## Notas técnicas

- **HD-2D a puro código:** los escenarios se construyen en tiempo de ejecución (`scripts/constructor.gd` + un `def()` por mundo en `scripts/mundos/`); las texturas y sprites se pintan con Python/PIL (`paint_textures.py`, `paint_sprites.py`, `paint_intro.py`) y los sonidos se sintetizan en casa (`sintesis_sfx.py`, carpeta `audio/`). **Ningún asset externo.**
- **Motor:** Godot 4.7.2, render `gl_compatibility` — el desenfoque de cámara (DOF) no existe en este modo, así que el look usa *tilt-shift* por bandas con mipmaps y empuje de emisivos para el brillo; cada mundo aplica su propia firma de color (tinte/contraste/saturación) en el mismo shader.
- **Viento global:** shaders con reloj de clima y fase por objeto, ráfagas que cruzan el mundo y sombras de nubes móviles.
- **Calidad verificada:** tres suites de autotest por la ruta táctil real (menú, salto, puertas por misión, oclusión, cadena completa del trol y cadena de mundos 1→10) con registros en cero errores antes de exportar el APK. Ver `PRODUCCION.md` para el detalle completo de producción y `CONTRATO.md` para la arquitectura.

## Créditos y atribuciones

- **Juego creado por Darrin Rojas** — diseño, nombre y dirección.
- Técnicas y recetas adaptadas de proyectos **MIT** (solo técnicas, **ningún asset tomado**): jeff-studio-scene © Jeff Studio · Sky3D © 2023-2026 Cory Petkovsek · GDQuest (código MIT) · Maujoe © 2017-2018 Jaccomo Lorenz · jess-hammer · ChaoticByte · ibra-Tuna · eisclimber · MenacingMecha · dougVanny · seehiong. Detalle en `INVESTIGACION-GITHUB-HD2D.md` y `PRODUCCION.md`.
