#!/usr/bin/env python3
"""Cut a sheet of several game pictures off its one flat background color, one file per picture.

Usage:
  build/venv/bin/python tools/art/piece_sheet.py <sheet.png> <out-dir> <names> [--cols 3] [--rows 2]
      [--bg RRGGBB] [--fit square|trim] [--size 512] [--report]

<names> is a comma separated list of output names in reading order (left to right, top to bottom), for
example `piece-lumber-1,piece-lumber-2,...`. A name `-` skips that cell.

How it cuts (ART-02): every pixel near the background color is transparent, whether or not it touches the
sheet border (so the open middle of a frame or an arch stays open). The edge is a soft ramp with the
background color taken back out of the half transparent pixels (no halo). Then each visible blob is given to
the grid cell that holds its center, so a piece made of several blobs (pebbles, flour dust, a gutter drip)
stays together and a piece that crosses a cell line is not cut. Specks are dropped.

--fit square  (default) puts the picture on a transparent square, scaled to fill it with an equal margin.
--fit trim    keeps the picture's own proportions (buildings) with the same margin.

--report prints, per picture, the share of half transparent edge pixels that still lean toward the
background hue (a halo check) and whether anything touches a neighbor cell.
Needs Pillow, numpy and scipy (installed in build/venv; none is a project dependency).
The images are AI drafts: keep the output under build/, never commit it.
"""
import argparse
import pathlib

import numpy as np
from PIL import Image
from scipy import ndimage

LO = 20.0             # color distance from the background below which a pixel is background
BAND = 3              # width in px of the soft edge around the background
SPECK_MAX = 60        # blobs smaller than this many pixels are dropped
MARGIN = 0.06         # empty margin on each side, as a share of the output size


