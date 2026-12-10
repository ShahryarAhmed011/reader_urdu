"""Draws the word art (assets/words/<word>/word.svg) for eat, jump, big,
red, run, look, cat, moon, kite and play, in the layout and build the delivered word art uses
(docs/word-art-prompts.md): Fredoka Bold outlines at 300 px, a letters
group, and CSS keyframes the app plays (lib/features/play/svg_motion.dart).

Usage, from the project root (all ten, or only the words named):
    pip install fonttools shapely skia-pathops
    python3 tool/make_word_art.py [word ...]

Everything a moving part draws must lie inside the canvas before it moves:
the app draws each part as a picture the size of the canvas, then moves it.
"""
import math
import sys

from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from fontTools.ttLib.removeOverlaps import removeOverlaps
from fontTools.varLib import instancer
from shapely import affinity
from shapely.geometry import Point
from shapely.ops import unary_union

BASE = 399.0  # the letters' baseline
K = 0.3  # 300 px type
THIN = set("ijltf")

font = instancer.instantiateVariableFont(
    TTFont("assets/fonts/Fredoka.ttf"), {"wght": 700, "wdth": 100})
removeOverlaps(font, [font.getBestCmap()[ord(c)] for c in "eatjumpbigrdnlokcy"])
glyphs = font.getGlyphSet()
cmap = font.getBestCmap()


def n(v):
    return f"{v:.1f}".rstrip("0").rstrip(".")


class Letter:
    def __init__(self, ch, d, x0, y0, x1, y1):
        self.ch, self.d = ch, d
        self.x0, self.y0, self.x1, self.y1 = x0, y0, x1, y1
        self.cx, self.cy = (x0 + x1) / 2, (y0 + y1) / 2
        self.w = x1 - x0


def layout(word):
    letters, x = [], 40.0
    for ch in word:
        g = glyphs[cmap[ord(ch)]]
        bp = BoundsPen(glyphs)
        g.draw(bp)
        gx0, gy0, gx1, gy1 = bp.bounds
        w = (gx1 - gx0) * K
        slot = max(135.0, w) if ch in THIN else w
        left = x + (slot - w) / 2
        ox = left - gx0 * K
        pen = SVGPathPen(glyphs, ntos=n)
        g.draw(TransformPen(pen, (K, 0, 0, -K, ox, BASE)))
        letters.append(Letter(ch, pen.getCommands(), left, BASE - gy1 * K,
                              left + w, BASE - gy0 * K))
        x += slot + 15
    return letters, int(x - 15 + 40)


def letter(i, L, fill, hi, line, inside="", cls="", style="", after=""):
    cls = f"letter {cls}".strip()
    style = f' style="{style}"' if style else ""
    return (f'<g class="{cls}"{style}><path d="{L.d}" fill="{fill}"/>'
            f'<g clip-path="url(#c{i})">'
            f'<path d="{L.d}" fill="{hi}" transform="translate(-5 -7)"/>'
            f'{inside}</g>'
            f'<path d="{L.d}" fill="none" stroke="{line}" stroke-width="7" '
            f'stroke-linejoin="round"/>{after}</g>')


def shine(L, dx=0.3, dy=0.16):
    x, y = L.x0 + L.w * dx, L.y0 + (L.y1 - L.y0) * dy
    return (f'<ellipse cx="{n(x)}" cy="{n(y)}" rx="20" ry="9" fill="#FFFFFF" '
            f'opacity=".55" transform="rotate(-28 {n(x)} {n(y)})"/>')


def svg(word, width, letters, css, back="", lettersXml="", decor="", mover=""):
    clips = "".join(f'<clipPath id="c{i}"><path d="{L.d}"/></clipPath>'
                    for i, L in enumerate(letters))
    back = f'<g id="mover-back">{back}</g>\n' if back else ""
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} 480" '
        f'width="{width}" height="480">\n<title>{word}</title>\n<style>\n'
        f'g{{transform-box:view-box}}\n{css.strip()}\n'
        '@media (prefers-reduced-motion: reduce){*{animation:none !important}}\n'
        f'</style>\n<defs>{clips}</defs>\n{back}'
        f'<g id="letters">{lettersXml}</g>\n<g id="decor">{decor}</g>\n'
        f'<g id="mover">{mover}</g>\n</svg>\n')


def poly(shape, **attrs):
    """A shapely shape as SVG paths."""
    shapes = getattr(shape, "geoms", [shape])
    d = ""
    for s in shapes:
        if s.is_empty:
            continue
        pts = list(s.simplify(0.25).exterior.coords)
        d += "M" + " L".join(f"{n(x)} {n(y)}" for x, y in pts[:-1]) + "Z"
    a = " ".join(f'{k.replace("_", "-")}="{v}"' for k, v in attrs.items())
    return f'<path d="{d}" {a}/>' if d else ""


