"""Makes the celebration, stampede, sparkle and menu sounds in assets/sfx/
(mp3), with wav masters in design/sfx-wav/.

Everything is built here from nothing: tones, noise, and cheers spoken by
Kokoro (the app's studio voice model, Apache 2.0) in several of its voices,
raised in pitch and layered into a small crowd. No recording from anywhere
else goes in.

The shapes follow measurements of a reference reading app (lengths, how the
loudness rises and falls, how bright and how noisy each sound is):
  word_complete      a crowd cheer over a rising chime, loud for 1.2 s and
                     faded by 2.4 s, the length of the cheering characters.
                     The word is said again at 1.3 s, as the cheer falls away.
  sentence_complete  a bigger cheer in four waves with a longer fanfare,
                     3.4 s.
  stampede           many feet building up, passing and fading over 1.8 s,
                     the length of the run across the screen, with a few
                     squeals as it passes.
  sparkle            a thin, bright shimmer that thins out over 2.4 s.
  button, card_tap, carousel_tick, dial_click
                     soft mallet notes that ring for a moment, in place of
                     dry clicks.
pickup, drop, snap, whoosh and unlock are not made here and stay as they are.

Run on macOS from the project root, with the venv and model files described
in tool/make_studio_voice.py:
    <venv>/bin/python tool/make_sfx.py <folder with the Kokoro model files>

To make only some of them: add their names after the folder, for example
    <venv>/bin/python tool/make_sfx.py build/kokoro sparkle
"""
import os
import sys

import numpy as np
import soundfile as sf

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

RATE = 44_100
OUT = "assets/sfx"
MASTERS = "design/sfx-wav"

_kokoro = None


def kokoro():
    global _kokoro
    if _kokoro is None:
        from kokoro_onnx import Kokoro
        from make_studio_voice import ESPEAK
        models = sys.argv[1] if len(sys.argv) > 1 else "build/kokoro"
        _kokoro = Kokoro(
            os.path.join(models, "kokoro-v1.0.onnx"),
            os.path.join(models, "voices-v1.0.bin"),
            espeak_config=ESPEAK,
        )
    return _kokoro


# ---------------------------------------------------------------- pieces

def silence(seconds):
    return np.zeros(int(seconds * RATE), dtype=np.float64)


def add(track, piece, at, gain=1.0):
    """Mixes [piece] into [track] starting [at] seconds in."""
    i = int(at * RATE)
    piece = piece[:max(0, len(track) - i)]
    track[i:i + len(piece)] += piece * gain


def resample(x, factor):
    """Plays [x] [factor] times faster (and so higher)."""
    n = int(len(x) / factor)
    return np.interp(np.arange(n) * factor, np.arange(len(x)), x)


def fade(x, fade_in=0.005, fade_out=0.02):
    x = np.array(x, dtype=np.float64)
    a, b = int(fade_in * RATE), int(fade_out * RATE)
    if a and len(x) > a:
        x[:a] *= np.linspace(0, 1, a)
    if b and len(x) > b:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def shape(x, points):
    """Loudness over time: [points] is (seconds, level 0..1), joined by
    straight lines."""
    t = np.arange(len(x)) / RATE
    times, levels = zip(*points)
    return x * np.interp(t, times, levels)


def mallet(freq, seconds, bright=0.35):
    """A soft struck note: the note, a little of its octave and of the one
    above, each dying away faster than the last, and a tiny knock."""
    t = np.arange(int(seconds * RATE)) / RATE
    decay = 5.0 / seconds
    x = np.sin(2 * np.pi * freq * t) * np.exp(-decay * t)
    x += bright * np.sin(2 * np.pi * 2 * freq * t) * np.exp(-2.2 * decay * t)
    x += 0.4 * bright * np.sin(2 * np.pi * 4 * freq * t) * np.exp(-5 * decay * t)
    return fade(x, 0.003, 0.03)


def noise(seconds, low, high, rng):
    """Noise between two frequencies."""
    n = int(seconds * RATE)
    spec = np.fft.rfft(rng.standard_normal(n))
    freq = np.fft.rfftfreq(n, 1 / RATE)
    spec[(freq < low) | (freq > high)] = 0
    x = np.fft.irfft(spec, n)
    return x / (np.max(np.abs(x)) or 1.0)


