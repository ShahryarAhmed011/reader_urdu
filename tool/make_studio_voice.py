"""Generates the studio voice: every word, sentence, number, instruction and
level name in design/content/voice_files.csv, spoken by Kokoro (an
open-source neural voice, Apache 2.0), into assets/voice_studio/ as .m4a.

Setup (once, outside the repo):
    brew install espeak-ng
    python3 -m venv kvenv && kvenv/bin/pip install kokoro-onnx soundfile
    download kokoro-v1.0.onnx and voices-v1.0.bin from
    https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0

Run from the project root (macOS, for afconvert):
    kvenv/bin/python tool/make_studio_voice.py <folder with the model files>

Then: python3 tool/sync_assets.py

To fix the endings of word clips already made ("hen" heard as "hend",
"cup" as "cup-uh"), without making them again:
    kvenv/bin/python tool/make_studio_voice.py --fix-endings
"""
import csv, os, subprocess, sys, tempfile

import numpy as np
import soundfile as sf
from kokoro_onnx import Kokoro
from kokoro_onnx.config import EspeakConfig

# espeak-ng from Homebrew (brew install espeak-ng). The copy bundled with
# kokoro-onnx has a broken data path on macOS.
ESPEAK = EspeakConfig(
    lib_path="/opt/homebrew/lib/libespeak-ng.dylib",
    data_path="/opt/homebrew/share/espeak-ng-data",
)

VOICE = "af_heart"  # warm, clear US English
OUT = "assets/voice_studio"


def tidy(samples, rate):
    """Trims silence, adds a short lead-in and tail, fades, and sets a
    consistent level so every clip sounds the same loudness."""
    samples = np.asarray(samples, dtype=np.float32)
    peak = float(np.max(np.abs(samples))) or 1.0
    loud = np.where(np.abs(samples) > peak * 0.02)[0]
    if len(loud):
        start = max(0, loud[0] - int(0.03 * rate))
        end = min(len(samples), loud[-1] + int(0.10 * rate))
        samples = samples[start:end]
    fade = int(0.01 * rate)
    if len(samples) > 2 * fade:
        samples[:fade] *= np.linspace(0, 1, fade)
        samples[-fade:] *= np.linspace(1, 0, fade)
    # Same loudness for every clip (RMS), with the peak kept below clipping.
    rms = float(np.sqrt(np.mean(samples ** 2))) or 1.0
    samples *= 0.12 / rms
    peak = float(np.max(np.abs(samples)))
    if peak > 0.95:
        samples *= 0.95 / peak
    lead = np.zeros(int(0.04 * rate), dtype=np.float32)
    return np.concatenate([lead, samples])


# Letter names that start with a consonant. Kokoro puts a short "uh" before
# a consonant said on its own ("uh-see", "uh-dee"), which is cut off.
CONSONANT_NAMES = set("BCDGJKPQTUVWYZ")


def drop_lead_in(samples, rate):
    """Without the "uh" before the first consonant: cut where that first
    voiced blip gives way to the consonant (a hiss, or the dip of a closure),
    if that happens in the first quarter second."""
    x = np.asarray(samples, dtype=np.float64)
    n = int(rate * 0.01)
    level, hiss = [], []
    for i in range(0, len(x) - n, n):
        seg = x[i:i + n]
        level.append(20 * np.log10(np.sqrt(np.mean(seg ** 2)) + 1e-9))
        hiss.append(np.mean(np.abs(np.diff(np.sign(seg))) > 0) > 0.3)
    level = np.array(level)
    loud = np.where(level > level.max() - 25)[0]
    if not len(loud):
        return samples
    start = loud[0]
    if hiss[start]:
        return samples  # starts on the consonant already
    blip = level[start:start + 6].max()
    for i in range(start + 3, min(start + 25, len(level) - 1)):
        if hiss[i] or level[i] < blip - 8:
            # In a closure, cut at its quietest point.
            j = i
            while not hiss[j] and j + 1 < len(level) and level[j + 1] < level[j]:
                j += 1
            cut = j * n
            out = np.array(x[cut:], dtype=np.float32)
            ramp = min(int(rate * 0.004), len(out))
            out[:ramp] *= np.linspace(0, 1, ramp, dtype=np.float32)
            return out
    return samples


# Letter names that start with an open vowel ("eff", "ay", "are"). Kokoro
# starts these with a low murmur, so "eff" sounds like "leff": it is cut off.
VOWEL_NAMES = set("AFHILMNOR")


