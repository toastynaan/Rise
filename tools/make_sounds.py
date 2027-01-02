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


def buzz(points, length, roughness=0.02):
    """The raw sound of a throat. `points` is [(share of the time, hz), ...]."""
    out, phase, wobble = [], 0.0, 0.0
    count = int(RATE * length)
    for i in range(count):
        wobble = wobble * 0.995 + random.uniform(-1.0, 1.0) * roughness
        phase += _between(points, i / count) * (1.0 + wobble) / RATE
        out.append(2.0 * (phase % 1.0) - 1.0)
    return out


def mouth(samples, vowels, width=130.0):
    """Shapes a buzz into vowels. `vowels` is [(share, low hz, high hz), ...]."""
    out = [0.0] * len(samples)
    for which, loud in ((1, 1.0), (2, 0.7)):
        points = [(vowel[0], vowel[which]) for vowel in vowels]
        one, two = 0.0, 0.0
        decay = math.exp(-math.pi * width / RATE)
        for i, s in enumerate(samples):
            hz = _between(points, i / len(samples))
            now = s * (1.0 - decay) + 2.0 * decay * math.cos(math.tau * hz / RATE) * one - decay * decay * two
            two, one = one, now
            out[i] += now * loud
    return out


def _between(points, share):
    for (a, low), (b, high) in zip(points, points[1:]):
        if share <= b:
            return low + (high - low) * (share - a) / max(b - a, 0.0001)
    return points[-1][1]


def babble(syllables, base_hz, gap=0.03):
    """Quick syllables, each (seconds, pitch, low hz, high hz). They start with
    a click of the tongue."""
    out = []
    for length, pitch, low, high in syllables:
        hz = base_hz * pitch
        voice = buzz([(0.0, hz * 0.9), (0.35, hz * 1.12), (1.0, hz * 0.8)], length)
        voice = shaped(mouth(voice, [(0.0, low * 0.7, high * 0.85), (0.4, low, high), (1.0, low * 0.8, high)]), attack=0.012, curve=0.9)
        click = gain(shaped(lowpass(noise(0.018), 0.15), attack=0.001, curve=2.0), 0.12)
        out += mix(voice, click) + [0.0] * int(RATE * gap * random.uniform(0.4, 1.6))
    return out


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
    # Goblins: small throats that never shut up.
    ah, eh, ih, oh, uh = (850, 1700), (620, 2100), (420, 2500), (560, 1150), (680, 1350)
    save("goblin_chatter_1", babble([(0.08, 1.0, *ah), (0.07, 1.25, *ih), (0.11, 0.85, *uh)], 330), 0.6)
    save("goblin_chatter_2", babble([(0.06, 1.3, *ih), (0.06, 1.2, *eh), (0.06, 1.35, *ih), (0.13, 0.9, *ah)], 310), 0.6)
    save("goblin_chatter_3", babble([(0.12, 0.8, *oh), (0.07, 1.15, *eh)], 300), 0.6)
    save("goblin_chatter_4", babble([(0.07, 0.95, *uh), (0.09, 1.4, *eh), (0.06, 1.0, *uh), (0.07, 1.1, *ah), (0.12, 0.75, *oh)], 340), 0.6)
    save("goblin_giggle", babble([(0.055, 1.5 - n * 0.09, *eh) for n in range(6)], 370, gap=0.035), 0.55)
    save("goblin_yelp_1", shaped(mouth(buzz([(0.0, 420), (0.25, 760), (1.0, 430)], 0.15), [(0.0, 600, 1900), (0.3, 900, 1900), (1.0, 600, 1500)]), curve=1.2), 0.6)
    save("goblin_yelp_2", shaped(mouth(buzz([(0.0, 520), (0.2, 640), (1.0, 330)], 0.12), [(0.0, 700, 2200), (1.0, 500, 1300)]), curve=1.2), 0.6)
    save("goblin_squeal_1", shaped(mouth(buzz([(0.0, 520), (0.2, 980), (0.55, 900), (1.0, 360)], 0.34, 0.05), [(0.0, 700, 2100), (0.3, 1000, 2300), (1.0, 500, 1200)]), curve=1.3), 0.6)
    save("goblin_squeal_2", shaped(mouth(buzz([(0.0, 700), (0.15, 860), (1.0, 250)], 0.27, 0.05), [(0.0, 900, 2000), (1.0, 420, 1000)]), curve=1.2), 0.6)
    movement_sounds()
    blade_sounds()
    water_sounds()
    necromancy_sounds()
    print("Wrote", len(os.listdir(OUT)), "files to", os.path.normpath(OUT))