def level(x, rms_db, peak_db=-1.5):
    """Sets the loudness of the sounding part, holding peaks under
    [peak_db] with a soft limit rather than a hard clip."""
    x = np.array(x, dtype=np.float64)
    body = x[np.abs(x) > np.max(np.abs(x)) * 0.02]
    rms = np.sqrt(np.mean(body ** 2)) or 1.0
    x *= 10 ** (rms_db / 20) / rms
    top = 10 ** (peak_db / 20)
    return np.tanh(x / top) * top if np.max(np.abs(x)) > top * 0.8 else x


def write(name, x):
    x = np.asarray(x, dtype=np.float32)
    os.makedirs(MASTERS, exist_ok=True)
    sf.write(os.path.join(MASTERS, name + ".wav"), x, RATE, subtype="PCM_16")
    sf.write(os.path.join(OUT, name + ".mp3"), x, RATE, format="MP3")
    print(f"{name}: {len(x) / RATE:.2f} s")


# ----------------------------------------------------------------- crowd

_said = {}


def say(text, voice, speed):
    key = (text, voice, speed)
    if key not in _said:
        samples, rate = kokoro().create(
            text, voice=voice, speed=speed, lang="en-us", is_phonemes=True)
        x = np.asarray(samples, dtype=np.float64)
        peak = np.max(np.abs(x)) or 1.0
        loud = np.where(np.abs(x) > peak * 0.02)[0]
        x = x[loud[0]:loud[-1] + 1] / peak
        # To the working rate.
        _said[key] = resample(x, rate / RATE)
    return _said[key]


# The cheers, in Kokoro's phonetic spelling, with the vowels held long.
YAY = "jˈeɪːː!"
HOORAY = "huɹˈeɪːː!"
WOO_HOO = "wˈuːː hˈuːː!"
WHEE = "wˈiːːː!"

VOICES = ["af_heart", "af_bella", "af_nicole", "bf_emma", "am_puck",
          "am_fenrir", "af_sky", "af_nova", "bf_lily", "am_liam"]


def crowd(text, count, rng, speed=0.5, spread=0.12, up=(4, 9)):
    """[count] voices calling [text] together: each a little early or late,
    raised by a different amount (in semitones, [up]) so they sound small
    and excited, and no two the same loudness."""
    parts = []
    for i in range(count):
        voice = VOICES[i % len(VOICES)]
        # Deep voices are raised further, to sit with the others.
        lift = rng.uniform(*up) + (4 if voice.startswith("am_") else 0)
        x = resample(say(text, voice, speed), 2 ** (lift / 12))
        parts.append((rng.uniform(0, spread), rng.uniform(0.6, 1.0), fade(x, 0.01, 0.08)))
    out = silence(max(at + len(x) / RATE for at, _, x in parts) + 0.01)
    for at, gain, x in parts:
        add(out, x, at, gain)
    return out / (np.max(np.abs(out)) or 1.0)


# ---------------------------------------------------------------- sounds

C5, D5, E5, G5, A5, C6, E6, G6 = 523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1318.5, 1568.0


def shimmer(seconds, rng, start=1.0):
    """Tiny high pings, thinning out to nothing."""
    out = silence(seconds)
    count = int(26 * seconds)
    for _ in range(count):
        at = seconds * rng.random() ** 1.6  # more of them early
        f = rng.uniform(3000, 8500)
        ping = mallet(f, rng.uniform(0.05, 0.14), bright=0.1)
        add(out, ping, at, start * (1 - at / seconds) ** 1.5 * rng.uniform(0.4, 1.0))
    return out


def word_complete():
    rng = np.random.default_rng(11)
    out = silence(2.4)
    # The chime: up the chord, the top note ringing.
    for i, f in enumerate([C5, E5, G5, C6]):
        add(out, mallet(f, 1.4 if i == 3 else 0.7), 0.09 * i, 0.5)
    # The cheer: one call, a second one just behind it.
    add(out, crowd(YAY, 7, rng), 0.05, 1.0)
    add(out, crowd(HOORAY, 5, rng), 0.4, 0.75)
    add(out, shimmer(2.3, rng), 0.1, 0.3)
    # Full for 1.2 s, then away under the word that is said next.
    out = shape(out, [(0, 1), (1.15, 1), (1.5, 0.35), (2.4, 0)])
    write("word_complete", level(out, -15.5))


