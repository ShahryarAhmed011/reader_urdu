"""Makes the Google Ads videos for Reader from the demo tour.

    build/storevideo/venv/bin/python tool/make_ad_video.py            all six
    build/storevideo/venv/bin/python tool/make_ad_video.py --stills   a few
                                     frames of each, to check the look

Saves, in videos/ads/ (kept out of git):

    reader_ad_30s_landscape.mp4   1920 x 1080   YouTube in-stream
    reader_ad_30s_portrait.mp4    1080 x 1920   YouTube Shorts, AdMob, Discover
    reader_ad_30s_square.mp4      1080 x 1080   feeds
    reader_ad_15s_*.mp4           the same, half as long

30 frames a second, H.264 with AAC sound, loudness -14 LUFS (YouTube's).
Google Ads App campaigns want one video of each shape; give it all six.

The story, for parents: a hook ("Turn screen time into reading time!"),
then three numbered steps that show how a round goes (drag the letters
home, read the word, finish the sentence), what else is inside, why it is
safe, and an end card with the icon, a Download button and the Google
Play badge. Every caption works with the sound off.

What it is made from, all on this Mac:
- picture and app sound: docs/reader_demo.mp4 (tool/make_store_video.py);
  the cut is the SHOTS of each entry in CUTS below, in that file's seconds
- voice-over: Kokoro with the app's own studio voice (af_heart), run in
  build/kvenv as tool/make_studio_voice.py describes
- music: made here from nothing, like tool/make_jingles.py
- captions and cards: drawn by Google Chrome, moved frame by frame here
- design/ad/google-play-badge.png: Google's official "Get it on Google
  Play" badge (play.google.com/intl/en_us/badges)

Needs ffmpeg and Pillow, which build/storevideo/venv has (see the top of
tool/make_store_video.py).
"""
import hashlib
import json
import math
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

try:
    from PIL import Image
except ImportError:  # the voice worker runs in build/kvenv, without Pillow
    Image = None

ROOT = os.getcwd()
SRC = os.path.join(ROOT, "docs", "reader_demo.mp4")
WORK = os.path.join(ROOT, "build", "ad")
OUT = os.path.join(ROOT, "videos", "ads")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
KVENV = os.path.join(ROOT, "build", "kvenv", "bin", "python")
KOKORO = os.path.join(ROOT, "build", "kokoro")
BADGE = os.path.join(ROOT, "design", "ad", "google-play-badge.png")
FPS = 30
RATE = 48000
VOICE = "af_heart"

INK = "#1F2A44"
RED, BLUE, YELLOW, GREEN, PURPLE, PINK = (
    "#E8452C", "#2B6FD6", "#F0A500", "#2E9E6B", "#7B3FA0", "#B01479")
WORDMARK = [RED, BLUE, YELLOW, GREEN, PURPLE, PINK]

# ---------------------------------------------------------------- the words
# What the voice says. Gaps around the app's own "b... a... ll... ball!"
# are left on purpose: the app is the star there.
LINES = {
    "hook": "Turn screen time into reading time!",
    "drag": "Kids drag each letter home...",
    "drag15": "Drag the letters...",
    "sentences": "Then they finish whole sentences.",
    "sentences15": "...then read whole sentences!",
    "more": "Letters, numbers, and over a hundred words!",
    "trust": "Made for ages two to six. No ads, no subscription.",
    "cta": "Download Reader. It's free to start!",
}

# What the screen says. *word* is coloured.
CAPTIONS = {
    "hook": dict(kind="head", lines=["Turn screen time into", "*reading time!*"]),
    "step1": dict(kind="step", badge="1", colour=RED,
                  text="Drag the letters *home*", sub="Each letter says its sound"),
    "step2": dict(kind="step", badge="2", colour=BLUE,
                  text="Read the *word!*", sub="Then watch it come alive"),
    "step3": dict(kind="step", badge="3", colour=GREEN,
                  text="Finish the *sentence*", sub="Real reading, one step at a time"),
    "step3s": dict(kind="step", badge="3", colour=GREEN,
                   text="Then whole *sentences*", sub="Real reading, one step at a time"),
    "abc": dict(kind="step", badge="Aa", colour=PURPLE, text="Letters *A to Z*"),
    "count": dict(kind="step", badge="123", colour=YELLOW, text="Count up to *100*"),
    "words": dict(kind="step", badge="★", colour=PINK, text="*100+ words* to read"),
}
CHIPS = [("Ages 2–6", BLUE), ("No ads", RED), ("No subscription", GREEN),
         ("Works offline", PURPLE)]
TAGLINE = "Learn to read by playing"
SMALL_PRINT = "Free to download"
CTA = "Download free"

# ---------------------------------------------------------------- the cuts
# SHOTS: (from, to) in seconds of docs/reader_demo.mp4, and how long the
# shot lasts in the ad. Lengths are whole beats of the music (0.5 s), so
# every cut lands on a beat; the shot is sped up or slowed to fit.
CUTS = {
    "30s": dict(
        shots=[
            (44.45, 46.45, 2.0),   # the parade scatters the letters of "ball"
            (49.0, 51.4, 2.0),     # b, with its face, dragged home
            (52.6, 54.8, 1.5),     # a
            (61.0, 63.3, 1.5),     # the last l; the word hops: b.. a.. ll..
            (63.3, 66.3, 3.0),     # "ball!": the ball pops out and bounces
            (75.4, 77.9, 1.5),     # "can" into the sentence
            (82.3, 85.3, 2.0),     # "ball" into the sentence
            (87.8, 90.3, 2.5),     # the dog kicks the ball
            (140.8, 143.3, 1.5),   # big B
            (182.2, 185.0, 2.0),   # three bananas for the elephant
            (120.6, 122.6, 1.5),   # "happy": the bear on the drum
            (26.2, 30.2, 4.0),     # the meadow of word cards
        ],
        end=5.0,
        captions=[(0.0, 2.8, "hook"), (2.8, 7.0, "step1"), (7.0, 10.0, "step2"),
                  (10.0, 16.0, "step3"), (16.0, 17.5, "abc"), (17.5, 19.5, "count"),
                  (19.5, 21.0, "words")],
        chips=21.0,
        voice=[(0.15, "hook"), (2.85, "drag"), (10.1, "sentences"), (16.1, "more"),
               (21.15, "trust"), (25.6, "cta")],
        # Where the app speaks for itself: the music steps back a little.
        app_focus=[(5.4, 9.6), (13.0, 14.8)],
        chords=[(0, "C"), (2, "G"), (4, "Am"), (6, "F"), (8, "C"), (10, "G"),
                (12, "Am"), (14, "F"), (16, "C"), (18, "G"), (20, "Am"), (22, "F"),
                (24, "C"), (26, "F"), (27, "G")],
        final=28.0,
    ),
    "15s": dict(
        shots=[
            (44.45, 46.45, 2.0),
            (49.0, 51.4, 1.5),
            (61.0, 63.3, 1.5),
            (63.3, 65.8, 2.5),
            (82.8, 85.3, 1.5),
            (87.8, 89.8, 2.0),
        ],
        end=4.0,
        captions=[(0.0, 2.5, "hook"), (2.5, 5.0, "step1"), (5.0, 7.5, "step2"),
                  (7.5, 11.0, "step3s")],
        chips=None,
        voice=[(0.15, "hook"), (2.5, "drag15"), (7.5, "sentences15"), (11.3, "cta")],
        app_focus=[(3.4, 7.3)],
        chords=[(0, "C"), (2, "G"), (4, "Am"), (6, "F"), (8, "C"), (10, "G"),
                (11, "F"), (12, "G")],
        final=13.0,
    ),
}