# ---------------------------------------------------------------- red
def red():
    L, W = layout("red")
    fill, hi, line = "#E8452C", "#F26A54", "#A82A18"
    lx = "".join(letter(i, l, fill, hi, line, shine(l)) for i, l in enumerate(L))
    r, e, d = L
    # A strawberry standing on the r.
    cx, top = r.cx - 6, r.y0 - 62
    berry = (
        f'<g class="bob" style="transform-origin:{n(cx)}px {n(top + 60)}px">'
        f'<path d="M{n(cx - 30)} {n(top + 10)} C{n(cx - 36)} {n(top - 14)} '
        f'{n(cx + 36)} {n(top - 14)} {n(cx + 30)} {n(top + 10)} '
        f'C{n(cx + 27)} {n(top + 40)} {n(cx + 9)} {n(top + 56)} {n(cx)} {n(top + 60)} '
        f'C{n(cx - 9)} {n(top + 56)} {n(cx - 27)} {n(top + 40)} {n(cx - 30)} {n(top + 10)}Z" '
        f'fill="#E8452C" stroke="{line}" stroke-width="4" stroke-linejoin="round"/>'
        + "".join(
            f'<ellipse cx="{n(cx + dx)}" cy="{n(top + dy)}" rx="2.4" ry="3.6" fill="#F7C531"/>'
            for dx, dy in [(-16, 12), (0, 16), (16, 12), (-9, 28), (9, 28), (0, 42)])
        + f'<path d="M{n(cx)} {n(top - 6)} L{n(cx - 24)} {n(top - 2)} L{n(cx - 12)} {n(top - 12)} '
        f'L{n(cx - 16)} {n(top - 24)} L{n(cx)} {n(top - 14)} L{n(cx + 16)} {n(top - 24)} '
        f'L{n(cx + 12)} {n(top - 12)} L{n(cx + 24)} {n(top - 2)}Z" fill="#2E9E6B" '
        f'stroke="#1F6B49" stroke-width="3" stroke-linejoin="round"/></g>')
    # Two cherries hanging from the top of the d.
    ax, ay = d.x1 - 30, d.y0 + 6
    c1, c2 = (ax - 80, ay + 22), (ax - 44, ay + 32)
    cherries = f'<g class="swing" style="transform-origin:{n(ax)}px {n(ay)}px">'
    for (x, y) in (c1, c2):
        cherries += (f'<path d="M{n(ax)} {n(ay)} Q{n((ax + x) / 2)} {n(ay - 26)} {n(x)} {n(y - 16)}" '
                     'fill="none" stroke="#2E9E6B" stroke-width="5" stroke-linecap="round"/>')
    for (x, y) in (c1, c2):
        cherries += (f'<circle cx="{n(x)}" cy="{n(y)}" r="19" fill="#D62839" stroke="#8E1626" stroke-width="4"/>'
                     f'<ellipse cx="{n(x - 6)}" cy="{n(y - 7)}" rx="5" ry="3.4" fill="#FFFFFF" opacity=".7"/>')
    cherries += (f'<path d="M{n(ax)} {n(ay)} C{n(ax + 6)} {n(ay - 22)} {n(ax + 34)} {n(ay - 24)} '
                 f'{n(ax + 38)} {n(ay - 12)} C{n(ax + 24)} {n(ay - 2)} {n(ax + 10)} {n(ay + 2)} {n(ax)} {n(ay)}Z" '
                 'fill="#4DB357" stroke="#1F6B49" stroke-width="3" stroke-linejoin="round"/></g>')
    # A red ball bouncing past over the top.
    ball = (f'<g class="roll"><g class="hop"><g transform="translate({n(W / 2)} 0)">'
            '<circle cx="0" cy="96" r="21" fill="#F0503A" stroke="#A82A18" stroke-width="4"/>'
            '<path d="M-17 88 Q0 78 17 88" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity=".85"/>'
            '</g></g></g>')
    css = f"""
@keyframes bob{{0%{{transform:rotate(-7deg)}}100%{{transform:rotate(7deg)}}}}
@keyframes swing{{0%{{transform:rotate(-9deg)}}100%{{transform:rotate(11deg)}}}}
@keyframes roll{{0%{{transform:translateX(-{n(W / 2 + 40)}px)}}100%{{transform:translateX({n(W / 2 + 40)}px)}}}}
@keyframes hop{{0%,100%{{transform:translateY(0)}}50%{{transform:translateY(-48px)}}}}
.bob{{animation:bob 1.1s ease-in-out infinite alternate}}
.swing{{animation:swing 1.3s ease-in-out infinite alternate}}
.roll{{animation:roll 4.2s linear infinite}}
.hop{{animation:hop .7s cubic-bezier(.3,0,.7,1) infinite}}"""
    return svg("red", W, L, css, lettersXml=lx, mover=berry + cherries + ball)


# ---------------------------------------------------------------- big
def big():
    L, W = layout("big")
    cols = [("#2B6FD6", "#5B93E6", "#1B4FA3"), ("#E8452C", "#F26A54", "#A82A18"),
            ("#F0A500", "#F7C531", "#B26E00")]
    lx = ""
    for i, l in enumerate(L):
        f, h, s = cols[i]
        inside = shine(l, 0.3, 0.14) + (
            f'<ellipse cx="{n(l.x0 + l.w * .3 + 26)}" cy="{n(l.y0 + (l.y1 - l.y0) * .14 + 22)}" '
            'rx="7" ry="5" fill="#FFFFFF" opacity=".5"/>')
        lx += letter(i, l, f, h, s, inside, cls="puff",
                     style=f"transform-origin:{n(l.cx)}px {n(BASE)}px;animation-delay:{n(-1.9 + i * .28)}s")
    # Twinkles in the room above the low letters.
    g = L[2]
    stars = ""
    for k, (x, y, r) in enumerate([(g.cx - 30, 150, 15), (g.cx + 44, 196, 11), (L[1].cx + 62, 96, 12)]):
        pts = " ".join(
            f"{n(x + (r if j % 2 == 0 else r * .42) * math.sin(j * math.pi / 4))},"
            f"{n(y - (r if j % 2 == 0 else r * .42) * math.cos(j * math.pi / 4))}"
            for j in range(8))
        stars += (f'<g class="twinkle" style="transform-origin:{n(x)}px {n(y)}px;animation-delay:{n(-k * .5)}s">'
                  f'<polygon points="{pts}" fill="#F7C531" stroke="#F0A500" stroke-width="2.5" stroke-linejoin="round"/></g>')
    css = """
@keyframes puff{0%,58%,100%{transform:scale(1)}22%{transform:scale(1.13,1.1)}34%{transform:scale(.96,.98)}45%{transform:scale(1.04,1.03)}}
@keyframes twinkle{0%,100%{transform:scale(.5);opacity:.3}50%{transform:scale(1.1);opacity:1}}
.puff{animation:puff 1.9s ease-in-out infinite}
.twinkle{animation:twinkle 1.5s ease-in-out infinite}"""
    return svg("big", W, L, css, lettersXml=lx, mover=stars)


