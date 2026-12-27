# VAGÓN 0 🚂🌫️

Juego de terror en primera persona hecho en **Godot 4.7 (Compatibility + Jolt)**, pensado para Android de gama baja.

Despiertas en un tren en movimiento. Todos duermen, con rostros borrosos que se mueven en glitch. Busca notas, una llave y un maletín; cruza el vagón piscina donde sombras de neblina con ojos rojos cazan desde el agua; descifra la palabra tras los asientos del vagón 3 y entra al **Vagón 0**: oscuridad total, solo tu linterna, y un viejo bajo una lámpara con tres preguntas. Si fallas, el humo te consume y despiertas otra vez.

## 📱 Descargar (Android)

**APK v1.0.1 firmado (50,5 MB)** por Google Drive:
https://drive.google.com/file/d/15nkcDsDqlwAlI4zV-PT-xFHTsXU26uwI/view?usp=drivesdk

## Capturas

![Menú](capturas/menu.svg)
![Vagón 1](capturas/vagon1.svg)
![Piscina](capturas/piscina.svg)
![Vagón 3](capturas/vagon3.svg)
![El viejo](capturas/viejo.svg)
![Foto antigua](capturas/foto.svg)

## Características

- Intro con el 0 de neón y el tren saliendo de la oscuridad; menú JUGAR / CALIDAD / SONIDO / SALIR.
- 4 vagones completos: dormidos, piscina de monstruos de neblina, letras desgastadas + pantalla de claves, y el Vagón 0 con el viejo de ojos rojos.
- Acción DESPERTAR: el rostro convulsionando en glitch y la cámara se agita.
- Cartas en papel viejo con tipografía cursiva; llave y maletín grandes en pantalla; foto antigua del viejo junto al tren por encontrar.
- Texturas PBR (albedo/normal/roughness/AO), geometría procedural, dispersión atmosférica, nubes volumétricas tras los cristales, partículas GPU y desenfoque de movimiento.
- 12 técnicas gráficas con `apply_all_12_techniques(mobile_safe=true)`: ruido procedural, SSS aproximado, caustics, fresnel, emissive+bloom, sombras, reflection probes, niebla y ACES.
- Vibración mínima del tren, bordes en blur de sueño, voz guía por radio.
- Calidad BAJA / FLUIDA / ALTA con autodetección para gama baja.
- Autotest táctil de ruta completa: **66/66 OK**.

## Código

Proyecto Godot en esta carpeta (`project.godot`, `scripts/main.gd`, `escenas/`). Los binarios pesados (texturas y audio, ~27 MB) van dentro del APK; este repo guarda el código y la configuración sin secretos.

---

Ministerio Tiempo de Avivamiento · EVANGELISTA DARRIN ROJAS
