"""Render the reward cues: rune finds by rarity, level-ups and elemental reactions.

Run from the repository root: python3 Tools/Cues.py
Writes 32 kHz mono WAV files into Game/Audio. Pure Python, no dependencies.
"""
import array, math, random, wave
from pathlib import Path

rate = 32000
tau = math.tau
root = Path("Game/Audio")
random.seed(17)


def hz(key):
    return 440 * 2 ** ((key - 69) / 12)


def render(name, length, voices):
    mix = [0.0] * int(rate * length)
    for start, key, duration, volume, kind in voices:
        f = hz(key)
        begin = int(start * rate)
        for i in range(int(duration * rate)):
            if begin + i >= len(mix):
                break
            t = i / rate
            phase = tau * f * t
            if kind == "bell":
                v = math.sin(phase) + 0.5 * math.sin(phase * 2.76) + 0.25 * math.sin(phase * 5.4)
                v *= min(1, t * 400) * math.exp(-t * 3.2)
            elif kind == "glass":
                v = math.sin(phase) + 0.3 * math.sin(phase * 3.01)
                v *= min(1, t * 600) * math.exp(-t * 5.5)
            elif kind == "pad":
                v = math.sin(phase + 0.3 * math.sin(5 * t)) + 0.4 * math.sin(phase * 2.002)
                v *= math.sin(math.pi * t / duration) ** 1.2
            elif kind == "brass":
                v = sum(math.sin(phase * h) / h for h in (1, 2, 3, 4, 5))
                v *= min(1, t * 60) * math.exp(-t * 1.8)
            else:  # noise burst, pitched by key as a low-pass amount
                v = random.uniform(-1, 1) * math.exp(-t * (20 - key / 10))
            mix[begin + i] += v * volume
    peak = max(1e-6, max(abs(s) for s in mix))
    gain = 0.85 / peak
    with wave.open(str(root / f"{name}.wav"), "wb") as out:
        out.setparams((1, 2, rate, 0, "NONE", "NONE"))
        out.writeframes(array.array("h", (int(32000 * math.tanh(s * gain)) for s in mix)).tobytes())


# A rare find: a bright two-note chime.
render("rare", 1.4, [(0, 84, 1.2, 0.6, "glass"), (0.09, 91, 1.2, 0.5, "glass")])
# Epic: a shimmering rising triad over a soft pad.
render("epic", 2.0, [
    (0, 72, 1.8, 0.25, "pad"),
    (0, 79, 1.4, 0.45, "bell"), (0.12, 83, 1.4, 0.45, "bell"), (0.24, 86, 1.5, 0.5, "bell"),
    (0.36, 91, 1.4, 0.35, "glass"),
])
# Legendary: a swell, a brass call and a cascade of bells.
render("legendary", 3.2, [
    (0, 60, 3.0, 0.35, "pad"), (0, 67, 3.0, 0.25, "pad"),
    (0.35, 72, 1.6, 0.5, "brass"), (0.55, 76, 1.6, 0.45, "brass"), (0.75, 79, 2.2, 0.55, "brass"),
] + [(0.9 + k * 0.07, 84 + [0, 4, 7, 12, 16, 19, 24][k], 1.6, 0.35, "bell") for k in range(7)])
# Level up: a quick ascending fanfare.
render("levelup", 2.2, [
    (0, 67, 0.5, 0.5, "brass"), (0.14, 71, 0.5, 0.5, "brass"), (0.28, 74, 0.5, 0.5, "brass"),
    (0.42, 79, 1.6, 0.6, "brass"), (0.42, 86, 1.6, 0.35, "bell"), (0.42, 55, 1.7, 0.3, "pad"),
])
# Reaction: a crackle under a short bell.
render("react", 0.7, [(0, 40, 0.3, 0.5, "noise"), (0.02, 88, 0.6, 0.35, "glass"), (0.05, 81, 0.5, 0.3, "bell")])
print("Wrote rare, epic, legendary, levelup and react to", root)
