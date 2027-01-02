#!/usr/bin/env python3
"""Motor que se ouve no alto-falante do celular, que não toca grave. Grava em sons/, emendando sem clique.
Carro: a gravação original (motor_carro.wav) sobe uma oitava, ganha harmônicos e perde o grave.
Drone: 3 s estáveis de um DJI Mini 3 pairando (freesound.org/s/706891, em drone.wav, 32 kHz mono).
Uso: ferramentas/motores.py PASTA_COM_OS_DOIS"""
import sys, wave
import numpy as np

ALVO = -20.0  # dB acima de 500 Hz, o da moto, que se ouve

def forca(x, r):
    X = np.abs(np.fft.rfft(x)) ** 2
    return 10 * np.log10((x ** 2).mean() * X[np.fft.rfftfreq(len(x), 1 / r) > 500].sum() / X.sum())

def filtra(x, r, ganho):  # em volta fechada, para a emenda continuar lisa
    return np.fft.irfft(np.fft.rfft(x) * ganho(np.fft.rfftfreq(len(x), 1 / r)), len(x))

def le(arq):
    w = wave.open(f"{sys.argv[1]}/{arq}.wav")
    return np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, w.getnchannels()).mean(1) / 32768, w.getframerate()

def grava(nome, x, r):
    x = x * 10 ** ((ALVO - forca(x, r)) / 20)
    assert abs(x).max() < 1, "estourou"
    s = wave.open(f"sons/{nome}.wav", "w")
    s.setparams((1, 2, r, 0, "NONE", ""))
    s.writeframes((x * 32767).astype("<i2").tobytes())
    print(f"{nome}: {forca(x, r):.1f} dB acima de 500 Hz, pico {abs(x).max():.2f}, {len(x) / r:.2f} s, emenda {abs(x[0] - x[-1]):.3f}, maior passo {abs(np.diff(x)).max():.3f}")

x, r = le("motor_carro")
x = x[: len(x) // 2 * 2]
x = np.tile(filtra(x, r, lambda f: f < r / 4.2)[::2], 2)  # uma oitava acima, no mesmo tempo
x = filtra(x, r, lambda f: np.clip(f / 150, 0, 1) ** 2)
x = np.tanh(x / np.sqrt((x ** 2).mean()) * 1.6 + 0.5)
grava("motor_carro", filtra(x, r, lambda f: np.clip(f / 220, 0, 1) ** 2 / (1 + (f / 2600) ** 2)), r)

x, r = le("drone")
x = x[int(99.25 * r): int(102.75 * r)]
n = int(0.35 * r)  # o fim entra por cima do começo
a = np.linspace(0, np.pi / 2, n)
y = x[:-n].copy()
y[:n] = x[:n] * np.sin(a) + x[-n:] * np.cos(a)
grava("motor_drone", filtra(y, r, lambda f: np.clip(f / 180, 0, 1) ** 2), r)
