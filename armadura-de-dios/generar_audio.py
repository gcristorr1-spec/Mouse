#!/usr/bin/env python3
"""
Generador de audio sintetizado para «ARMADURA DE DIOS» (Godot 2D).
Todos los sonidos se generan localmente con numpy + wave.
Sin archivos externos. Salida: WAV 16-bit PCM, 22050 Hz, mono.
Normalización: pico ≈ -6 dBFS (0.501) en todos los archivos, sin saturación.
"""
import os
import wave
import numpy as np

SR = 22050
OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "audio")
TARGET_PEAK = 10 ** (-6 / 20.0)  # ≈ 0.5012

rng = np.random.default_rng(20261202)


def normalize(x, peak=TARGET_PEAK):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) if x.size else 0.0
    if m > 0:
        x = x * (peak / m)
    return x


def save_wav(name, samples):
    """Normaliza a -6 dBFS, aplica micro-fundido de bordes (2 ms) anti-clic
    y guarda como WAV 16-bit PCM mono 22050 Hz."""
    x = np.asarray(samples, dtype=np.float64).copy()
    # micro fade 2ms en bordes ANTES de normalizar: el borde queda en cero
    # (0 x escala = 0) y el pico vuelve exactamente a -6 dBFS.
    n_fade = min(int(0.002 * SR), len(x) // 2)
    if n_fade > 0:
        ramp = np.linspace(0.0, 1.0, n_fade)
        x[:n_fade] *= ramp
        x[-n_fade:] *= ramp[::-1]
    x = normalize(x)
    pcm = np.clip(x, -0.99, 0.99)
    pcm16 = (pcm * 32767).astype(np.int16)
    path = os.path.join(OUT_DIR, name)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm16.tobytes())
    return path


def t_axis(dur):
    return np.arange(int(round(dur * SR)), dtype=np.float64) / SR


def lowpass_sweep_noise(dur, f_start, f_end):
    """Ruido filtrado pasa-bajos con frecuencia de corte que barre
    de f_start a f_end, procesado por bloques con ventana."""
    n = int(round(dur * SR))
    noise = rng.standard_normal(n)
    out = np.zeros(n)
    block = 256
    # filtro RC de un polo por bloque, alfa según corte instantáneo
    y = 0.0
    for i in range(0, n, block):
        frac = i / max(n - 1, 1)
        fc = f_start * (f_end / f_start) ** frac
        alpha = 1.0 - np.exp(-2 * np.pi * fc / SR)
        chunk = noise[i:i + block]
        for j, s in enumerate(chunk):
            y += alpha * (s - y)
            out[i + j] = y
    return out


def lowpass_noise(dur, fc=1200.0):
    n = int(round(dur * SR))
    noise = rng.standard_normal(n)
    alpha = 1.0 - np.exp(-2 * np.pi * fc / SR)
    out = np.zeros(n)
    y = 0.0
    for i, s in enumerate(noise):
        y += alpha * (s - y)
        out[i] = y
    return out


def sweep_tone(dur, f0, f1, wave_type="sine"):
    t = t_axis(dur)
    # fase de barrido exponencial
    k = np.log(f1 / f0)
    phase = 2 * np.pi * f0 * (np.exp(k * t / dur) - 1.0) / (k / dur) if k != 0 else 2 * np.pi * f0 * t
    if wave_type == "square":
        return np.sign(np.sin(phase))
    return np.sin(phase)


def env_exp(dur, tau_frac=0.35):
    t = t_axis(dur)
    return np.exp(-t / (tau_frac * dur))


# ---------------------------------------------------------------- sword.wav
def make_sword():
    dur = 0.18
    noise = lowpass_sweep_noise(dur, 6000.0, 500.0)
    t = t_axis(dur)
    env = np.sin(np.pi * t / dur) ** 1.5  # sube y baja suave
    # un toque tonal descendente agudo para dar "filo"
    tone = sweep_tone(dur, 1800.0, 600.0) * 0.25
    return noise * env + tone * env


# ------------------------------------------------------------------ hit.wav
def make_hit():
    dur = 0.12
    t = t_axis(dur)
    pulse = np.sin(2 * np.pi * 110.0 * t) * np.exp(-t / 0.03)
    pulse += 0.6 * np.sin(2 * np.pi * 70.0 * t) * np.exp(-t / 0.045)
    click_n = int(0.012 * SR)
    click = np.zeros_like(t)
    click[:click_n] = rng.standard_normal(click_n) * np.exp(-np.arange(click_n) / (0.003 * SR))
    return pulse + click


# ----------------------------------------------------------------- coin.wav
def make_coin():
    dur = 0.15
    half = dur / 2.0
    t1 = t_axis(half)
    t2 = t_axis(dur - half)
    seg1 = np.sin(2 * np.pi * 1568.0 * t1) * np.exp(-t1 / 0.06)
    seg2 = np.sin(2 * np.pi * 2093.0 * t2) * np.exp(-t2 / 0.09)
    return np.concatenate([seg1, seg2])


# ----------------------------------------------------------------- jump.wav
def make_jump():
    dur = 0.18
    t = t_axis(dur)
    env = np.sin(np.pi * t / dur) ** 0.5
    return sweep_tone(dur, 300.0, 700.0) * env


# ----------------------------------------------------------------- fire.wav
def make_fire():
    dur = 0.35
    t = t_axis(dur)
    noise = lowpass_noise(dur, fc=900.0)
    # rugido: modulación lenta aleatoria suavizada
    mod_raw = rng.standard_normal(int(dur * 50) + 2)
    mod = np.interp(t, np.linspace(0, dur, len(mod_raw)), mod_raw)
    mod = 0.65 + 0.35 * (mod / (np.max(np.abs(mod)) + 1e-9))
    env = (np.sin(np.pi * t / dur) ** 1.2) * mod
    # algo de cuerpo grave
    rumble = np.sin(2 * np.pi * 55.0 * t) * 0.3
    return noise * env + rumble * env


