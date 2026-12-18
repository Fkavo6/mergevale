#!/usr/bin/env python3
"""Build the one-file board art preview page (ART-02): the new gouache pieces, generators, buildings and
icons next to the art that ships now, at the real cell size and larger.

Reads the cutouts in build/art/board/cut/ (made by tools/art/piece_sheet.py) and the shipping art in
App/Resources/Assets.xcassets/Art. Writes build/art/board/preview.html with every image embedded once, so
the single file can be sent on its own. The new pictures are AI drafts and stay in build/ (never committed).

Page parts: (a) two phone mockups of the real board layout (7 by 9 cells, 6 pt gaps, white at 62 percent cells
over the lumberyard scene, art at 96 percent of the cell, as in CellView and BoardGeometry), new beside now;
(b) every chain as a row of six at 96 pt, new over now; (c) generators and icons; (d) buildings in their
ArtNames.buildingPicture boxes.

Usage: build/venv/bin/python tools/art/board_preview.py
Needs Pillow (installed in build/venv; not a project dependency).
"""
import base64
import html
import io
import pathlib
import random

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
CUT = ROOT / "build" / "art" / "board" / "cut"
ASSETS = ROOT / "App" / "Resources" / "Assets.xcassets" / "Art"
OUT = ROOT / "build" / "art" / "board" / "preview.html"

CHAINS = ["lumber", "stone", "roofing", "bakery", "garden"]
CHAIN_NAMES = {
    "lumber": ["Twig", "Plank", "Board stack", "Beam", "Frame", "Timber wall"],
    "stone": ["Pebble", "Stone", "Brick", "Brick stack", "Arch", "Stone foundation"],
    "roofing": ["Clay", "Tile", "Tile stack", "Gutter", "Roof frame", "Roof"],
    "bakery": ["Wheat", "Flour", "Dough", "Loaf", "Pastry tray", "Bakery oven"],
    "garden": ["Bud", "Flower", "Bouquet", "Planter", "Flower bed", "Park bed"],
}
GENERATORS = {"lumber": "Tool shed", "stone": "Quarry cart", "roofing": "Clay pit", "bakery": "Flour sack",
              "garden": "Flower basket"}
# ArtNames.buildingPicture: drawing width, height, y of the front edge (points)
BUILDINGS = {"cottage": (128, 144, 134), "warehouse": (192, 144, 134), "townhall": (192, 208, 198)}
ICONS = {"coin": "Coin", "energy": "Energy", "basket-bread": "Bread basket"}

SIDE, GAP, COLS, ROWS = 47, 6, 7, 9  # 47 pt cells fit a 393 pt wide phone with 12 pt side padding


def uri(im, max_side, fmt="PNG", quality=80):
    im = im.copy()
    if max(im.size) > max_side:
        s = max_side / max(im.size)
        im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
    buf = io.BytesIO()
    if fmt == "JPEG":
        im.convert("RGB").save(buf, "JPEG", quality=quality)
    else:
        im.save(buf, "PNG", optimize=True)
    return f"data:image/{'jpeg' if fmt == 'JPEG' else 'png'};base64," + base64.b64encode(buf.getvalue()).decode()


IMAGES = {}


def reg(key, data_uri):
    IMAGES[key] = data_uri
    return key


def embed_size(name):
    """One embedded size per picture, big enough for its largest use on the page (a piece at 96 pt at 2x)."""
    return 448 if name.startswith("building") else 224 if name.startswith("piece") else 320


def new(name, size=None):
    size = embed_size(name)
    key = f"n-{name}"
    if key not in IMAGES:
        path = CUT / f"{name}.png"
        if not path.exists():
            return None
        reg(key, uri(Image.open(path), size))
    return key


def now(name, size=None):
    size = embed_size(name)
    key = f"o-{name}"
    if key not in IMAGES:
        files = sorted((ASSETS / f"{name}.imageset").glob("*@3x.png"))
        if not files:
            return None
        reg(key, uri(Image.open(files[0]), size))
    return key


def img(key, cls="", style="", alt=""):
    if key is None:
        return f'<div class="miss {cls}" style="{style}">missing</div>'
    return (f'<div role="img" aria-label="{html.escape(alt)}" class="im {cls}" '
            f'style="background-image:var(--{key});{style}"></div>')


def board_layout():
    """A fixed, plausible mid game board: (piece name or None) for each of the 63 cells, generators in the middle."""
    rnd = random.Random(11)
    cells = []
    for y in range(ROWS):
        for x in range(COLS):
            if rnd.random() < 0.22:
                cells.append(None)
                continue
            chain = rnd.choice(CHAINS)
            tier = rnd.choices([1, 2, 3, 4, 5, 6], weights=[30, 28, 20, 12, 7, 3])[0]
            cells.append(f"piece-{chain}-{tier}")
    spots = [(1, 1), (5, 1), (3, 4), (1, 7), (5, 7)]
    for chain, (x, y) in zip(CHAINS, spots):
        cells[y * COLS + x] = f"generator-{chain}"
    return cells


