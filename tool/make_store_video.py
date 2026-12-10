"""Cuts the short store video from the last demo take.

Run tool/record_demo.py first: it records the whole tour and saves the time
of every step. This picks the best few seconds of each feature, sets them in
a frame with a caption, adds a title and an end card, and saves

    videos/reader_store.mp4      the store video: 1920 x 1080, 60 frames a
                                 second, with sound, under two minutes
    videos/reader_demo.mp4       the whole tour, the right way up and without
                                 the phone's camera cut-out (this replaces
                                 the one record_demo.py wrote)

    python3 tool/make_store_video.py            both
    python3 tool/make_store_video.py --store    the store video only

Everything is made on this Mac. It needs ffmpeg, which it takes from the
`imageio-ffmpeg` package in build/storevideo/venv:

    python3 -m venv build/storevideo/venv
    build/storevideo/venv/bin/pip install imageio-ffmpeg

and Google Chrome, which draws the captions and cards.
"""
import hashlib
import html
import json
import os
import re
import subprocess
import sys

ROOT = os.getcwd()
TAKE = os.path.join(ROOT, "build", "recorder", "take")
WORK = os.path.join(ROOT, "build", "storevideo")
FINAL = os.path.join(ROOT, "videos", "reader_store.mp4")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PICTURE = os.path.join(TAKE, "picture.mp4")
SOUND = os.path.join(TAKE, "sound.m4a")

W, H, FPS = 1920, 1080, 60
# The simulator's phone has a camera cut-out at one end, and the app keeps
# clear of both ends. This share of the width comes off each end, so the
# video shows no cut-out. On an iPhone 17 Pro (2622 pixels wide) the cut-out
# ends 152 pixels in and the app's own content starts at 187.
END_CROP = 160 / 2622
# The window the app shows through: the shape of what is left.
WIN_X, WIN_Y, WIN_W, WIN_H, WIN_R = 130, 28, 1660, 870, 40
DEMO = os.path.join(ROOT, "videos", "reader_demo.mp4")

INK = "#1F2A44"
LETTER_COLOURS = ["#E8452C", "#2B6FD6", "#F0A500", "#2E9E6B", "#7B3FA0", "#B01479"]
ANIMALS = ["fox", "bear", "owl", "penguin", "rabbit", "turtle", "elephant", "snail"]

# ---------------------------------------------------------------- the cut
# Each part: a caption, the animal beside it, and one or more clips of the
# take. A clip runs from one step of the tour (plus seconds) to another.
PARTS = [
    ("Set up for your child, ages 2 to 6", [(("age", 0.5), ("age", 3.1))]),
    ("Pick what to learn", [(("category_swipe_0", -0.9), ("category_swipe_3", -0.1))]),
    ("A meadow full of word cards", [(("home_swipe", -0.5), ("home_swipe", 2.6))]),
    ("Tap around: everything plays back", [(("home_sun", -0.2), ("home_flag", 2.3))]),
    ("The parade scatters the letters", [(("ball", 0.3), ("ball_scatter", 1.7))]),
    ("Drag each letter home and hear its sound",
     [(("ball_solve", -0.2), ("ball_solve", 6.9))]),
    ("Sound it out, then see the picture",
     [(("ball_solved", -1.4), ("ball_picture", 2.8))]),
    ("Then finish the sentence", [(("sentence_solve", -0.2), ("sentence_solve", 6.9))]),
    ("Every sentence ends with a little scene", [(("scene", 0.2), ("scene", 3.9))]),
    ("Longer words as they grow: letters go by sound",
     [(("happy_solve", -0.2), ("happy_solve", 6.9))]),
    ("Change topic any time",
     [(("back", -0.7), ("categories_again", 1.6)), (("open_letters", 0.0), ("open_letters", 2.6))]),
    ("Every letter, A to Z",
     [(("letter_solve", -0.2), ("letter_solved", 0.2)), (("letter_picture", 0.0), ("letter_picture", 3.2))]),
    ("Numbers 1 to 10", [(("number_solve", -0.2), ("number_solved", 0.6))]),
    ("Count out loud together",
     [(("counting_solve", -0.2), ("counting_solved", 0.2)), (("number_picture", 0.0), ("number_picture", 2.6))]),
    ("A grown-ups area behind a parental gate",
     [(("grownups_gate", -0.3), ("grownups", 2.2))]),
    ("Progress stays on the device. No personal data collected.",
     [(("privacy", 0.9), ("privacy", 4.0))]),
]
TITLE_SECONDS = 2.6
END_SECONDS = 3.4


