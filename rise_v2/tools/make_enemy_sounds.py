#!/usr/bin/env python3
"""Makes the voices of the enemies and bosses in assets/audio/.

Run from the project folder:
    python3 tools/make_enemy_sounds.py

The helpers and the rest of the sounds are in make_sounds.py. Which enemy
says what is in resources/enemies/voices/. A voice file can play a sound
lower or higher, so a troll and a cave troll share theirs.
"""
import random

from make_sounds import (
    babble, bell, bone, buzz, crackle, gain, later, lowpass, mix, mouth, noise, resonate, save, shaped, struck, tone)

AH, EH, OH, UH = (750, 1250), (550, 1800), (450, 850), (520, 1050)


def throat(points, length, vowels, rough=0.08, curve=1.2, attack=0.03, breath=0.0):
    voice = mouth(buzz(points, length, rough), vowels)
    if breath > 0.0:
        voice = mix(voice, gain(resonate(noise(length), vowels[0][2], 1.2), breath))
    return shaped(voice, attack=attack, curve=curve)


def beasts():
    save("beast_grunt_1", throat([(0, 95), (0.3, 120), (1, 70)], 0.36, [(0, 380, 800), (0.5, 520, 950), (1, 320, 700)], 0.2), 0.6)
    save("beast_grunt_2", throat([(0, 130), (0.2, 150), (1, 80)], 0.24, [(0, 500, 1100), (1, 350, 750)], 0.25), 0.6)
    save("beast_roar", throat([(0, 110), (0.3, 175), (1, 65)], 0.85, [(0, 400, 900), (0.3, 780, 1300), (1, 350, 800)], 0.35, breath=0.5), 0.75)
    save("wolf_growl", throat([(0, 88), (0.5, 100), (1, 80)], 0.5, [(0, 380, 1400), (1, 460, 1500)], 0.45, curve=0.8, attack=0.08), 0.55)
    save("wolf_yelp", throat([(0, 620), (0.2, 1050), (1, 480)], 0.2, [(0, 800, 1900), (1, 600, 1500)], 0.05), 0.55)
    howl = [(0, 260), (0.18, 470), (0.7, 455), (1, 300)]
    save("wolf_howl", mix(throat(howl, 1.5, [(0, 420, 800), (0.4, 520, 900), (1, 380, 760)], 0.02, 0.7, 0.15),
                          later(throat([(s, hz * 0.8) for s, hz in howl], 1.2, [(0, 420, 800), (1, 400, 800)], 0.02, 0.8, 0.2), 0.25)), 0.6)
    save("spider_chitter", shaped(resonate(crackle(0.4, 0.03), 2600, 2.0), attack=0.03, curve=0.9), 0.5)
    save("spider_screech", mix(shaped(resonate(noise(0.45), 3200, 3.0), attack=0.02, curve=1.3),
                               throat([(0, 900), (0.2, 1500), (1, 700)], 0.45, [(0, 1500, 3000), (1, 1200, 2500)], 0.4)), 0.5)
    save("spore_gurgle", mix(*[later(shaped(tone(0.09, 160 + n * 25, 340 + n * 30), attack=0.02, curve=1.2), n * 0.075) for n in range(5)]), 0.5)


