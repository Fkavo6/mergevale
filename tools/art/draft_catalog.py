#!/usr/bin/env python3
"""Collect the story art drafts into an asset catalog the app build picks up (phase 5B plan, D13).

Reads the character cutouts in build/art/characters/cutout/ (made by tools/art/cutout.py), the two scene backgrounds in
build/art/scenes/ and the two paper pieces in build/art/scenes/cutout/. Writes build/art/DraftArt.xcassets, which
project.yml lists as an optional source: a Mac that has the drafts builds the app with them, and a fresh clone or the CI
builds it without them (the app then draws its own simple stand-ins). Everything here is an AI draft and stays in build/
(never committed). Approved shipping art goes into App/Resources instead, under the same names.

Usage: build/venv/bin/python tools/art/draft_catalog.py
Needs Pillow (installed in build/venv; not a project dependency).
"""
import json
import pathlib
import shutil
import sys

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
ART = ROOT / "build" / "art"
OUT = ART / "DraftArt.xcassets"
VILLAGERS = ["mavis", "tansy", "otto", "ada", "len", "bryn"]
FACES = ["calm", "happy", "worried"]
INFO = {"author": "xcode", "version": 1}


def pictures():
    """Catalog name, source file and the tallest height in pixels worth keeping."""
    cut = ART / "characters" / "cutout"
    for who in VILLAGERS:
        yield f"villager-{who}", cut / f"{who}-portrait.png", 1020
        for face in FACES:
            yield f"villager-{who}-{face}", cut / f"{who}-head-{face}.png", 360
    yield "scene-crossroads", ART / "scenes" / "meadow.png", 1536
    yield "scene-townhall-steps", ART / "scenes" / "townhall-steps.png", 1536
    yield "poster-paper", ART / "scenes" / "cutout" / "poster-paper.png", 1377
    yield "poster-folded", ART / "scenes" / "cutout" / "folded-poster.png", 869


def write_set(name, source, max_height):
    folder = OUT / f"{name}.imageset"
    folder.mkdir(parents=True)
    with Image.open(source) as im:
        if im.height > max_height:
            im = im.resize((round(im.width * max_height / im.height), max_height), Image.LANCZOS)
        if name.startswith("scene-"):
            file = f"{name}.jpg"
            im.convert("RGB").save(folder / file, quality=88)
        else:
            file = f"{name}.png"
            im.save(folder / file, optimize=True)
    # One file for every screen scale: the views size the pictures themselves.
    contents = {"images": [{"filename": file, "idiom": "universal"}], "info": INFO}
    (folder / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n")


def main():
    wanted = list(pictures())
    missing = [str(source.relative_to(ROOT)) for _, source, _ in wanted if not source.exists()]
    if missing:
        sys.exit("Missing drafts, nothing written:\n" + "\n".join(missing))
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir(parents=True)
    (OUT / "Contents.json").write_text(json.dumps({"info": INFO}, indent=2) + "\n")
    for name, source, max_height in wanted:
        write_set(name, source, max_height)
    size = sum(f.stat().st_size for f in OUT.rglob("*") if f.is_file())
    print(f"{len(wanted)} pictures, {size / 1_000_000:.1f} MB in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