# ---------------------------------------------------------------- run
def run():
    L, W = layout("run")
    fill, hi, line = "#2E9E6B", "#4DB889", "#1F6B49"
    lx = ""
    for i, l in enumerate(L):
        stripe = (f'<rect x="{n(l.x0 - 8)}" y="316" width="{n(l.w + 16)}" height="15" fill="#FFFFFF" opacity=".92"/>'
                  f'<rect x="{n(l.x0 - 8)}" y="337" width="{n(l.w + 16)}" height="6" fill="#FFFFFF" opacity=".92"/>')
        lx += letter(i, l, fill, hi, line, stripe + shine(l), cls="jog",
                     style=f"transform-origin:{n(l.cx)}px {n(BASE)}px;animation-delay:{n(-i * .12)}s")
    r, u, nn = L
    hips = [(r.x0 + 30, r.x0 + 30), (u.cx, u.cx), (nn.x0 + 30, nn.x1 - 30)]
    back = ""
    for i, (ha, hb) in enumerate(hips):
        for j, hx in enumerate((ha, hb)):
            delay = -i * .12 - j * .34
            back += (
                f'<g class="leg" style="transform-origin:{n(hx)}px 388px;animation-delay:{n(delay)}s">'
                f'<path d="M{n(hx)} 388 L{n(hx)} 440" fill="none" stroke="#28346A" stroke-width="10" stroke-linecap="round"/>'
                f'<path d="M{n(hx - 13)} 437 Q{n(hx - 13)} 428 {n(hx - 2)} 428 L{n(hx + 8)} 428 '
                f'Q{n(hx + 28)} 432 {n(hx + 30)} 446 L{n(hx + 30)} 452 L{n(hx - 13)} 452Z" '
                'fill="#E8452C" stroke="#A82A18" stroke-width="3.5" stroke-linejoin="round"/>'
                f'<rect x="{n(hx - 14)}" y="449" width="45" height="7" rx="3.5" fill="#FFFFFF" stroke="#A82A18" stroke-width="2.5"/>'
                f'<path d="M{n(hx + 2)} 434 L{n(hx + 12)} 437" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round"/>'
                '</g>')
    mover = ""
    for i, l in enumerate(L):
        x = l.x0 - 2
        mover += (f'<g class="dust" style="transform-origin:{n(x)}px 452px;animation-delay:{n(-i * .23)}s">'
                  f'<circle cx="{n(x)}" cy="452" r="11" fill="#D9CDB8"/>'
                  f'<circle cx="{n(x - 12)}" cy="456" r="7" fill="#E6DCCB"/></g>')
    for k, y in enumerate((278, 318, 358)):
        mover += (f'<g class="streak" style="animation-delay:{n(-k * .2)}s">'
                  f'<path d="M6 {y} L30 {y}" stroke="#9AA3B5" stroke-width="6" stroke-linecap="round"/></g>')
    css = """
@keyframes jog{0%{transform:translateY(0)}100%{transform:translateY(-9px)}}
@keyframes leg{0%{transform:rotate(34deg)}100%{transform:rotate(-34deg)}}
@keyframes dust{0%{transform:translate(0,0) scale(.3);opacity:.9}100%{transform:translate(-30px,-16px) scale(1.25);opacity:0}}
@keyframes streak{0%{transform:translateX(16px);opacity:0}35%{opacity:1}100%{transform:translateX(-8px);opacity:0}}
.jog{animation:jog .17s ease-in-out infinite alternate}
.leg{animation:leg .34s ease-in-out infinite alternate}
.dust{animation:dust .7s ease-out infinite}
.streak{animation:streak .6s linear infinite}"""
    return svg("run", W, L, css, back=back, lettersXml=lx, mover=mover)


# ---------------------------------------------------------------- jump
def jump():
    L, W = layout("jump")
    cols = [("#7B3FA0", "#9A62BC", "#552A70"), ("#F0A500", "#F7C531", "#B26E00"),
            ("#2E9E6B", "#4DB889", "#1F6B49"), ("#E8452C", "#F26A54", "#A82A18")]
    T, UP = 1.6, 46
    lx, back = "", ""
    for i, l in enumerate(L):
        f, h, s = cols[i]
        delay = n(-(T - i * .22))
        lx += letter(i, l, f, h, s, shine(l), cls="jmp",
                     style=f"transform-origin:{n(l.cx)}px {n(BASE)}px;animation-delay:{delay}s")
        if l.ch in "um":  # the letters without a tail stand on springs
            top, bottom, x = BASE - 4, 452.0, l.cx
            zig = f"M{n(x)} {n(top)}"
            steps = 6
            for k in range(1, steps + 1):
                zig += f" L{n(x + (18 if k % 2 else -18) * (k < steps))} {n(top + (bottom - top) * k / steps)}"
            back += (f'<g class="spr" style="transform-origin:{n(x)}px {n(bottom)}px;animation-delay:{delay}s">'
                     f'<path d="{zig}" fill="none" stroke="#9AA3B5" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/></g>'
                     f'<rect x="{n(x - 30)}" y="{n(bottom - 2)}" width="60" height="10" rx="5" fill="#28346A"/>')
    stretch = n((452 - BASE + 4 + UP) / (452 - BASE + 4))
    frog = (
        f'<g class="frogx"><g class="frogy" style="transform-origin:{n(W / 2)}px 138px">'
        f'<g transform="translate({n(W / 2)} -40) scale(1.45)">'
        '<ellipse cx="-22" cy="116" rx="12" ry="7" fill="#2E8B45"/><ellipse cx="22" cy="116" rx="12" ry="7" fill="#2E8B45"/>'
        '<ellipse cx="0" cy="100" rx="28" ry="20" fill="#4DB357" stroke="#1F6B33" stroke-width="4"/>'
        '<ellipse cx="0" cy="108" rx="16" ry="9" fill="#C9EBA2"/>'
        '<circle cx="-13" cy="80" r="10" fill="#4DB357" stroke="#1F6B33" stroke-width="4"/>'
        '<circle cx="13" cy="80" r="10" fill="#4DB357" stroke="#1F6B33" stroke-width="4"/>'
        '<circle cx="-13" cy="80" r="5.5" fill="#FFFFFF"/><circle cx="13" cy="80" r="5.5" fill="#FFFFFF"/>'
        '<circle cx="-12" cy="80" r="2.8" fill="#28346A"/><circle cx="14" cy="80" r="2.8" fill="#28346A"/>'
        '<path d="M-9 98 Q0 105 9 98" fill="none" stroke="#1F6B33" stroke-width="3" stroke-linecap="round"/>'
        '</g></g></g>')
    css = f"""
@keyframes jmp{{0%,60%,100%{{transform:translateY(0) scale(1,1)}}9%{{transform:translateY(0) scale(1.08,.9)}}30%{{transform:translateY(-{UP}px) scale(.96,1.05)}}51%{{transform:translateY(0) scale(1.06,.93)}}}}
@keyframes spr{{0%,60%,100%{{transform:scaleY(1)}}9%{{transform:scaleY(1)}}30%{{transform:scaleY({stretch})}}51%{{transform:scaleY(1)}}}}
@keyframes frogx{{0%{{transform:translateX(-{n(W / 2 + 60)}px)}}100%{{transform:translateX({n(W / 2 + 60)}px)}}}}
@keyframes frogy{{0%,100%{{transform:translateY(0) scale(1.08,.9)}}50%{{transform:translateY(-42px) scale(.95,1.06)}}}}
.jmp{{animation:jmp {T}s ease-in-out infinite}}
.spr{{animation:spr {T}s ease-in-out infinite}}
.frogx{{animation:frogx 5s linear infinite}}
.frogy{{animation:frogy 1s ease-in-out infinite}}"""
    return svg("jump", W, L, css, back=back, lettersXml=lx, mover=frog)