# Movement. The hero is a skeleton in sneakers: dry bone and rubber. His
# feet are heard all game long, so everything here is short and quiet. Each
# move of skill has its own pitch and character.


def movement_sounds():
    random.seed(17)
    # The plain body.
    save("jump", mix(
        gain(shaped(lowpass(noise(0.13), 0.7), attack=0.03, curve=2.0), 0.9),
        gain(squeak(0.07, 620, 860), 0.16),
        gain(bone(0.12, 330, 60), 0.3)), 0.3)
    save("land", mix(
        shaped(tone(0.13, 135, 62), curve=3.0),
        gain(shaped(lowpass(noise(0.1), 0.85), curve=3.0), 1.1),
        gain(bone(0.1, 470, 70), 0.14)), 0.42)
    save("land_hard", mix(
        shaped(tone(0.3, 105, 38), curve=2.4),
        gain(shaped(lowpass(noise(0.26), 0.9), curve=2.6), 1.6),
        gain(bone(0.16, 290, 40), 0.3),
        gain(later(bone(0.12, 225, 45), 0.06), 0.22)), 0.7)
    save("slide_start", mix(
        gain(squeak(0.12, 980, 610), 0.32),
        gain(shaped(resonate(noise(0.24), 1700, 1.2), attack=0.05, curve=1.8), 1.0)), 0.36)
    # Loops. MoveHum plays them and decides how loud and how high.
    save("slide_loop", loop(gravel(1.6 + _SEAM)), 0.5)
    save("wind_loop", loop(wind(2.8 + _SEAM)), 0.5)
    # Rewards. Two bright notes over a thump, the second one higher.
    save("clean_landing", mix(
        gain(shaped(tone(0.12, 150, 70), curve=3.0), 0.55),
        gain(bell(0.14, 988, 26), 0.5),
        gain(later(bell(0.25, 1480, 17), 0.055), 0.75)), 0.5)
    # A round pop upward out of the scrape.
    save("slide_hop", mix(
        shaped(tone(0.15, 230, 560), attack=0.008, curve=2.2),
        gain(shaped(resonate(noise(0.18), 1300, 0.9), attack=0.02, curve=2.4), 0.55)), 0.4)
    # Rubber held against the ground: long, low and rough.
    save("dash_slide", mix(
        gain(squeak(0.3, 760, 430), 0.42),
        gain(shaped(resonate(noise(0.33), 900, 0.8), attack=0.015, curve=1.7), 1.0),
        gain(shaped(tone(0.16, 120, 55), curve=2.5), 0.6)), 0.5)
    # A hollow skull, and the spring off it.
    save("head_hop", mix(
        bone(0.2, 540, 26),
        gain(later(shaped(tone(0.15, 360, 820), attack=0.02, curve=2.0), 0.03), 0.38)), 0.52)
    # A shoe slapped on wood: a crack, the trunk, a squeak away from it.
    save("kick_off", mix(
        gain(shaped(lowpass(noise(0.035), 0.25), attack=0.001, curve=2.0), 0.7),
        bone(0.18, 205, 30),
        gain(later(squeak(0.1, 1050, 1650), 0.045), 0.3)), 0.5)
    # A breath of fire under the feet.
    save("air_jump", mix(
        gain(shaped(lowpass(noise(0.32), 0.86), attack=0.05, curve=1.8), 2.2),
        gain(shaped(tone(0.26, 150, 330), attack=0.04, curve=2.0), 0.5),
        gain(shaped(crackle(0.3, 0.012), attack=0.03, curve=1.3), 0.3)), 0.46)


# The Blade school. Air that is cut, and thin steel that rings. They are heard
# all the time, so the ringing is quiet and the low end is kept for the blows.