# ---------------------------------------------------------------- the shapes
# Sizes are in pixels of each shape. "screen" is where the app shows.
FORMATS = {
    "landscape": dict(
        W=1920, H=1080, screen=(240, 268, 1440, 754), bezel=22,
        brand=("column", 108, 126, 92), cap=(960, 128, 1240),
        head=70, step=64, sub=33, badge=100, chip=42, chip_rows=[[0, 1, 2, 3]],
        chip_y=[128], cta_small=None, side=None, sun=(1800, 118, 170),
        clouds=[(0.05, 70, 1.0, 22), (0.55, 40, 0.7, 14), (0.8, 150, 0.85, 30)],
        end=dict(icon=(960, 232, 240), word=(960, 448, 165), tag=(960, 576, 54),
                 row=705, cta=54, badge=420, small=(960, 806, 30),
                 animals=(950, 170, 8)),
    ),
    "portrait": dict(
        # YouTube Shorts lays its buttons over the bottom fifth and the
        # right edge: nothing that matters goes there.
        W=1080, H=1920, screen=(40, 744, 1000, 524), bezel=18,
        brand=("row", 540, 196, 124), cap=(540, 504, 1010),
        head=92, step=76, sub=40, badge=120, chip=50, chip_rows=[[0, 1], [2, 3]],
        chip_y=[440, 572], cta_small=(540, 1438, 54), side=(150, 930, 1432, 240),
        sun=(972, 150, 160),
        clouds=[(0.1, 330, 1.0, 22), (0.6, 650, 0.75, 14), (0.3, 1640, 0.9, 18)],
        end=dict(icon=(540, 520, 340), word=(540, 818, 180), tag=(540, 966, 62),
                 row=None, cta=(540, 1126, 66), badge=(540, 1300, 500),
                 small=(540, 1428, 34), animals=(1590, 180, 5)),
    ),
    "square": dict(
        W=1080, H=1080, screen=(60, 244, 960, 503), bezel=16,
        brand=("row", 236, 922, 96), cap=(540, 118, 1000),
        head=58, step=54, sub=29, badge=86, chip=36, chip_rows=[[0, 1], [2, 3]],
        chip_y=[70, 160], cta_small=(796, 922, 38), side=None, sun=None,
        clouds=[(0.15, 60, 0.7, 18), (0.7, 150, 0.6, 12)],
        end=dict(icon=(540, 198, 220), word=(540, 402, 120), tag=(540, 500, 42),
                 row=None, cta=(540, 610, 46), badge=(540, 738, 360),
                 small=(540, 822, 26), animals=(960, 130, 6)),
    ),
}
ANIMALS = ["fox", "penguin", "bear", "owl", "turtle", "rabbit", "elephant", "snail"]


# ---------------------------------------------------------------- helpers
def run(args, **kw):
    return subprocess.run(args, check=True, **kw)


def ffmpeg():
    return subprocess.run(
        [sys.executable, "-c", "import imageio_ffmpeg as i; print(i.get_ffmpeg_exe())"],
        check=True, capture_output=True, text=True).stdout.strip()


FF = None


def clamp(x, a=0.0, b=1.0):
    return max(a, min(b, x))


def out_back(k, s=1.9):
    k -= 1
    return k * k * ((s + 1) * k + s) + 1


def out_cubic(k):
    return 1 - (1 - k) ** 3


def in_cubic(k):
    return k ** 3


def put(frame, im, cx, cy, scale=1.0, alpha=1.0, rot=0.0):
    """Draws [im] centred on (cx, cy)."""
    if im is None or alpha <= 0.004 or scale <= 0.02:
        return
    if rot:
        im = im.rotate(rot, Image.BICUBIC, expand=True)
    if abs(scale - 1) > 0.003:
        im = im.resize((max(1, round(im.width * scale)), max(1, round(im.height * scale))),
                       Image.BICUBIC)
    if alpha < 0.996:
        a = im.getchannel("A").point(lambda v, k=alpha: int(v * k + 0.5))
        im = im.copy()
        im.putalpha(a)
    frame.paste(im, (round(cx - im.width / 2), round(cy - im.height / 2)), im)


def pop(t, t0, dur=0.38, start=0.55):
    """Scale and alpha of something that pops in at t0."""
    if t < t0:
        return 0.0, 0.0
    k = clamp((t - t0) / dur)
    return start + (1 - start) * out_back(k), clamp(k * 3)


# ---------------------------------------------------------------- drawing
def url(*parts):
    return "file://" + os.path.join(ROOT, *parts).replace(" ", "%20")