# ---------------------------------------------------------------- look
def look():
    L, W = layout("look")
    fill, hi, line = "#2B6FD6", "#5B93E6", "#1B4FA3"
    lx = ""
    for i, l in enumerate(L):
        after = ""
        if l.ch == "o":  # each o is an eye
            after = (
                f'<circle cx="{n(l.cx)}" cy="{n(l.cy)}" r="50" fill="{hi}"/>'
                f'<g class="blink" style="transform-origin:{n(l.cx)}px {n(l.cy)}px">'
                f'<circle cx="{n(l.cx)}" cy="{n(l.cy)}" r="50" fill="#FFFFFF" stroke="#28346A" stroke-width="4"/>'
                f'<g class="peek"><circle cx="{n(l.cx)}" cy="{n(l.cy - 9)}" r="25" fill="#28346A"/>'
                f'<circle cx="{n(l.cx - 9)}" cy="{n(l.cy - 18)}" r="8" fill="#FFFFFF"/></g></g>')
        lx += letter(i, l, fill, hi, line, "" if l.ch == "o" else shine(l), after=after)
    # A magnifying glass floats over the eyes, and they follow it.
    mx, my = (L[1].cx + L[2].cx) / 2, 122
    glass = (
        f'<g class="glass" style="transform-origin:{n(mx)}px {n(my)}px">'
        f'<path d="M{n(mx + 34)} {n(my + 34)} L{n(mx + 74)} {n(my + 74)}" stroke="#B26E00" stroke-width="20" stroke-linecap="round"/>'
        f'<path d="M{n(mx + 36)} {n(my + 36)} L{n(mx + 72)} {n(my + 72)}" stroke="#F0A500" stroke-width="12" stroke-linecap="round"/>'
        f'<circle cx="{n(mx)}" cy="{n(my)}" r="46" fill="#BFE3FF" opacity=".6"/>'
        f'<circle cx="{n(mx)}" cy="{n(my)}" r="46" fill="none" stroke="#28346A" stroke-width="10"/>'
        f'<path d="M{n(mx - 28)} {n(my - 8)} Q{n(mx - 24)} {n(my - 28)} {n(mx - 6)} {n(my - 31)}" fill="none" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round"/>'
        '</g>')
    css = """
@keyframes glass{0%{transform:translateX(-96px) rotate(-8deg)}100%{transform:translateX(96px) rotate(8deg)}}
@keyframes peek{0%{transform:translateX(-17px)}100%{transform:translateX(17px)}}
@keyframes blink{0%,91%,100%{transform:scaleY(1)}95%{transform:scaleY(.08)}}
.glass{animation:glass 2.2s ease-in-out infinite alternate}
.peek{animation:peek 2.2s ease-in-out infinite alternate}
.blink{animation:blink 3.7s ease-in-out infinite}"""
    return svg("look", W, L, css, lettersXml=lx, mover=glass)


