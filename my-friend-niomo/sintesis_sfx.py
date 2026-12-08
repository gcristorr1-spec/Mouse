#!/usr/bin/env python3
"""SFX sintetizados en código (licencia propia, sin muestras de terceros):
llama (whoosh + campana), paso del trol (golpe grave), tensión (dron en
loop para la persecución) y victoria (arpegio suave de campanas)."""
import numpy as np, wave, os

SR = 22050
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "audio")
rng = np.random.default_rng(11)

def guardar(nombre, x):
    x = np.clip(x, -1, 1)
    pcm = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(D, nombre), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(nombre, len(x) / SR, "s")

def ruido(n):
    return rng.standard_normal(n)

def paso_bajo(x, alfa):
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alfa * (v - acc)
        y[i] = acc
    return y

# --- llama.wav: whoosh de ignición + campana cálida (1.8 s) ---
n = int(1.8 * SR)
t = np.arange(n) / SR
whoosh = paso_bajo(ruido(n), 0.25) * np.exp(-((t - 0.32) ** 2) / 0.012) * 1.4
campana = np.zeros(n)
for f, a in [(784, 0.5), (1175, 0.28), (1568, 0.16)]:
    campana += a * np.sin(2 * np.pi * f * t) * np.exp(-3.2 * np.maximum(t - 0.34, 0)) * (t >= 0.34)
chispa = paso_bajo(ruido(n), 0.6) * np.exp(-9 * t) * 0.5
guardar("llama.wav", (whoosh + campana + chispa) * 0.8)

# --- paso_trol.wav: golpe grave que sacude (0.45 s) ---
n = int(0.45 * SR)
t = np.arange(n) / SR
fase = 2 * np.pi * (100 * t - (100 - 42) * t ** 2 / (2 * 0.45))
golpe = np.sin(fase) * np.exp(-11 * t)
golpe += paso_bajo(ruido(n), 0.08) * np.exp(-16 * t) * 0.8
guardar("paso_trol.wav", golpe * 0.95)

# --- tension.wav: dron oscuro en loop perfecto (8 s, ciclos enteros) ---
n = int(8 * SR)
t = np.arange(n) / SR
dron = 0.34 * np.sin(2 * np.pi * 55 * t) + 0.30 * np.sin(2 * np.pi * 55.5 * t)
dron += 0.16 * np.sin(2 * np.pi * 110 * t) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.25 * t))
dron += 0.05 * np.sin(2 * np.pi * 440 * t) * np.exp(-((np.mod(t, 2.0) - 1.0) ** 2) / 0.02)
guardar("tension.wav", dron * 0.8)

# --- victoria.wav: arpegio de campanas sereno (3.0 s) ---
n = int(3.0 * SR)
t = np.arange(n) / SR
vic = np.zeros(n)
for i, f in enumerate([523.25, 659.25, 783.99, 1046.5]):
    ti = 0.15 + i * 0.16
    seg = np.exp(-2.4 * np.maximum(t - ti, 0)) * (t >= ti)
    vic += 0.30 * np.sin(2 * np.pi * f * t) * seg + 0.12 * np.sin(2 * np.pi * f * 2 * t) * seg
vic += 0.10 * np.sin(2 * np.pi * 261.6 * t) * np.minimum(t / 0.4, 1) * np.exp(-0.8 * t)
guardar("victoria.wav", vic * 0.85)
print("SFX_OK")
