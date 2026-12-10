"""Imports a delivered art batch into assets/.

The batch comes as one HTML page saved from the design tool (for example
"docs/Reader · art test batch.html"): one board per piece of art, each a
packed page holding inline SVG. This unpacks every board and writes clean SVG
files where the app looks for them:

  <word>                  assets/words/<word>/word.svg   (word art; its
                          moving parts stay in <g id="mover">, each tagged
                          with a class the app knows how to move)
  Puff · 3 frames         assets/fx/puff_1.svg … puff_3.svg
  Stars and sparkles      assets/fx/star_1.svg … (the preview strip is left out)
  Bear · parts            assets/characters/bear/parts.svg (pivot markers
                          removed)
  Bear · faces            assets/characters/bear/face_<name>.svg
  Bear · moves            assets/characters/bear/move_<name>.svg

It also takes word art delivered as plain animated SVG files, one per word
named after it (cat.svg), as .zip files or folders: each becomes
assets/words/<word>/word.svg, its CSS animation kept inside it.

Run from the project root, then sync the asset folders:
    python3 tool/import_art_batch.py "docs/Reader · art test batch.html"
    python3 tool/import_art_batch.py "design/new artwork/batch-2.zip" ...
    python3 tool/sync_assets.py
"""
import base64
import gzip
import json
import os
import re
import sys

FACE_NAMES = {
    "Happy": "happy", "Big laugh": "laugh", "Wow": "wow", "Wink": "wink",
    "Blink": "blink", "Oops": "oops", "Sleepy": "sleepy",
    "Talking · a": "talk_a", "Talking · o": "talk_o", "Talking · ee": "talk_ee",
}


def unpack(page):
    """The packed files of a bundled page, and its template."""
    manifest = json.loads(re.search(
        r'<script type="__bundler/manifest">(.*?)</script>', page, re.S).group(1))
    template = json.loads(re.search(
        r'<script type="__bundler/template">(.*?)</script>', page, re.S).group(1))
    files = {}
    for key, entry in manifest.items():
        data = base64.b64decode(entry["data"])
        if entry.get("compressed"):
            data = gzip.decompress(data)
        files[key] = (entry["mime"], data)
    return files, template


def clean(svg):
    """Plain SVG: real attribute names, a namespace, no screen-reader
    labels (the app does its own)."""
    svg = (svg.replace("sc-camel-view-box", "viewBox")
              .replace("sc-camel-pattern-units", "patternUnits")
              .replace("sc-camel-pattern-transform", "patternTransform")
              .replace("sc-camel-gradient-units", "gradientUnits")
              .replace("sc-camel-gradient-transform", "gradientTransform"))
    svg = re.sub(r'\s(role|aria-label)="[^"]*"', "", svg)
    if "xmlns=" not in svg[:400]:
        svg = svg.replace("<svg", '<svg xmlns="http://www.w3.org/2000/svg"', 1)
    return bake_pattern_turns(svg) + "\n"


def _path_box(d):
    """The box around a path's points (absolute commands, as delivered)."""
    tokens = re.findall(r"[MLHVCSQTAZmlhvcsqtaz]|-?\d*\.?\d+(?:e-?\d+)?", d)
    xs, ys, cmd, nums, x, y = [], [], "M", [], 0.0, 0.0

    def flush():
        nonlocal x, y
        if cmd in "MLT":
            for i in range(0, len(nums) - 1, 2):
                x, y = nums[i], nums[i + 1]; xs.append(x); ys.append(y)
        elif cmd in "CSQ":
            for i in range(0, len(nums) - 1, 2):
                xs.append(nums[i]); ys.append(nums[i + 1])
            if len(nums) >= 2:
                x, y = nums[-2], nums[-1]
        elif cmd == "H":
            for v in nums:
                x = v; xs.append(x); ys.append(y)
        elif cmd == "V":
            for v in nums:
                y = v; xs.append(x); ys.append(y)

    for t in tokens:
        if t.isalpha():
            flush(); cmd, nums = t.upper(), []
        else:
            nums.append(float(t))
    flush()
    return (min(xs), min(ys), max(xs), max(ys)) if xs else None