# ---------------------------------------------------------------- eat
def eat():
    L, W = layout("eat")
    fill, hi, line = "#DDA050", "#EDBE7A", "#96601F"
    lx = ""
    for i, l in enumerate(L):
        x0, x1 = l.x0 - 8, l.x1 + 8
        wave = f"M{n(x0)} 312"
        x, up = x0, True
        while x < x1:
            wave += f" Q{n(x + 9)} {296 if up else 304} {n(x + 18)} 300"
            x += 18
            up = not up
        wave += f" L{n(x)} 318 L{n(x0)} 318Z"
        cheese = f"M{n(x0)} 346"
        x = x0
        while x < x1:
            cheese += f" L{n(x + 13)} 360 L{n(x + 26)} 346"
            x += 26
        cheese += f" L{n(x)} 332 L{n(x0)} 332Z"
        seeds = ""
        for k in range(14):
            sx = x0 + 14 + (k * 53 + i * 17) % max(1, int(x1 - x0 - 20))
            sy = 196 + (k * 37 + i * 11) % 92
            seeds += (f'<ellipse cx="{n(sx)}" cy="{sy}" rx="5" ry="2.8" fill="#FFF3D6" '
                      f'transform="rotate({(k * 47) % 90 - 45} {n(sx)} {sy})"/>')
        inside = (seeds
                  + f'<rect x="{n(x0)}" y="314" width="{n(x1 - x0)}" height="20" fill="#E8452C"/>'
                  + f'<path d="{wave}" fill="#5DBB52"/>'
                  + f'<path d="{cheese}" fill="#F7C531"/>')
        lx += letter(i, l, fill, hi, line, inside)
    e, a, t = L
    # An apple on the a that gets eaten, bite by bite, and grows back.
    cx, cy = a.cx, a.y0 - 44
    body = unary_union([Point(cx - 15, cy).buffer(33, 48), Point(cx + 15, cy).buffer(33, 48)])
    body = affinity.scale(body, 1, 1.12, origin=(cx, cy))
    bite1 = unary_union([Point(cx + 50, cy - 16).buffer(19, 24), Point(cx + 54, cy + 8).buffer(17, 24)])
    bite2 = unary_union([bite1, Point(cx - 52, cy - 4).buffer(19, 24), Point(cx - 50, cy + 20).buffer(16, 24),
                         Point(cx + 40, cy + 30).buffer(15, 24)])
    stem = (f'<path d="M{n(cx)} {n(cy - 32)} Q{n(cx + 2)} {n(cy - 50)} {n(cx + 12)} {n(cy - 56)}" fill="none" '
            'stroke="#6E4220" stroke-width="6" stroke-linecap="round"/>'
            f'<path d="M{n(cx + 6)} {n(cy - 42)} C{n(cx + 16)} {n(cy - 62)} {n(cx + 40)} {n(cy - 58)} {n(cx + 44)} {n(cy - 46)} '
            f'C{n(cx + 30)} {n(cy - 36)} {n(cx + 16)} {n(cy - 36)} {n(cx + 6)} {n(cy - 42)}Z" fill="#4DB357" '
            'stroke="#1F6B33" stroke-width="3" stroke-linejoin="round"/>')
    glint = (f'<ellipse cx="{n(cx - 22)}" cy="{n(cy - 16)}" rx="8" ry="13" fill="#FFFFFF" opacity=".55" '
             f'transform="rotate(24 {n(cx - 22)} {n(cy - 16)})"/>')

    def apple(bite, cls):
        skin = body if bite is None else body.difference(bite)
        out = f'<g class="{cls}">' + stem
        if bite is not None:
            flesh = body.difference(bite.buffer(-0.5)).intersection(bite.buffer(8))
            out += poly(body.difference(bite), fill="#E8452C")
            out += poly(flesh, fill="#FFF3D6")
        else:
            out += poly(skin, fill="#E8452C")
        out += poly(skin, fill="none", stroke="#A82A18", stroke_width="4", stroke_linejoin="round")
        return out + glint + "</g>"

    apples = apple(None, "s0") + apple(bite1, "s1") + apple(bite2, "s2")
    crumbs = ""
    for k, (dx, dy) in enumerate([(48, 4), (-46, 14), (56, 22), (-54, -2)]):
        crumbs += (f'<g class="crumb" style="animation-delay:{n(-k * .33)}s">'
                   f'<circle cx="{n(cx + dx)}" cy="{n(cy + dy)}" r="4.5" fill="#FFF3D6" stroke="#E0B25E" stroke-width="2"/></g>')

    def cutlery(x, spoon):
        top, bottom = 62.0, e.y0 - 6 if not spoon else t.y0 - 6
        g = (f'<g class="wob" style="transform-origin:{n(x)}px {n(bottom)}px;animation-delay:{"-.5" if spoon else "0"}s">'
             f'<path d="M{n(x)} {n(top + 56)} L{n(x)} {n(bottom)}" stroke="#7C879B" stroke-width="15" stroke-linecap="round"/>'
             f'<path d="M{n(x)} {n(top + 56)} L{n(x)} {n(bottom)}" stroke="#C9D1DE" stroke-width="8" stroke-linecap="round"/>')
        if spoon:
            g += (f'<ellipse cx="{n(x)}" cy="{n(top + 32)}" rx="22" ry="31" fill="#C9D1DE" stroke="#7C879B" stroke-width="4"/>'
                  f'<ellipse cx="{n(x - 6)}" cy="{n(top + 24)}" rx="6" ry="12" fill="#FFFFFF" opacity=".7"/>')
        else:
            g += (f'<path d="M{n(x - 22)} {n(top)} L{n(x - 22)} {n(top + 38)} Q{n(x - 22)} {n(top + 62)} {n(x)} {n(top + 62)} '
                  f'Q{n(x + 22)} {n(top + 62)} {n(x + 22)} {n(top + 38)} L{n(x + 22)} {n(top)} L{n(x + 12)} {n(top)} '
                  f'L{n(x + 12)} {n(top + 34)} L{n(x + 5)} {n(top + 34)} L{n(x + 5)} {n(top)} L{n(x - 5)} {n(top)} '
                  f'L{n(x - 5)} {n(top + 34)} L{n(x - 12)} {n(top + 34)} L{n(x - 12)} {n(top)}Z" '
                  'fill="#C9D1DE" stroke="#7C879B" stroke-width="4" stroke-linejoin="round"/>')
        return g + "</g>"

    mover = cutlery(e.cx - 10, False) + cutlery(t.cx + 6, True) + apples + crumbs
    css = """
@keyframes s0{0%,30%{opacity:1}33%,97%{opacity:0}100%{opacity:1}}
@keyframes s1{0%,30%{opacity:0}33%,63%{opacity:1}66%,100%{opacity:0}}
@keyframes s2{0%,63%{opacity:0}66%,97%{opacity:1}100%{opacity:0}}
@keyframes crumb{0%{transform:translateY(0);opacity:0}15%{opacity:1}100%{transform:translateY(74px);opacity:0}}
@keyframes wob{0%{transform:rotate(-6deg)}100%{transform:rotate(6deg)}}
.s0{animation:s0 3.6s linear infinite}
.s1{animation:s1 3.6s linear infinite}
.s2{animation:s2 3.6s linear infinite}
.crumb{animation:crumb 1.3s ease-in infinite}
.wob{animation:wob .9s ease-in-out infinite alternate}"""
    return svg("eat", W, L, css, lettersXml=lx, mover=mover)


# ---------------------------------------------------------------- shared
def star(x, y, r, k=0):
    pts = " ".join(
        f"{n(x + (r if j % 2 == 0 else r * .42) * math.sin(j * math.pi / 4))},"
        f"{n(y - (r if j % 2 == 0 else r * .42) * math.cos(j * math.pi / 4))}"
        for j in range(8))
    return (f'<g class="twinkle" style="transform-origin:{n(x)}px {n(y)}px;animation-delay:{n(-k * .5)}s">'
            f'<polygon points="{pts}" fill="#F7C531" stroke="#F0A500" stroke-width="2.5" stroke-linejoin="round"/></g>')


TWINKLE = ("@keyframes twinkle{0%,100%{transform:scale(.5);opacity:.3}50%{transform:scale(1.1);opacity:1}}\n"
           ".twinkle{animation:twinkle 1.5s ease-in-out infinite}")