def sentence_complete():
    rng = np.random.default_rng(23)
    out = silence(3.4)
    # The fanfare: up the chord twice as far, then the whole chord at once.
    for i, f in enumerate([C5, E5, G5, C6, E6, G6]):
        add(out, mallet(f, 0.6), 0.08 * i, 0.45)
    for f in (C5, G5, C6, E6):
        add(out, mallet(f, 2.2), 0.56, 0.4)
    # Four waves of cheering, the first the biggest.
    add(out, crowd(HOORAY, 10, rng), 0.0, 1.0)
    add(out, crowd(YAY, 8, rng), 0.7, 1.0)
    add(out, crowd(WOO_HOO, 7, rng), 1.3, 1.0)
    add(out, crowd(YAY, 6, rng), 1.9, 0.85)
    add(out, shimmer(3.3, rng), 0.1, 0.3)
    out = shape(out, [(0, 1), (0.7, 1), (2.3, 0.6), (2.8, 0.3), (3.4, 0)])
    write("sentence_complete", level(out, -15.5))


def stampede():
    rng = np.random.default_rng(5)
    seconds = 1.8
    out = silence(seconds)

    def swell(at):  # far, near, gone: loudest as it passes
        return float(np.interp(at, [0, 0.35, 0.85, 1.25, seconds], [0.08, 0.45, 1.0, 0.8, 0.0]))

    # Feet: a low thud with a soft slap, more and more of them, then fewer.
    at = 0.0
    while at < seconds - 0.12:
        t = np.arange(int(0.11 * RATE)) / RATE
        f = rng.uniform(62, 105)
        thud = np.sin(2 * np.pi * f * t * (1 - 1.5 * t)) * np.exp(-34 * t)
        slap = noise(0.03, 700, 3500, rng) * np.exp(-150 * np.arange(int(0.03 * RATE)) / RATE)
        add(out, fade(thud, 0.002, 0.01), at, swell(at) * rng.uniform(0.6, 1.0))
        add(out, slap, at, swell(at) * 0.22)
        at += rng.uniform(0.02, 0.07) / max(0.3, swell(at))
    # The ground under them, and the dust they kick up.
    add(out, shape(noise(seconds, 40, 240, rng),
                   [(0, 0.05), (0.85, 1), (1.3, 0.7), (seconds, 0)]), 0, 0.5)
    add(out, shape(noise(seconds, 1200, 6000, rng),
                   [(0, 0), (0.5, 0.3), (0.95, 1), (1.4, 0.5), (seconds, 0)]), 0, 0.3)
    # A few squeals as they go by.
    add(out, crowd(WHEE, 4, rng, spread=0.3, up=(7, 11)), 0.55, 0.6)
    out = fade(out, 0.01, 0.15)
    write("stampede", level(out, -15.0))


def sparkle():
    rng = np.random.default_rng(3)
    out = shimmer(2.4, rng)
    # A few clear notes at the start, so it begins on something.
    for i, f in enumerate([E6, G6, 2 * C6]):
        add(out, mallet(f, 0.35, bright=0.15), 0.05 * i, 0.5)
    write("sparkle", level(fade(out, 0.002, 0.2), -21.0, peak_db=-5.0))


def menu_sounds():
    # Soft notes that ring briefly. Peaks well under the voice.
    def note(name, parts, peak_db):
        length = max(at + seconds for _, seconds, at, _ in parts) + 0.02
        out = silence(length)
        for freq, seconds, at, gain in parts:
            add(out, mallet(freq, seconds), at, gain)
        out *= 10 ** (peak_db / 20) / (np.max(np.abs(out)) or 1.0)
        write(name, out)

    G4, A4, B4 = 392.0, 440.0, 493.88
    note("button", [(G4, 0.32, 0, 1.0), (2 * G4, 0.18, 0, 0.25)], -5)
    note("card_tap", [(A4, 0.45, 0, 1.0), (E5, 0.40, 0.05, 0.6)], -5)
    note("carousel_tick", [(D5, 0.13, 0, 1.0)], -7)
    note("dial_click", [(B4, 0.16, 0, 1.0), (2 * B4, 0.08, 0, 0.3)], -7)


def main():
    os.makedirs(OUT, exist_ok=True)
    only = sys.argv[2:]
    if only:
        for name in only:
            globals()[name]()
        return
    word_complete()
    sentence_complete()
    stampede()
    sparkle()
    menu_sounds()


if __name__ == "__main__":
    main()
