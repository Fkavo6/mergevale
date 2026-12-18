#!/usr/bin/env python3
"""Build the one-file character preview page (phone mockups, thumbnail strip).

Reads the drafts in build/art/characters/<name>-<gemini|openai>-1.(jpg|png) and writes
build/art/characters/preview.html with the images embedded, so the single file can be sent
on its own. Drafts are AI output and stay in build/ (never committed).

Usage: python3 tools/art/character_preview.py
"""
import base64
import html
import pathlib
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "build" / "art" / "characters"
OUT = SRC / "preview.html"

# name, role, jacket color word, approved line (chapter-1-cast-poster.md section 3 and 5)
CAST = [
    ("tansy", "Tansy Platen", "Traveling printer, tutorial guide", "Marigold yellow", "I printed the town. You build it."),
    ("otto", "Otto Brindle", "Retired stonemason, later the second builder", "Slate blue", "I've allowed a whole line for the bell."),
    ("mavis", "Mavis Trot", "Mail rider", "Rust red", "I brought replies. Two are from people who beat me here."),
    ("ada", "Ada Kett", "Baker", "Raspberry red", "A door and a place for the flour. That'll do."),
    ("len", "Len Vale", "Carter and shopkeeper", "Moss green", "A cottage on the road earns coins. Off the road, folks walk right by."),
    ("bryn", "Bryn Marlow", "Gardener", "Indigo", "I brought my own basket."),
]
CARD = {"gemini": "#f9f0df", "openai": "#f8e5c8"}
ENGINES = [("gemini", "A", "Gemini draft"), ("openai", "B", "ChatGPT draft")]
# Head centre as a fraction of sheet width, found by looking at each draft.
HEAD_X = {
    ("gemini", "tansy"): 0.345, ("gemini", "otto"): 0.35, ("gemini", "mavis"): 0.35,
    ("gemini", "ada"): 0.33, ("gemini", "len"): 0.32, ("gemini", "bryn"): 0.32,
    ("openai", "tansy"): 0.31, ("openai", "otto"): 0.34, ("openai", "mavis"): 0.34,
    ("openai", "ada"): 0.34, ("openai", "len"): 0.325, ("openai", "bryn"): 0.29,
}
# What was seen in each draft against the cast file (looked at on 2026-12-18).
NOTES = {
    ("gemini", "tansy"): "Yellow jacket, smudged cuffs, rolled proof held up. Hair is an upright bun, not a coil leaning forward. Soft, tidy, a little plain.",
    ("openai", "tansy"): "Tall hair mass leaning forward, ink blots on jacket and cuffs, proof roll. Closest to the cast file. Shoulders are exaggerated and freckles were not asked for.",
    ("gemini", "otto"): "Square white crew cut, blue coat buttoned to the neck, pencil and ledger. Reads as a notebook. Friendly, a little generic.",
    ("openai", "otto"): "Stand collar coat, ledger with pencil, strong face. Heavier brush look. Gaze drifts off to the side in the heads.",
    ("gemini", "mavis"): "Red cape with high collar, silver streaked braid, pale flap mailbag. Clean and clear. Hair reads dark grey more than silver.",
    ("openai", "mavis"): "Cape, braid, mailbag with pale flap, buckles and straps. Most character, busiest shapes. Hair is loose and wild, not swept sideways.",
    ("gemini", "ada"): "Raspberry dress, one block of pale apron, oval bread board on the hip, low sweep of black hair. Matches the cast file closely.",
    ("openai", "ada"): "Same pieces, fuller and warmer figure with hand on hip. Round face. Matches the cast file; hair is dark brown, not black.",
    ("gemini", "len"): "Green waistcoat, scale with both pans showing, thinning brown hair, tall. Clean shaven. Closest to the cast file for Len.",
    ("openai", "len"): "Green waistcoat, scale with both pans, rumpled hair. Has a beard the cast file does not give him.",
    ("gemini", "bryn"): "Indigo pinafore, cropped curls, wicker basket with leaves. Basket is held at the waist, not high, and the smock is a pinafore over short sleeves.",
    ("openai", "bryn"): "Cropped curls, basket held higher with flowers breaking the outline. The indigo has drifted to violet purple.",
}


def find(name, engine):
    for ext in ("jpg", "png"):
        p = SRC / f"{name}-{engine}-1.{ext}"
        if p.exists():
            return p
    raise SystemExit(f"missing draft: {name}-{engine}")


def data_uri(path):
    """Downscale to 900 px wide JPEG with sips so the single file stays small."""
    with tempfile.TemporaryDirectory() as tmp:
        out = pathlib.Path(tmp) / "x.jpg"
        subprocess.run(
            ["sips", "-Z", "900", "-s", "format", "jpeg", "-s", "formatOptions", "78", str(path), "--out", str(out)],
            check=True, capture_output=True,
        )
        return "data:image/jpeg;base64," + base64.b64encode(out.read_bytes()).decode()


def head_style(uri, cx, size):
    """Square head and shoulders crop at `size` px using a CSS background."""
    img_w = size / 0.30          # the visible square covers about 30 percent of the sheet width
    c_w = size
    left = cx * img_w - c_w / 2
    px = max(0.0, min(100.0, left / (img_w - c_w) * 100))
    return (f"width:{size}px;height:{size}px;background-image:url({uri});"
            f"background-size:{img_w:.0f}px auto;background-position:{px:.1f}% 0;")