# ---------------------------------------------------------------- cat
def cat():
    L, W = layout("cat")
    fill, hi, line, dark = "#F0923A", "#F7AE5E", "#A8551A", "#D9731F"
    c, a, t = L
    lx = ""
    for i, l in enumerate(L):
        stripes = ""
        for k, fx in enumerate((.22, .5, .78)):
            x = l.x0 + l.w * fx
            stripes += (f'<path d="M{n(x - 9)} {n(l.y0 - 6)} L{n(x + 9)} {n(l.y0 - 6)} L{n(x)} {n(l.y0 + 40)}Z" fill="{dark}"/>'
                        f'<path d="M{n(x - 9)} {n(l.y1 + 6)} L{n(x + 9)} {n(l.y1 + 6)} L{n(x)} {n(l.y1 - 34)}Z" fill="{dark}"/>')
        after = ""
        if l.ch == "a":  # the cat's face
            bx, ey = l.cx - 12, l.y0 + 36
            for ex in (bx - 24, bx + 24):
                after += (f'<g class="blink" style="transform-origin:{n(ex)}px {n(ey)}px">'
                          f'<ellipse cx="{n(ex)}" cy="{n(ey)}" rx="8" ry="10" fill="#28346A"/>'
                          f'<circle cx="{n(ex + 2.5)}" cy="{n(ey - 3.5)}" r="3" fill="#FFFFFF"/></g>')
            after += (f'<path d="M{n(bx - 7)} {n(ey + 14)} L{n(bx + 7)} {n(ey + 14)} L{n(bx)} {n(ey + 22)}Z" '
                      'fill="#F48FA0" stroke="#C2566B" stroke-width="2" stroke-linejoin="round"/>')
        lx += letter(i, l, fill, hi, line, stripes, after=after)
    # Ears behind the a, whiskers beside its face, a tail behind the t.
    bx, top = a.cx - 12, a.y0
    back = ""
    for k, ex in enumerate((bx - 42, bx + 42)):
        back += (f'<g class="ear" style="transform-origin:{n(ex)}px {n(top + 26)}px;animation-delay:{n(-k * .3)}s">'
                 f'<path d="M{n(ex - 30)} {n(top + 30)} L{n(ex + (-8 if k == 0 else 8))} {n(top - 40)} L{n(ex + 30)} {n(top + 30)}Z" '
                 f'fill="{fill}" stroke="{line}" stroke-width="6" stroke-linejoin="round"/>'
                 f'<path d="M{n(ex - 14)} {n(top + 22)} L{n(ex + (-5 if k == 0 else 5))} {n(top - 16)} L{n(ex + 14)} {n(top + 22)}Z" fill="#F7B6C2"/></g>')
    tx, ty = t.cx + 8, t.y0 + 26
    tail = (f"M{n(tx)} {n(ty)} C{n(tx + 10)} {n(ty - 60)} {n(tx + 58)} {n(ty - 70)} {n(tx + 50)} {n(ty - 118)} "
            f"C{n(tx + 46)} {n(ty - 142)} {n(tx + 16)} {n(ty - 140)} {n(tx + 18)} {n(ty - 116)}")
    back += (f'<g class="swish" style="transform-origin:{n(tx)}px {n(ty)}px">'
             f'<path d="{tail}" fill="none" stroke="{line}" stroke-width="32" stroke-linecap="round"/>'
             f'<path d="{tail}" fill="none" stroke="{fill}" stroke-width="20" stroke-linecap="round"/></g>')
    wy = a.y0 + 56
    mover = ""
    for side in (-1, 1):
        x = (a.x0 + 6) if side < 0 else (a.x1 - 2)
        mover += (f'<g class="whisk" style="transform-origin:{n(x)}px {n(wy)}px;animation-delay:{"0" if side < 0 else "-.35"}s">'
                  + "".join(f'<path d="M{n(x)} {n(wy + dy * .4)} L{n(x + side * 34)} {n(wy + dy)}" stroke="#6E4220" '
                            'stroke-width="3.5" stroke-linecap="round"/>' for dy in (-12, 0, 12))
                  + '</g>')
    css = """
@keyframes ear{0%,70%,100%{transform:rotate(0deg)}78%{transform:rotate(-10deg)}86%{transform:rotate(7deg)}}
@keyframes swish{0%{transform:rotate(-13deg)}100%{transform:rotate(15deg)}}
@keyframes whisk{0%{transform:rotate(-7deg)}100%{transform:rotate(7deg)}}
@keyframes blink{0%,88%,100%{transform:scaleY(1)}94%{transform:scaleY(.1)}}
.ear{animation:ear 2.4s ease-in-out infinite}
.swish{animation:swish .9s ease-in-out infinite alternate}
.whisk{animation:whisk .7s ease-in-out infinite alternate}
.blink{animation:blink 3.4s ease-in-out infinite}"""
    return svg("cat", W, L, css, back=back, lettersXml=lx, mover=mover)