def run(args, **kw):
    return subprocess.run(args, check=True, **kw)


def ffmpeg():
    exe = os.path.join(WORK, "venv", "bin", "python")
    if not os.path.exists(exe):
        sys.exit(__doc__)
    return subprocess.run(
        [exe, "-c", "import imageio_ffmpeg as i; print(i.get_ffmpeg_exe())"],
        check=True, capture_output=True, text=True).stdout.strip()


# ---------------------------------------------------------------- drawing
def file_url(*parts):
    return "file://" + os.path.join(ROOT, *parts).replace(" ", "%20")


HEAD = f"""<!doctype html><meta charset="utf-8"><style>
@font-face{{font-family:Fredoka;src:url('{file_url("assets", "fonts", "Fredoka.ttf")}');font-weight:300 700}}
html,body{{margin:0;width:{W}px;height:{H}px;overflow:hidden;background:transparent}}
body{{font-family:Fredoka,sans-serif;color:{INK};position:relative}}
</style>"""


def animal(name, pose=""):
    with open(os.path.join(ROOT, "assets", "characters", f"{name}{pose}.svg")) as f:
        return f.read()


def frame_html():
    """The cream surround with a rounded, see-through window and its shadow."""
    x, y, w, h, r = WIN_X, WIN_Y, WIN_W, WIN_H, WIN_R
    hole = (f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}"
            f"A{r} {r} 0 0 1 {x + w - r} {y + h}H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}"
            f"V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z")
    return HEAD + f"""
<svg width="{W}" height="{H}" viewBox="0 0 {W} {H}" xmlns="http://www.w3.org/2000/svg">
<defs>
<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF8EA"/><stop offset="1" stop-color="#FFEBC8"/></linearGradient>
<clipPath id="outside"><path clip-rule="evenodd" d="M0 0H{W}V{H}H0Z {hole}"/></clipPath>
<filter id="soft" x="-10%" y="-10%" width="120%" height="130%"><feGaussianBlur stdDeviation="16"/></filter>
</defs>
<g clip-path="url(#outside)">
<rect width="{W}" height="{H}" fill="url(#bg)"/>
<rect x="{x}" y="{y + 14}" width="{w}" height="{h}" rx="{r}" fill="{INK}" opacity="0.30" filter="url(#soft)"/>
</g>
<path d="{hole}" fill="none" stroke="#FFFFFF" stroke-width="6"/>
</svg>"""


def caption_html(text, who):
    return HEAD + f"""<style>
.cap{{position:absolute;left:0;right:0;top:{WIN_Y + WIN_H}px;bottom:0;display:flex;align-items:center;justify-content:center;gap:26px;padding:0 60px}}
.cap p{{margin:0;font-size:58px;font-weight:600;letter-spacing:.2px;text-align:center;line-height:1.1}}
.cap .who{{width:146px;height:146px;flex:none;margin-top:-6px}}
.cap .who svg{{width:100%;height:100%}}
</style>
<div class="cap"><div class="who">{animal(who, "_cheer")}</div><p>{html.escape(text)}</p></div>"""


def wordmark(size):
    letters = "".join(
        f'<span style="color:{LETTER_COLOURS[i]}">{c}</span>' for i, c in enumerate("Reader"))
    return (f'<div style="font-size:{size}px;font-weight:700;line-height:1;'
            f'letter-spacing:{size * 0.01:.1f}px;text-shadow:0 {size * 0.045:.1f}px 0 rgba(31,42,68,.14)">{letters}</div>')


def card_html(line, small):
    """The title and end card: icon, name, a line, and the parade."""
    parade = "".join(
        f'<div style="width:190px;height:190px">{animal(a)}</div>' for a in ANIMALS)
    return HEAD + f"""<style>
body{{background:linear-gradient(#BDE8F3,#E9F7EE 62%,#CDEBB6)}}
.col{{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:22px;padding-bottom:210px}}
.icon{{width:220px;height:220px;border-radius:50px;box-shadow:0 18px 40px rgba(31,42,68,.22)}}
.line{{font-size:60px;font-weight:600}}
.small{{font-size:40px;font-weight:500;opacity:.78}}
.parade{{position:absolute;left:0;right:0;bottom:36px;display:flex;justify-content:center;gap:18px}}
.parade svg{{width:100%;height:100%}}
</style>
<div class="col"><img class="icon" src="{file_url("tool", "app_icon_1024.png")}">{wordmark(210)}
<div class="line">{html.escape(line)}</div><div class="small">{html.escape(small)}</div></div>
<div class="parade">{parade}</div>"""