def css():
    return f"""<style>
@font-face{{font-family:Fredoka;src:url('{url("assets", "fonts", "Fredoka.ttf")}');font-weight:300 700}}
html,body{{margin:0;background:transparent}}
body{{font-family:Fredoka,sans-serif;color:{INK}}}
.cell{{display:flex;align-items:center;justify-content:center;overflow:hidden;position:relative}}
.card{{background:#fff;border-radius:.62em;box-shadow:0 .16em .5em rgba(31,42,68,.22),0 .05em 0 rgba(31,42,68,.06);display:flex;align-items:center}}
.head{{flex-direction:column;font-weight:700;line-height:1.1;text-align:center;padding:.3em .75em .36em}}
.step{{gap:.42em;padding:.34em .9em .34em .36em}}
.badge{{flex:none;border-radius:50%;color:#fff;font-weight:700;display:flex;align-items:center;justify-content:center;box-shadow:inset 0 -.09em 0 rgba(0,0,0,.16)}}
.main{{font-weight:650;line-height:1.08}}
.sub{{font-weight:500;line-height:1.15;opacity:.68;margin-top:.12em}}
.mark{{color:{RED};background:linear-gradient(transparent 58%,#FFE38A 58%,#FFE38A 92%,transparent 92%);padding:0 .1em}}
.chip{{background:#fff;border-radius:999px;border:.09em solid;display:flex;align-items:center;gap:.32em;font-weight:650;padding:.2em .7em .2em .22em;box-shadow:0 .12em .34em rgba(31,42,68,.2)}}
.tick{{width:1.2em;height:1.2em;border-radius:50%;display:flex;align-items:center;justify-content:center}}
.tick svg{{width:.82em;height:.82em}}
.cta{{background:linear-gradient(#8CDB4E,#4DB22F);color:#fff;font-weight:700;border-radius:999px;padding:.34em .5em .38em 1em;display:flex;align-items:center;gap:.45em;box-shadow:0 .13em 0 #3A8C23,0 .3em .55em rgba(31,42,68,.3);text-shadow:0 .05em 0 rgba(0,0,0,.2)}}
.arrow{{width:1.12em;height:1.12em;border-radius:50%;background:#fff;display:flex;align-items:center;justify-content:center}}
.arrow svg{{width:.7em;height:.7em}}
.glow{{text-shadow:0 0 .25em #fff,0 0 .5em rgba(255,255,255,.9),0 .04em 0 #fff}}
</style>"""


def marked(text, colour=RED):
    out = []
    for i, part in enumerate(text.split("*")):
        part = part.replace("&", "&amp;").replace("<", "&lt;")
        out.append(f'<span class="mark" style="color:{colour}">{part}</span>' if i % 2 else part)
    return "".join(out)


def wordmark_svg(size, letters="Reader", colours=WORDMARK):
    stroke = size * 0.11
    w = size * 0.62 * len(letters) + stroke * 4
    h = size * 1.35
    spans = "".join(f'<tspan fill="{c}">{l}</tspan>' for l, c in zip(letters, colours))
    return (f'<svg width="{w:.0f}" height="{h:.0f}" style="filter:drop-shadow(0 {size * .05:.1f}px 0 rgba(31,42,68,.18))">'
            f'<text x="50%" y="{size * 1.0:.0f}" text-anchor="middle" font-family="Fredoka" font-weight="700" '
            f'font-size="{size}" stroke="#fff" stroke-width="{stroke:.1f}" stroke-linejoin="round" '
            f'paint-order="stroke">{spans}</text></svg>')


def icon_html(size):
    return (f'<img src="{url("tool", "app_icon_1024.png")}" style="width:{size}px;height:{size}px;'
            f'border-radius:{size * .23:.0f}px;border:{size * .03:.0f}px solid #fff;'
            f'box-shadow:0 {size * .06:.0f}px {size * .16:.0f}px rgba(31,42,68,.32)">')


TICK = '<svg viewBox="0 0 24 24"><path d="M5 12.5l4.3 4.3L19 7.2" stroke="#fff" stroke-width="3.6" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>'
ARROW = f'<svg viewBox="0 0 24 24"><path d="M12 4v14M5.5 12l6.5 6.5L18.5 12" stroke="#4DB22F" stroke-width="3.6" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>'


def caption_html(c, f):
    if c["kind"] == "head":
        lines = "".join(f"<div>{marked(l)}</div>" for l in c["lines"])
        return f'<div class="card head" style="font-size:{f["head"]}px;max-width:{f["cap"][2]}px">{lines}</div>'
    b = f["badge"]
    size = b * (0.52 if len(c["badge"]) == 1 else 0.42 if len(c["badge"]) == 2 else 0.33)
    sub = (f'<div class="sub" style="font-size:{f["sub"]}px">{marked(c["sub"])}</div>'
           if c.get("sub") else "")
    return (f'<div class="card step" style="font-size:{f["step"]}px;max-width:{f["cap"][2]}px">'
            f'<div class="badge" style="width:{b}px;height:{b}px;font-size:{size:.0f}px;background:{c["colour"]}">{c["badge"]}</div>'
            f'<div><div class="main">{marked(c["text"], c["colour"])}</div>{sub}</div></div>')


