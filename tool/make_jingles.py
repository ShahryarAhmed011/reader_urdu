"""Makes the celebration music: assets/sfx/word_complete.mp3 (a finished
word) and sentence_complete.mp3 (a finished sentence, and the unlock), with
wav masters in design/sfx-wav/.

All made here from nothing: glockenspiel and marimba notes (added-up
sine partials that ring and fade), a soft bass, a shaker, a sprinkle of
high sparkles, and a little room reverb. No samples from anywhere.

    word_complete      ~2.4 s: a quick climb up the chord, a bright chord
                       with a bass under it, then sparkles fading away.
    sentence_complete  ~3.4 s: "ta-ta-ta-taaa!", then a big chord, a
                       second rise, and a long sparkly tail.

Run from the project root:
    build/kvenv/bin/python tool/make_jingles.py
"""
import os

import numpy as np
import soundfile as sf

RATE = 44_100
OUT = "assets/sfx"
MASTERS = "design/sfx-wav"

NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(name):
    """'C5' to its frequency."""
    return 440.0 * 2 ** ((NOTES[name[0]] + 12 * (int(name[1:]) + 1) - 69) / 12)


def track(seconds):
    return np.zeros(int(seconds * RATE))


def add(out, sound, at, gain=1.0):
    i = int(at * RATE)
    sound = sound[: max(0, len(out) - i)]
    out[i:i + len(sound)] += sound * gain


def struck(freq, seconds, partials):
    """A struck note: [partials] are (ratio, level, how much faster it
    fades). A 2 ms attack, so it starts clean."""
    t = np.arange(int(seconds * RATE)) / RATE
    x = np.zeros_like(t)
    for ratio, level, speed in partials:
        f = freq * ratio
        if f > RATE / 2.2:
            continue
        x += level * np.sin(2 * np.pi * f * t) * np.exp(-t * speed * 5 / seconds)
    attack = min(len(x), int(0.002 * RATE))
    x[:attack] *= np.linspace(0, 1, attack)
    return x


def glock(name, seconds=1.2):
    return struck(hz(name), seconds, [(1, 1, 1), (2.76, 0.35, 2.2),
                                      (5.40, 0.18, 4), (8.93, 0.08, 6)])


def marimba(name, seconds=0.9):
    return struck(hz(name), seconds, [(1, 1, 1), (3.93, 0.3, 3.5),
                                      (9.2, 0.08, 8)])


def shaker(seconds, rng, hits=10):
    """Soft, high noise ticks."""
    out = track(seconds)
    n = int(0.05 * RATE)
    for k in range(hits):
        noise = rng.standard_normal(n)
        noise = np.diff(noise, prepend=0)  # brighter
        env = np.exp(-np.arange(n) / RATE * 70)
        add(out, noise * env, k * seconds / hits, 0.06 * (1 - k / hits * 0.6))
    return out


def sparkles(start, seconds, rng, count=10, level=0.25):
    """High glockenspiel notes, quickly, getting quieter."""
    out = track(start + seconds + 1.2)
    pool = ["C7", "E7", "G7", "A6", "D7", "G6", "E6"]
    for k in range(count):
        at = start + seconds * (k / count) + rng.uniform(-0.02, 0.02)
        add(out, glock(rng.choice(pool), 0.6), at, level * (1 - k / count) ** 1.3)
    return out


def room(x, wet=0.22):
    """A small, bright room: a few comb filters and all-pass smearing."""
    out = np.copy(x)
    for delay, feedback in [(0.0297, 0.72), (0.0371, 0.70), (0.0411, 0.68),
                            (0.0437, 0.66)]:
        d = int(delay * RATE)
        y = np.copy(x)
        for i in range(d, len(y)):
            y[i] += feedback * y[i - d]
        out += wet / 4 * y
    for delay, g in [(0.005, 0.7), (0.0017, 0.7)]:
        d = int(delay * RATE)
        y = np.zeros_like(out)
        for i in range(len(out)):
            y[i] = -g * out[i] + (out[i - d] if i >= d else 0) + g * (y[i - d] if i >= d else 0)
        out = y
    return out


def finish(x, peak_db=-1.0):
    fade = int(0.25 * RATE)
    x[-fade:] *= np.linspace(1, 0, fade)
    return x / (np.max(np.abs(x)) or 1) * 10 ** (peak_db / 20)


def write(name, x):
    x = x.astype(np.float32)
    os.makedirs(MASTERS, exist_ok=True)
    sf.write(os.path.join(MASTERS, name + ".wav"), x, RATE, subtype="PCM_16")
    sf.write(os.path.join(OUT, name + ".mp3"), x, RATE, format="MP3")
    print(f"{name}: {len(x) / RATE:.2f} s")


def word_complete():
    rng = np.random.default_rng(4)
    out = track(2.4)
    # Up the chord, quickly.
    for k, n in enumerate(["G5", "C6", "E6", "G6"]):
        add(out, glock(n, 0.9), 0.08 * k, 0.55)
        add(out, marimba(n[0] + str(int(n[1]) - 1), 0.5), 0.08 * k, 0.35)
    # The bright chord, with a bass under it.
    for n in ["C6", "E6", "G6", "C7"]:
        add(out, glock(n, 1.6), 0.36, 0.42)
    for n in ["C5", "E5", "G5"]:
        add(out, marimba(n, 1.0), 0.36, 0.38)
    add(out, marimba("C3", 1.2), 0.36, 0.9)
    add(out, shaker(0.6, rng), 0.36)
    add(out, sparkles(0.55, 0.8, rng), 0, 1)
    write("word_complete", finish(room(out)))


def sentence_complete():
    rng = np.random.default_rng(9)
    out = track(3.4)
    # Ta-ta-ta-taaa!
    for k, (n, at) in enumerate([("G5", 0), ("G5", 0.13), ("G5", 0.26),
                                 ("C6", 0.42)]):
        long = k == 3
        add(out, glock(n, 1.6 if long else 0.5), at, 0.6)
        add(out, marimba(n[0] + str(int(n[1]) - 1), 1.0 if long else 0.35), at, 0.4)
    # The big chord.
    for n in ["C6", "E6", "G6", "C7"]:
        add(out, glock(n, 2.0), 0.42, 0.4)
    for n in ["C5", "E5", "G5", "C6"]:
        add(out, marimba(n, 1.2), 0.42, 0.33)
    add(out, marimba("C3", 1.4), 0.42, 0.9)
    add(out, marimba("G3", 1.0), 0.42, 0.5)
    add(out, shaker(0.9, rng, 14), 0.42)
    # A second rise, and the last chord.
    for k, n in enumerate(["E6", "G6", "C7", "E7"]):
        add(out, glock(n, 0.8), 1.1 + 0.07 * k, 0.4)
    for n in ["C6", "G6", "C7"]:
        add(out, glock(n, 2.2), 1.45, 0.38)
    add(out, marimba("C3", 1.4), 1.45, 0.8)
    add(out, sparkles(1.6, 1.2, rng, 14, 0.22), 0, 1)
    write("sentence_complete", finish(room(out)))


if __name__ == "__main__":
    word_complete()
    sentence_complete()