def draw(name, page):
    """Draws [page] with Chrome to build/storevideo/<name>.png, once."""
    digest = hashlib.sha1(page.encode()).hexdigest()[:10]
    png = os.path.join(WORK, f"{name}_{digest}.png")
    if os.path.exists(png):
        return png
    source = os.path.join(WORK, f"{name}.html")
    with open(source, "w") as f:
        f.write(page)
    run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
         "--force-device-scale-factor=1", "--default-background-color=00000000",
         f"--user-data-dir={os.path.join(WORK, 'chrome')}", f"--window-size={W},{H}",
         "--virtual-time-budget=3000", f"--screenshot={png}",
         "file://" + source.replace(" ", "%20")],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return png


# ---------------------------------------------------------------- cutting
ENCODE = ["-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p",
          "-r", str(FPS), "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2",
          "-video_track_timescale", "15360"]


def upright(ff, when):
    """How to turn the take the right way up. The simulator records the
    phone upright, and the app may lie on either side. On the home screen
    at [when] the sky is above the grass: grass is greener than it is blue."""
    def greenness(turn):
        raw = subprocess.run(
            [ff, "-loglevel", "error", "-ss", f"{when:.3f}", "-i", PICTURE,
             "-frames:v", "1", "-vf", f"transpose={turn},scale=64:30",
             "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
            check=True, capture_output=True).stdout
        rows = [raw[y * 192:(y + 1) * 192] for y in range(30)]
        def green(part):
            return sum(sum(r[1::3]) - sum(r[2::3]) for r in part)
        return green(rows[-6:]) - green(rows[:6])
    return 1 if greenness(1) > greenness(2) else 2


def app_picture(turn):
    """The take turned onto its side, without the ends."""
    return f"transpose={turn},crop=2*trunc(iw*{1 - 2 * END_CROP:.5f}/2):ih"


def clip(ff, out, start, length, sound_offset, turn, frame, caption, fade_caption):
    """One clip of the take, in the frame, under its caption."""
    cap = "[3:v]format=rgba"
    if fade_caption:
        cap += ",fade=t=in:st=0:d=0.35:alpha=1"
    graph = (
        f"[0:v]{app_picture(turn)},scale={WIN_W}:{WIN_H}:flags=lanczos,fps={FPS},setsar=1[app];"
        f"color=c=white:s={W}x{H}:r={FPS}:d={length:.3f}[base];"
        f"[base][app]overlay={WIN_X}:{WIN_Y}:shortest=1[a];"
        f"[a][2:v]overlay=0:0[b];{cap}[c];[b][c]overlay=0:0,format=yuv420p[v];"
        f"[1:a]afade=t=in:st=0:d=0.06,afade=t=out:st={max(0, length - 0.08):.3f}:d=0.08,"
        f"apad=whole_dur={length:.3f}[s]"
    )
    run([ff, "-y", "-loglevel", "error",
         "-ss", f"{start:.3f}", "-t", f"{length:.3f}", "-i", PICTURE,
         "-ss", f"{max(0, start - sound_offset):.3f}", "-t", f"{length:.3f}", "-i", SOUND,
         "-loop", "1", "-t", f"{length:.3f}", "-i", frame,
         "-loop", "1", "-t", f"{length:.3f}", "-i", caption,
         "-filter_complex", graph, "-map", "[v]", "-map", "[s]",
         "-t", f"{length:.3f}", *ENCODE, out])


def card(ff, out, png, length, sfx, fade_out):
    """A still card with one of the app's own sounds."""
    fades = "fade=t=in:st=0:d=0.4:color=white"
    if fade_out:
        fades += f",fade=t=out:st={length - 0.5:.3f}:d=0.5:color=white"
    graph = (f"[0:v]fps={FPS},{fades},format=yuv420p[v];"
             f"[1:a]adelay=350:all=1,volume=0.8,apad=whole_dur={length:.3f}[s]")
    run([ff, "-y", "-loglevel", "error", "-loop", "1", "-t", f"{length:.3f}", "-i", png,
         "-i", os.path.join(ROOT, "assets", "sfx", sfx),
         "-filter_complex", graph, "-map", "[v]", "-map", "[s]",
         "-t", f"{length:.3f}", *ENCODE, out])


def loudest(ff, path):
    """The level of the loudest moment in [path], in dB below full."""
    heard = subprocess.run(
        [ff, "-hide_banner", "-i", path, "-vn", "-af", "volumedetect", "-f", "null", "-"],
        capture_output=True, text=True).stderr
    peak = re.search(r"max_volume: (-?[\d.]+) dB", heard)
    return float(peak.group(1)) if peak else -1.5


def whole_tour(ff, marks, sound_offset, turn):
    """The whole take as one video, from the intro to the last screen."""
    start = marks["start"] + 0.8  # past the blank launch screen
    length = marks["end"] - start
    gain = min(18.0, -1.5 - loudest(ff, SOUND))
    graph = (f"[0:v]{app_picture(turn)},scale=1920:-2:flags=lanczos,fps={FPS},setsar=1,"
             f"format=yuv420p[v];[1:a]volume={gain:.1f}dB,apad=whole_dur={length:.3f}[s]")
    run([ff, "-y", "-loglevel", "error",
         "-ss", f"{start:.3f}", "-t", f"{length:.3f}", "-i", PICTURE,
         "-ss", f"{max(0, start - sound_offset):.3f}", "-t", f"{length:.3f}", "-i", SOUND,
         "-filter_complex", graph, "-map", "[v]", "-map", "[s]", "-t", f"{length:.3f}",
         "-c:v", "libx264", "-preset", "medium", "-crf", "20", "-pix_fmt", "yuv420p",
         "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", DEMO])
    print(f"Whole tour: {DEMO}")


def main():
    os.makedirs(WORK, exist_ok=True)
    os.makedirs(os.path.dirname(FINAL), exist_ok=True)
    ff = ffmpeg()
    with open(os.path.join(TAKE, "marks.json")) as f:
        take = json.load(f)
    marks, sound_offset = take["marks"], take["sound_offset"]

    def at(point):
        name, plus = point
        if name not in marks:
            sys.exit(f"The take has no step called {name}. Record it again.")
        return marks[name] + plus

    turn = upright(ff, at(("home", 1.5)))
    frame = draw("frame", frame_html())
    pieces = []

    title = os.path.join(WORK, "p00_title.mp4")
    card(ff, title, draw("title", card_html(
        "Learn to read by playing", "Letters, words, numbers and sentences")),
        TITLE_SECONDS, "sparkle.mp3", fade_out=False)
    pieces.append(title)

    for i, (text, clips) in enumerate(PARTS):
        caption = draw(f"caption{i:02d}", caption_html(text, ANIMALS[i % len(ANIMALS)]))
        for j, (start, end) in enumerate(clips):
            a, b = at(start), at(end)
            if b - a < 0.5:
                sys.exit(f'"{text}": clip {j + 1} is {b - a:.1f} s long.')
            out = os.path.join(WORK, f"p{i + 1:02d}_{j}.mp4")
            clip(ff, out, a, b - a, sound_offset, turn, frame, caption, fade_caption=j == 0)
            pieces.append(out)
            print(f"{b - a:5.1f} s  {text}", flush=True)

    end = os.path.join(WORK, "p99_end.mp4")
    card(ff, end, draw("end", card_html(
        "Letters, words, numbers and sentences", "For ages 2 to 6")),
        END_SECONDS, "word_complete.mp3", fade_out=True)
    pieces.append(end)

    listing = os.path.join(WORK, "pieces.txt")
    with open(listing, "w") as f:
        for p in pieces:
            f.write(f"file '{p}'\n")
    joined = os.path.join(WORK, "joined.mp4")
    run([ff, "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", listing,
         "-c", "copy", joined])

    # One gain for the whole video, so its loudest moment sits just under full.
    gain = min(18.0, -1.5 - loudest(ff, joined))
    run([ff, "-y", "-loglevel", "error", "-i", joined, "-c:v", "copy",
         "-af", f"volume={gain:.1f}dB", "-c:a", "aac", "-b:a", "192k",
         "-movflags", "+faststart", FINAL])
    print(f"\nStore video: {FINAL}")
    if "--store" not in sys.argv:
        whole_tour(ff, marks, sound_offset, turn)


if __name__ == "__main__":
    main()