def bake_pattern_turns(svg):
    """The app's SVG reader ignores patternTransform, so tilted stripes come
    out straight. Each shape filled with such a pattern becomes the pattern's
    tiles, tilted, clipped to the shape."""
    import math
    patterns = {}
    for m in re.finditer(r'<pattern\b([^>]*)>(.*?)</pattern>', svg, re.S):
        attrs, body = m.group(1), m.group(2)
        turn = re.search(r'patternTransform="rotate\(([-\d.]+)\)"', attrs)
        if not turn:
            continue
        pid = re.search(r'id="([^"]+)"', attrs).group(1)
        w = float(re.search(r'width="([\d.]+)"', attrs).group(1))
        h = float(re.search(r'height="([\d.]+)"', attrs).group(1))
        patterns[pid] = (float(turn.group(1)), w, h, body)
    if not patterns:
        return svg
    n = 0

    def replace(m):
        nonlocal n
        tag = m.group(0)
        pid = re.search(r'fill="url\(#([^)]+)\)"', tag).group(1)
        if pid not in patterns:
            return tag
        d = re.search(r'\sd="([^"]+)"', tag)
        box = _path_box(d.group(1)) if d else None
        if box is None:
            return tag
        turn, w, h, body = patterns[pid]
        a = math.radians(turn)
        # The shape's corners in the tilted tile space, to know which tiles
        # cover it.
        corners = [(box[0], box[1]), (box[2], box[1]), (box[0], box[3]), (box[2], box[3])]
        us = [x * math.cos(a) + y * math.sin(a) for x, y in corners]
        vs = [-x * math.sin(a) + y * math.cos(a) for x, y in corners]
        tiles = []
        for i in range(math.floor(min(us) / w) - 1, math.ceil(max(us) / w) + 1):
            for j in range(math.floor(min(vs) / h) - 1, math.ceil(max(vs) / h) + 1):
                tiles.append(f'<g transform="translate({i * w} {j * h})">{body}</g>')
        n += 1
        cid = f"baked_{pid}_{n}"
        rest = re.sub(r'\s(fill|d)="[^"]*"', "", tag[len("<path"):].rstrip("/>").rstrip(">"))
        stroke = ""
        if re.search(r'\sstroke="', tag):
            stroke = f'<path d="{d.group(1)}" fill="none"{rest}></path>'
        return (f'<clipPath id="{cid}"><path d="{d.group(1)}"></path></clipPath>'
                f'<g clip-path="url(#{cid})"><g transform="rotate({turn})">'
                f'{"".join(tiles)}</g></g>{stroke}')

    return re.sub(r'<path\b[^>]*fill="url\(#[^)]+\)"[^>]*>(?:</path>)?', replace, svg)


def without_group(svg, group_id):
    """[svg] with the group [group_id] (and everything in it) taken out."""
    start = re.search(r'<g[^>]*\bid="%s"[^>]*>' % re.escape(group_id), svg)
    if not start:
        return svg
    depth, i = 0, start.start()
    for tag in re.finditer(r"<(/?)g\b[^>]*?(/?)>", svg[i:]):
        if tag.group(2):
            continue
        depth += -1 if tag.group(1) else 1
        if depth == 0:
            return svg[:i] + svg[i + tag.end():]
    return svg


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    print(path)


def import_word_files(path, words):
    """Plain SVG word art: a .zip, a folder, or single .svg files."""
    import zipfile
    found = []
    if path.endswith(".zip"):
        with zipfile.ZipFile(path) as z:
            for name in z.namelist():
                if name.endswith(".svg"):
                    found.append((os.path.basename(name), z.read(name).decode("utf-8")))
    elif os.path.isdir(path):
        for root, _, names in os.walk(path):
            for name in names:
                if name.endswith(".svg"):
                    found.append((name, open(os.path.join(root, name), encoding="utf-8").read()))
    elif path.endswith(".svg"):
        found.append((os.path.basename(path), open(path, encoding="utf-8").read()))
    for name, svg in sorted(found):
        word = name[:-4]
        if word not in words:
            print(f"skipped (not a word in the catalog): {name}")
            continue
        write(f"assets/words/{word}/word.svg", clean(svg.strip()))


def main():
    catalog = json.load(open("assets/content/catalog.json"))
    words = {w["id"] for w in catalog["words"]}
    for path in sys.argv[1:]:
        if path.endswith(".html"):
            import_board_page(path, words)
        else:
            import_word_files(path, words)


def import_board_page(path, words):
    page = open(path, encoding="utf-8").read()
    files, template = unpack(page)
    boards = re.findall(r'about:blank#([0-9a-f-]{36})" title="([^"]+)"', template)
    for key, title in boards:
        inner, inner_template = unpack(files[key][1].decode("utf-8"))
        svgs = re.findall(r"<svg\b.*?</svg>", inner_template, re.S)
        if title in words:
            write(f"assets/words/{title}/word.svg", clean(svgs[0]))
        elif title.startswith("Puff"):
            for i, svg in enumerate(svgs, start=1):
                write(f"assets/fx/puff_{i}.svg", clean(svg))
        elif title.startswith("Stars"):
            n = 0
            for svg in svgs:
                if 'width="120"' not in svg[:300]:
                    continue  # the preview strip
                n += 1
                write(f"assets/fx/star_{n}.svg", clean(svg))
        elif title == "Bear · parts":
            write("assets/characters/bear/parts.svg",
                  clean(without_group(svgs[0], "pivots")))
        elif title == "Bear · faces":
            for svg in svgs:
                label = re.search(r'aria-label="Bear face: ([^"]+)"', svg).group(1)
                write(f"assets/characters/bear/face_{FACE_NAMES[label]}.svg",
                      clean(svg))
        elif title == "Bear · moves":
            for svg in svgs:
                move = re.search(r'<svg class="(\w+)"', svg).group(1)
                write(f"assets/characters/bear/move_{move}.svg", clean(svg))
        else:
            print(f"skipped board: {title}")


if __name__ == "__main__":
    main()
