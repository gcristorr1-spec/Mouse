#!/usr/bin/env python3
"""Subtítulos de la narración (ASS, SIN karaoke) para «LA JOVEN DEL PUENTE».
Tiempos del mapa fijo de producción (pausas de 0,7 s entre líneas).
Cada línea se parte en cues por cláusulas; el tiempo se reparte por caracteres."""
import os

BASE = os.path.expanduser("~/workspace/corto-la-joven-del-puente/build")

# (inicio, fin, [cues]) — mapa medido de la narración
LINEAS = [
    (0.0, 12.6, ["El viento aullaba sobre el puente, y el mar, furioso,\ngolpeaba sin descanso.",
                 "Allí, aferrada a la baranda, una joven miraba el vacío…",
                 "convencida de que ya no quedaba nada para ella."]),
    (13.3, 21.2, ["En su corazón solo quedaba\nel peso de todo lo que la agobiaba.",
                  "«Un paso más —pensaba— y se acaba todo»."]),
    (21.9, 35.9, ["Entonces, entre la tormenta,\napareció un hombre abrigado.",
                  "Avanzó despacio, con las manos en alto,\ncomo quien se acerca a un corazón herido.",
                  "«Por favor —le dijo, sereno—, no lo hagas»."]),
    (36.6, 52.2, ["Ella negó con la cabeza,\naferrándose aún más fuerte.",
                  "Pero él no se rindió: «Hubo alguien que se sacrificó\ny tomó una decisión…",
                  "¿quieres que te cuente la historia?»",
                  "Y ella, todavía al borde, susurró:\n«Sí… cuéntamela»."]),
    (52.9, 65.2, ["«Hubo un Rey —comenzó él— que dejó su reino,\nsu trono y su gloria,",
                  "y vino a morir por la humanidad.",
                  "Su nombre es Jesús.\nÉl ya tomó esa decisión… por ti»."]),
    (65.9, 77.5, ["«¿Y por qué harías tú ese sacrificio?»\n—le preguntó—.",
                  "Ella rompió a llorar: «Porque a nadie le he importado…",
                  "nadie se ha preocupado por mí.\nSiempre he estado sola»."]),
    (78.2, 96.1, ["«El mundo te ha dejado sola —respondió él—,",
                  "pero Jesús ya hizo ese sacrificio; no por Él:\npor todos… hasta por ti.",
                  "Él está con nosotros todos los días.",
                  "Él me envió a decirte que te ama… yo te amo.",
                  "Tienes una oportunidad:\nuna vida nueva en sus brazos»."]),
    (96.8, 107.7, ["Una lágrima rodó por su mejilla,\ny el viento fuerte se la llevó,",
                   "como si el cielo mismo la recibiera.",
                   "«¿Él… me ama? —susurró—. ¿Él me perdona?»"]),
    (108.4, 121.5, ["«Déjame tocar tu mano —le dijo, extendiéndola—\ny ven a mis brazos».",
                    "Ella dudó un instante… y cedió.",
                    "Y en ese abrazo, sobre el puente,\nla tormenta dejó de tener la última palabra."]),
]

def ts(t):
    h = int(t // 3600); m = int((t % 3600) // 60); s = t % 60
    return f"{h}:{m:02d}:{s:05.2f}"

eventos = []
for ini, fin, cues in LINEAS:
    total = sum(len(c.replace("\n", "")) for c in cues)
    t = ini
    for c in cues:
        dur = (fin - ini) * len(c.replace("\n", "")) / total
        eventos.append((t, t + dur, c.replace("\n", "\\N")))
        t += dur

header = """[Script Info]
Title: La joven del puente — subtítulos
ScriptType: v4.00+
PlayResX: 720
PlayResY: 1280
WrapStyle: 2

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Narracion,Noto Serif,33,&H00FFFFFF,&H000000FF,&H00141414,&H64000000,0,0,0,0,100,100,0,0,1,2,0,2,36,36,104,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""
with open(f"{BASE}/subs.ass", "w", encoding="utf-8") as f:
    f.write(header)
    for a, b, txt in eventos:
        f.write(f"Dialogue: 0,{ts(a)},{ts(b)},Narracion,,0,0,0,,{txt}\n")
print("subs.ass:", len(eventos), "cues")
