#!/usr/bin/env python3
"""Makes the placeholder sound effects in assets/audio/.

Run from the project folder:
    python3 tools/make_sounds.py

Every sound is synthesized from noise and simple tones, so there are no
audio files to license. Replace any .wav in assets/audio/ with a real
recording of the same name and the game will use it. Running this script
again overwrites them.
"""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
random.seed(7)


def envelope(t, length, attack=0.005, curve=3.0):
    """Quick rise, then a fall that reaches zero at `length`."""
    if t < attack:
        return t / attack
    return max(0.0, 1.0 - (t - attack) / (length - attack)) ** curve


def lowpass(samples, strength):
    """Smooths a list of samples. `strength` 0 is off, near 1 is muffled."""
    out, last = [], 0.0
    for s in samples:
        last = last * strength + s * (1.0 - strength)
        out.append(last)
    return out


def noise(length):
    return [random.uniform(-1.0, 1.0) for _ in range(int(RATE * length))]


def tone(length, start_hz, end_hz, shape="sine"):
    """A tone that slides from one pitch to another."""
    out, phase = [], 0.0
    count = int(RATE * length)
    for i in range(count):
        hz = start_hz + (end_hz - start_hz) * i / count
        phase += hz / RATE
        if shape == "sine":
            out.append(math.sin(phase * math.tau))
        else:
            out.append(1.0 if phase % 1.0 < 0.5 else -1.0)
    return out


def shaped(samples, attack=0.005, curve=3.0):
    length = len(samples) / RATE
    return [s * envelope(i / RATE, length, attack, curve) for i, s in enumerate(samples)]


def mix(*layers):
    size = max(len(layer) for layer in layers)
    out = [0.0] * size
    for layer in layers:
        for i, s in enumerate(layer):
            out[i] += s
    return out


def gain(samples, amount):
    return [s * amount for s in samples]


def save(name, samples, volume=0.8):
    peak = max(abs(s) for s in samples) or 1.0
    data = b"".join(struct.pack("<h", int(s / peak * volume * 32767)) for s in samples)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(data)


def main():
    os.makedirs(OUT, exist_ok=True)
    # Blade: bright, fast noise sweeps.
    save("slash", shaped(mix(lowpass(noise(0.16), 0.3), gain(tone(0.16, 2400, 700), 0.3)), curve=2.0), 0.6)
    save("cleave", shaped(mix(lowpass(noise(0.28), 0.6), gain(tone(0.28, 900, 160), 0.6)), curve=2.5), 0.8)
    save("judgement", shaped(mix(lowpass(noise(0.5), 0.35), gain(tone(0.5, 3200, 300), 0.5)), attack=0.02, curve=2.0), 0.9)
    save("dash", shaped(lowpass(noise(0.2), 0.7), attack=0.03, curve=1.5), 0.6)
    # Force: low thumps and hums.
    save("bolt", shaped(mix(gain(tone(0.18, 520, 140), 1.0), gain(lowpass(noise(0.18), 0.8), 0.4)), curve=2.5), 0.6)
    save("blast", shaped(mix(tone(0.55, 110, 34), gain(lowpass(noise(0.55), 0.9), 1.2)), curve=2.2), 1.0)
    save("impact", shaped(mix(tone(0.22, 150, 50), gain(lowpass(noise(0.22), 0.85), 0.9)), curve=3.0), 0.75)
    save("well", shaped(mix(tone(0.7, 60, 150), gain(tone(0.7, 61.5, 152), 0.8)), attack=0.2, curve=1.2), 0.6)
    save("grasp", shaped(mix(tone(0.3, 180, 620), gain(lowpass(noise(0.3), 0.8), 0.3)), attack=0.05, curve=1.5), 0.6)
    # Bodies.
    save("kill", shaped(mix(gain(lowpass(noise(0.09), 0.75), 1.0), gain(tone(0.09, 240, 90), 0.5)), curve=3.0), 0.5)
    save("hurt", shaped(mix(tone(0.2, 300, 120, "square"), gain(lowpass(noise(0.2), 0.6), 0.5)), curve=2.0), 0.6)
    save("boss_roar", shaped(mix(tone(0.9, 95, 55, "square"), gain(lowpass(noise(0.9), 0.93), 2.0)), attack=0.1, curve=1.5), 0.9)
    save("breach", shaped(mix(tone(1.8, 70, 26), gain(lowpass(noise(1.8), 0.95), 2.5), gain(tone(1.8, 400, 90), 0.3)), attack=0.02, curve=1.3), 1.0)
    # Necromancy and adventurers.
    save("raise", shaped(mix(tone(0.35, 90, 240), gain(lowpass(noise(0.35), 0.9), 0.6)), attack=0.08, curve=1.6), 0.5)
    save("arrow", shaped(mix(lowpass(noise(0.12), 0.2), gain(tone(0.12, 1800, 900), 0.4)), curve=2.5), 0.6)
    save("spell", shaped(mix(tone(0.45, 300, 900), gain(tone(0.45, 304, 912), 0.8)), attack=0.1, curve=1.4), 0.5)
    save("chest", shaped(mix(tone(0.6, 660, 664), gain(tone(0.6, 990, 996), 0.7), gain(tone(0.6, 1320, 1330), 0.5)), attack=0.01, curve=1.8), 0.7)
    # Progress.
    save("pickup", shaped(tone(0.07, 1300, 1900), curve=2.0), 0.35)
    save("level_up", shaped(mix(tone(0.5, 520, 525), gain(tone(0.5, 780, 790), 0.7), gain(tone(0.5, 1040, 1060), 0.5)), attack=0.01, curve=1.6), 0.7)
    save("ui_pick", shaped(tone(0.09, 700, 1000), curve=2.0), 0.5)
    print("Wrote", len(os.listdir(OUT)), "files to", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
