#!/usr/bin/env python3
"""Motor que se ouve no alto-falante do celular: as gravações do carro e do drone eram só grave, que ele não toca.
Sobe uma oitava, cria harmônicos e tira o grave. Lê as originais de FONTE e grava em sons/; continua emendando sem clique.
Uso: ferramentas/motores.py FONTE"""
import sys, wave
import numpy as np

ALVO = -20.0  # dB acima de 500 Hz, o da moto, que se ouve

def forca(x, r):
    X = np.abs(np.fft.rfft(x)) ** 2
    return 10 * np.log10((x ** 2).mean() * X[np.fft.rfftfreq(len(x), 1 / r) > 500].sum() / X.sum())

def filtra(x, r, ganho):  # em volta fechada, para a emenda continuar lisa
    return np.fft.irfft(np.fft.rfft(x) * ganho(np.fft.rfftfreq(len(x), 1 / r)), len(x))

for nome in ("motor_carro", "motor_drone"):
    w = wave.open(f"{sys.argv[1]}/{nome}.wav")
    r = w.getframerate()
    x = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, w.getnchannels()).mean(1) / 32768
    x = x[: len(x) // 2 * 2]
    x = np.tile(filtra(x, r, lambda f: f < r / 4.2)[::2], 2)  # uma oitava acima, no mesmo tempo
    x = filtra(x, r, lambda f: np.clip(f / 150, 0, 1) ** 2)
    x = np.tanh(x / np.sqrt((x ** 2).mean()) * 1.6 + 0.5)
    x = filtra(x, r, lambda f: np.clip(f / 220, 0, 1) ** 2 / (1 + (f / 2600) ** 2))
    x *= 10 ** ((ALVO - forca(x, r)) / 20)
    assert abs(x).max() < 1, "estourou"
    s = wave.open(f"sons/{nome}.wav", "w")
    s.setparams((1, 2, r, 0, "NONE", ""))
    s.writeframes((x * 32767).astype("<i2").tobytes())
    print(f"{nome}: {forca(x, r):.1f} dB acima de 500 Hz, pico {abs(x).max():.2f}, {len(x) / r:.2f} s, emenda {abs(x[0] - x[-1]):.3f} (passo comum {np.abs(np.diff(x)).mean():.3f})")