# ---------------------------------------------------------------- moon
def moon():
    L, W = layout("moon")
    fill, hi, line, crater = "#F2DF94", "#FAF0C0", "#B0943C", "#DCC878"
    lx = ""
    for i, l in enumerate(L):
        spots = ""
        for k in range(7):
            x = l.x0 + 14 + (k * 67 + i * 29) % max(1, int(l.w - 20))
            y = l.y0 + 16 + (k * 43 + i * 13) % 132
            r = 6 + (k * 5 + i) % 7
            spots += (f'<circle cx="{n(x)}" cy="{n(y)}" r="{r}" fill="{crater}"/>'
                      f'<circle cx="{n(x - 1.5)}" cy="{n(y - 1.5)}" r="{n(r * .62)}" fill="#E8D688"/>')
        after = ""
        if i == 0:  # a sleepy cap on the m
            x0, y = l.x0 + 6, l.y0 + 10
            tip = (x0 + 150, y - 62)
            after = (
                f'<path d="M{n(x0)} {n(y)} C{n(x0 + 10)} {n(y - 86)} {n(x0 + 96)} {n(y - 112)} {n(tip[0])} {n(tip[1])} '
                f'C{n(x0 + 116)} {n(y - 60)} {n(x0 + 104)} {n(y - 30)} {n(x0 + 104)} {n(y)}Z" '
                'fill="#2B6FD6" stroke="#1B4FA3" stroke-width="5" stroke-linejoin="round"/>'
                + "".join(f'<circle cx="{n(x0 + dx)}" cy="{n(y + dy)}" r="4.5" fill="#F7C531"/>'
                          for dx, dy in [(30, -30), (58, -58), (74, -22), (100, -70)])
                + f'<rect x="{n(x0 - 8)}" y="{n(y - 10)}" width="122" height="22" rx="11" fill="#FFFFFF" stroke="#9AA3B5" stroke-width="4"/>'
                f'<g class="tassel" style="transform-origin:{n(tip[0])}px {n(tip[1])}px">'
                f'<path d="M{n(tip[0])} {n(tip[1])} L{n(tip[0] + 4)} {n(tip[1] + 26)}" stroke="#1B4FA3" stroke-width="5" stroke-linecap="round"/>'
                f'<circle cx="{n(tip[0] + 5)}" cy="{n(tip[1] + 38)}" r="14" fill="#FFFFFF" stroke="#9AA3B5" stroke-width="4"/></g>')
        lx += letter(i, l, fill, hi, line, spots, cls="rock", after=after,
                     style=f"transform-origin:{n(l.cx)}px {n(BASE)}px;animation-delay:{n(-i * .45)}s")
    o1, o2, nn = L[1], L[2], L[3]
    mover = star(o1.cx - 10, 150, 16, 0) + star(o2.cx + 6, 96, 12, 1) + star(o2.cx + 60, 190, 11, 2)
    # Sleepy z's drifting up from the n.
    for k, s in enumerate((14, 18, 23)):
        x, y = nn.cx - 10 + k * 14, 214 - k * 6
        mover += (f'<g class="zzz" style="animation-delay:{n(-k * .8)}s">'
                  f'<path d="M{n(x - s / 2)} {n(y - s / 2)} L{n(x + s / 2)} {n(y - s / 2)} L{n(x - s / 2)} {n(y + s / 2)} L{n(x + s / 2)} {n(y + s / 2)}" '
                  'fill="none" stroke="#7B3FA0" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/></g>')
    css = TWINKLE + """
@keyframes rock{0%{transform:rotate(-2.5deg)}100%{transform:rotate(2.5deg)}}
@keyframes tassel{0%{transform:rotate(-16deg)}100%{transform:rotate(18deg)}}
@keyframes zzz{0%{transform:translate(0,10px) scale(.6);opacity:0}25%{opacity:1}100%{transform:translate(26px,-90px) scale(1.15);opacity:0}}
.rock{animation:rock 1.8s ease-in-out infinite alternate}
.tassel{animation:tassel 1.1s ease-in-out infinite alternate}
.zzz{animation:zzz 2.4s ease-out infinite}"""
    return svg("moon", W, L, css, lettersXml=lx, mover=mover)


# ---------------------------------------------------------------- kite
def kite():
    L, W = layout("kite")
    line = "#28346A"
    quads = ["#E8452C", "#2B6FD6", "#F0A500", "#2E9E6B"]
    lx = ""
    for i, l in enumerate(L):
        x0, x1, y0, y1 = l.x0 - 10, l.x1 + 10, l.y0 - 10, l.y1 + 10
        q = quads[i % 4:] + quads[:i % 4]
        inside = (f'<rect x="{n(l.cx)}" y="{n(y0)}" width="{n(x1 - l.cx)}" height="{n(l.cy - y0)}" fill="{q[1]}"/>'
                  f'<rect x="{n(x0)}" y="{n(l.cy)}" width="{n(l.cx - x0)}" height="{n(y1 - l.cy)}" fill="{q[2]}"/>'
                  f'<rect x="{n(l.cx)}" y="{n(l.cy)}" width="{n(x1 - l.cx)}" height="{n(y1 - l.cy)}" fill="{q[3]}"/>'
                  f'<path d="M{n(l.cx)} {n(y0)} L{n(l.cx)} {n(y1)} M{n(x0)} {n(l.cy)} L{n(x1)} {n(l.cy)}" '
                  'stroke="#FFFFFF" stroke-width="4" opacity=".8"/>' + shine(l))
        g = letter(i, l, q[0], q[0], line, inside, cls="sway",
                   style=f"transform-origin:{n(l.cx)}px {n(l.cy)}px;animation-delay:{n(-i * .3)}s")
        lx += g
    k, e = L[0], L[3]
    # The string from the k, and a tail of bows from the e.
    sx = k.x0 + 26
    back = (f'<g class="flap" style="transform-origin:{n(sx)}px 394px">'
            f'<path d="M{n(sx)} 394 C{n(sx + 22)} 420 {n(sx - 24)} 440 {n(sx - 4)} 474" fill="none" stroke="{line}" '
            'stroke-width="4" stroke-linecap="round"/></g>')
    tx = e.cx + 10
    pts = [(tx + 18, 424), (tx + 44, 452)]
    tail = (f'<g class="flap" style="transform-origin:{n(tx)}px 396px;animation-delay:-.4s">'
            f'<path d="M{n(tx)} 396 Q{n(tx + 2)} 416 {n(pts[0][0])} {pts[0][1]} T{n(pts[1][0])} {pts[1][1]} T{n(tx + 66)} 472" '
            f'fill="none" stroke="{line}" stroke-width="4" stroke-linecap="round"/>')
    for j, (x, y) in enumerate(pts):
        col = ("#E8452C", "#F0A500")[j]
        tail += (f'<path d="M{n(x)} {y} L{n(x - 15)} {y - 10} L{n(x - 15)} {y + 10}Z M{n(x)} {y} L{n(x + 15)} {y - 10} L{n(x + 15)} {y + 10}Z" '
                 f'fill="{col}" stroke="{line}" stroke-width="2.5" stroke-linejoin="round"/>')
    back += tail + "</g>"
    # A cloud drifting over the low e.
    cx, cy = e.cx + 4, 170
    cloud = (f'<g class="drift"><ellipse cx="{n(cx)}" cy="{cy + 10}" rx="54" ry="18" fill="#FFFFFF" stroke="#C9D1DE" stroke-width="4"/>'
             f'<circle cx="{n(cx - 20)}" cy="{cy - 2}" r="20" fill="#FFFFFF" stroke="#C9D1DE" stroke-width="4"/>'
             f'<circle cx="{n(cx + 12)}" cy="{cy - 10}" r="25" fill="#FFFFFF" stroke="#C9D1DE" stroke-width="4"/>'
             f'<ellipse cx="{n(cx)}" cy="{cy + 9}" rx="50" ry="15" fill="#FFFFFF"/></g>')
    css = """
@keyframes sway{0%{transform:rotate(-4deg) translateY(3px)}100%{transform:rotate(4deg) translateY(-5px)}}
@keyframes flap{0%{transform:rotate(-12deg)}100%{transform:rotate(14deg)}}
@keyframes drift{0%{transform:translateX(-14px)}100%{transform:translateX(14px)}}
.sway{animation:sway 1.4s ease-in-out infinite alternate}
.flap{animation:flap .6s ease-in-out infinite alternate}
.drift{animation:drift 3s ease-in-out infinite alternate}"""
    return svg("kite", W, L, css, back=back, lettersXml=lx, mover=cloud)