def drop_murmur(samples, rate):
    """Without the murmur before the first vowel: cut where the sound opens
    up (energy above 550 Hz arrives), if that is 30 to 220 ms in."""
    x = np.asarray(samples, dtype=np.float64)
    n = int(rate * 0.01)
    win = np.hanning(2 * n)
    freq = np.fft.rfftfreq(2 * n, 1 / rate)
    level, open_db = [], []
    for i in range(0, len(x) - 2 * n, n):
        seg = x[i:i + 2 * n]
        level.append(20 * np.log10(np.sqrt(np.mean(seg ** 2)) + 1e-9))
        spec = np.abs(np.fft.rfft(seg * win)) ** 2
        high = spec[(freq >= 550) & (freq < 3000)].sum() + 1e-12
        low = spec[(freq >= 100) & (freq < 450)].sum() + 1e-12
        open_db.append(10 * np.log10(high / low))
    level, open_db = np.array(level), np.array(open_db)
    loud = np.where(level > level.max() - 25)[0]
    if not len(loud):
        return samples
    start = loud[0]
    vowel = np.median(open_db[start + 15:start + 30])  # 150-300 ms in
    # The murmur: closed frames near the start (after any opening click).
    closed = [i for i in range(start, min(start + 12, len(level)))
              if open_db[i] < vowel - 6]
    if not closed:
        return samples  # opens straight away: no murmur
    for i in range(closed[0], min(start + 22, len(level) - 3)):
        if np.all(open_db[i:i + 3] > vowel - 6):
            out = np.array(x[i * n:], dtype=np.float32)
            ramp = min(int(rate * 0.008), len(out))
            out[:ramp] *= np.linspace(0, 1, ramp, dtype=np.float32)
            return out
    return samples


def _levels(x, rate):
    n = int(rate * 0.01)
    level = np.array([20 * np.log10(np.sqrt(np.mean(x[i:i + n] ** 2)) + 1e-9)
                      for i in range(0, len(x) - n, n)])
    loud = np.where(level > level.max() - 25)[0]
    return level, n, (loud[0] if len(loud) else 0)


def _from(x, at, rate):
    out = np.array(x[at:], dtype=np.float32)
    ramp = min(int(rate * 0.008), len(out))
    out[:ramp] *= np.linspace(0, 1, ramp, dtype=np.float32)
    return out


def drop_quiet_lead(samples, rate):
    """E: Kokoro says a quieter "uh" first. Cut where the full voice starts."""
    x = np.asarray(samples, dtype=np.float64)
    level, n, start = _levels(x, rate)
    # The full voice arrives as a step up of 5 dB or more within 20 ms.
    for i in range(start + 5, min(start + 22, len(level))):
        if level[i] - level[i - 2] >= 5:
            return _from(x, (i - 1) * n, rate)
    return samples


def drop_first_ms(samples, rate, ms):
    """U: the "a" before "you" is the first [ms] of the sound."""
    x = np.asarray(samples, dtype=np.float64)
    _, n, start = _levels(x, rate)
    return _from(x, start * n + int(rate * ms / 1000), rate)


def drop_release(samples, rate):
    """N: the hum ends with a small "uh" ("en-uh", heard as "and"). Fade out
    while still in the hum."""
    x = np.array(samples, dtype=np.float32)
    level, n, _ = _levels(x.astype(np.float64), rate)
    last = np.where(level > level.max() - 8)[0][-1]
    end = min(len(x), (last + 1) * n)
    out = x[:end]
    ramp = min(int(rate * 0.06), len(out))
    out[-ramp:] *= np.linspace(1, 0, ramp, dtype=np.float32)
    return out


# First letters of words that start without the voice: f, s, t (and th),
# c and k, p.
VOICELESS = set("fstckp")


def drop_voiced_lead(samples, rate):
    """A single word that starts on a voiceless consonant comes out with a
    short voiced "uh" first ("uh-six"). Start on the consonant instead: the
    first hiss that lasts, if it comes within a quarter of a second."""
    x = np.asarray(samples, dtype=np.float64)
    n = int(rate * 0.01)
    win = np.hanning(2 * n)
    freq = np.fft.rfftfreq(2 * n, 1 / rate)
    level, centre = [], []
    for i in range(0, len(x) - 2 * n, n):
        seg = x[i:i + 2 * n]
        level.append(20 * np.log10(np.sqrt(np.mean(seg ** 2)) + 1e-9))
        spec = np.abs(np.fft.rfft(seg * win)) ** 2
        centre.append((spec * freq).sum() / (spec.sum() + 1e-12))
    level = np.array(level)
    loud = np.where(level > level.max() - 32)[0]
    if not len(loud):
        return samples
    start = loud[0]
    for i in range(start, min(start + 25, len(level) - 1)):
        if centre[i] > 2500 and centre[i + 1] > 2500:
            if i - start < 2:
                return samples  # on the consonant already
            out = np.array(x[i * n:], dtype=np.float32)
            ramp = min(int(rate * 0.005), len(out))
            out[:ramp] *= np.linspace(0, 1, ramp, dtype=np.float32)
            return out
    return samples