def whoosh(length, start_hz, end_hz, narrowness=1.2, peak=0.35):
    """Air cut by a blade: a band of noise that slides and swells."""
    count, step = int(RATE * length), 64
    source, out = noise(length), []
    x1, x2, y1, y2 = 0.0, 0.0, 0.0, 0.0
    for begin in range(0, count, step):
        turn = math.tau * (start_hz + (end_hz - start_hz) * begin / count) / RATE
        width = math.sin(turn) / (2.0 * narrowness)
        for x in source[begin:begin + step]:
            y = (width * (x - x2) + 2.0 * math.cos(turn) * y1 - (1.0 - width) * y2) / (1.0 + width)
            x1, x2, y1, y2 = x, x1, y, y1
            out.append(y)
    return [s * (min(i / count / peak, 1.0) ** 2) * (1.0 - max(i / count - peak, 0.0) / (1.0 - peak)) ** 1.8 for i, s in enumerate(out)]


def steel(length, hz, fade):
    """A thin blade that rings. Its tones do not fit together, as in real steel."""
    return struck(length, hz, fade, ((1.0, 0.6), (2.76, 0.5), (5.4, 0.25), (1.013, 0.4)))


def blade_sounds():
    random.seed(23)
    save("blade_sweep", mix(whoosh(0.26, 900, 3400), gain(whoosh(0.26, 380, 900, 0.8), 0.7), gain(steel(0.26, 2300, 16), 0.1)), 0.62)
    save("blade_crescent", mix(
        whoosh(0.34, 2800, 500, 1.0, 0.3),
        later(gain(shaped(mix(tone(0.26, 130, 44), gain(lowpass(noise(0.26), 0.85), 0.9)), curve=2.6), 1.1), 0.08),
        later(gain(steel(0.4, 1500, 9), 0.14), 0.08)), 0.8)
    save("blade_thrust", mix(whoosh(0.17, 1500, 5200, 1.6, 0.2), gain(shaped(tone(0.08, 240, 90), curve=2.0), 0.5), gain(steel(0.24, 3100, 18), 0.12)), 0.6)
    save("blade_flight", mix(whoosh(0.24, 1300, 2600, 2.2, 0.5), gain(steel(0.3, 1900, 11), 0.12)), 0.5)
    save("blade_shot", mix(whoosh(0.2, 4200, 1100, 1.4, 0.12), gain(steel(0.3, 2600, 13), 0.16)), 0.55)
    save("blade_plant", mix(
        gain(shaped(mix(tone(0.2, 170, 52), gain(lowpass(noise(0.2), 0.8), 0.9)), curve=3.0), 1.0),
        gain(steel(0.55, 1250, 6), 0.2)), 0.75)


# The Water school. Water is a soft rush with bubbles in it: short tones that slide up.


def bubbles(length, count, low_hz, high_hz):
    """Drops that fall into water, each with a pitch and a moment of its own."""
    out = [0.0] * int(RATE * length)
    for _ in range(count):
        hz, size = random.uniform(low_hz, high_hz), random.uniform(0.025, 0.07)
        start = int(random.uniform(0.0, max(length - size, 0.01)) * RATE)
        for i, s in enumerate(shaped(tone(size, hz, hz * 1.7), attack=0.004, curve=2.0)):
            if start + i < len(out):
                out[start + i] += s * random.uniform(0.3, 1.0)
    return out


