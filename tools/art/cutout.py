#!/usr/bin/env python3
"""Cut a character sheet off its flat grey background and report how clean the edge is.

Usage: build/venv/bin/python tools/art/cutout.py <sheet.png> <out-dir>

Writes <out-dir>/<name>-portrait.png and <name>-head-{calm,happy,worried}.png (RGBA) and prints
the background color it found, how uniform the background was (largest distance of any corner
pixel from it) and the share of semi-transparent pixels among the visible ones.
Needs Pillow, numpy and scipy (installed in build/venv; none is a project dependency).
The images are AI drafts: keep the output under build/, never commit it.
"""
import pathlib
import sys

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

FLOOD = 9.0       # color distance below this, connected to the sheet border, is background (sheet noise is under 6)
SPECK_MAX = 40    # visible islands smaller than this many pixels are dropped
HOLE_MIN = 400    # enclosed background-colored regions at least this many pixels are cut out too
LO, HI = 6.0, 34.0  # edge ramp: below LO fully clear, above HI fully solid, linear between


def cut(img):
    rgb = np.asarray(img.convert("RGB"), dtype=np.float32)
    h, w, _ = rgb.shape
    corners = np.concatenate([rgb[:8, :8].reshape(-1, 3), rgb[:8, -8:].reshape(-1, 3),
                              rgb[-8:, :8].reshape(-1, 3), rgb[-8:, -8:].reshape(-1, 3)])
    bg = np.median(corners, axis=0)
    dist = np.sqrt(((rgb - bg) ** 2).sum(axis=2))
    # Background = pixels close to bg that connect to the sheet border.
    near = dist < FLOOD
    labels, _ = ndimage.label(near)
    edge_labels = set(np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]])))
    # Grey gaps enclosed by the figure (arm on hip, scale chains) are background too; small grey
    # patches inside the paint stay.
    sizes = ndimage.sum(near, labels, range(1, labels.max() + 1))
    keep = [i for i, size in enumerate(sizes, 1) if i in edge_labels or size >= HOLE_MIN]
    conn = np.isin(labels, keep)
    # Soft edge only in a 3 px band around the background; everything else is solid.
    band = np.asarray(Image.fromarray((conn * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7))) > 0
    ramp = np.clip((dist - LO) / (HI - LO), 0, 1)
    alpha = np.where(conn, 0.0, np.where(band, ramp, 1.0))
    # Drop stray specks (a few pixels left by faint marks on the grey).
    lab, k = ndimage.label(alpha > 0.03)
    sizes = ndimage.sum(alpha > 0.03, lab, range(1, k + 1))
    alpha = np.where(np.isin(lab, [i for i, size in enumerate(sizes, 1) if size < SPECK_MAX]), 0.0, alpha)
    # Remove the background color from semi-transparent edge pixels.
    a3 = np.maximum(alpha, 1e-3)[..., None]
    out = np.where((alpha < 1)[..., None], (rgb - (1 - a3) * bg) / a3, rgb)
    out = np.clip(out, 0, 255).astype(np.uint8)
    rgba = np.dstack([out, (alpha * 255).astype(np.uint8)])
    stats = {
        "bg": tuple(int(v) for v in bg),
        "bg_spread": float(np.sqrt(((corners - bg) ** 2).sum(axis=1)).max()),
        "soft_edge_share": float(((alpha > 0) & (alpha < 1)).sum() / max(1, (alpha > 0).sum())),
    }
    return Image.fromarray(rgba, "RGBA"), stats


def cut_prop(img, thresh=70.0, shrink=3, feather=0.8):
    """Cut a flat object (paper, poster) off a plain saturated background far from its own colors.

    Unlike cut(), the edge is hard: background is everything within `thresh` of the corner color that
    connects to the border, then the object is shrunk by `shrink` px and feathered, so no background
    tint is left in the edge pixels. Returns (RGBA image, stats).
    """
    rgb = np.asarray(img.convert("RGB"), dtype=np.float32)
    corners = np.concatenate([rgb[:8, :8].reshape(-1, 3), rgb[:8, -8:].reshape(-1, 3),
                              rgb[-8:, :8].reshape(-1, 3), rgb[-8:, -8:].reshape(-1, 3)])
    bg = np.median(corners, axis=0)
    dist = np.sqrt(((rgb - bg) ** 2).sum(axis=2))
    labels, _ = ndimage.label(dist < thresh)
    edge = set(np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))) - {0}
    fg = ~np.isin(labels, list(edge))
    lab, k = ndimage.label(fg)
    if k > 1:  # keep only the largest object
        sizes = ndimage.sum(fg, lab, range(1, k + 1))
        fg = lab == (1 + int(np.argmax(sizes)))
    fg = ndimage.binary_fill_holes(fg)
    fg = ndimage.binary_erosion(fg, iterations=shrink)
    alpha = Image.fromarray((fg * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(feather))
    rgba = np.dstack([rgb.astype(np.uint8), np.asarray(alpha)])
    return Image.fromarray(rgba, "RGBA"), {"bg": tuple(int(v) for v in bg), "kept_px": int(fg.sum())}


def trim(im, pad=4):
    box = im.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    l, t, r, b = box
    return im.crop((max(0, l - pad), max(0, t - pad), min(im.width, r + pad), min(im.height, b + pad)))


def split_heads(col):
    """Cut the right hand column into its three heads at the empty rows between them."""
    occupied = (np.asarray(col.getchannel("A")) > 8).sum(axis=1) >= 3
    runs, start = [], None
    for y, on in enumerate(list(occupied) + [False]):
        if on and start is None:
            start = y
        elif not on and start is not None:
            runs.append((start, y))
            start = None
    runs = sorted(sorted(runs, key=lambda r: r[0] - r[1])[:3])  # the three tallest, top to bottom
    if len(runs) != 3:
        raise SystemExit(f"expected three heads in the column, found {len(runs)} blocks")
    return [trim(col.crop((0, a, col.width, b))) for a, b in runs]


def main():
    src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    name = src.stem.replace("-r2", "").split("-")[0]
    rgba, stats = cut(Image.open(src))
    w, h = rgba.size
    trim(rgba.crop((0, 0, int(w * 0.64), h))).save(out / f"{name}-portrait.png")
    col = rgba.crop((int(w * 0.64), 0, w, h))
    for head, label in zip(split_heads(col), ["calm", "happy", "worried"]):
        head.save(out / f"{name}-head-{label}.png")
    print(name, stats)


if __name__ == "__main__":
    main()
