#!/usr/bin/env python3
"""Build the one-file character preview page (round 2: finished sheets, cutouts, phone mockups).

Reads build/art/characters/<name>-r2.png (the ChatGPT sheets on a flat grey background), cuts each
one out with tools/art/cutout.py, and writes build/art/characters/preview-r2.html with every image
embedded, so the single file can be sent on its own. The drafts are AI output and stay in build/
(never committed).

Usage: build/venv/bin/python tools/art/character_preview.py
Needs Pillow, numpy and scipy (installed in build/venv; none is a project dependency).
"""
import base64
import html
import io
import pathlib
import sys

from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import cutout  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "build" / "art" / "characters"
OUT = SRC / "preview-r2.html"

# name, full name, role, main color word, approved line (chapter-1-cast-poster.md sections 3 and 5)
CAST = [
    ("tansy", "Tansy Platen", "Traveling printer, tutorial guide", "Marigold yellow", "I printed the town. You build it."),
    ("otto", "Otto Brindle", "Retired stonemason, later the second builder", "Slate blue", "I've allowed a whole line for the bell."),
    ("mavis", "Mavis Trot", "Mail rider", "Rust red", "I brought replies. Two are from people who beat me here."),
    ("ada", "Ada Kett", "Baker", "Raspberry red", "A door and a place for the flour. That'll do."),
    ("len", "Len Vale", "Carter and shopkeeper", "Moss green", "A cottage on the road earns coins. Off the road, folks walk right by."),
    ("bryn", "Bryn Marlow", "Gardener", "Indigo", "I brought my own basket."),
]
# What changed from round 1 and what is still off, from looking at each finished sheet (2026-12-18).
NOTES = {
    "tansy": ("Fixed: the hair coil now overhangs her forehead and leans forward, with curls on the brow. Marigold jacket with ink smudged cuffs, proof held upright.",
              "Added by my prompt, not in the cast file: a pale blouse under the jacket. No freckles this time."),
    "otto": ("Kept as is (he already matched): square white crew cut, slate coat buttoned to the neck, ledger. Eyes now look at you in every head.",
             "Still off: no pencil is visible with the ledger."),
    "mavis": ("Fixed: one neat silver streaked braid swept over her shoulder, not loose. Red cape with high collar, mailbag with a pale flap.",
              "Still off: the straps and buckles make her the busiest of the six; the hair reads brown with a silver streak more than all silver."),
    "ada": ("Fixed: hair is now black (it was brown), in a low sweep. Raspberry dress, pale apron as one block, bread board on the hip.",
            "Matches the cast file. She is drawn fuller than in the Gemini draft, and her sleeves make her the widest figure."),
    "len": ("Fixed: no beard. Moss green waistcoat, tall and narrow, scale held up with both pans showing.",
            "Still off: his hair is more windswept than the cast file's receding sweep."),
    "bryn": ("Fixed: the smock is now clearly blue (it had drifted to violet) and the basket is held up at her shoulder with leaves breaking its outline.",
             "Still off: the blue is bright and the lavender in the basket is purple; she has freckles the cast file does not give her. On the dialogue card she shows smaller than the others because the raised basket makes the figure wide."),
}


def png_uri(im, max_h):
    im = im.copy()
    if im.height > max_h:
        im = im.resize((round(im.width * max_h / im.height), max_h), Image.LANCZOS)
    buf = io.BytesIO()
    im.save(buf, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode()


def jpeg_uri(path, width=900):
    im = Image.open(path).convert("RGB")
    im = im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)
    buf = io.BytesIO()
    im.save(buf, "JPEG", quality=80)
    return "data:image/jpeg;base64," + base64.b64encode(buf.getvalue()).decode()


def split(sheet_path):
    rgba, stats = cutout.cut(Image.open(sheet_path))
    w, h = rgba.size
    portrait = cutout.trim(rgba.crop((0, 0, int(w * 0.64), h)))
    col = rgba.crop((int(w * 0.64), 0, w, h))
    heads = cutout.split_heads(col)
    return portrait, heads, stats