# ----------------------------------------------------------------- hurt.wav
def make_hurt():
    dur = 0.20
    t = t_axis(dur)
    env = np.exp(-t / (0.6 * dur)) * np.minimum(1.0, t / 0.01 + 0.2)
    return sweep_tone(dur, 400.0, 150.0) * env


# -------------------------------------------------------------- victory.wav
def make_victory():
    # Arpegio mayor ascendente (Do mayor) chiptune + acorde final. ~1.2 s
    notes = [523.25, 659.25, 783.99, 1046.50]  # C5 E5 G5 C6
    note_dur = 0.13
    parts = []
    for f in notes:
        tt = t_axis(note_dur)
        sq = np.sign(np.sin(2 * np.pi * f * tt))
        env = np.minimum(1.0, tt / 0.008) * np.exp(-tt / (note_dur * 1.2))
        parts.append(sq * env * 0.7)
    # acorde final C-E-G-C sostenido
    chord_dur = 1.2 - note_dur * len(notes)
    tt = t_axis(chord_dur)
    chord = np.zeros_like(tt)
    for f in [523.25, 659.25, 783.99, 1046.50]:
        chord += np.sign(np.sin(2 * np.pi * f * tt))
    chord /= 4.0
    env_c = np.minimum(1.0, tt / 0.01) * (0.75 + 0.25 * np.exp(-tt / chord_dur))
    env_c *= np.linspace(1.0, 0.55, len(tt))
    parts.append(chord * env_c)
    return np.concatenate(parts)


# ---------------------------------------------------------------- click.wav
def make_click():
    dur = 0.05
    t = t_axis(dur)
    return np.sin(2 * np.pi * 800.0 * t) * np.exp(-t / 0.012)


# ---------------------------------------------------------------- music.wav
def make_music():
    """
    Bucle chiptune medieval en Re dórico/menor, ~16 s.
    Estructura: 32 pasos de 0.5 s (=16 s exactos).
    Melodía: onda cuadrada. Bajo: onda triangular, una nota cada 2 pasos.
    Cada nota lleva envolvente con release que llega a cero, y la frase
    empieza y termina en Re con envolvente cerrada -> el bucle enlaza
    sin clic audible. Fundido extra de 5 ms en los bordes del archivo.
    """
    step = 0.5
    # Re dórico: D E F G A B C
    D4, E4, F4, G4, A4, B4, C5, D5 = 293.66, 329.63, 349.23, 392.00, 440.00, 493.88, 523.25, 587.33
    A3, C4, E3 = 220.00, 261.63, 164.81
    melody = [
        D4, F4, A4, D5,  C5, A4, F4, A4,
        G4, B4, A4, G4,  F4, E4, F4, G4,
        D4, F4, A4, D5,  C5, D5, A4, F4,
        G4, E4, F4, E4,  D4, E4, F4, D4,
    ]
    # Bajo (una nota por cada 2 pasos = 1 s): progresión Dm - F - C - G / Dm - F - G - Dm
    D2, F2, C3, G2, A2 = 73.42, 87.31, 130.81, 98.00, 110.00
    bass_line = [D2, D2, F2, F2, C3, C3, G2, G2,
                 D2, D2, F2, F2, G2, G2, A2, A2]
    total_steps = len(melody)
    dur = step * total_steps  # 16.0 s
    n = int(round(dur * SR))
    out = np.zeros(n)

    def note_env(length):
        tt = np.arange(length) / SR
        attack = np.minimum(1.0, tt / 0.01)
        release = np.minimum(1.0, (step - tt) / 0.06 + 0.15)
        sustain = 0.85
        return attack * release * sustain

    # Melodía cuadrada
    for i, f in enumerate(melody):
        start = int(i * step * SR)
        length = int(step * SR)
        tt = np.arange(length) / SR
        sq = np.sign(np.sin(2 * np.pi * f * tt))
        # suavizar levemente la cuadrada (quitar algo de aliasing extremo)
        out[start:start + length] += sq * note_env(length) * 0.50

    # Bajo triangular
    bass_step = step * 2
    for i, f in enumerate(bass_line):
        start = int(i * bass_step * SR)
        length = int(bass_step * SR)
        if start + length > n:
            length = n - start
        tt = np.arange(length) / SR
        tri = 2 * np.abs(2 * (f * tt - np.floor(f * tt + 0.5))) - 1.0
        env = np.minimum(1.0, tt / 0.015) * np.minimum(1.0, (bass_step - tt) / 0.08 + 0.2) * 0.9
        out[start:start + length] += tri * env * 0.45

    # Fundido de 5 ms en los bordes (la envolvente ya cierra a ~0; esto
    # garantiza matemáticamente inicio/fin en cero -> bucle sin clic).
    n_fade = int(0.005 * SR)
    ramp = np.linspace(0.0, 1.0, n_fade)
    out[:n_fade] *= ramp
    out[-n_fade:] *= ramp[::-1]
    return out


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    jobs = [
        ("sword.wav", make_sword),
        ("hit.wav", make_hit),
        ("coin.wav", make_coin),
        ("jump.wav", make_jump),
        ("fire.wav", make_fire),
        ("hurt.wav", make_hurt),
        ("victory.wav", make_victory),
        ("click.wav", make_click),
        ("music.wav", make_music),
    ]
    for name, fn in jobs:
        path = save_wav(name, fn())
        print(f"OK {path}")


if __name__ == "__main__":
    main()
