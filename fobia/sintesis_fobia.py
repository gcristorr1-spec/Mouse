#!/usr/bin/env python3
"""Sintetiza TODOS los sonidos de FOBIA con numpy (sin assets externos):
ambiente de tren, disparo de resortera, golpes de palo y de tubo, chillidos
de rata, botón, puerta, fallo, zarpazo, frenazo y latido."""
import os
import numpy as np
from scipy.io import wavfile

SR = 44100
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "audio", "sfx")
os.makedirs(SALIDA, exist_ok=True)
rng = np.random.default_rng(1907)

def guardar(nombre, datos, sr=SR):
    datos = np.clip(datos, -1, 1)
    wavfile.write(os.path.join(SALIDA, nombre), sr, (datos * 32767).astype(np.int16))
    print("sfx:", nombre, round(len(datos) / sr, 2), "s")

def env(n, ataque=0.01, caida=None):
    e = np.ones(n)
    a = max(1, int(ataque * SR))
    e[:a] = np.linspace(0, 1, a)
    if caida:
        c = max(1, int(caida * SR))
        e[-c:] *= np.linspace(1, 0, c)
    return e

def tren_loop():
    """8 s de tren en marcha: rumor grave + traqueteo de raíles (loop)."""
    dur = 8.0; n = int(dur * SR); t = np.arange(n) / SR
    rumor = np.cumsum(rng.normal(0, 0.05, n)); rumor -= np.linspace(0, rumor[-1], n)
    rumor = rumor / (np.abs(rumor).max() + 1e-9) * 0.5
    rumor *= 0.75 + 0.25 * np.sin(2 * np.pi * 0.5 * t)
    traq = np.zeros(n)
    for golpe in np.arange(0, dur, 0.72):  # ta-tá … ta-tá de las juntas
        for dt, amp in ((0.0, 0.5), (0.09, 0.38)):
            i = int((golpe + dt) * SR)
            if i < n:
                largo = int(0.05 * SR)
                traq[i:i + largo] += rng.normal(0, amp, largo) * np.exp(-np.arange(largo) / (0.012 * SR))
    metal = 0.05 * np.sin(2 * np.pi * 620 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.25 * t))
    guardar("tren_loop.wav", (rumor + traq * 0.7 + metal) * 0.8)

def disparo():
    """Resortera: chasquido de liga + silbido de la piedra."""
    dur = 0.35; n = int(dur * SR); t = np.arange(n) / SR
    chas = rng.normal(0, 0.7, int(0.03 * SR)) * np.exp(-np.arange(int(0.03 * SR)) / (0.006 * SR))
    f = 2400 * np.exp(-t * 9) + 500
    sil = 0.30 * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7)
    out = sil.copy(); out[:len(chas)] += chas
    guardar("disparo.wav", out * env(n, 0.002, 0.1))

def golpe(nombre, f0, f1, metalico):
    dur = 0.22; n = int(dur * SR); t = np.arange(n) / SR
    f = f0 * np.exp(-t * 14) + f1
    cuerpo = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 16)
    ruido0 = rng.normal(0, 0.5, n) * np.exp(-t * 30)
    if metalico:
        cuerpo += 0.5 * np.sin(2 * np.pi * 1240 * t) * np.exp(-t * 22)
        cuerpo += 0.3 * np.sin(2 * np.pi * 1870 * t) * np.exp(-t * 26)
    guardar(nombre, (cuerpo * 0.8 + ruido0) * env(n, 0.001, 0.05))

def chillido(nombre, semilla):
    r = np.random.default_rng(semilla)
    dur = 0.5; n = int(dur * SR); t = np.arange(n) / SR
    f = 2800 + 1400 * np.sin(2 * np.pi * 9 * t) + r.normal(0, 120, n).cumsum() * 0.02
    s = np.sin(2 * np.pi * np.cumsum(f) / SR)
    s += 0.4 * np.sin(2 * np.pi * np.cumsum(f * 1.5) / SR)
    pulsos = (0.55 + 0.45 * np.sin(2 * np.pi * 26 * t))
    guardar(nombre, s * pulsos * env(n, 0.01, 0.15) * 0.5)

def boton():
    dur = 0.12; n = int(dur * SR); t = np.arange(n) / SR
    s = np.sin(2 * np.pi * 880 * t) * np.exp(-t * 40) + rng.normal(0, 0.3, n) * np.exp(-t * 60)
    guardar("boton.wav", s * env(n, 0.001, 0.03))

def puerta():
    dur = 1.1; n = int(dur * SR); t = np.arange(n) / SR
    fric = rng.normal(0, 0.4, n)
    fric = np.convolve(fric, np.ones(400) / 400, mode="same") * 3.0
    chirr = 0.2 * np.sin(2 * np.pi * (300 + 500 * t) * t) * np.exp(-t * 1.2)
    golpef = np.zeros(n); i = int(0.95 * SR)
    golpef[i:i + int(0.08 * SR)] = rng.normal(0, 0.6, int(0.08 * SR)) * np.exp(-np.arange(int(0.08 * SR)) / (0.02 * SR))
    guardar("puerta.wav", (fric * (0.4 + 0.6 * np.sin(np.pi * t / dur)) + chirr + golpef) * env(n, 0.02, 0.1))

def fallo():
    dur = 0.4; n = int(dur * SR); t = np.arange(n) / SR
    s = 0.4 * np.sign(np.sin(2 * np.pi * 140 * t)) * np.exp(-t * 4)
    guardar("fallo.wav", s * env(n, 0.002, 0.1))

def zarpazo():
    dur = 0.5; n = int(dur * SR)
    ruido0 = rng.normal(0, 0.8, n)
    ruido0 = np.convolve(ruido0, np.ones(60) / 60, mode="same")
    banda = ruido0 * np.linspace(0, 1, n) * np.exp(-np.linspace(0, 2.2, n))
    guardar("zarpazo.wav", banda * 1.6)

def frenazo():
    dur = 2.4; n = int(dur * SR); t = np.arange(n) / SR
    f = 1900 * np.exp(-t * 0.8) + 300
    s = 0.35 * np.sin(2 * np.pi * np.cumsum(f) / SR) * (1 - np.exp(-t * 3)) * np.exp(-t * 0.55)
    guardar("frenazo.wav", s + rng.normal(0, 0.06, n) * np.exp(-t * 0.5))

def clic_movil():
    dur = 0.07; n = int(dur * SR)
    s = rng.normal(0, 0.6, n) * np.exp(-np.arange(n) / (0.008 * SR))
    guardar("clic.wav", s)

def latido():
    dur = 1.0; n = int(dur * SR); out = np.zeros(n)
    for ini, amp in ((0.0, 0.9), (0.22, 0.6)):
        i = int(ini * SR); largo = int(0.11 * SR)
        tt = np.arange(largo) / SR
        out[i:i + largo] += amp * np.sin(2 * np.pi * 58 * tt) * np.exp(-tt * 22)
    guardar("latido.wav", out)

def recoger():
    dur = 0.15; n = int(dur * SR); t = np.arange(n) / SR
    f = 500 + 900 * t / dur
    guardar("recoger.wav", 0.35 * np.sin(2 * np.pi * np.cumsum(f) / SR) * env(n, 0.005, 0.05))

if __name__ == "__main__":
    tren_loop(); disparo()
    golpe("golpe_palo.wav", 210, 70, False)
    golpe("golpe_tubo.wav", 340, 180, True)
    chillido("chillido1.wav", 41); chillido("chillido2.wav", 97)
    boton(); puerta(); fallo(); zarpazo(); frenazo(); clic_movil(); latido(); recoger()
    print("SINTESIS_OK")