CSS = """
:root{--page:#1f3326;--text:#eef3ea;--soft:#b8c9b4;--card:#f8efd9;--ink:#3a2414}
*{box-sizing:border-box}
body{margin:0;background:var(--page);color:var(--text);font:16px/1.5 system-ui,-apple-system}
.page{max-width:1180px;margin:0 auto;padding:36px 24px 80px}
h1{font-size:28px;margin:0 0 6px}h2{font-size:22px;margin:52px 0 2px}h3{font-size:16px;margin:0 0 6px}
.lede,.note{color:var(--soft);max-width:780px;margin:4px 0 14px}
.note{font-size:14px}.note b{color:var(--text)}
.row{display:flex;flex-wrap:wrap;gap:28px;align-items:flex-start;margin-top:14px}
.sheetwrap{flex:1 1 560px;min-width:300px}
.sheet{width:100%;border-radius:10px;display:block}
.phone{width:340px;height:580px;border-radius:38px;border:8px solid #0d140f;background:#223a2a;position:relative;overflow:hidden;box-shadow:0 8px 24px #0006;flex:none}
.board{position:absolute;inset:0 0 215px 0;background:repeating-linear-gradient(45deg,#2b4a35 0 22px,#2f5039 22px 44px);color:#7fa088;font-size:12px;text-align:center;padding-top:90px}
.dlg{position:absolute;left:0;right:0;bottom:0;height:215px;background:var(--card);color:var(--ink);border-top:3px solid #e2a91b}
.por{position:absolute;left:0;bottom:0;width:190px;height:204px}
.por img{position:absolute;bottom:0;left:0;width:190px;max-height:204px;object-fit:contain;object-position:left bottom}
.txt{position:absolute;left:192px;right:12px;top:14px}
.txt b{display:block;font-size:15px}.txt span{display:block;font-size:12px;opacity:.7;margin-bottom:6px}
.txt p{margin:0;font-size:14px;line-height:1.3}
.strip{display:flex;gap:14px;flex-wrap:wrap;margin:8px 0 18px}
.strip div{width:96px;height:96px;border-radius:8px;display:flex;align-items:flex-end;justify-content:center;overflow:hidden}
.strip img{height:90px;width:auto;max-width:96px;object-fit:contain}
.heads{display:flex;gap:10px;margin-top:12px}.heads img{height:96px;width:auto}
.bar{margin:14px 0 4px;color:var(--soft);font-size:14px}
"""


def main():
    data = {}
    for n, *_ in CAST:
        p = SRC / f"{n}-r2.png"
        if not p.exists():
            raise SystemExit(f"missing sheet: {p}")
        data[n] = split(p)
    parts = [f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Printwick character art, round 2</title><style>{CSS}</style></head><body><div class="page">
<h1>Printwick: the six villagers, finished drafts (round 2)</h1>
<p class="lede">All six are redone with ChatGPT (recorded as the pick under your standing rule; say if you want round 1's Gemini version for anyone) and the fixes from the round 1 notes. Every sheet now has one flat grey background and is cut out clean, so the portrait sits straight on the dialogue card. Please say <b>approve</b> or name what to change, villager by villager. These are drafts on a personal plan; the shipping set is redrawn later on the studio account. No words are drawn in any picture; the lines in the phones are page text.</p>
<p class="note">Phones are mockups at about real size: the board is a placeholder and the dialogue card is paper colored. The portrait shown is the cutout, 190 by 204 points, as it would sit in the card.</p>
"""]
    parts.append("<h2>All six together at thumbnail size</h2><p class=\"note\">Hair and shoulders should tell people apart at this size. Same cutouts on the paper card and on the dark board.</p>")
    for label, bgc in (("On the paper card", "#f8efd9"), ("On the board", "#2b4a35")):
        parts.append(f'<div class="bar">{label}</div><div class="strip">')
        for n, full, *_ in CAST:
            parts.append(f'<div style="background:{bgc}"><img src="{png_uri(data[n][1][0], 180)}" alt="{html.escape(full)}"></div>')
        parts.append("</div>")
    for n, full, role, color, line in CAST:
        portrait, heads, stats = data[n]
        fixed, off = NOTES[n]
        parts.append(f"<h2>{html.escape(full)}</h2><p class=\"note\">{html.escape(role)}. {html.escape(color)}.</p><div class=\"row\">")
        parts.append(f'<div class="sheetwrap"><img class="sheet" src="{jpeg_uri(SRC / (n + "-r2.png"))}" alt="{html.escape(full)} finished sheet">')
        parts.append(f'<p class="note">{html.escape(fixed)}</p><p class="note">{html.escape(off)}</p></div>')
        parts.append(f'<div><div class="phone"><div class="board">board goes here</div>'
                     f'<div class="dlg"><div class="por"><img src="{png_uri(portrait, 420)}" alt=""></div>'
                     f'<div class="txt"><b>{html.escape(full)}</b><span>{html.escape(role)}</span><p>{html.escape(line)}</p></div></div></div>')
        parts.append('<div class="heads">' + "".join(
            f'<img src="{png_uri(h, 200)}" alt="{html.escape(full)} head {i}">' for i, h in enumerate(heads, 1)) + "</div></div>")
        parts.append("</div>")
    parts.append("</div></body></html>")
    OUT.write_text("\n".join(parts), encoding="utf-8")
    print(f"wrote {OUT} ({OUT.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