def layers_for(name, f):
    """Every picture one shape needs, as (key, html, cell height, box).
    box None: cropped to what was drawn; (w, h): that much, centred."""
    W, H = f["W"], f["H"]
    e = f["end"]
    items = [("bg", f'<div style="width:{W}px;height:{H}px;background:url(\'{url("assets", "meadow", "background.svg")}\') center bottom/cover"></div>', H, (W, H))]
    for key, c in CAPTIONS.items():
        items.append((f"cap_{key}", caption_html(c, f), 420))
    for i, (text, colour) in enumerate(CHIPS):
        items.append((f"chip{i}", f'<div class="chip" style="font-size:{f["chip"]}px;border-color:{colour}">'
                      f'<span class="tick" style="background:{colour}">{TICK}</span>{text}</div>', 200))
    kind, _, _, size = f["brand"]
    if kind == "column":
        brand = (f'<div style="display:flex;flex-direction:column;align-items:center;gap:2px">{icon_html(size)}'
                 f'{wordmark_svg(size * 0.42)}</div>')
    else:
        brand = (f'<div style="display:flex;align-items:center;gap:{size * .16:.0f}px">{icon_html(size)}'
                 f'{wordmark_svg(size * 0.62)}</div>')
    items.append(("brand", brand, size * 2 + 80))
    if f["cta_small"]:
        items.append(("cta_small", f'<div class="cta" style="font-size:{f["cta_small"][2]}px">{CTA}<span class="arrow">{ARROW}</span></div>', 260))
    cta_size = e["cta"] if isinstance(e["cta"], (int, float)) else e["cta"][2]
    items.append(("cta", f'<div class="cta" style="font-size:{cta_size}px">{CTA}<span class="arrow">{ARROW}</span></div>', 320))
    items.append(("icon", icon_html(e["icon"][2]), e["icon"][2] * 1.5))
    for i, letter in enumerate("Reader"):
        items.append((f"word{i}", wordmark_svg(e["word"][2], letter, [WORDMARK[i]]), e["word"][2] * 1.6))
    items.append(("tag", f'<div class="glow" style="font-size:{e["tag"][2]}px;font-weight:650">{TAGLINE}</div>', e["tag"][2] * 2.4))
    items.append(("small", f'<div class="glow" style="font-size:{e["small"][2]}px;font-weight:500;opacity:.85">{SMALL_PRINT}</div>', e["small"][2] * 2.6))
    for a in ANIMALS:
        h = e["animals"][1]
        items.append((f"animal_{a}", f'<img src="{url("assets", "characters", a + "_cheer.svg")}" style="height:{h}px">', h + 20))
        if f["side"]:
            s = f["side"][3]
            items.append((f"side_{a}", f'<img src="{url("assets", "characters", a + "_cheer.svg")}" style="height:{s}px">', s + 20))
    for i in range(1, 9):
        items.append((f"star{i}", f'<img src="{url("assets", "fx", f"star_{i}.svg")}" style="height:{round(e["icon"][2] * .26)}px">', 140))
    items.append(("cloud", f'<img src="{url("assets", "meadow", "cloud.svg")}" style="width:{round(W * (0.17 if W > H else 0.3))}px">', 260))
    if f["sun"]:
        s = f["sun"][2]
        items.append(("sun_rays", f'<img src="{url("assets", "meadow", "sun_rays.svg")}" style="width:{s}px;height:{s}px">', s + 10, (s, s)))
        items.append(("sun_face", f'<img src="{url("assets", "meadow", "sun_face.svg")}" style="width:{s}px;height:{s}px">', s + 10, (s, s)))
    return items


def chrome(html_path, png, width, height):
    profile = os.path.join(WORK, "chrome", hashlib.sha1(png.encode()).hexdigest()[:8])
    run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
         "--force-device-scale-factor=1", "--default-background-color=00000000",
         f"--user-data-dir={profile}", f"--window-size={width},{height}",
         "--virtual-time-budget=4000", f"--screenshot={png}",
         "file://" + html_path.replace(" ", "%20")],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def draw_layers(name, f):
    """Draws every picture of one shape with Chrome, a page of them at a
    time, and cuts them apart. Pages are kept, so only changes redraw."""
    items = [(it + (None,))[:4] for it in layers_for(name, f)]
    width = f["W"]
    pages, page, height = [], [], 0
    for it in items:
        if page and height + it[2] > 6000:
            pages.append(page)
            page, height = [], 0
        page.append(it)
        height += it[2]
    pages.append(page)

    def render(page):
        cells = "".join(f'<div class="cell" style="width:{width}px;height:{h:.0f}px">{html}</div>'
                        for _, html, h, _ in page)
        doc = f'<!doctype html><meta charset="utf-8">{css()}<body>{cells}</body>'
        total = sum(round(h) for _, _, h, _ in page)
        digest = hashlib.sha1(doc.encode()).hexdigest()[:12]
        png = os.path.join(WORK, "layers", f"{name}_{digest}.png")
        if not os.path.exists(png):
            src = png[:-4] + ".html"
            with open(src, "w") as fh:
                fh.write(doc)
            chrome(src, png, width, total)
        return png

    os.makedirs(os.path.join(WORK, "layers"), exist_ok=True)
    with ThreadPoolExecutor(4) as pool:
        pngs = list(pool.map(render, pages))
    out = {}
    for page, png in zip(pages, pngs):
        sheet = Image.open(png).convert("RGBA")
        y = 0
        for key, _, h, box in page:
            h = round(h)
            cell = sheet.crop((0, y, width, y + h))
            if box:
                bw, bh = box
                left, top = (width - bw) // 2, (h - bh) // 2
                cell = cell.crop((left, top, left + bw, top + bh))
            else:
                bbox = cell.getchannel("A").getbbox()
                cell = cell.crop(bbox) if bbox else None
            out[key] = cell
            y += h
    out["bg"] = out["bg"].convert("RGB")
    badge = Image.open(BADGE).convert("RGBA")
    out["badge_full"] = badge.crop(badge.getchannel("A").getbbox())
    return out


