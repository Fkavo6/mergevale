#!/usr/bin/env python3
"""Build the one-file scene preview page (ART-01c): two scene backgrounds, the poster paper and the
folded second poster, with the round 2 character cutouts over the scenes and page text over the paper.

Reads build/art/scenes/{meadow,townhall-steps}.png, build/art/scenes/{poster-paper,folded-poster}.png
(the paper pieces are cut off their flat teal background with cutout.cut_prop) and the character
cutouts in build/art/characters/cutout/ (made by tools/art/cutout.py). Writes
build/art/scenes/preview.html with every image embedded, so the single file can be sent on its own.
The pictures are AI drafts and stay in build/ (never committed).

Usage: build/venv/bin/python tools/art/scene_preview.py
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
SCENES = ROOT / "build" / "art" / "scenes"
CHARS = ROOT / "build" / "art" / "characters" / "cutout"
OUT = SCENES / "preview.html"

NAMES = {"tansy": "Tansy Platen", "otto": "Otto Brindle", "mavis": "Mavis Trot",
         "ada": "Ada Kett", "len": "Len Vale", "bryn": "Bryn Marlow"}

# The eight printed lines (docs/story/chapter-1-cast-poster.md section 4). Live text in the app.
POSTER_LINES = ["A cottage for the baker", "A roadside cottage for the shop", "The finest bread in three valleys",
                "Room for a gardener", "A park in flower", "A warehouse for town supplies",
                "A town hall at the crossroads", "A bell you can hear from either road"]
TRUE_LINES = 3  # how many to show ticked in the mockup


def uri(im, fmt="PNG", max_h=None, quality=82):
    im = im.copy()
    if max_h and im.height > max_h:
        im = im.resize((round(im.width * max_h / im.height), max_h), Image.LANCZOS)
    buf = io.BytesIO()
    if fmt == "JPEG":
        im.convert("RGB").save(buf, "JPEG", quality=quality)
        mime = "image/jpeg"
    else:
        im.save(buf, "PNG", optimize=True)
        mime = "image/png"
    return f"data:{mime};base64," + base64.b64encode(buf.getvalue()).decode()


IMAGES = {}  # css variable name -> data URI; each picture is embedded once and reused by name


def reg(key, data_uri):
    IMAGES[key] = data_uri
    return key


def pic(key, cls, style="", alt=""):
    """A picture drawn as a CSS background from the one embedded copy."""
    return (f'<div role="img" aria-label="{html.escape(alt)}" class="{cls}" '
            f'style="background-image:var(--{key});{style}"></div>')


def portrait(name):
    key = f"c-{name}"
    if key not in IMAGES:
        reg(key, uri(Image.open(CHARS / f"{name}-portrait.png"), "PNG", 300))
    return key


CSS = """
:root{--page:#1f3326;--text:#eef3ea;--soft:#b8c9b4;--card:#f8efd9;--ink:#3a2414}
*{box-sizing:border-box}
body{margin:0;background:var(--page);color:var(--text);font:16px/1.5 system-ui,-apple-system}
.page{max-width:1180px;margin:0 auto;padding:36px 24px 80px}
h1{font-size:28px;margin:0 0 6px}h2{font-size:22px;margin:52px 0 2px}
.lede,.note{color:var(--soft);max-width:800px;margin:4px 0 14px}
.note{font-size:14px}.note b,.lede b{color:var(--text)}
.row{display:flex;flex-wrap:wrap;gap:28px;align-items:flex-start;margin-top:14px}
.full{flex:1 1 380px;min-width:260px;max-width:520px}
.phone{width:340px;height:700px;border-radius:38px;border:8px solid #0d140f;background:#223a2a;position:relative;overflow:hidden;box-shadow:0 8px 24px #0006;flex:none}
.phone>.bg{position:absolute;inset:0;background-size:cover;background-position:50% 50%}
.who{position:absolute;bottom:150px;height:290px;width:200px;background-size:contain;background-repeat:no-repeat;background-position:center bottom}
.card{position:absolute;left:0;right:0;bottom:0;height:150px;background:var(--card);color:var(--ink);border-top:3px solid #e2a91b;padding:12px 16px}
.card b{display:block;font-size:15px}.card p{margin:4px 0 0;font-size:14px;line-height:1.3}
.caption{position:absolute;left:0;right:0;top:62px;text-align:center;color:#fff;font:italic 15px Georgia,serif;text-shadow:0 1px 4px #000a}
.sheet{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;background:#223a2a}
.paper{position:relative;width:300px;height:430px}
.paper>.pp2{position:absolute;inset:0;background-size:100% 100%}
.paper .txt{position:absolute;left:34px;right:30px;top:46px;color:#3a2a18;font-family:Georgia,'Times New Roman',serif}
.paper h4{margin:0 0 10px;text-align:center;font-size:24px;letter-spacing:.5px}
.paper ol{margin:0;padding:0;list-style:none;font-size:13.5px;line-height:1.7}
.paper li.t{color:#2d5a2f}.paper li:before{content:"\\25CB  ";color:#7a6a50}.paper li.t:before{content:"\\2714  ";color:#2d6a31}
.folded{position:absolute;left:20px;right:20px;top:190px}
.folded .fi{width:100%;aspect-ratio:1432/869;background-size:100% 100%}
.folded .ln{position:absolute;left:0;right:0;top:50%;transform:translateY(-50%);text-align:center;font:17px Georgia,serif;color:#3a2a18;padding:0 36px}
.dim{position:absolute;inset:0;background:#0007}
.strip{display:flex;gap:6px;align-items:flex-end;padding:8px 12px 0;border-radius:10px;overflow:hidden;position:relative;height:210px;margin:8px 0 6px}
.strip .sc{position:absolute;inset:0;background-size:cover}
.strip .pp{position:relative;height:200px;flex:1 1 0;min-width:0;background-size:contain;background-repeat:no-repeat;background-position:center bottom}
.bar{margin:14px 0 4px;color:var(--soft);font-size:14px}
.pair{display:flex;gap:20px;flex-wrap:wrap}.pair>div{flex:1 1 300px}
.pair .tile{border-radius:10px;padding:14px;display:flex;justify-content:center}
.pair .tile .ti{width:100%;max-width:360px;background-size:100% 100%}.ti.paperr{aspect-ratio:968/1377}.ti.foldr{aspect-ratio:1432/869}
.fullpic{width:100%;background-size:100% 100%;border-radius:10px}
"""


def phone_scene(scene_img, people, name, line, speaker_role, caption=None, extra=""):
    """people: list of (character key, left% of the phone) from left to right."""
    parts = [f'<div class="phone">{pic(scene_img, "bg")}']
    for key, left in people:
        parts.append(pic(portrait(key), "who", f"left:{left}%;transform:translateX(-50%)", NAMES[key]))
    if caption:
        parts.append(f'<div class="caption">{html.escape(caption)}</div>')
    parts.append(f'<div class="card"><b>{html.escape(name)}</b><span style="font-size:12px;opacity:.7">{html.escape(speaker_role)}</span>'
                 f'<p>{html.escape(line)}</p></div>{extra}</div>')
    return "".join(parts)


def strip(scene_img, keys, crop_pos):
    s = [f'<div class="strip">{pic(scene_img, "sc", f"background-position:{crop_pos}")}']
    s += [pic(portrait(k), "pp", "", NAMES[k]) for k in keys]
    s.append("</div>")
    return "".join(s)


def main():
    need = ["meadow.png", "townhall-steps.png", "poster-paper.png", "folded-poster.png"]
    for n in need:
        if not (SCENES / n).exists():
            raise SystemExit(f"missing picture: {SCENES / n}")
    meadow = reg("meadow", uri(Image.open(SCENES / "meadow.png"), "JPEG", 1000))
    steps = reg("steps", uri(Image.open(SCENES / "townhall-steps.png"), "JPEG", 1000))
    paper_rgba, _ = cutout.cut_prop(Image.open(SCENES / "poster-paper.png"))
    paper_t = cutout.trim(paper_rgba)
    paper = reg("paper", uri(paper_t, "PNG", 760))
    fold_rgba, _ = cutout.cut_prop(Image.open(SCENES / "folded-poster.png"))
    fold_t = cutout.trim(fold_rgba)
    fold = reg("fold", uri(fold_t, "PNG", 560))

    p = [f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Printwick scene art, drafts</title><style>{CSS}</style></head><body><div class="page">
<h1>Printwick: scene backgrounds, poster paper and the folded second poster (drafts)</h1>
<p class="lede">Four pictures made to sit with the six villagers: the crossroads meadow (most scenes), the Town Hall steps (the bell and the ending), the poster's paper and the folded second poster. All four were made with ChatGPT in the same gouache words as the characters. <b>Please say approve, or name what to change per picture.</b> These are drafts on a personal plan; the shipping set is redrawn later on the studio account. No words are drawn in any picture: every word on this page is page text, as it would be live text in the app.</p>
<p class="note">The phones are mockups at about real size. Where the portraits stand, how the picture is cropped and the dialogue card are guesses until the 5B plan is written. The scenes are taller and narrower than the phone shows, so the app can crop the sides and pan slowly.</p>
"""]

    p.append("<h2>1. The crossroads meadow</h2><p class=\"note\">Used for most scenes, including the very first (Tansy and Mavis at launch), so it has no buildings. The lower third is kept calm because portraits and the text card cover it.</p><div class=\"row\">")
    p.append(f'<div class="full">{pic(meadow, "fullpic", "aspect-ratio:2/3", "Crossroads meadow, full picture")}</div>')
    p.append(phone_scene(meadow, [("tansy", 28), ("mavis", 72)], "Tansy Platen", "I printed the town. You build it.", "Traveling printer, tutorial guide"))
    p.append("</div>")
    p.append("<div class=\"bar\">Worst cases for color: all six over the grass and the road (Len's moss green and Bryn's indigo are the risk)</div>")
    p.append(strip(meadow, ["tansy", "otto", "mavis", "ada", "len", "bryn"], "50% 78%"))

    p.append("<h2>2. The Town Hall steps</h2><p class=\"note\">For the bell and the closing scene. It is drawn from the Town Hall already in the game (a log hall on a stone foundation, tiled roof, a plank tower), with an open bell frame in place of the game's clock tower so there is no clock face to read, and two plain blue banners. The bell hangs in the upper half so it stays visible over the portraits.</p><div class=\"row\">")
    p.append(f'<div class="full">{pic(steps, "fullpic", "aspect-ratio:2/3", "Town Hall steps, full picture")}</div>')
    p.append(phone_scene(steps, [("otto", 30), ("mavis", 70)], "Mavis Trot", "I heard the bell coming up the road. I've brought your first gift.", "Mail rider", caption="The bell rings."))
    p.append("</div>")
    p.append("<div class=\"bar\">Worst cases for color: Otto (slate blue) and Mavis (rust red) on the stone steps and the timber, and Tansy (marigold) on the dirt</div>")
    p.append(strip(steps, ["otto", "mavis", "tansy"], "50% 66%"))

    p.append("<h2>3. The poster's paper</h2><p class=\"note\">One sheet of aged printer's paper with a plain border and a few folds and ink spots; the middle is empty. In the phone, the headline and the eight lines are page text laid over it (the first three ticked as a sample; the name Printwick is the working name). The sheet can stretch with large text sizes because only the border and corners are fixed in the picture.</p><div class=\"row\">")
    p.append(f'<div class="full" style="max-width:360px;background:#223a2a;padding:10px;border-radius:10px">{pic(paper, "fullpic", "aspect-ratio:968/1377;border-radius:0", "Poster paper cut out")}</div>')
    items = "".join(f'<li class="{"t" if i < TRUE_LINES else ""}">{html.escape(t)}</li>' for i, t in enumerate(POSTER_LINES))
    p.append(f'<div class="phone"><div class="sheet"><div class="paper">{pic(paper, "pp2")}<div class="txt"><h4>Printwick</h4><ol>{items}</ol></div></div></div></div>')
    p.append("</div>")
    p.append('<div class="pair"><div><div class="bar">On the dialogue card color</div><div class="tile" style="background:#f8efd9">' + pic(paper, "ti paperr") + '</div></div>'
             '<div><div class="bar">On the board color</div><div class="tile" style="background:#2b4a35">' + pic(paper, "ti paperr") + '</div></div></div>')

    p.append("<h2>4. The folded second poster</h2><p class=\"note\">Mavis hands it to Tansy at the end of chapter 1. Only one line shows, circled in pencil; the rest stays folded. The line in the phone is page text over the empty band (a sample, not an approved line yet). The pencil oval is part of the picture and has no writing in it.</p><div class=\"row\">")
    p.append(f'<div class="full" style="max-width:520px;background:#f8efd9;padding:14px;border-radius:10px">{pic(fold, "fullpic", "aspect-ratio:1432/869;border-radius:0", "Folded second poster cut out")}</div>')
    p.append(phone_scene(steps, [("tansy", 30), ("mavis", 70)], "Tansy Platen", "Oh. I printed a second valley.", "Traveling printer, tutorial guide",
                         extra=f'<div class="dim" style="bottom:150px"></div><div class="folded" style="z-index:3;bottom:auto">{pic(fold, "fi")}<div class="ln">A footbridge where people already cross</div></div>'))
    p.append("</div>")
    p.append('<div class="pair"><div><div class="bar">On the dialogue card color</div><div class="tile" style="background:#f8efd9">' + pic(fold, "ti foldr") + '</div></div>'
             '<div><div class="bar">On the board color</div><div class="tile" style="background:#2b4a35">' + pic(fold, "ti foldr") + '</div></div></div>')

    p.append("</div></body></html>")
    page = "\n".join(p)
    root = ":root{" + "".join(f'--{k}:url("{v}");' for k, v in IMAGES.items()) + "}"
    page = page.replace("</style>", root + "</style>", 1)
    OUT.write_text(page, encoding="utf-8")
    print(f"wrote {OUT} ({OUT.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