def drop_voiced_tail(samples, rate):
    """six: after the last hiss comes a small "uh" ("six-uh"). End on the
    hiss instead."""
    x = np.array(samples, dtype=np.float32)
    n = int(rate * 0.01)
    win = np.hanning(2 * n)
    freq = np.fft.rfftfreq(2 * n, 1 / rate)
    quiet = float(np.max(np.abs(x))) * 0.02
    last = None
    for i in range(0, len(x) - 2 * n, n):
        seg = x[i:i + 2 * n].astype(np.float64)
        if np.sqrt(np.mean(seg ** 2)) < quiet:
            continue
        spec = np.abs(np.fft.rfft(seg * win)) ** 2
        if (spec * freq).sum() / (spec.sum() + 1e-12) > 4000:
            last = i
    if last is None:
        return samples
    out = x[:last + 2 * n]
    ramp = min(int(rate * 0.02), len(out))
    out[-ramp:] *= np.linspace(1, 0, ramp, dtype=np.float32)
    return out


def _frames(x, rate):
    """Level (dB) and brightness (Hz) of each 10 ms frame."""
    n = int(rate * 0.01)
    level, centre = [], []
    win = np.hanning(n)
    freq = np.fft.rfftfreq(n, 1 / rate)
    for i in range(0, len(x) - n, n):
        seg = np.asarray(x[i:i + n], dtype=np.float64)
        level.append(20 * np.log10(np.sqrt(np.mean(seg ** 2)) + 1e-9))
        spec = np.abs(np.fft.rfft(seg * win))
        centre.append((spec * freq).sum() / (spec.sum() + 1e-9))
    return np.array(level), np.array(centre), n


def drop_final_release(samples, rate, text):
    """Words said on their own can end with a sound that is not in them:
    "hen" ends with a little burst after the n ("hend"), "cup" and "bed"
    with a small vowel after the last consonant ("cup-uh", "bed-uh").
    Ends the word on its own last sound instead. Unchanged if neither is
    found."""
    x = np.array(samples, dtype=np.float32)
    level, centre, n = _frames(x, rate)
    if not len(level):
        return samples
    top = level.max()
    end = text.strip().lower()[-1:]
    late = int(len(level) * 0.55)
    if end in "mn":
        # The hum: dark and steady. Something bright after it is the burst.
        hum = [i for i in range(late, len(level))
               if centre[i] < 1100 and level[i] > top - 25]
        if not hum:
            return samples
        last = hum[-1]
        after = range(last + 1, min(last + 13, len(level)))
        if not any(centre[i] > 3500 and level[i] > top - 30 for i in after):
            return samples
        cut = (last + 1) * n
        fade = int(rate * 0.04)
    elif end in "bdgpkt":
        # The last release: a bright frame straight after a dark one.
        bursts = [i for i in range(max(late, 1), len(level))
                  if centre[i] >= 2800 and centre[i - 1] < 2000
                  and level[i] > top - 35]
        # The last one followed by a voiced bit: the vowel that should not
        # be there. (A faint click at the very end can come after it.)
        def tail_after(i):
            after = range(i + 1, min(i + 12, len(level)))
            return len([j for j in after
                        if level[j] > top - 16 and centre[j] < 2600]) >= 3
        burst = next((i for i in reversed(bursts) if tail_after(i)), None)
        if burst is None:
            return samples  # a clean ending (or just breath, as in "cat")
        cut = burst * n + int(rate * 0.025)
        fade = int(rate * 0.015)
    else:
        return samples
    out = x[:cut].copy()
    fade = min(fade, len(out))
    out[-fade:] *= np.linspace(1, 0, fade, dtype=np.float32)
    return out


def _say_alone(note):
    """Clips that are one word said on its own."""
    return note.startswith("word") or note in ("number", "level name")


def _ending(text, note):
    """The word whose ending drop_final_release should check, or None: a
    word said on its own, or the last word of a longer line when it ends
    on m or n ("...want to learn?" came out as "learnd"). Longer lines
    ending on other sounds are left alone: in a sentence the check could
    take an earlier consonant for the last one."""
    words = text.strip().split()
    if len(words) == 1:
        return text if _say_alone(note) else None
    last = "".join(c for c in words[-1].lower() if c.isalpha())
    return last if last[-1:] in ("m", "n") else None