def main():
    uris = {(e, n): data_uri(find(n, e)) for e, _, _ in ENGINES for n, *_ in CAST}
    parts = []
    parts.append("""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Printwick character drafts, round 1</title>
<style>
:root{--page:#1f3326;--text:#eef3ea;--soft:#b8c9b4;--card:#f8efd9;--ink:#3a2414}
*{box-sizing:border-box}
body{margin:0;background:var(--page);color:var(--text);font:16px/1.5 system-ui,-apple-system}
.page{max-width:1180px;margin:0 auto;padding:36px 24px 80px}
h1{font-size:28px;margin:0 0 6px}h2{font-size:22px;margin:52px 0 2px}h3{font-size:16px;margin:0 0 6px}
.lede,.note{color:var(--soft);max-width:780px;margin:4px 0 14px}
.note{font-size:14px}
.row{display:flex;flex-wrap:wrap;gap:28px;align-items:flex-start;margin-top:14px}
.opt{flex:1 1 520px;min-width:300px}
.sheet{width:100%;border-radius:10px;display:block;background:#f4ead2}
.pick{display:inline-block;background:#e2a91b;color:#1f1a0a;font-weight:700;border-radius:6px;padding:1px 9px;margin-right:6px}
.phones{display:flex;gap:18px;flex-wrap:wrap;margin-top:12px}
.phone{width:340px;height:580px;border-radius:38px;border:8px solid #0d140f;background:#223a2a;position:relative;overflow:hidden;box-shadow:0 8px 24px #0006}
.board{position:absolute;inset:0 0 215px 0;background:repeating-linear-gradient(45deg,#2b4a35 0 22px,#2f5039 22px 44px);color:#7fa088;font-size:12px;text-align:center;padding-top:90px}
.dlg{position:absolute;left:0;right:0;bottom:0;height:215px;background:var(--card);color:var(--ink);border-top:3px solid #e2a91b}
.por{position:absolute;left:0;bottom:0;width:190px;height:204px;overflow:hidden}
.por img{position:absolute;bottom:0;left:0;width:306px;mix-blend-mode:multiply}
.txt{position:absolute;left:192px;right:12px;top:14px}
.txt b{display:block;font-size:15px}.txt span{display:block;font-size:12px;opacity:.7;margin-bottom:6px}
.txt p{margin:0;font-size:14px;line-height:1.3}
.thumbs{display:flex;gap:14px;flex-wrap:wrap}
.th{text-align:center;font-size:12px;color:var(--soft)}
.th div{border-radius:8px;background-color:#f4ead2;background-repeat:no-repeat}
.bar{margin:12px 0 4px;color:var(--soft);font-size:14px}
</style></head><body><div class="page">
<h1>Printwick: the six villagers, draft round 1</h1>
<p class="lede">Each villager has two drafts: <b>A</b> from Gemini (quick, softer, cleaner) and <b>B</b> from ChatGPT (more brush texture, more character). Pick one per villager, or say "A for all" or "B for all". These are drafts on a personal plan, so the shipping set will be redrawn later on the studio account. No words are drawn in any picture; the lines in the phones are page text.</p>
<p class="note">Phones are mockups at about real size: the board is a placeholder, the dialogue card is paper colored, and the portrait is cropped from the draft.</p>
""")
    # Thumbnail strips
    parts.append("<h2>All six together at thumbnail size</h2><p class=\"note\">Hair and shoulders should tell people apart at this size. Each strip is one set of drafts.</p>")
    for e, letter, label in ENGINES:
        parts.append(f'<div class="bar"><span class="pick">{letter}</span>{label}</div><div class="thumbs">')
        for n, full, role, color, line in CAST:
            parts.append(f'<div class="th"><div style="{head_style(uris[(e, n)], HEAD_X[(e, n)], 84)}"></div>{full.split()[0]}</div>')
        parts.append("</div>")
    # Per villager
    for n, full, role, color, line in CAST:
        parts.append(f"<h2>{html.escape(full)}</h2><p class=\"note\">{html.escape(role)}. {html.escape(color)}.</p><div class=\"row\">")
        for e, letter, label in ENGINES:
            uri = uris[(e, n)]
            parts.append(f'<div class="opt"><h3><span class="pick">{letter}</span>{label}</h3>')
            parts.append(f'<img class="sheet" src="{uri}" alt="{full} sheet, {label}">')
            parts.append(f'<p class="note">{html.escape(NOTES[(e, n)])}</p>')
            parts.append(f'<div class="phones"><div class="phone"><div class="board">board goes here</div>'
                         f'<div class="dlg" style="--card:{CARD[e]}"><div class="por"><img src="{uri}" alt=""></div>'
                         f'<div class="txt"><b>{html.escape(full)}</b><span>{html.escape(role)}</span><p>{html.escape(line)}</p></div></div></div></div></div>')
        parts.append("</div>")
    parts.append("</div></body></html>")
    OUT.write_text("\n".join(parts), encoding="utf-8")
    print(f"wrote {OUT} ({OUT.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