# ---------------------------------------------------------------- play
def play():
    L, W = layout("play")
    cols = [("#E8452C", "#F26A54", "#A82A18"), ("#2B6FD6", "#5B93E6", "#1B4FA3"),
            ("#F0A500", "#F7C531", "#B26E00"), ("#2E9E6B", "#4DB889", "#1F6B49")]
    lx = ""
    for i, l in enumerate(L):
        f, h, s = cols[i]
        lx += letter(i, l, f, h, s, shine(l), cls="bop",
                     style=f"transform-origin:{n(l.cx)}px {n(BASE)}px;animation-delay:{n(-i * .25)}s")
    p, _, a, y = L
    # Toy blocks stack up on the a and tumble off.
    mover, css = "", ""
    size = 40
    for k, (f, h, s) in enumerate([cols[1], cols[0], cols[3]]):
        x, top = a.cx - 12 - size / 2 + (6, -5, 3)[k], a.y0 - 4 - size * (k + 1)
        land = 10 + k * 18
        side = (-1, 1, -1)[k]
        css += (f"@keyframes blk{k}{{0%{{transform:translate(0,-{n(top + size)}px);opacity:0}}{land - 8}%{{transform:translate(0,-90px);opacity:1}}"
                f"{land}%,78%{{transform:translate(0,0) rotate(0deg);opacity:1}}"
                f"92%,100%{{transform:translate({side * 54}px,{60 + k * 30}px) rotate({side * 70}deg);opacity:0}}}}\n"
                f".blk{k}{{animation:blk{k} 4s ease-in infinite}}\n")
        mover += (f'<g class="blk{k}" style="transform-origin:{n(x + size / 2)}px {n(top + size / 2)}px">'
                  f'<rect x="{n(x)}" y="{n(top)}" width="{size}" height="{size}" rx="7" fill="{f}" stroke="{s}" stroke-width="4"/>'
                  f'<rect x="{n(x + 8)}" y="{n(top + 8)}" width="{size - 16}" height="{size - 16}" rx="4" fill="{h}"/>'
                  f'<circle cx="{n(x + size / 2)}" cy="{n(top + size / 2)}" r="5" fill="#FFFFFF" opacity=".85"/></g>')
    # A yo-yo running up and down its string over the p, spinning.
    x, top, hi_y, drop = p.cx, 14.0, 92.0, 118
    ratio = n((hi_y - top + drop) / (hi_y - top))
    mover += (f'<circle cx="{n(x)}" cy="{n(top)}" r="8" fill="none" stroke="#28346A" stroke-width="4"/>'
              f'<g class="str" style="transform-origin:{n(x)}px {n(top + 8)}px">'
              f'<rect x="{n(x - 1.5)}" y="{n(top + 8)}" width="3" height="{n(hi_y - top - 8)}" fill="#28346A"/></g>'
              f'<g class="yo"><g class="whirl" style="transform-origin:{n(x)}px {n(hi_y)}px">'
              f'<circle cx="{n(x)}" cy="{n(hi_y)}" r="28" fill="#7B3FA0" stroke="#552A70" stroke-width="5"/>'
              f'<circle cx="{n(x)}" cy="{n(hi_y)}" r="15" fill="#F7C531"/>'
              f'<path d="M{n(x)} {n(hi_y - 15)} L{n(x)} {n(hi_y + 15)} M{n(x - 15)} {n(hi_y)} L{n(x + 15)} {n(hi_y)}" stroke="#F0A500" stroke-width="4" stroke-linecap="round"/>'
              f'<circle cx="{n(x - 14)}" cy="{n(hi_y - 16)}" r="4" fill="#FFFFFF" opacity=".8"/></g></g>')
    ratio = n((hi_y - top - 8 + drop) / (hi_y - top - 8))
    css += f"""
@keyframes bop{{0%,100%{{transform:translateY(0) rotate(0deg)}}50%{{transform:translateY(-10px) rotate(-3deg)}}}}
@keyframes yo{{0%{{transform:translateY(0)}}100%{{transform:translateY({drop}px)}}}}
@keyframes str{{0%{{transform:scaleY(1)}}100%{{transform:scaleY({ratio})}}}}
@keyframes whirl{{0%{{transform:rotate(0deg)}}100%{{transform:rotate(360deg)}}}}
.bop{{animation:bop 1s ease-in-out infinite}}
.yo{{animation:yo .9s ease-in-out infinite alternate}}
.str{{animation:str .9s ease-in-out infinite alternate}}
.whirl{{animation:whirl .5s linear infinite}}"""
    return svg("play", W, L, css, lettersXml=lx, mover=mover)


if __name__ == "__main__":
    for name, make in [("red", red), ("big", big), ("run", run), ("jump", jump),
                       ("look", look), ("eat", eat), ("cat", cat), ("moon", moon),
                       ("kite", kite), ("play", play)]:
        if len(sys.argv) > 1 and name not in sys.argv[1:]:
            continue
        text = make()
        open(f"assets/words/{name}/word.svg", "w").write(text)
        print(name, len(text))