def phone(which, cells):
    pick = new if which == "new" else now
    scene = "scene-lumberyard"
    parts = [f'<div class="phone"><div class="bg" style="background-image:var(--scene)"></div>']
    parts.append(f'<div class="top"><span class="chip">{img(pick("coin", 96), "ic")} 240</span>'
                 f'<span class="chip">{img(pick("energy", 96), "ic")} 7 / 10</span></div>')
    w = COLS * SIDE + (COLS - 1) * GAP
    parts.append(f'<div class="grid" style="width:{w}px;grid-template-columns:repeat({COLS},{SIDE}px);gap:{GAP}px">')
    for name in cells:
        if name is None:
            parts.append(f'<div class="cell" style="width:{SIDE}px;height:{SIDE}px"></div>')
            continue
        gen = name.startswith("generator")
        parts.append(f'<div class="cell{" gen" if gen else ""}" style="width:{SIDE}px;height:{SIDE}px">'
                     f'{img(pick(name, 192), "art", f"width:{SIDE * 0.96:.1f}px;height:{SIDE * 0.96:.1f}px", name)}</div>')
    parts.append("</div>")
    parts.append(f'<div class="tray">{img(pick("basket-bread", 128), "ic big")}<span>Bread basket</span></div>')
    parts.append("</div>")
    return "".join(parts)


def chain_rows():
    out = []
    for c in CHAINS:
        out.append(f"<h3>{c.capitalize()}</h3>")
        for label, pick in (("New", new), ("Now", now)):
            cells = "".join(
                f'<div class="tc"><div class="tile">{img(pick(f"piece-{c}-{t}", 288), "art", "width:96px;height:96px")}</div>'
                f'<span>{CHAIN_NAMES[c][t - 1]}</span></div>' for t in range(1, 7))
            out.append(f'<div class="rowlab">{label}</div><div class="line">{cells}</div>')
    return "".join(out)


def generator_and_icons():
    out = ['<div class="line">']
    for c in CHAINS:
        out.append(f'<div class="tc"><div class="tile big2">{img(new(f"generator-{c}", 384), "art", "width:150px;height:150px")}</div>'
                   f'<div class="tile big2 dim">{img(now(f"generator-{c}", 384), "art", "width:150px;height:150px")}</div>'
                   f'<span>{GENERATORS[c]}</span></div>')
    for n, label in ICONS.items():
        out.append(f'<div class="tc"><div class="tile big2">{img(new(n, 384), "art", "width:120px;height:120px")}</div>'
                   f'<div class="tile big2 dim">{img(now(n, 384), "art", "width:120px;height:120px")}</div><span>{label}</span></div>')
    out.append("</div>")
    return "".join(out)


def buildings():
    out = ['<div class="line">']
    for kind, (w, h, front) in BUILDINGS.items():
        def draw(pick, key):
            k = pick(key, 512)
            return (f'<div class="bx" style="width:{w}px;height:{h}px">'
                    f'{img(k, "bld", f"width:{w}px;height:{h}px")}'
                    f'<div class="edge" style="top:{front}px"></div></div>')
        out.append(f'<div class="tc"><div class="tile big2">{draw(new, f"building-{kind}")}</div>'
                   f'<div class="tile big2 dim">{draw(now, f"building-{kind}")}</div><span>{kind}</span></div>')
    out.append("</div>")
    return "".join(out)


