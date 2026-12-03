#!/usr/bin/env python3
"""Subtítulos FINALES sincronizados a Rafael (ElevenLabs).
Tiempos medidos con faster-whisper (palabras) + silencedetect sobre la toma
real (build/transcripcion.json). Offset de entrada de la voz: +0,30 s.
Frases = las del texto cerrado (NARRACION-FINAL.md), sin karaoke."""
OFF = 0.30
# (inicio_audio, fin_audio, texto) — fin = inicio del silencio real siguiente
FRASES = [
    (0.00, 3.48, "Para él, el mundo no tenía colores ni rostros:"),
    (4.07, 8.46, "solo sonidos, sombras y manos que no siempre ayudaban."),
    (9.46, 12.23, "Había nacido ciego y, desde pequeño,"),
    (12.71, 15.44, "muchos lo trataban como si no estuviera allí."),
    (16.40, 19.66, "En la escuela pasaban junto a él como si fuera invisible."),
    (20.45, 23.68, "Algunos se reían; otros señalaban"),
    (23.68, 25.57, "y lo empujaban cuando nadie miraba."),
    (26.40, 30.30, "Él caía… y, sin ayuda, se volvía a levantar."),
    (31.58, 34.75, "No conoció el abrazo de su padre ni la voz de su madre:"),
    (35.41, 37.35, "murieron cuando era muy pequeño."),
    (38.37, 39.79, "Creció en un orfanato,"),
    (40.16, 42.63, "entre camas iguales y puertas cerradas,"),
    (43.06, 45.42, "esperando una familia que nunca llegó."),
    (46.68, 49.37, "Un día, también aquel lugar quedó atrás."),
    (50.03, 51.15, "Terminó en la calle,"),
    (51.53, 54.05, "con una manta vieja y una lata vacía,"),
    (54.44, 57.71, "pidiendo pan… y que alguien lo ayudara a cruzar."),
    (58.84, 60.34, "La ciudad pasaba de prisa."),
    (60.96, 64.48, "Unos dejaban una moneda; otros apartaban su mano."),
    (65.09, 68.11, "A veces lo empujaban y caía sobre la acera."),
    (68.93, 70.26, "Pero respiraba hondo, buscaba su lata…"),
    (70.71, 73.73, "y se volvía a levantar."),
    (74.96, 77.71, "Una tarde se detuvo junto a una calle ancha."),
    (78.33, 80.72, "Oyó pasos, motores y viento."),
    (81.46, 83.29, "Extendió su mano temblando:"),
    (84.21, 87.68, "«Por favor… ¿alguien puede ayudarme a cruzar?»"),
    (88.83, 90.75, "Las sombras siguieron pasando."),
    (91.40, 94.08, "Entonces, una mano tomó la suya."),
    (94.78, 98.88, "No lo empujó ni lo apartó: lo sostuvo con ternura."),
    (99.63, 101.69, "Y una voz llena de amor le dijo:"),
    (102.55, 106.12, "«Tus pecados te son perdonados; eres sano»."),
    (107.03, 108.61, "Y la oscuridad se abrió."),
    (109.14, 111.21, "Primero vio la mano que lo sostenía;"),
    (111.70, 115.74, "después, el cielo; después, los rostros."),
    (116.16, 118.12, "¡El mundo tenía color!"),
    (118.59, 120.03, "Y, llorando de asombro, siguió a Aquel"),
    (120.34, 122.94, "que le devolvió la vista."),
    (124.08, 127.77, "Si quieres más, comparte y sigue esta cuenta para más."),
    (128.21, 130.34, "Ministerio Tiempo de Avivamiento."),
]

def ts(t):
    t = t + OFF
    h = int(t // 3600); m = int((t % 3600) // 60); s = t % 60
    return f"{h}:{m:02d}:{s:05.2f}"

cab = """[Script Info]
Title: El niño que no veía — subtítulos FINALES (sincronizados a Rafael, ElevenLabs)
ScriptType: v4.00+
PlayResX: 720
PlayResY: 1280
WrapStyle: 2

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Narracion,Noto Serif,33,&H00FFFFFF,&H000000FF,&H00141414,&H96000000,0,0,0,0,100,100,0,0,1,3,2,2,36,36,104,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""
lineas = [cab]
for a, b, txt in FRASES:
    lineas.append(f"Dialogue: 0,{ts(a)},{ts(b)},Narracion,,0,0,0,,{txt}")
open("build/subs_final.ass", "w").write("\n".join(lineas) + "\n")
print("subs_final.ass:", len(FRASES), "frases")