def water_sounds():
    random.seed(41)
    save("water_splash", mix(
        shaped(resonate(noise(0.42), 900, 0.5), attack=0.012, curve=2.4),
        gain(shaped(tone(0.16, 190, 70), curve=2.4), 0.7),
        gain(shaped(bubbles(0.42, 12, 420, 1300), curve=1.2), 0.35)), 0.7)
    save("water_shot", mix(
        gain(whoosh(0.2, 1900, 600, 0.8, 0.12), 1.0),
        gain(shaped(tone(0.11, 260, 620), curve=2.0), 0.45),
        gain(bubbles(0.2, 4, 700, 1500), 0.2)), 0.55)
    save("water_hit", mix(
        shaped(resonate(noise(0.2), 700, 0.6), attack=0.004, curve=3.0),
        gain(shaped(tone(0.1, 220, 80), curve=2.5), 0.8),
        gain(shaped(bubbles(0.2, 5, 500, 1200), curve=1.4), 0.3)), 0.6)
    save("water_whip", mix(
        whoosh(0.3, 420, 2600, 1.0, 0.5),
        later(gain(shaped(lowpass(noise(0.07), 0.2), curve=3.5), 0.9), 0.15),
        gain(bubbles(0.3, 5, 600, 1400), 0.18)), 0.62)
    save("water_wave", mix(
        shaped(resonate(noise(0.95), 420, 0.4), attack=0.16, curve=1.6),
        gain(shaped(lowpass(noise(0.95), 0.93), attack=0.12, curve=1.5), 1.6),
        gain(shaped(bubbles(0.95, 20, 300, 900), attack=0.1, curve=1.0), 0.25)), 0.8)
    save("water_pulse", mix(
        whoosh(0.5, 300, 1300, 0.6, 0.25),
        gain(shaped(tone(0.3, 95, 48), curve=2.0), 1.0),
        gain(shaped(bubbles(0.5, 12, 350, 1000), curve=1.1), 0.3)), 0.75)
    save("water_orb", mix(
        gain(shaped(tone(0.34, 150, 330), attack=0.05, curve=1.8), 0.7),
        gain(shaped(resonate(noise(0.34), 520, 0.9), attack=0.05, curve=2.0), 0.8),
        gain(bubbles(0.34, 7, 300, 800), 0.35)), 0.55)
    save("water_spout", mix(
        whoosh(0.62, 350, 1700, 0.5, 0.18),
        gain(shaped(mix(tone(0.3, 120, 42), gain(lowpass(noise(0.3), 0.9), 1.0)), curve=2.4), 1.0),
        later(gain(bubbles(0.45, 14, 500, 1500), 0.28), 0.12)), 0.8)
    save("frost_breath", mix(
        shaped(resonate(noise(1.2), 2600, 0.7), attack=0.12, curve=1.1),
        gain(shaped(resonate(noise(1.2), 700, 0.5), attack=0.1, curve=1.2), 0.6),
        gain(shaped(crackle(1.2, 0.004), attack=0.1, curve=1.0), 0.16)), 0.5)
    save("ice_spike", mix(
        gain(shaped(crackle(0.4, 0.03), curve=2.0), 0.5),
        gain(shaped(mix(tone(0.26, 150, 46), gain(lowpass(noise(0.26), 0.8), 0.9)), curve=2.8), 1.0),
        gain(bell(0.5, 1750, 9), 0.16)), 0.75)


def necromancy_sounds():
    random.seed(53)
    save("bone_throw", mix(
        whoosh(0.24, 700, 2100, 1.0, 0.2),
        gain(bone(0.12, 420, 40), 0.35),
        later(gain(bone(0.1, 560, 48), 0.2), 0.05)), 0.6)
    save("soul_bolt", mix(
        shaped(resonate(noise(0.36), 1250, 2.2), attack=0.03, curve=1.8),
        gain(shaped(mouth(buzz([(0.0, 300), (0.25, 420), (1.0, 170)], 0.36, 0.04), [(0.0, 500, 1300), (1.0, 350, 900)]), attack=0.04, curve=1.6), 0.5),
        gain(shaped(tone(0.2, 130, 60), curve=2.2), 0.5)), 0.55)
    save("grave_burst", mix(
        shaped(mix(tone(0.3, 120, 44), gain(lowpass(noise(0.3), 0.9), 1.3)), curve=2.6),
        gain(shaped(gravel(0.5), attack=0.01, curve=1.6), 0.55),
        later(gain(bone(0.14, 300, 30), 0.5), 0.05),
        later(gain(bone(0.12, 390, 34), 0.4), 0.11),
        later(gain(bone(0.12, 340, 34), 0.35), 0.16)), 0.8)
    save("skull_throw", mix(
        whoosh(0.3, 380, 1300, 0.9, 0.3),
        *[later(gain(bone(0.07, 520 + 60 * (n % 2), 60), 0.45), 0.05 + 0.055 * n) for n in range(4)]), 0.55)
    save("skull_blast", mix(
        shaped(mix(tone(0.5, 115, 36), gain(lowpass(noise(0.5), 0.88), 1.2)), curve=2.5),
        gain(shaped(resonate(noise(0.55), 900, 1.0), attack=0.02, curve=2.0), 0.5),
        *[later(gain(bone(0.12, hz, 32), 0.3), at) for hz, at in ((460, 0.06), (610, 0.12), (380, 0.2), (540, 0.29))]), 0.85)


