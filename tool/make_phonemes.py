"""Makes the letter sounds in assets/phonemes/: what a child hears on picking
up a letter, and during the sound-out after a word.

Sources:
  design/phonemes-original/a.wav..z.wav  Open Letter Sounds (CC0), as
      delivered. Fixed here: b, d, g and j lose the "uh" that followed them
      (it made "b-e-d" impossible to blend); c makes k's sound; p's low thump
      is filtered out.
  Kokoro, the app's studio voice, for the sounds spelled with more than one
      letter. ee, ay, igh, ar, er and ow are said after an "s" ("see",
      "say"...) and cut where the voice starts. oo, oa and aw are cut from the
      steady middle of "school", "open" and "walk", and oo_short from the
      middle of its own vowel, then lengthened by repeating whole pitch
      periods. sh is cut from the end of "fish", th from the end of "bath"
      and held with fresh noise of the same colour.
  v and th_v (the th of "the") are built: the voiced hum of the original v,
      with the friction of f (for v) or of th (for th_v) mixed under it.
      Kokoro turns both to whispers at the end of a word, so they cannot be
      cut from one.
  uh is u's sound, and ah is o's sound.

assets/phonemes/short/ gets the start of every sound as a short pip, played
again and again while a letter is dragged.

Every clip is trimmed to the sound itself, faded in and out, and set to the
same loudness as the word voice, so letters and words sound equally loud;
short, punchy sounds (d, g, k, p...) get a gentle limiter on their burst so
they can be that loud without clipping. b, a 36 ms pop, stays about 4 dB
quieter: more would mean squashing it, or keeping the "uh" after it.

Run on macOS, with the venv and model files described in
tool/make_studio_voice.py:
    <venv>/bin/python tool/make_phonemes.py <folder with the Kokoro model files>
Just the drag pips (and their pitch variants), from the sounds already made:
    <venv>/bin/python tool/make_phonemes.py --shorts
"""
import glob
import os
import shutil
import subprocess
import sys
import tempfile

import numpy as np
import soundfile as sf

ORIGINALS = "design/phonemes-original"
OUT = "assets/phonemes"
RATE = 24_000

# Kokoro phonetic spelling. Vowels said after "s", cut where the voice starts.
VOWELS = {
    "ee": "sˈiː",     # see
    "ay": "sˈeɪ",     # say, not "eye"
    "igh": "sˈaɪ",    # sigh
    "ar": "sˈɑːɹ",    # star
    "er": "sˈɜː",     # sir
    "ow": "sˈaʊ",     # cow
}
# Vowels cut from the steady middle of a word, where they do not glide:
# (word, speed, from ms, to ms, lengthened to ms).
WORD_VOWELS = {
    "oo": ("skˈuːl", 0.85, 345, 430, 300),     # school: before the l
    "oa": ("ˈoʊpən", 0.85, 75, 262, 300),      # open: up to the p
    "aw": ("wˈɔːk", 0.85, 185, 262, 300),      # walk: after the w, before the k
    "oo_short": ("sˈʊ", 0.85, 307, 397, 200),  # the middle of its own vowel
}
# Sounds cut from the end of a word.
ENDINGS = {
    "sh": "fˈɪʃ",   # fish
    "th": "bˈæθ",   # bath
}
# Where the "uh" after the consonant starts (ms): cut there. b keeps a short
# voiced lead; g starts in the silence before its burst, after a hum.
CUTS = {"b": (74, 110), "d": (0, 88), "g": (132, 185), "j": (0, 125)}


# While a letter is dragged its sound repeats as short pips, about three a
# second ("f-f-f-f"): the start of each sound, this long (ms), faded out.
# Sounds that glide or have two parts need longer to be themselves.
SHORT_MS = 180
SHORT_LONGER_MS = {"igh": 280, "ay": 280, "ow": 280, "x": 280, "q": 225}
SHORT_OUT = "assets/phonemes/short"

# b, d, g and j on their own are a pop too short to hear as a letter when
# repeated ("b-b-b" came out as clicks). Their drag pips are cut from the
# original recordings with the pop and the first moment of its release (ms).
SHORT_FROM_ORIGINAL = {"b": (70, 150), "d": (40, 130), "g": (132, 215),
                       "j": (20, 170)}

# Variety while dragging: each pip also in other pitches (semitones), so
# the repeats can go up and down like a voice playing with the sound.
# <key>_1.wav, <key>_2.wav... next to <key>.wav.
SHORT_VARIANTS = [3, -2, 6]