def phone(f):
    """The phone: a dark body with its shadow, as one picture, and where
    the screen sits in it."""
    from PIL import ImageDraw, ImageFilter
    x, y, w, h = f["screen"]
    b = f["bezel"]
    pad = 70
    pw, ph = w + 2 * b, h + 2 * b
    im = Image.new("RGBA", (pw + 2 * pad, ph + 2 * pad), (0, 0, 0, 0))
    shadow = Image.new("L", im.size, 0)
    r = round(b * 2.6)
    ImageDraw.Draw(shadow).rounded_rectangle((pad + 10, pad + 26, pad + pw - 10, pad + ph + 10), r, fill=110)
    shadow = shadow.filter(ImageFilter.GaussianBlur(26))
    im = Image.new("RGBA", im.size, (31, 42, 68, 0))
    im.putalpha(shadow)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((pad, pad, pad + pw, pad + ph), r, fill=(52, 60, 82, 255))
    d.rounded_rectangle((pad + 3, pad + 3, pad + pw - 3, pad + ph - 3), r - 3, fill=(24, 29, 43, 255))
    cam = max(4, b // 4)
    d.ellipse((pad + b // 2 - cam, pad + ph // 2 - cam, pad + b // 2 + cam, pad + ph // 2 + cam), fill=(58, 66, 90, 255))
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, h - 1), round(b * 1.6), fill=255)
    return im, (x - b - pad, y - b - pad), mask


# ---------------------------------------------------------------- the picture
class Ad:
    def __init__(self, cut_name, fmt_name):
        self.cut = CUTS[cut_name]
        self.cut_name = cut_name
        self.fmt_name = fmt_name
        self.f = FORMATS[fmt_name]
        self.L = draw_layers(fmt_name, self.f)
        self.phone, self.phone_at, self.mask = phone(self.f)
        self.end_start = sum(s[2] for s in self.cut["shots"])
        self.total = self.end_start + self.cut["end"]
        e = self.f["end"]
        badge_w = e["badge"] if isinstance(e["badge"], (int, float)) else e["badge"][2]
        full = self.L["badge_full"]
        self.badge = full.resize((badge_w, round(full.height * badge_w / full.width)), Image.LANCZOS)

    # -- where things are
    def chips_at(self):
        f = self.f
        out = {}
        for row, y in zip(f["chip_rows"], f["chip_y"]):
            ims = [self.L[f"chip{i}"] for i in row]
            gap = round(f["chip"] * 0.5)
            width = sum(im.width for im in ims) + gap * (len(ims) - 1)
            x = f["cap"][0] - width / 2
            for i, im in zip(row, ims):
                out[i] = (x + im.width / 2, y)
                x += im.width + gap
        return out

    def shot_at(self, t):
        """Which shot is on at t, and the second of the demo it shows."""
        start = 0.0
        for a, b, length in self.cut["shots"]:
            if t < start + length - 1e-9:
                return a + (t - start) * (b - a) / length
            start += length
        a, b, _ = self.cut["shots"][-1]
        return b - 0.02

    # -- one frame
    def frame(self, t, screen):
        f, L = self.f, self.L
        W, H = f["W"], f["H"]
        im = L["bg"].copy()
        te = t - self.end_start

        for x0, y, scale, speed in f["clouds"]:
            cloud = L["cloud"]
            span = W + cloud.width * scale
            x = (x0 * span + speed * t) % span - cloud.width * scale / 2
            put(im, cloud, x, y, scale, 0.95)
        if f["sun"]:
            sx, sy, _ = f["sun"]
            put(im, L["sun_rays"], sx, sy, rot=-t * 12)
            put(im, L["sun_face"], sx, sy)

        # The phone, sliding away when the end card comes.
        if te < 0.6:
            k = in_cubic(clamp(te / 0.5)) if te > 0 else 0.0
            dy = round(k * (H - self.phone_at[1] + 60))
            float_y = round(math.sin(t * 1.6) * 3)
            px, py = self.phone_at
            im.paste(self.phone, (px, py + dy + float_y), self.phone)
            x, y, w, h = f["screen"]
            im.paste(screen, (x, y + dy + float_y), self.mask)

        fade_out = 1 - clamp(te / 0.25) if te > 0 else 1.0
        # The name, all the way through. It and the first caption start
        # popping a moment before the video does, so the very first frame
        # (the thumbnail some placements show) already says something.
        kind, bx, by, _ = f["brand"]
        s, a = pop(t, -0.25)
        put(im, L["brand"], bx, by, s, a * fade_out)

        # Captions.
        for t0, t1, key in self.cut["captions"]:
            if t0 <= t < t1:
                cx, cy, _ = f["cap"]
                s, a = pop(t, t0 if t0 > 0 else -0.3, 0.36, 0.6)
                out = clamp((t1 - t) / 0.15)
                put(im, L[f"cap_{key}"], cx, cy, s * (0.94 + 0.06 * out), a * out)
        if self.cut["chips"] is not None and self.cut["chips"] <= t < self.end_start + 0.25:
            for i, (cx, cy) in self.chips_at().items():
                s, a = pop(t, self.cut["chips"] + 0.08 + i * 0.34, 0.34, 0.4)
                put(im, L[f"chip{i}"], cx, cy, s, a * fade_out)

        # The small Download button and two friends, where there is room.
        if f["cta_small"]:
            cx, cy, _ = f["cta_small"]
            s, a = pop(t, 2.8)
            pulse = 1 + 0.035 * math.sin(2 * math.pi * (t - 2.8) / 1.0)
            put(im, L["cta_small"], cx, cy, s * pulse, a * fade_out)
        if f["side"]:
            lx, rx, sy, size = f["side"]
            idx = sum(1 for t0, _, _ in self.cut["captions"] if t >= t0)
            if self.cut["chips"] is not None and t >= self.cut["chips"]:
                idx += 1
            starts = [c[0] for c in self.cut["captions"]] + (
                [self.cut["chips"]] if self.cut["chips"] is not None else [])
            since = t - max([s0 for s0 in starts if s0 <= t] or [0])
            for j, x in enumerate((lx, rx)):
                a_name = ANIMALS[(idx * 2 + j) % len(ANIMALS)]
                s, a = pop(since, 0.05 + j * 0.08, 0.3, 0.3)
                hop = abs(math.sin(math.pi * (t * 2 + j * 0.5))) * size * 0.07
                put(im, L[f"side_{a_name}"], x, sy - hop, s, a * fade_out)

        if te >= 0:
            self.end_card(im, te)
        return im

    def end_card(self, im, te):
        f, L, e = self.f, self.L, self.f["end"]
        W = f["W"]
        # Icon pops, stars burst out of it.
        ix, iy, isize = e["icon"]
        s, a = pop(te, 0.25, 0.5, 0.2)
        put(im, L["icon"], ix, iy, s, a)
        if 0.25 <= te < 1.45:
            k = (te - 0.25) / 1.2
            for i in range(8):
                ang = i / 8 * 2 * math.pi + 0.3
                r = isize * (0.35 + 1.05 * out_cubic(k))
                put(im, L[f"star{i + 1}"], ix + math.cos(ang) * r, iy + math.sin(ang) * r * 0.8,
                    1 - 0.4 * k, clamp(1.6 - 1.6 * k), rot=k * 160 * (1 if i % 2 else -1))
        # The name drops in, letter by letter, and keeps a little bounce.
        wx, wy, _ = e["word"]
        letters = [L[f"word{i}"] for i in range(6)]
        overlap = e["word"][2] * 0.075
        width = sum(l.width for l in letters) - overlap * 5
        x = wx - width / 2
        for i, l in enumerate(letters):
            t0 = 0.45 + i * 0.07
            k = clamp((te - t0) / 0.42)
            drop = (1 - out_back(k, 2.4)) * -e["word"][2] * 0.9 if k < 1 else 0
            wave = math.sin(2 * math.pi * (te * 0.9 - i * 0.12)) * e["word"][2] * 0.025 if te > 1.4 else 0
            put(im, l, x + l.width / 2, wy + drop + wave, 1.0, clamp(k * 4))
            x += l.width - overlap
        tx, ty, _ = e["tag"]
        k = out_cubic(clamp((te - 0.95) / 0.4))
        put(im, L["tag"], tx, ty + (1 - k) * 30, 1.0, k)
        # Download button and the Play badge.
        cta = L["cta"]
        pulse = 1 + 0.045 * math.sin(2 * math.pi * (te - 1.2) / 0.9) if te > 1.6 else 1.0
        if e["row"]:
            gap = 40
            width = cta.width + gap + self.badge.width
            cx = W / 2 - width / 2 + cta.width / 2
            bx = cx + cta.width / 2 + gap + self.badge.width / 2
            cy = by = e["row"]
        else:
            cx, cy, _ = e["cta"]
            bx, by, _ = e["badge"]
        s, a = pop(te, 1.15, 0.42, 0.4)
        put(im, cta, cx, cy, s * pulse, a)
        k = out_cubic(clamp((te - 1.45) / 0.4))
        put(im, self.badge, bx, by + (1 - k) * 40, 1.0, k)
        sx, sy, _ = e["small"]
        put(im, L["small"], sx, sy, 1.0, clamp((te - 1.8) / 0.4))
        # Friends along the bottom.
        ay, size, count = e["animals"]
        for i in range(count):
            name = ANIMALS[i % len(ANIMALS)]
            x = W * (i + 0.5) / count
            s, a = pop(te, 0.55 + 0.06 * i, 0.35, 0.3)
            hop = abs(math.sin(math.pi * (te * 2 + i * 0.37))) * size * 0.09 if te > 1 else 0
            put(im, L[f"animal_{name}"], x, ay - hop, s, a)


def screen_frames(ad):
    """The app's picture at screen size, one per frame of the footage,
    then the last one held for the end card."""
    x, y, w, h = ad.f["screen"]
    last = None
    for a, b, length in ad.cut["shots"]:
        n = round(length * FPS)
        speed = (b - a) / length
        p = subprocess.Popen(
            [FF, "-loglevel", "error", "-ss", f"{a:.3f}", "-t", f"{b - a + 0.5:.3f}", "-i", SRC, "-an",
             "-vf", f"setpts=(PTS-STARTPTS)/{speed:.5f},fps={FPS},"
                    f"scale={w}:{h}:flags=lanczos:in_color_matrix=bt709:in_range=tv,format=rgb24",
             "-frames:v", str(n), "-f", "rawvideo", "-"], stdout=subprocess.PIPE)
        for _ in range(n):
            buf = p.stdout.read(w * h * 3)
            if len(buf) == w * h * 3:
                last = Image.frombytes("RGB", (w, h), buf)
            yield last
        p.stdout.close()
        p.wait()
    while True:
        yield last


def screen_still(ad, t):
    x, y, w, h = ad.f["screen"]
    at = ad.shot_at(min(t, ad.end_start - 0.01))
    raw = run([FF, "-loglevel", "error", "-ss", f"{at:.3f}", "-i", SRC, "-frames:v", "1",
               "-vf", f"scale={w}:{h}:flags=lanczos:in_color_matrix=bt709:in_range=tv,format=rgb24",
               "-f", "rawvideo", "-"], capture_output=True).stdout
    return Image.frombytes("RGB", (w, h), raw)


# ---------------------------------------------------------------- the sound
def decode(path, start=None, length=None, tempo=1.0):
    args = [FF, "-loglevel", "error"]
    if start is not None:
        args += ["-ss", f"{start:.3f}", "-t", f"{length:.3f}"]
    filters = [f"atempo={tempo:.5f}"] if abs(tempo - 1) > 1e-4 else []
    filters.append(f"aresample={RATE}")
    raw = run(args + ["-i", path, "-vn", "-af", ",".join(filters), "-ac", "2",
                      "-f", "f32le", "-"], capture_output=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(np.float64)


def place(track, clip, at, gain=1.0):
    i = int(round(at * RATE))
    if i >= len(track):
        return
    clip = clip[: len(track) - i]
    track[i:i + len(clip)] += clip * gain


def rms_db(x):
    x = x[np.abs(x).max(axis=1) > 1e-4] if x.ndim == 2 else x
    return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12)


def voice_clips():
    """Each line of LINES as speech, made once in build/ad/voice/."""
    folder = os.path.join(WORK, "voice")
    os.makedirs(folder, exist_ok=True)
    todo = {}
    paths = {}
    for key, text in LINES.items():
        digest = hashlib.sha1(f"{VOICE}|{text}".encode()).hexdigest()[:10]
        paths[key] = os.path.join(folder, f"{key}_{digest}.wav")
        if not os.path.exists(paths[key]):
            todo[paths[key]] = text
    if todo:
        if not os.path.exists(KVENV):
            sys.exit("The voice needs build/kvenv: see the top of tool/make_studio_voice.py.")
        run([KVENV, os.path.join(ROOT, "tool", "make_ad_video.py"), "--voice-worker", json.dumps(todo)])
    return {k: decode(p) for k, p in paths.items()}


def voice_worker(todo):
    """Runs inside build/kvenv, where Kokoro is."""
    import soundfile as sf
    from kokoro_onnx import Kokoro
    from kokoro_onnx.config import EspeakConfig
    kokoro = Kokoro(os.path.join(KOKORO, "kokoro-v1.0.onnx"), os.path.join(KOKORO, "voices-v1.0.bin"),
                    espeak_config=EspeakConfig(lib_path="/opt/homebrew/lib/libespeak-ng.dylib",
                                               data_path="/opt/homebrew/share/espeak-ng-data"))
    for path, text in todo.items():
        samples, rate = kokoro.create(text, voice=VOICE, speed=1.02, lang="en-us")
        level = np.abs(samples)
        on = np.where(level > level.max() * 10 ** (-42 / 20))[0]
        a = max(0, on[0] - int(0.03 * rate))
        b = min(len(samples), on[-1] + int(0.08 * rate))
        sf.write(path, samples[a:b], rate, subtype="FLOAT")
        print(f"voice: {text}  {(b - a) / rate:.2f} s")


NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(name):
    return 440.0 * 2 ** ((NOTES[name[0]] + 12 * (int(name[1:]) + 1) - 69) / 12)


def struck(freq, seconds, partials):
    t = np.arange(int(seconds * RATE)) / RATE
    x = np.zeros_like(t)
    for ratio, level, speed in partials:
        if freq * ratio < RATE / 2.2:
            x += level * np.sin(2 * np.pi * freq * ratio * t) * np.exp(-t * speed * 5 / seconds)
    n = min(len(x), int(0.002 * RATE))
    x[:n] *= np.linspace(0, 1, n)
    return x


def glock(n, s=1.0):
    return struck(hz(n), s, [(1, 1, 1), (2.76, 0.35, 2.2), (5.40, 0.18, 4), (8.93, 0.08, 6)])


def marimba(n, s=0.7):
    return struck(hz(n), s, [(1, 1, 1), (3.93, 0.3, 3.5), (9.2, 0.08, 8)])


def bass(n, s=0.9):
    return struck(hz(n), s, [(1, 1, 0.55), (2, 0.3, 1.2), (3, 0.08, 2)])


def kick():
    t = np.arange(int(0.28 * RATE)) / RATE
    f = 48 + 95 * np.exp(-t * 32)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 11)