def people():
    save("hollow_moan_1", throat([(0, 118), (0.4, 132), (1, 92)], 0.75, [(0, 380, 820), (0.5, 560, 950), (1, 360, 760)], 0.04, 0.8, 0.12, 0.5), 0.5)
    save("hollow_moan_2", throat([(0, 98), (0.5, 90), (1, 108)], 0.6, [(0, 480, 1000), (1, 340, 780)], 0.06, 0.8, 0.12, 0.6), 0.5)
    save("hollow_gasp", throat([(0, 170), (0.3, 210), (1, 110)], 0.3, [(0, 650, 1300), (1, 450, 950)], 0.15, breath=1.2), 0.55)
    save("hollow_whistle", mix(shaped(tone(0.16, 1500, 2100), attack=0.02, curve=0.8), later(shaped(tone(0.3, 2100, 1400), attack=0.02, curve=1.0), 0.18)), 0.4)
    save("ghoul_shriek", throat([(0, 380), (0.2, 820), (0.6, 760), (1, 300)], 0.75, [(0, 700, 1700), (0.4, 1100, 2300), (1, 600, 1400)], 0.4, breath=0.8), 0.6)
    save("kobold_bark_1", babble([(0.06, 1.2, *EH), (0.05, 1.0, *EH), (0.08, 0.8, *AH)], 240, gap=0.02), 0.55)
    save("kobold_bark_2", babble([(0.05, 0.9, *AH), (0.05, 1.3, *EH), (0.05, 0.9, *AH), (0.05, 1.3, *EH)], 230, gap=0.02), 0.55)
    save("kobold_bark_3", babble([(0.1, 0.8, *UH), (0.06, 1.1, *EH)], 250, gap=0.015), 0.55)
    save("kobold_yip", throat([(0, 480), (0.25, 700), (1, 300)], 0.17, [(0, 700, 1900), (1, 500, 1400)], 0.12), 0.55)
    save("orc_grunt_1", throat([(0, 105), (0.25, 140), (1, 82)], 0.3, [(0, 420, 900), (0.4, 650, 1100), (1, 380, 800)], 0.3), 0.6)
    save("orc_grunt_2", throat([(0, 150), (0.3, 180), (1, 95)], 0.22, [(0, 620, 1200), (1, 420, 900)], 0.3), 0.6)
    save("orc_laugh", babble([(0.1, 1.2 - n * 0.08, *AH) for n in range(4)], 118, gap=0.05), 0.55)
    save("orc_roar", throat([(0, 140), (0.25, 230), (0.6, 210), (1, 90)], 0.7, [(0, 550, 1000), (0.3, 850, 1350), (1, 420, 900)], 0.4, breath=0.5), 0.7)


def things():
    save("stone_grind", shaped(mix(resonate(noise(0.5), 210, 0.8), gain(resonate(crackle(0.5, 0.02), 700, 1.0), 1.2)), attack=0.08, curve=0.9), 0.6)
    save("stone_crumble", mix(shaped(lowpass(noise(0.6), 0.9), curve=1.8), *[later(gain(bone(0.12, random.uniform(180, 420), 30), 0.35), random.uniform(0, 0.4)) for _ in range(9)]), 0.7)
    save("bone_rattle_1", mix(*[later(gain(bone(0.08, random.uniform(500, 900), 45), random.uniform(0.5, 1.0)), n * 0.05) for n in range(5)]), 0.5)
    save("bone_rattle_2", mix(*[later(gain(bone(0.08, random.uniform(620, 1100), 45), random.uniform(0.5, 1.0)), n * 0.035) for n in range(4)]), 0.5)
    save("bone_break", mix(*[later(bone(0.12, random.uniform(300, 1000), 32), random.uniform(0, 0.22)) for _ in range(10)]), 0.65)
    save("crystal_hum", shaped(mix(tone(0.7, 520, 524), gain(tone(0.7, 783, 779), 0.6), gain(tone(0.7, 1310, 1320), 0.3)), attack=0.2, curve=1.0), 0.4)
    save("crystal_chime", mix(bell(0.5, 1480, 7), later(bell(0.4, 1980, 8), 0.05), gain(shaped(resonate(noise(0.2), 4200, 3.0), curve=2.0), 0.4)), 0.5)
    for n, hz in ((1, 294), (2, 349)):
        save(f"choir_note_{n}", mix(*[throat([(0, hz * m), (1, hz * m * 0.995)], 0.9, [(0, 420, 900), (1, 560, 1000)], 0.01, 0.8, 0.25) for m in (1.0, 1.5, 2.01)]), 0.45)
    save("choir_break", mix(*[later(bell(0.6, random.uniform(700, 2400), 6), random.uniform(0, 0.15)) for _ in range(7)]), 0.55)
    save("wraith_whisper", shaped(mix(resonate(noise(0.7), 1900, 2.0), gain(resonate(noise(0.7), 3100, 3.0), 0.7)), attack=0.2, curve=1.2), 0.45)