# --- signal helpers ----------------------------------------------------------

def frames(x, ms=5):
    """Level (dBFS) and zero-crossing rate per frame of [ms]."""
    n = int(RATE * ms / 1000)
    level, zcr = [], []
    for i in range(0, max(1, len(x) - n + 1), n):
        seg = x[i:i + n]
        level.append(20 * np.log10(np.sqrt(np.mean(seg ** 2)) + 1e-9))
        zcr.append(np.mean(np.abs(np.diff(np.sign(seg))) > 0))
    return np.array(level), np.array(zcr), n


def biquad(x, b, a):
    b = np.asarray(b, float) / a[0]
    a = np.asarray(a, float) / a[0]
    y = np.zeros_like(x)
    x1 = x2 = y1 = y2 = 0.0
    for i, v in enumerate(x):
        out = b[0] * v + b[1] * x1 + b[2] * x2 - a[1] * y1 - a[2] * y2
        x2, x1, y2, y1 = x1, v, y1, out
        y[i] = out
    return y


def high_pass(x, freq, q=0.7071):
    w = 2 * np.pi * freq / RATE
    alpha = np.sin(w) / (2 * q)
    c = np.cos(w)
    return biquad(x, [(1 + c) / 2, -(1 + c), (1 + c) / 2],
                  [1 + alpha, -2 * c, 1 - alpha])


def low_pass(x, freq, q=0.7071):
    w = 2 * np.pi * freq / RATE
    alpha = np.sin(w) / (2 * q)
    c = np.cos(w)
    return biquad(x, [(1 - c) / 2, 1 - c, (1 - c) / 2],
                  [1 + alpha, -2 * c, 1 - alpha])


def similarity(a, b):
    return float(np.dot(a, b) / (np.sqrt(np.dot(a, a) * np.dot(b, b)) + 1e-12))


def pitch_period(x):
    """Samples in one period of the voice in [x]: the first lag whose
    likeness is near the best (so never two periods, or half of one)."""
    x = x - np.mean(x)
    lo, hi = int(RATE / 400), int(RATE / 75)
    r = np.array([similarity(x[:-t], x[t:]) for t in range(lo, hi)])
    peaks = [i for i in range(1, len(r) - 1)
             if r[i] >= r[i - 1] and r[i] >= r[i + 1]]
    best = max(r[i] for i in peaks)
    return lo + next(i for i in peaks if r[i] >= 0.9 * best)