def clap(rng):
    n = int(0.16 * RATE)
    t = np.arange(n) / RATE
    noise = np.diff(rng.standard_normal(n + 1))
    env = np.exp(-t * 32)
    for d in (0.009, 0.018):
        i = int(d * RATE)
        env[i:] += 0.6 * np.exp(-(t[: n - i]) * 60)
    return noise * env * 0.5


def shake(rng):
    n = int(0.06 * RATE)
    return np.diff(rng.standard_normal(n + 1)) * np.exp(-np.arange(n) / RATE * 75)


def pad(names, seconds):
    """A soft held chord, slightly detuned, that fades in and out."""
    t = np.arange(int(seconds * RATE)) / RATE
    x = np.zeros_like(t)
    for name in names:
        f = hz(name)
        x += (np.sin(2 * np.pi * f * t) + 0.6 * np.sin(2 * np.pi * f * 1.004 * t + 1.3)
              + 0.12 * np.sin(2 * np.pi * 2 * f * t))
    return x * np.minimum(1, t / 0.12) * np.clip((seconds - t) / 0.3, 0, 1)


def comb(x, d, g):
    y = x.copy()
    for s in range(d, len(y), d):
        e = min(s + d, len(y))
        y[s:e] += g * y[s - d:e - d]
    return y


