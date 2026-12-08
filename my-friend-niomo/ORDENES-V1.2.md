# «MY FRIEND ÑIOMO» — ÓRDENES DE DARRIN PARA LA v1.2
Recopiladas por Abel el 2026-12-08 (sesión de WhatsApp, 05:53–09:46). Fuente: pruebas de juego y notas de voz de Darrin.

## A. Auditoría total (orden 08:33)
1. El mundo del desierto «se pega, se trolea, se bugea»: reproducir el fallo, hallar la causa raíz medida (física/sondas), no adivinar.
2. Verificar TODOS los mundos con la misma batería (llegadas sin solape, empujes contra hitos y bordes, llama solo con ACCIÓN, portales, flecha, trol, tren, oclusión) y dejar tabla de veredictos mundo por mundo.
3. Aclaración de Darrin (08:33): puede ser el TELÉFONO el que se pega — incluir pasada de rendimiento por mundo. Hallazgo temprano: el farol del desierto solapa con un cuerpo físico; los perfiles de calidad eran casi cosméticos (solo escala fija 0,85 + MSAA fijo).

## B. Rendimiento en gama baja, sin perder calidad (órdenes 08:35, 09:32, 09:33, 09:36, 09:46)
4. El juego debe verse GENIAL igual que ahora, pero correr FLUIDO, sin pegarse ni trabarse.
5. Meta: toda la GAMA BAJA, no solo el teléfono de Darrin — Tecno Spark, Infinix, Redmi, Xiaomi económicos.
6. Teléfono PISO de referencia: **TECNO SPARK GO 2023** (Helio A22, PowerVR GE8320, 3–4 GB RAM, 720p). Si corre fluido ahí, corre en todos; los de gama alta vuelan solos.
7. Perfiles de calidad REALES (Fluida/Alta); Fluida = arranque seguro por defecto en equipos modestos (detección automática); red de seguridad por FPS que suelta efectos antes de congelarse.
8. Optimizar el CÓMO (instancias, recorte fuera de pantalla, shaders equivalentes más baratos, partículas que se leen igual y cuestan menos). Nada de recortar lo que se ve; cualquier compromiso visual se declara antes.

## C. Criaturas nuevas por mundo (notas de voz 09:40–09:41)
9. **Mundo 5 (Desierto): CUERVOS** — una bandada que aparece cada cierto tiempo y persigue a Ñiomo mientras la lámpara del desierto esté apagada. Si lo alcanzan: susto y de vuelta a la entrada, sin perder progreso. Al encender la lámpara con ACCIÓN, la bandada se dispersa y NO vuelve.
10. **Mundo 6 (Montaña Gris): ARDILLAS** — pequeñitas pero lo atacan; ese mundo es de APURARSE a cumplir la misión. Misma consecuencia de la casa al alcanzarlo; se calman al encender la lámpara del mundo.
11. **Mundo 7 (Lago de Niebla): SALTAMONTES** — pequeñitos, pequeñitos; lo persiguen A SALTOS y lo quieren atacar. Misma regla: contacto = susto y a la entrada sin perder progreso; tranquilos tras encender la lámpara.
(Las tres comparten arquitectura: un solo sistema de perseguidores con piel/comportamiento por mundo — volar, correr, saltar — dentro del presupuesto de gama baja.)

## D. El final — mundo 10, Acantilado del Alba (nota de voz 09:42 + dirección 09:46)
12. **EL ÑIOMO SOMBRA**: otro Ñiomo igual a él, pero de sombra, que lo persigue en el último mundo. Hay que encender la luz ESQUIVÁNDOLO. **Si la sombra lo toca, MUERE** (este mundo sí es letal).
13. **Cinemática de derrota (en Godot)**: al agarrarlo, Ñiomo se transforma en ñomo sombra y se pierde; el nivel (mundo 10) vuelve a empezar. Dirección de Darrin: enfoque directo al ROSTRO acercándose a la pantalla; efectos rápidos alrededor; la transformación empieza por la MANO (la mano moviéndose) y el color NEGRO sube hacia la cara; él abre la BOCA y los OJOS se le blanquean.
14. **Cinemática de victoria (en Godot)**: Ñiomo CORRIENDO enciende la ANTORCHA, la LUZ SE EXTIENDE y el ñomo sombra se PULVERIZA — se vuelve HUMO, humo visible que se disipa. Con eso se GANA EL JUEGO.
15. **CRÉDITOS hacia arriba** al final, con «Creado por Darrin Rojas» destacado.

## E. Estándares que rigen todo lo anterior
- Cero bugs como barra de entrega: suites por la ruta táctil real, registros limpios (0 ERROR), con casos de regresión por cada fallo hallado.
- APK v1.2 (código 3) instalable sobre la v1.1 conservando el progreso (mismo paquete y certificado); Drive se actualiza en el MISMO archivo (mismo enlace) y el código publicado en GitHub se actualiza tras la entrega.
- Entrega a Darrin para su visto bueno; nada se cierra sin su sí.