def lengthen(x, ms):
    """A steady vowel made [ms] long by repeating about four pitch periods
    from its middle, joined with 4 ms crossfades. The loop is cut where its
    end matches its start best, so the joins do not click or buzz."""
    want = int(RATE * ms / 1000)
    if len(x) >= want:
        return x
    per = pitch_period(x[len(x) // 4:len(x) // 4 + int(RATE * 0.04)])
    start = len(x) // 2 - 2 * per
    look = int(RATE * 0.008)
    size = max(range(4 * per - per // 3, 4 * per + per // 3),
               key=lambda n: similarity(x[start:start + look],
                                        x[start + n:start + n + look]))
    # Each repeat starts [size] after the last: the loop carries an extra
    # crossfade's worth, which overlaps the next repeat's start.
    xf = int(RATE * 0.004)
    loop = x[start:start + size + xf]
    head, tail = x[:start], x[start + size + xf:]
    body = loop.copy()
    ramp = np.linspace(0, 1, xf)
    while len(head) + len(body) + len(tail) < want:
        body = np.concatenate([body[:-xf],
                               body[-xf:] * (1 - ramp) + loop[:xf] * ramp,
                               loop[xf:]])
    return np.concatenate([head, body, tail])


def hold(x, ms, seed=7):
    """A hiss made [ms] long: its own start and end, with fresh noise of the
    same colour between them (grains of its steady, loudest part)."""
    want = int(RATE * ms / 1000)
    if len(x) >= want:
        return x
    level, _, n = frames(x)
    steady = np.where(level > level.max() - 4)[0]
    a, b = steady[0] * n, (steady[-1] + 1) * n
    core = x[a:b]
    xf = int(RATE * 0.01)
    head, tail = x[:a + xf], x[b - xf:]
    mid = more_noise(core, want - len(head) - len(tail) + 2 * xf, seed)
    mid *= rms(core) / rms(mid)
    return join(join(head, mid), tail)


def voiced(hum, friction, under_db=12):
    """A voiced hiss (v, the th of "the"): [hum] with [friction] mixed in
    [under_db] below it, so the voice carries and the hiss shapes it."""
    hum = low_pass(low_pass(hum, 1000), 1000)
    friction = friction[:len(hum)]
    gain = rms(hum) / rms(friction) * 10 ** (-under_db / 20)
    return fade(hum + gain * friction, 20, 40)


def without_thump(x, start_ms=38, end_ms=62, xf_ms=5):
    """p's burst with its low thump filtered out (it sounded like a knock on
    the microphone); the rest of the clip is left alone."""
    clean = high_pass(high_pass(x, 350), 350)
    a, b = int(RATE * start_ms / 1000), int(RATE * end_ms / 1000)
    n = int(RATE * xf_ms / 1000)
    mix = np.zeros(len(x))
    mix[a:b] = 1
    mix[a - n:a] = np.linspace(0, 1, n)
    mix[b:b + n] = np.linspace(1, 0, n)
    return x * (1 - mix) + clean * mix


def more_noise(core, length, seed=7):
    """[length] samples of noise with the colour of [core], made of random
    25 ms grains of it, overlapped half way: no loop to hear. (Sine windows
    keep the power steady where two grains overlap.)"""
    rng = np.random.default_rng(seed)
    g = int(RATE * 0.025)
    hop = g // 2
    win = np.sin(np.pi * (np.arange(g) + 0.5) / g)
    out = np.zeros(length + g)
    for at in range(0, length, hop):
        i = int(rng.integers(0, len(core) - g))
        out[at:at + g] += core[i:i + g] * win
    return out[:length]


def join(a, b, ms=10):
    """[a] then [b], crossfaded over [ms] at equal power (they are noise, so
    they do not line up)."""
    n = int(RATE * ms / 1000)
    ramp = np.linspace(0, np.pi / 2, n)
    return np.concatenate([a[:-n], a[-n:] * np.cos(ramp) + b[:n] * np.sin(ramp),
                           b[n:]])


def rms(x):
    return float(np.sqrt(np.mean(x ** 2)) + 1e-12)


def limit(x, ceiling, most_db=6, attack_ms=1, release_ms=10):
    """Keeps [x] under [ceiling] by turning down only its loudest moments,
    looking [attack_ms] ahead and recovering over [release_ms]; never by
    more than [most_db]."""
    need = np.minimum(1.0, ceiling / (np.abs(x) + 1e-12))
    need = np.maximum(need, 10 ** (-most_db / 20))
    a = int(RATE * attack_ms / 1000)
    padded = np.concatenate([need, np.ones(a)])
    ahead = np.lib.stride_tricks.sliding_window_view(padded, a + 1).min(axis=1)
    gain = np.empty(len(x))
    current, r = 1.0, np.exp(-1 / (RATE * release_ms / 1000))
    for i in range(len(x)):
        v = ahead[i]
        current = v if v < current else v + (current - v) * r
        gain[i] = current
    return x * gain


def k_weight(x):
    """ITU-R BS.1770 K-weighting: a high shelf, then a high pass."""
    w = 2 * np.pi * 1500 / RATE
    gain = 10 ** (4 / 40)
    alpha = np.sin(w) / (2 / np.sqrt(2))
    c = np.cos(w)
    r = 2 * np.sqrt(gain) * alpha
    shelf = biquad(x,
                   [gain * ((gain + 1) + (gain - 1) * c + r),
                    -2 * gain * ((gain - 1) + (gain + 1) * c),
                    gain * ((gain + 1) + (gain - 1) * c - r)],
                   [(gain + 1) - (gain - 1) * c + r,
                    2 * ((gain - 1) - (gain + 1) * c),
                    (gain + 1) - (gain - 1) * c - r])
    return high_pass(shelf, 38, 0.5)


def loudness(x):
    """Loudness (LUFS) of the loudest 100 ms."""
    n, step = int(RATE * 0.1), int(RATE * 0.01)
    # A sound shorter than the window is measured over the whole window.
    y = k_weight(np.concatenate([x, np.zeros(max(0, n - len(x)))]))
    if len(y) <= n:
        return -0.691 + 10 * np.log10(np.mean(y ** 2) + 1e-12)
    return max(-0.691 + 10 * np.log10(np.mean(y[i:i + n] ** 2) + 1e-12)
               for i in range(0, len(y) - n + 1, step))


def fade(x, in_ms, out_ms):
    x = x.copy()
    a, b = int(RATE * in_ms / 1000), int(RATE * out_ms / 1000)
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def trim(x, floor=-45, before_ms=10, after_ms=15):
    """Down to the sound, with a little room either side."""
    level, _, n = frames(x, 2.5)
    loud = np.where(level > floor)[0]
    if not len(loud):
        return x
    start = max(0, loud[0] * n - int(RATE * before_ms / 1000))
    end = min(len(x), (loud[-1] + 1) * n + int(RATE * after_ms / 1000))
    return x[start:end]


def finish(x, target, in_ms=2, out_ms=12):
    ceiling = 10 ** (-1 / 20)  # keep 1 dB below full scale
    x = fade(trim(x), in_ms, out_ms)
    gain = 10 ** ((target - loudness(x)) / 20)
    for _ in range(6):
        y = x * gain
        if np.max(np.abs(y)) > ceiling:
            # A burst too loud for the ceiling: turn down just the burst.
            y = limit(y, ceiling)
        miss = target - loudness(y)
        if abs(miss) < 0.05:
            break
        gain *= 10 ** (miss / 20)
    peak = np.max(np.abs(y))
    if peak > ceiling:  # the limiter could not do it all
        y = y * (ceiling / peak)
    return y


# --- Kokoro ------------------------------------------------------------------

def longest_run(mask):
    """(start, end) frame indexes of the longest run of True in [mask]."""
    best, start = (0, 0), None
    for i, on in enumerate(list(mask) + [False]):
        if on and start is None:
            start = i
        elif not on and start is not None:
            if i - start > best[1] - best[0]:
                best = (start, i)
            start = None
    return best


def vowel_after_s(audio):
    """The vowel of an s-syllable: from where the voice starts after the
    hiss. (Kokoro sometimes puts a little sound before the s, so this looks
    for the end of the longest hiss.)"""
    level, zcr, n = frames(audio)
    _, hiss_end = longest_run((zcr > 0.3) & (level > level.max() - 35))
    top = level[hiss_end:].max()
    voiced = np.where((zcr < 0.15) & (level > top - 20))[0]
    start_frame = voiced[voiced >= hiss_end][0]
    return audio[max(0, start_frame * n - int(RATE * 0.003)):]


def word_ending(audio):
    """The hiss that ends a word, from where its friction starts."""
    level, zcr, n = frames(audio)
    peak = int(np.argmax(level))
    after = np.arange(peak, len(level))
    noisy = after[(zcr[after] > 0.25) & (level[after] > level.max() - 40)]
    if not len(noisy):
        raise SystemExit("could not find the ending consonant")
    return audio[noisy[0] * n:]


def word_voice_loudness():
    """The loudness of the word voice: the median over a set of words."""
    words = ["ball", "cat", "dog", "fish", "sun", "cake", "moon", "red",
             "jump", "tree", "book", "milk"]
    values = []
    with tempfile.TemporaryDirectory() as tmp:
        for w in words:
            wav = os.path.join(tmp, w + ".wav")
            subprocess.run(["afconvert", "-f", "WAVE", "-d", f"LEI16@{RATE}",
                            "-c", "1", f"assets/voice_studio/{w}.m4a", wav],
                           check=True)
            x, _ = sf.read(wav)
            values.append(loudness(x))
    return float(np.median(values))


def pitched(x, semitones):
    """[x] played faster or slower, so higher or lower."""
    factor = 2 ** (semitones / 12)
    n = int(len(x) / factor)
    return np.interp(np.arange(n) * factor, np.arange(len(x)), x)


def write_short(key, x, originals, target):
    """The pip repeated while [key]'s letter is dragged, and its variants."""
    if key in SHORT_FROM_ORIGINAL:
        a, b = SHORT_FROM_ORIGINAL[key]
        short = finish(fade(originals[key][int(RATE * a / 1000):
                                           int(RATE * b / 1000)], 1, 30),
                       target, in_ms=1)
    else:
        cut = int(RATE * SHORT_LONGER_MS.get(key, SHORT_MS) / 1000)
        short = fade(x[:cut], 0, 40) if len(x) > cut else x
    sf.write(os.path.join(SHORT_OUT, key + ".wav"),
             short.astype(np.float32), RATE, subtype="PCM_16")
    for i, semitones in enumerate(SHORT_VARIANTS, start=1):
        sf.write(os.path.join(SHORT_OUT, f"{key}_{i}.wav"),
                 pitched(short, semitones).astype(np.float32), RATE,
                 subtype="PCM_16")


def shorts_only():
    """Remakes just the drag pips from the letter sounds already made."""
    target = word_voice_loudness()
    originals = {os.path.basename(p)[:-4]: sf.read(p)[0]
                 for p in glob.glob(os.path.join(ORIGINALS, "?.wav"))}
    os.makedirs(SHORT_OUT, exist_ok=True)
    for path in sorted(glob.glob(os.path.join(OUT, "*.wav"))):
        key = os.path.basename(path)[:-4]
        x, rate = sf.read(path)
        assert rate == RATE, path
        write_short(key, x, originals, target)
        print(key)


def main():
    if "--shorts" in sys.argv:
        shorts_only()
        return
    models = sys.argv[1] if len(sys.argv) > 1 else "."
    target = word_voice_loudness()
    print(f"Word voice: {target:.1f} LUFS over its loudest 100 ms")

    originals = {}
    for path in sorted(glob.glob(os.path.join(ORIGINALS, "?.wav"))):
        x, rate = sf.read(path)
        assert rate == RATE, path
        originals[os.path.basename(path)[:-4]] = x

    clips = dict(originals)
    for key, (a, b) in CUTS.items():
        clips[key] = fade(originals[key][int(RATE * a / 1000):int(RATE * b / 1000)],
                          5 if a else 0, 25)
    clips["p"] = without_thump(originals["p"])
    clips["c"] = clips["k"].copy()

    from kokoro_onnx import Kokoro
    from kokoro_onnx.config import EspeakConfig
    kokoro = Kokoro(
        os.path.join(models, "kokoro-v1.0.onnx"),
        os.path.join(models, "voices-v1.0.bin"),
        espeak_config=EspeakConfig(
            lib_path="/opt/homebrew/lib/libespeak-ng.dylib",
            data_path="/opt/homebrew/share/espeak-ng-data"),
    )

    def say(phonemes, speed):
        audio, rate = kokoro.create(phonemes, voice="af_heart", speed=speed,
                                    lang="en-us", is_phonemes=True)
        assert rate == RATE
        return np.asarray(audio, dtype=float)

    def ms(t):
        return int(RATE * t / 1000)

    for key, ipa in VOWELS.items():
        # A little slower, so long vowels last about half a second.
        clips[key] = fade(vowel_after_s(say(ipa, 0.85)), 8, 0)
    for key, (ipa, speed, a, b, length) in WORD_VOWELS.items():
        clips[key] = fade(lengthen(say(ipa, speed)[ms(a):ms(b)], length), 8, 20)
    endings = {key: trim(fade(word_ending(say(ipa, 0.8)), 8, 0))
               for key, ipa in ENDINGS.items()}
    clips["sh"] = endings["sh"]
    # Kokoro's th is a short puff: held, so it can be heard and blended.
    clips["th"] = hold(endings["th"], 300)

    # The original v is a hum with little hiss; f's hiss is added for v, and
    # th's for the th of "the". 400 ms of the hum, from its steady part.
    hum = originals["v"][ms(150):ms(550)]
    f_hiss = high_pass(high_pass(trim(originals["f"])[ms(120):ms(520)], 1500),
                       1500)
    th_hiss = high_pass(high_pass(endings["th"][ms(30):ms(110)], 2000), 2000)
    clips["v"] = voiced(hum, f_hiss)
    clips["th_v"] = voiced(hum, more_noise(th_hiss, len(hum)))
    clips["uh"] = clips["u"].copy()
    clips["ah"] = clips["o"].copy()

    os.makedirs(SHORT_OUT, exist_ok=True)
    print(f"{'sound':9s} {'ms':>5s} {'LUFS':>6s} {'peak':>6s}")
    for key in sorted(clips):
        stop = key in "bdgjkpqtc" and len(key) == 1
        x = finish(clips[key], target, in_ms=1 if stop else 5)
        sf.write(os.path.join(OUT, key + ".wav"), x.astype(np.float32), RATE,
                 subtype="PCM_16")
        write_short(key, x, originals, target)
        peak = 20 * np.log10(np.max(np.abs(x)) + 1e-9)
        print(f"{key:9s} {len(x) / RATE * 1000:5.0f} {loudness(x):6.1f} "
              f"{peak:6.1f}")
    shutil.copy(os.path.join(ORIGINALS, "sounds.json"),
                os.path.join(OUT, "sounds.json"))
    print(f"{len(clips)} sounds in {OUT}")


if __name__ == "__main__":
    main()