def room(x, wet=0.2):
    out = x.copy()
    for delay, g in [(0.0297, 0.72), (0.0371, 0.70), (0.0411, 0.68), (0.0437, 0.66)]:
        out += wet / 4 * comb(x, int(delay * RATE), g)
    return out


CHORDS = {"C": ["C4", "E4", "G4", "C5"], "G": ["B3", "D4", "G4", "B4"],
          "Am": ["A3", "C4", "E4", "A4"], "F": ["A3", "C4", "F4", "A4"]}
ROOTS = {"C": "C2", "G": "G2", "Am": "A2", "F": "F2"}
TUNE = {"C": ["E5", "G5", "C6", "G5"], "G": ["D6", "B5", "G5", "B5"],
        "Am": ["C6", "E6", "A5", "C6"], "F": ["A5", "C6", "A5", "G5"]}


def music(cut, total):
    """A bright little bed at 120 beats a minute: marimba, glockenspiel
    tune, a soft held chord, bass, kick, claps and a shaker, ending on a
    big chord. Kept even, so it never drops out between beats."""
    rng = np.random.default_rng(7)
    out = np.zeros(int(total * RATE) + RATE)
    chords, final = cut["chords"], cut["final"]
    for i, (s, name) in enumerate(chords):
        e = chords[i + 1][0] if i + 1 < len(chords) else final
        for k, t in enumerate(np.arange(s, e - 1e-6, 0.25)):
            note = CHORDS[name][[0, 1, 2, 3, 2, 1, 2, 3][k % 8]]
            place(out, marimba(note, 0.6), t, 0.3 if k % 2 == 0 else 0.24)
        for k, t in enumerate(np.arange(s, e - 1e-6, 0.5)):
            place(out, glock(TUNE[name][k % 4], 0.9), t, 0.17)
        place(out, pad(CHORDS[name][:3], e - s + 0.05), s, 0.05)
        for t in np.arange(s, e - 1e-6, 1.0):
            place(out, bass(ROOTS[name], 0.95), t, 0.3)
            place(out, bass(ROOTS[name], 0.4), t + 0.75, 0.18)
    for j, t in enumerate(np.arange(0, final - 1e-6, 0.5)):
        place(out, kick() if j % 2 == 0 else clap(rng), t, 0.2 if j % 2 == 0 else 0.14)
        place(out, shake(rng), t + 0.25, 0.05)
    # The end: a big chord with sparkles.
    for n in ["C5", "E5", "G5", "C6"]:
        place(out, glock(n, 2.2), final, 0.22)
    for n in ["C4", "E4", "G4", "C5"]:
        place(out, marimba(n, 1.6), final, 0.25)
    place(out, bass("C2", 2.0), final, 0.7)
    place(out, kick(), final, 0.5)
    for k in range(10):
        place(out, glock(["C7", "G6", "E7", "A6", "D7"][k % 5], 0.6), final + 0.12 + k * 0.09,
              0.12 * (1 - k / 10))
    out = room(out)[: int(total * RATE)]
    fade = int(0.35 * RATE)
    out[-fade:] *= np.linspace(1, 0, fade)
    return np.stack([out, out], axis=1)


def envelope(windows, n, ramp=0.15):
    """1 inside the windows (seconds), 0 outside, with soft edges."""
    env = np.zeros(n)
    for a, b in windows:
        env[int(a * RATE):int(b * RATE)] = 1
    half = max(1, int(ramp * RATE / 2))
    total = np.concatenate([[0.0], np.cumsum(env)])
    i = np.arange(n)
    hi, lo = np.clip(i + half, 0, n), np.clip(i - half, 0, n)
    return np.clip((total[hi] - total[lo]) / (2 * half), 0, 1)


def speaking(track, hold=0.12):
    """Where [track] has sound, as (start, end) seconds, in 10 ms steps,
    widened by [hold] each side, so the music dips only while the voice
    actually talks and comes back up in its pauses."""
    step = int(0.01 * RATE)
    level = np.abs(track).max(axis=1)
    m = len(level) // step
    on = level[: m * step].reshape(m, step).max(axis=1) > 10 ** (-40 / 20)
    out = []
    for i in np.flatnonzero(on):
        a, b = max(0.0, i * 0.01 - hold), (i + 1) * 0.01 + hold
        if out and a <= out[-1][1]:
            out[-1][1] = b
        else:
            out.append([a, b])
    return out