def later(samples, seconds):
    return [0.0] * int(RATE * seconds) + samples


def struck(length, hz, fade, parts):
    """A thing that was hit: tones that die away, the higher ones sooner."""
    out = [0.0] * int(RATE * length)
    for ratio, amount in parts:
        for i in range(len(out)):
            t = i / RATE
            out[i] += amount * math.sin(math.tau * hz * ratio * t) * math.exp(-fade * ratio ** 0.6 * t)
    return shaped(out, attack=0.001, curve=0.5)


def bone(length, hz, fade):
    """A dry, hollow knock."""
    knock = struck(length, hz, fade, ((1.0, 1.0), (2.57, 0.42), (4.9, 0.18)))
    return mix(knock, gain(shaped(lowpass(noise(0.006), 0.3), attack=0.0005), 0.35))


def bell(length, hz, fade):
    """A small clear note, like a tuned bone."""
    return struck(length, hz, fade, ((1.0, 1.0), (2.0, 0.22), (3.93, 0.12)))


def squeak(length, start_hz, end_hz):
    """Rubber on a hard floor. It trembles a little."""
    out, phase = [], 0.0
    count = int(RATE * length)
    for i in range(count):
        hz = start_hz + (end_hz - start_hz) * i / count
        phase += hz * (1.0 + 0.03 * math.sin(math.tau * 47.0 * i / RATE)) / RATE
        out.append(math.sin(math.tau * phase) + 0.45 * math.sin(2 * math.tau * phase) + 0.2 * math.sin(3 * math.tau * phase))
    return shaped(out, attack=0.012, curve=1.5)


def crackle(length, chance):
    """Single sharp clicks, spread by chance."""
    out = [random.uniform(-1.0, 1.0) if random.random() < chance else 0.0 for _ in range(int(RATE * length))]
    return lowpass(out, 0.25)


def resonate(samples, hz, narrowness):
    """Keeps the part of a noise around one pitch. Higher is narrower."""
    turn = math.tau * hz / RATE
    width = math.sin(turn) / (2.0 * narrowness)
    out, x1, x2, y1, y2 = [], 0.0, 0.0, 0.0, 0.0
    for x in samples:
        y = (width * (x - x2) + 2.0 * math.cos(turn) * y1 - (1.0 - width) * y2) / (1.0 + width)
        x1, x2, y1, y2 = x, x1, y, y1
        out.append(y)
    return out


def gravel(length):
    """Shoes dragged over dirt: a low grind with small stones in it."""
    grind = resonate(noise(length), 620, 0.7)
    stones = resonate(crackle(length, 0.02), 1500, 1.0)
    return mix(grind, gain(stones, 1.4))


def wind(length):
    """Air past the ears. Two bands that swell against each other."""
    low = resonate(noise(length), 260, 0.8)
    high = resonate(noise(length), 640, 1.6)
    out = []
    for i in range(len(low)):
        swell = math.sin(math.tau * i / RATE / 1.4)
        out.append(low[i] * (1.0 + 0.2 * swell) + high[i] * 0.5 * (1.0 - 0.35 * swell))
    return out


# Seconds of a loop that are blended from its end into its start.
_SEAM = 0.25


def loop(samples):
    """Makes the end run into the start without a click."""
    seam = int(RATE * _SEAM)
    size = len(samples) - seam
    out = samples[:size]
    for i in range(seam):
        share = i / seam * math.pi * 0.5
        out[i] = samples[i] * math.sin(share) + samples[size + i] * math.cos(share)
    return out


if __name__ == "__main__":
    main()