def bosses():
    """Each boss has a voice for when it wakes, and one or two of its own."""
    save("knight_wakes", mix(throat([(0, 62), (0.4, 84), (1, 46)], 1.6, [(0, 340, 700), (0.4, 520, 900), (1, 300, 640)], 0.12, 0.8, 0.2, 0.4),
                             gain(shaped(resonate(crackle(1.6, 0.012), 500, 1.0), attack=0.1, curve=0.8), 1.3)), 0.9)
    save("king_wakes", mix(throat([(0, 74), (0.3, 104), (0.7, 96), (1, 50)], 1.7, [(0, 450, 850), (0.4, 650, 1000), (1, 360, 700)], 0.18, 0.8, 0.12, 0.3),
                           *[later(gain(struck(0.3, random.uniform(700, 1500), 9, ((1, 1), (2.7, 0.6), (5.1, 0.4))), 0.3), n * 0.13) for n in range(9)]), 0.9)
    save("beast_wakes", mix(throat([(0, 70), (0.25, 150), (0.6, 120), (1, 48)], 1.5, [(0, 400, 900), (0.3, 850, 1500), (1, 380, 800)], 0.5, 0.9, 0.06, 0.9),
                            gain(shaped(resonate(noise(1.5), 2600, 3.0), attack=0.2, curve=1.3), 0.5)), 0.9)
    save("saint_wakes", mix(*[throat([(0, hz), (0.5, hz * 1.06), (1, hz * 0.94)], 1.9, [(0, 480, 1000), (0.5, 800, 1300), (1, 420, 900)], 0.03, 0.8, 0.3, 0.3) for hz in (196, 233, 392)]), 0.8)
    save("wyrm_wakes", mix(throat([(0, 120), (0.2, 330), (0.55, 270), (1, 80)], 1.8, [(0, 500, 1200), (0.3, 1000, 1900), (1, 420, 900)], 0.5, 0.9, 0.05, 1.1), shaped(tone(1.8, 70, 34), attack=0.1, curve=1.0)), 0.95)
    save("risen_wakes", mix(*[throat([(0, hz), (1, hz * 0.89)], 2.2, [(0, 420, 860), (0.5, 600, 980), (1, 380, 780)], 0.03, 0.7, 0.35, 0.2) for hz in (55, 82.5, 110, 165)]), 0.9)
    save("great_bell", struck(2.4, 98, 1.6, ((1, 1), (2.0, 0.6), (2.4, 0.5), (3.0, 0.35), (4.1, 0.3), (5.4, 0.2))), 0.95)
    save("heavy_swing", shaped(lowpass(noise(0.42), 0.88), attack=0.16, curve=1.6), 0.75)
    save("heavy_blow", mix(shaped(tone(0.6, 92, 28), curve=2.0), gain(shaped(lowpass(noise(0.5), 0.85), curve=2.6), 1.1),
                           *[later(gain(bone(0.12, random.uniform(150, 420), 26), 0.25), random.uniform(0.02, 0.3)) for _ in range(6)]), 1.0)
    save("fire_breath", shaped(mix(lowpass(noise(1.6), 0.86), gain(resonate(noise(1.6), 420, 0.8), 1.2)), attack=0.18, curve=0.6), 0.8)
    save("wing_beat", shaped(lowpass(noise(0.4), 0.93), attack=0.12, curve=1.5), 0.8)
    save("burrow", shaped(mix(resonate(noise(0.9), 130, 0.7), gain(resonate(crackle(0.9, 0.03), 420, 0.9), 1.5)), attack=0.1, curve=0.8), 0.85)
    save("chain_snap", mix(*[later(struck(0.4, random.uniform(500, 1700), 8, ((1, 1), (2.7, 0.7), (5.1, 0.5))), random.uniform(0, 0.12)) for _ in range(6)]), 0.75)
    save("boss_falls", mix(shaped(tone(2.4, 60, 22), attack=0.01, curve=1.3), gain(shaped(lowpass(noise(2.4), 0.93), attack=0.02, curve=1.5), 1.6),
                           later(gain(bell(1.6, 392, 2.2), 0.35), 0.5), later(gain(bell(1.6, 587, 2.2), 0.3), 0.75)), 1.0)


if __name__ == "__main__":
    random.seed(29)
    beasts()
    people()
    things()
    bosses()
    print("Wrote the enemy voices")