def fix_endings():
    """Applies drop_final_release to the word clips already made, without
    making them again, and lists the ones it changed."""
    rows = [r for r in csv.DictReader(open("design/content/voice_files.csv"))
            if r["folder"] == "assets/voice"
            and _ending(r["say"], r["notes"])]
    with tempfile.TemporaryDirectory() as tmp:
        for r in rows:
            name = os.path.splitext(r["file"])[0]
            target = os.path.join(OUT, name + ".m4a")
            if not os.path.exists(target):
                continue
            wav = os.path.join(tmp, name + ".wav")
            subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16@24000",
                            "-c", "1", target, wav], check=True)
            x, rate = sf.read(wav, dtype="float32")
            # The clip as made has its lead-in and tail; work on the sound.
            fixed = drop_final_release(x, rate, _ending(r["say"], r["notes"]))
            if len(fixed) == len(x):
                continue
            tail = np.zeros(int(0.06 * rate), dtype=np.float32)
            sf.write(wav, np.concatenate([fixed, tail]), rate, subtype="PCM_16")
            subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b",
                            "64000", wav, target], check=True)
            print(f"fixed {name}: {len(x) / rate:.2f}s -> "
                  f"{(len(fixed) + len(tail)) / rate:.2f}s")


def main():
    if "--fix-endings" in sys.argv:
        fix_endings()
        return
    models = sys.argv[1] if len(sys.argv) > 1 else "."
    kokoro = Kokoro(
        os.path.join(models, "kokoro-v1.0.onnx"),
        os.path.join(models, "voices-v1.0.bin"),
        espeak_config=ESPEAK,
    )
    os.makedirs(OUT, exist_ok=True)
    rows = [r for r in csv.DictReader(open("design/content/voice_files.csv"))
            if r["folder"] == "assets/voice"]
    with tempfile.TemporaryDirectory() as tmp:
        for i, r in enumerate(rows):
            text, note = r["say"], r["notes"]
            name = os.path.splitext(r["file"])[0]
            target = os.path.join(OUT, name + ".m4a")
            if os.path.exists(target):
                continue
            # Single words get a full stop for a natural, falling "naming"
            # tone; sentences are read a little slower for young listeners.
            if note.startswith("word") or note in ("number", "level name"):
                spoken, speed = text.capitalize() + ".", 0.88
            elif note == "letter name":
                # "B." is read as the letter's name, "bee".
                spoken, speed = text + ".", 0.8
            elif note == "letter and its word":
                # At the start of a sentence "A" is read as the word "a";
                # "Eh" is read as the letter's name.
                spoken, speed = text.replace("A is", "Eh is", 1), 0.8
            elif note.startswith("sentence"):
                spoken, speed = text, 0.72
            else:
                spoken, speed = text, 0.92
            if note == "letter name" and text == "S":
                # From text, the hiss of "ess" comes out broken in two.
                samples, rate = kokoro.create(
                    "ˈɛs", voice=VOICE, speed=speed, lang="en-us",
                    is_phonemes=True)
            else:
                samples, rate = kokoro.create(
                    spoken, voice=VOICE, speed=speed, lang="en-us")
            if note == "letter name":
                if text == "E":
                    samples = drop_quiet_lead(samples, rate)
                elif text == "U":
                    samples = drop_first_ms(samples, rate, 60)
                elif text == "N":
                    samples = drop_release(drop_murmur(samples, rate), rate)
                elif text == "S":
                    samples = drop_murmur(samples, rate)
            # Letter names, and "B is for ball", which starts with one.
            special = note == "letter name" and text in ("E", "N", "S", "U")
            if special:
                pass
            elif (note in ("letter name", "letter and its word")
                    and text[0] in CONSONANT_NAMES):
                samples = drop_lead_in(samples, rate)
            elif (note in ("letter name", "letter and its word")
                    and text[0] in VOWEL_NAMES):
                samples = drop_murmur(samples, rate)
            elif ((note == "number" or note.startswith("word"))
                    and text[0].lower() in VOICELESS):
                # "six", "fast", "twenty": said on their own they come out
                # as "uh-six". "six" also ends with a small "uh".
                samples = drop_voiced_lead(samples, rate)
                if text == "six":
                    samples = drop_voiced_tail(samples, rate)
            if _ending(text, note):
                samples = drop_final_release(samples, rate, _ending(text, note))
            wav = os.path.join(tmp, name + ".wav")
            sf.write(wav, tidy(samples, rate), rate, subtype="PCM_16")
            subprocess.run(
                ["afconvert", "-f", "m4af", "-d", "aac", "-b", "64000", wav, target],
                check=True,
            )
            print(f"{i + 1}/{len(rows)} {name}")


if __name__ == "__main__":
    main()