def parse_hex(value):
    return np.array([int(value[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32)


def sheet_masks(rgb, bg):
    """Three masks: `near` (the background), `band` (a thin edge band around it) and `interior` (everything else)."""
    dist = np.sqrt(((rgb - bg) ** 2).sum(axis=2))
    near = dist < LO
    band = ndimage.binary_dilation(near, iterations=BAND) & ~near
    return near, band, ~near & ~band


def unmix(rgb, bg, near, band, interior):
    """Returns (clean color, alpha). The edge band holds a mix of the picture and the background.

    The picture's own color there is taken from the nearest pixel deeper inside, which cannot carry any
    background (a first try that subtracted the background from the mix left a blue rim). The mix ratio is then
    read off the line between the background and that color, so grey, slate and brick edges all get the right
    softness: a ramp tied to the distance from the background alone made slate blue stone see through.
    """
    _, (iy, ix) = ndimage.distance_transform_edt(~interior, return_indices=True)
    body = np.where(interior[..., None], rgb, rgb[iy, ix])
    axis = body - bg
    t = ((rgb - bg) * axis).sum(axis=2) / np.maximum((axis ** 2).sum(axis=2), 1.0)
    alpha = np.where(near, 0.0, np.where(band, np.clip((t - 0.06) / 0.5, 0, 1), 1.0))
    return body, alpha


def cut_sheet(img, bg=None, cols=3, rows=2):
    """Returns (list of (RGBA image, info) in reading order, background color)."""
    rgb = np.asarray(img.convert("RGB"), dtype=np.float32)
    h, w, _ = rgb.shape
    if bg is None:
        corners = np.concatenate([rgb[:8, :8].reshape(-1, 3), rgb[:8, -8:].reshape(-1, 3),
                                  rgb[-8:, :8].reshape(-1, 3), rgb[-8:, -8:].reshape(-1, 3)])
        bg = np.median(corners, axis=0)
    near, band, interior = sheet_masks(rgb, bg)
    clean, alpha = unmix(rgb, bg, near, band, interior)
    solid = alpha > 0.03
    # Join a blob with its close neighbors only for assigning cells; the picture keeps its own alpha.
    joined = ndimage.binary_dilation(solid, iterations=6)
    lab, k = ndimage.label(joined)
    cell_of = {}
    for i in range(1, k + 1):
        ys, xs = np.nonzero(lab == i)
        if (solid & (lab == i)).sum() < SPECK_MAX:
            continue
        col = min(cols - 1, int(xs.mean() / (w / cols)))
        row = min(rows - 1, int(ys.mean() / (h / rows)))
        cell_of[i] = row * cols + col
    clean = clean.astype(np.uint8)
    results = []
    for cell in range(cols * rows):
        mask = np.isin(lab, [i for i, c in cell_of.items() if c == cell]) & solid
        info = {"cell": cell, "pixels": int(mask.sum())}
        if not mask.any():
            results.append((None, info))
            continue
        a = np.where(mask, alpha, 0.0)
        ys, xs = np.nonzero(a > 0.03)
        box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
        info["box"] = tuple(int(v) for v in box)
        info["cell_box"] = (int((cell % cols) * w / cols), int((cell // cols) * h / rows),
                            int((cell % cols + 1) * w / cols), int((cell // cols + 1) * h / rows))
        cb = info["cell_box"]
        info["crosses_cell"] = bool(box[0] < cb[0] - 2 or box[1] < cb[1] - 2 or box[2] > cb[2] + 2 or box[3] > cb[3] + 2)
        rgba = np.dstack([clean, (a * 255).astype(np.uint8)])
        results.append((Image.fromarray(rgba, "RGBA").crop(box), info))
    return results, bg


def place(piece, size, fit):
    """Scale the cut picture to fill the output with an equal margin."""
    margin = int(size * MARGIN)
    inner = size - 2 * margin
    s = min(inner / piece.width, inner / piece.height)
    pw, ph = max(1, round(piece.width * s)), max(1, round(piece.height * s))
    scaled = piece.resize((pw, ph), Image.LANCZOS)
    if fit == "square":
        out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        out.alpha_composite(scaled, ((size - pw) // 2, (size - ph) // 2))
    else:
        out = Image.new("RGBA", (pw + 2 * margin, ph + 2 * margin), (0, 0, 0, 0))
        out.alpha_composite(scaled, (margin, margin))
    return out


def halo_share(rgba, bg):
    """Share of the half transparent edge pixels whose color is still closer to the background than to the body."""
    arr = np.asarray(rgba, dtype=np.float32)
    a = arr[..., 3] / 255.0
    edge = (a > 0.05) & (a < 0.95)
    if not edge.any():
        return 0.0
    body = arr[a >= 0.95][:, :3].mean(axis=0)
    d_bg = np.sqrt(((arr[..., :3] - bg) ** 2).sum(axis=2))
    d_body = np.sqrt(((arr[..., :3] - body) ** 2).sum(axis=2))
    return float(((d_bg < d_body * 0.5) & edge).sum() / edge.sum())


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("sheet")
    ap.add_argument("out")
    ap.add_argument("names")
    ap.add_argument("--cols", type=int, default=3)
    ap.add_argument("--rows", type=int, default=2)
    ap.add_argument("--bg", help="background color as RRGGBB (default: median of the four corners)")
    ap.add_argument("--fit", choices=["square", "trim"], default="square")
    ap.add_argument("--size", type=int, default=512)
    ap.add_argument("--report", action="store_true")
    args = ap.parse_args()
    names = args.names.split(",")
    if len(names) != args.cols * args.rows:
        raise SystemExit(f"{len(names)} names for {args.cols * args.rows} cells")
    out = pathlib.Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    results, bg = cut_sheet(Image.open(args.sheet), parse_hex(args.bg) if args.bg else None, args.cols, args.rows)
    print("background", tuple(int(v) for v in bg))
    for name, (piece, info) in zip(names, results):
        if name == "-":
            continue
        if piece is None:
            print(f"{name}: NOTHING FOUND in cell {info['cell']}")
            continue
        placed = place(piece, args.size, args.fit)
        placed.save(out / f"{name}.png")
        line = f"{name}: {piece.width}x{piece.height} px blob"
        if info["crosses_cell"]:
            line += "  CROSSES ITS CELL"
        if args.report:
            line += f"  halo {halo_share(placed, bg) * 100:.1f}%"
        print(line)


if __name__ == "__main__":
    main()