CSS = """
:root{--page:#1f3326;--text:#eef3ea;--soft:#b8c9b4}
*{box-sizing:border-box}
body{margin:0;background:var(--page);color:var(--text);font:16px/1.5 system-ui,-apple-system}
.page{max-width:1100px;margin:0 auto;padding:36px 24px 80px}
h1{font-size:28px;margin:0 0 6px}h2{font-size:22px;margin:52px 0 2px}h3{font-size:17px;margin:26px 0 4px}
.lede,.note{color:var(--soft);max-width:820px;margin:4px 0 14px}.note{font-size:14px}.note b,.lede b{color:var(--text)}
.row{display:flex;flex-wrap:wrap;gap:28px;align-items:flex-start;margin-top:14px}
.cap{color:var(--soft);font-size:14px;margin:0 0 6px;text-align:center}
.phone{width:393px;height:760px;border-radius:38px;border:8px solid #0d140f;position:relative;overflow:hidden;box-shadow:0 8px 24px #0006;flex:none;background:#223a2a}
.phone>.bg{position:absolute;inset:0;background-size:cover;background-position:50% 50%}
.top{position:absolute;left:12px;right:12px;top:44px;display:flex;gap:10px}
.chip{display:flex;align-items:center;gap:6px;background:#fffaec99;border-radius:14px;padding:3px 10px 3px 6px;color:#3a2414;font:600 15px system-ui}
.ic{width:24px;height:24px;background-size:contain;background-repeat:no-repeat;background-position:center;display:inline-block}
.ic.big{width:44px;height:44px}
.grid{position:absolute;left:12px;top:100px;display:grid}
.cell{background:#ffffff9e;border-radius:12px;display:flex;align-items:center;justify-content:center}
.cell.gen{background:#fff3c8b0}
.tray{position:absolute;left:12px;right:12px;bottom:18px;height:64px;border-radius:16px;background:#fffaec80;display:flex;align-items:center;gap:10px;padding:0 14px;color:#3a2414;font:600 14px system-ui}
.im{background-size:contain;background-repeat:no-repeat;background-position:center}
.art{flex:none}
.line{display:flex;flex-wrap:wrap;gap:10px;align-items:flex-start}
.tc{display:flex;flex-direction:column;align-items:center;gap:4px;font-size:13px;color:var(--soft)}
.tile{background:#ffffff9e;border-radius:12px;padding:6px;display:flex;align-items:center;justify-content:center;background-color:#d9e6c6}
.tile.big2{padding:10px;margin-bottom:4px}.tile.dim{background-color:#d9e6c6}
.rowlab{font-size:12px;color:var(--soft);margin:6px 0 2px;text-transform:uppercase;letter-spacing:.08em}
.bx{position:relative}.bld{background-size:contain;background-position:50% 100%;background-repeat:no-repeat}
.edge{position:absolute;left:0;right:0;height:0;border-top:1px dashed #c33}
.miss{background:#533;color:#fcc;padding:4px;font-size:11px}
"""


def main():
    cells = board_layout()
    parts = {
        "phones": (f'<div class="row"><div><p class="cap">New gouache set</p>{phone("new", cells)}</div>'
                   f'<div><p class="cap">Shipping art now</p>{phone("now", cells)}</div></div>'),
        "chains": chain_rows(),
        "gens": generator_and_icons(),
        "blds": buildings(),
    }
    scene = Image.open(ASSETS / "scene-lumberyard.imageset" / "scene-lumberyard@2x.png")
    reg("scene", uri(scene, 900, "JPEG", 78))
    # Every image is embedded once, as a CSS variable the pictures point at.
    css_vars = ":root{" + "".join(f"--{k}:url({v});" for k, v in IMAGES.items()) + "}"
    page = f"""<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>ART-02: board and town art drafts</title><style>{css_vars}{CSS}</style></head><body><div class="page">
<h1>ART-02: board and town art, gouache drafts</h1>
<p class="lede">The 30 pieces, 5 generators, 3 buildings and 3 icons redrawn in the look of the villagers and scenes. All are AI drafts made on a personal ChatGPT plan, kept in <b>build/art/board</b>, not committed. Say <b>approve</b> or name changes per chain, generator, building or icon (a change adds a redo step). The same 63 cell board is drawn twice, same pieces in the same cells, so the two phones can be compared.</p>
<h2>1. On the board at the real cell size (47 pt cells)</h2>
<p class="note">Cells are white at 62 percent over the lumberyard scene, art at 96 percent of the cell, as in the app. Yellow cells are generators. This page is a web mockup on the Mac, not the phone: judge shape and color, not exact pixels.</p>
{parts["phones"]}
<h2>2. Each chain at 96 pt, new over now</h2>
<p class="note">Check that tiers are told apart by shape and color, and that each chain keeps its own color family (lumber honey, stone grey and brick, roofing terracotta, bakery gold and cream, garden pink and green).</p>
{parts["chains"]}
<h2>3. Generators and icons (new above, now below)</h2>
{parts["gens"]}
<h2>4. Buildings in their picture boxes (new above, now below)</h2>
<p class="note">Each box is the drawing size in <b>ArtNames.buildingPicture</b>; the dashed red line is the front edge. The new pictures are fitted inside the box with the bottom of the picture on the box bottom, so the stone slab sits a little below the line; the real fit is a code step.</p>
{parts["blds"]}
</div></body></html>"""
    OUT.write_text(page)
    print(f"{OUT} ({OUT.stat().st_size / 1e6:.1f} MB, {len(IMAGES)} images)")


if __name__ == "__main__":
    main()