def soundtrack(ad):
    """The app's own sound, the voice, music and a few effects, mixed and
    brought to -14 LUFS. Returns the path of a wav."""
    cut = ad.cut
    total = ad.total
    n = int(round(total * RATE))
    app = np.zeros((n, 2))
    t = 0.0
    for a, b, length in cut["shots"]:
        clip = decode(SRC, a, b - a, (b - a) / length)
        m = int(round(length * RATE))
        clip = np.pad(clip, ((0, max(0, m - len(clip))), (0, 0)))[:m]
        edge = int(0.012 * RATE)
        clip[:edge] *= np.linspace(0, 1, edge)[:, None]
        clip[-edge:] *= np.linspace(1, 0, edge)[:, None]
        place(app, clip, t)
        t += length
    app *= 10 ** ((-19 - rms_db(app)) / 20)

    clips = voice_clips()
    voice = np.zeros((n, 2))
    for at, key in cut["voice"]:
        clip = clips[key]
        place(voice, clip * 10 ** ((-15 - rms_db(clip)) / 20), at)

    bed = music(cut, total)
    bed *= 10 ** ((-21 - rms_db(bed)) / 20)

    sfx = np.zeros((n, 2))
    whoosh = decode(os.path.join(ROOT, "assets", "sfx", "whoosh.mp3"))
    snap = decode(os.path.join(ROOT, "assets", "sfx", "snap.mp3"))
    sparkle = decode(os.path.join(ROOT, "assets", "sfx", "sparkle.mp3"))
    for t0, _, _ in cut["captions"][1:]:
        place(sfx, whoosh, max(0, t0 - 0.12), 0.12)
    if cut["chips"] is not None:
        for i in range(len(CHIPS)):
            place(sfx, snap, cut["chips"] + 0.08 + i * 0.34, 0.25)
    place(sfx, whoosh, ad.end_start - 0.1, 0.18)
    place(sfx, sparkle, ad.end_start + 0.25, 0.3)

    talk = envelope(speaking(voice), n, 0.12)[:, None]
    focus = envelope(cut["app_focus"], n, 0.3)[:, None]
    mix = (app * (1 - talk * (1 - 10 ** (-11 / 20))) * (1 + focus * (10 ** (2 / 20) - 1))
           + voice
           + bed * (1 - talk * (1 - 10 ** (-9 / 20))) * (1 - focus * (1 - 10 ** (-4 / 20)))
           + sfx)
    raw = os.path.join(WORK, f"mix_{ad.cut_name}_raw.f32")
    mix.astype(np.float32).tofile(raw)
    common = ["-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", raw]
    stats = run([FF, "-hide_banner", *common, "-af",
                 "loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json", "-f", "null", "-"],
                capture_output=True, text=True).stderr
    m = json.loads(stats[stats.rindex("{"):stats.rindex("}") + 1])
    wav = os.path.join(WORK, f"mix_{ad.cut_name}.wav")
    run([FF, "-y", "-loglevel", "error", *common, "-af",
         f"loudnorm=I=-14:TP=-1.5:LRA=11:measured_I={m['input_i']}:measured_TP={m['input_tp']}:"
         f"measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:"
         f"offset={m['target_offset']}:linear=true", "-ar", str(RATE), wav])
    return wav


# ---------------------------------------------------------------- making
def make(cut_name, fmt_name, sounds):
    ad = Ad(cut_name, fmt_name)
    if cut_name not in sounds:
        sounds[cut_name] = soundtrack(ad)
    W, H = ad.f["W"], ad.f["H"]
    out = os.path.join(OUT, f"reader_ad_{cut_name}_{fmt_name}.mp4")
    enc = subprocess.Popen(
        [FF, "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
         "-r", str(FPS), "-i", "-", "-i", sounds[cut_name],
         "-vf", "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p,"
                "setparams=color_primaries=bt709:color_trc=bt709:colorspace=bt709",
         "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-profile:v", "high",
         "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
         "-c:a", "aac", "-b:a", "192k", "-ar", str(RATE), "-shortest",
         "-movflags", "+faststart", out], stdin=subprocess.PIPE)
    frames = round(ad.total * FPS)
    screens = screen_frames(ad)
    for i in range(frames):
        enc.stdin.write(ad.frame(i / FPS, next(screens)).tobytes())
    enc.stdin.close()
    enc.wait()
    print(f"{out}  ({ad.total:.1f} s)", flush=True)


def stills():
    """A sheet of frames for each cut and shape, to look at."""
    folder = os.path.join(WORK, "stills")
    os.makedirs(folder, exist_ok=True)
    for cut_name, cut in CUTS.items():
        for fmt_name in FORMATS:
            ad = Ad(cut_name, fmt_name)
            times = [0.45] + [c[0] + 0.7 for c in cut["captions"][1:]]
            if cut["chips"] is not None:
                times.append(cut["chips"] + 1.6)
            times += [ad.end_start + 0.35, ad.end_start + 0.8, ad.total - 0.6]
            shots = [ad.frame(t, screen_still(ad, t)) for t in times]
            cols = 4 if ad.f["W"] >= ad.f["H"] else 6
            w = 480 if ad.f["W"] > ad.f["H"] else 360 if ad.f["W"] == ad.f["H"] else 300
            h = round(w * ad.f["H"] / ad.f["W"])
            rows = (len(shots) + cols - 1) // cols
            sheet = Image.new("RGB", (cols * w, rows * h), "black")
            for i, s in enumerate(shots):
                sheet.paste(s.resize((w, h), Image.LANCZOS), ((i % cols) * w, (i // cols) * h))
            path = os.path.join(folder, f"{cut_name}_{fmt_name}.png")
            sheet.save(path)
            for t, s in zip(times, shots):
                s.save(os.path.join(folder, f"{cut_name}_{fmt_name}_{t:05.2f}.png"))
            print(path)


def main():
    global FF
    if "--voice-worker" in sys.argv:
        voice_worker(json.loads(sys.argv[sys.argv.index("--voice-worker") + 1]))
        return
    FF = ffmpeg()
    os.makedirs(WORK, exist_ok=True)
    if "--stills" in sys.argv:
        stills()
        return
    os.makedirs(OUT, exist_ok=True)
    only = [a for a in sys.argv[1:] if not a.startswith("-")]
    sounds = {}
    for cut_name in CUTS:
        for fmt_name in FORMATS:
            if any(word not in (cut_name, fmt_name) for word in only):
                continue
            make(cut_name, fmt_name, sounds)


if __name__ == "__main__":
    main()
