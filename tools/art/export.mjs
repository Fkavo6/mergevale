// Renders the art in Art/*.svg and the scenes in tools/art/scene.mjs to PNG image sets in the app's asset catalog.
//
//   node tools/art/export.mjs [--style soft|ink] [--partial] [--icon vale|coins|tile] [--icon-only]
//
// Pieces, generators and the coin are drawn in a 64 by 64 point box; the cottage in 128 by 144, the Warehouse in
// 192 by 144 and the Town Hall in 192 by 208 (each picture's size is set in the ART list below). All have a transparent
// background and are exported at 2x and 3x.
// The scenes (lumberyard, quarry and meadow) are one iPhone screen each (393 by 852 points), opaque, at 2x and 3x.
// --style picks how the drawings render: soft (no outlines, shaded, the current pick) or ink (outlines).
// --partial exports what exists and skips drawings that are not drawn yet; without it a missing drawing is an error.
// The app icon (tools/art/icon.mjs) is one opaque 1024 by 1024 PNG. --icon picks the variant (vale when left out);
// --icon-only renders just the icon and leaves the other pictures as they are.
// Uses headless Google Chrome (no npm packages). Each run uses its own temporary Chrome profile.

import { execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { ICON_VARIANTS, iconSVG } from "./icon.mjs";
import { meadowSceneSVG, quarrySceneSVG, sceneSVG } from "./scene.mjs";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const OUT = path.join(ROOT, "App/Resources/Assets.xcassets/Art");
const CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const SCALES = [2, 3];

// Drawing id in Art/*.svg, the asset name the app asks for (see App/Model/ArtNames.swift), and the size in points
// (64 by 64 when left out).
const ART = [
  ["twig", "piece-lumber-1"], ["plank", "piece-lumber-2"], ["boards", "piece-lumber-3"],
  ["beam", "piece-lumber-4"], ["frame", "piece-lumber-5"], ["timberwall", "piece-lumber-6"],
  ["pebble", "piece-stone-1"], ["stone", "piece-stone-2"], ["brick", "piece-stone-3"],
  ["brickstack", "piece-stone-4"], ["arch", "piece-stone-5"], ["foundation", "piece-stone-6"],
  ["clay", "piece-roofing-1"], ["tile", "piece-roofing-2"], ["tilestack", "piece-roofing-3"],
  ["gutter", "piece-roofing-4"], ["roofframe", "piece-roofing-5"], ["roof", "piece-roofing-6"],
  ["wheat", "piece-bakery-1"], ["flour", "piece-bakery-2"], ["dough", "piece-bakery-3"],
  ["loaf", "piece-bakery-4"], ["pastrytray", "piece-bakery-5"], ["oven", "piece-bakery-6"],
  ["bud", "piece-garden-1"], ["flower", "piece-garden-2"], ["bouquet", "piece-garden-3"],
  ["planter", "piece-garden-4"], ["flowerbed", "piece-garden-5"], ["parkbed", "piece-garden-6"],
  ["toolshed", "generator-lumber"], ["quarrycart", "generator-stone"], ["claypit", "generator-roofing"],
  ["floursack", "generator-bakery"], ["flowerbasket", "generator-garden"], ["breadbasket", "basket-bread"],
  ["cottage", "building-cottage", 128, 144],
  ["warehouse", "building-warehouse", 192, 144],
  ["townhall", "building-townhall", 192, 208],
  ["coin", "coin"],
  ["energy", "energy"],
];

const args = process.argv.slice(2);
const style = args.includes("--style") ? args[args.indexOf("--style") + 1] : "soft";
const partial = args.includes("--partial");
const iconVariant = args.includes("--icon") ? args[args.indexOf("--icon") + 1] : "vale";
const iconOnly = args.includes("--icon-only");
if (!ICON_VARIANTS.includes(iconVariant)) {
  console.error(`Unknown icon "${iconVariant}". Use ${ICON_VARIANTS.join(", ")}.`);
  process.exit(2);
}
if (!["soft", "ink"].includes(style)) {
  console.error(`Unknown style "${style}". Use soft or ink.`);
  process.exit(2);
}

// Everything inside <defs> of each art file, joined, so one page holds every symbol and the soft filter.
const defs = fs.readdirSync(path.join(ROOT, "Art"))
  .filter((f) => f.endsWith(".svg"))
  .sort()
  .map((f) => {
    const text = fs.readFileSync(path.join(ROOT, "Art", f), "utf8");
    const m = text.match(/<defs>([\s\S]*)<\/defs>/);
    return m ? m[1] : "";
  })
  .join("\n");
const drawn = new Set([...defs.matchAll(/<symbol id="([^"]+)"/g)].map((m) => m[1]));

const useStyle = style === "soft"
  ? "stroke:none;filter:url(#soft)"
  : "stroke:#3a2414;stroke-width:2.6;stroke-linejoin:round;stroke-linecap:round";
const svgStyle = style === "soft" ? "" : "filter:drop-shadow(0 1.5px 0 rgba(58,36,20,.3))";

const work = fs.mkdtempSync(path.join(os.tmpdir(), "mergevale-art-"));
const profile = path.join(work, "chrome-profile");

function render(html, width, height, scale, outFile, transparent) {
  const page = path.join(work, "page.html");
  fs.writeFileSync(page, html);
  const flags = [
    "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
    `--user-data-dir=${profile}`, `--window-size=${width},${height}`, `--force-device-scale-factor=${scale}`,
    "--virtual-time-budget=3000", `--screenshot=${outFile}`,
  ];
  if (transparent) flags.push("--default-background-color=00000000");
  execFileSync(CHROME, [...flags, `file://${page}`], { stdio: "ignore" });
  const size = execFileSync("sips", ["-g", "pixelWidth", "-g", "pixelHeight", outFile], { encoding: "utf8" });
  const w = Number(size.match(/pixelWidth: (\d+)/)[1]), h = Number(size.match(/pixelHeight: (\d+)/)[1]);
  if (w !== width * scale || h !== height * scale) {
    throw new Error(`${path.basename(outFile)} is ${w} by ${h}, expected ${width * scale} by ${height * scale}`);
  }
}

function writeImageSet(name) {
  const dir = path.join(OUT, `${name}.imageset`);
  const images = SCALES.map((s) => ({ filename: `${name}@${s}x.png`, idiom: "universal", scale: `${s}x` }));
  fs.writeFileSync(path.join(dir, "Contents.json"),
    JSON.stringify({ images, info: { author: "xcode", version: 1 } }, null, 2) + "\n");
}

const page = (body, bg) =>
  `<!DOCTYPE html><html><head><meta charset="utf-8"><style>html,body{margin:0;padding:0;background:${bg};overflow:hidden}svg{display:block}</style></head><body>${body}</body></html>`;

// The icon page loads the bundled Grandstander for the coin bubble's number.
const fontFace = `@font-face{font-family:Grandstander;src:url("file://${path.join(ROOT, "App/Resources/Fonts/Grandstander-Variable.ttf")}")}`;
const iconDir = path.join(ROOT, "App/Resources/Assets.xcassets/AppIcon.appiconset");
fs.mkdirSync(iconDir, { recursive: true });
const iconPage = `<!DOCTYPE html><html><head><meta charset="utf-8"><style>${fontFace}html,body{margin:0;padding:0;background:#86B95A;overflow:hidden}svg{display:block}</style></head><body>${iconSVG(iconVariant, defs, useStyle)}</body></html>`;
const iconFile = path.join(iconDir, "AppIcon.png");
render(iconPage, 1024, 1024, 1, iconFile, false);
// Chrome's screenshot has an alpha channel even when every pixel is opaque; the App Store wants none, so flatten it
// through a JPEG at full quality.
execFileSync("sips", ["-s", "format", "jpeg", "-s", "formatOptions", "100", iconFile, "--out", path.join(work, "icon.jpg")], { stdio: "ignore" });
execFileSync("sips", ["-s", "format", "png", path.join(work, "icon.jpg"), "--out", iconFile], { stdio: "ignore" });
fs.writeFileSync(path.join(iconDir, "Contents.json"), JSON.stringify({
  images: [{ filename: "AppIcon.png", idiom: "universal", platform: "ios", size: "1024x1024" }],
  info: { author: "xcode", version: 1 },
}, null, 2) + "\n");
console.log(`AppIcon  (${iconVariant})`);
if (iconOnly) {
  fs.rmSync(work, { recursive: true, force: true });
  process.exit(0);
}

const missing = [];
for (const [id, name, width = 64, height = 64] of ART) {
  if (!drawn.has(id)) {
    missing.push(`${id} (${name})`);
    continue;
  }
  const dir = path.join(OUT, `${name}.imageset`);
  fs.mkdirSync(dir, { recursive: true });
  const body =
    `<svg width="0" height="0" style="position:absolute"><defs>${defs}</defs></svg>` +
    `<svg width="${width}" height="${height}" viewBox="0 0 ${width} ${height}" style="${svgStyle}"><use href="#${id}" style="${useStyle}"/></svg>`;
  for (const s of SCALES) render(page(body, "transparent"), width, height, s, path.join(dir, `${name}@${s}x.png`), true);
  writeImageSet(name);
  console.log(`${name}  (${id})`);
}

const sceneDir = path.join(OUT, "scene-lumberyard.imageset");
fs.mkdirSync(sceneDir, { recursive: true });
for (const s of SCALES) {
  render(page(sceneSVG(style), "#F4EED8"), 393, 852, s, path.join(sceneDir, `scene-lumberyard@${s}x.png`), false);
}
writeImageSet("scene-lumberyard");
console.log("scene-lumberyard");

const quarryDir = path.join(OUT, "scene-quarry.imageset");
fs.mkdirSync(quarryDir, { recursive: true });
for (const s of SCALES) {
  render(page(quarrySceneSVG(style), "#F4EED8"), 393, 852, s, path.join(quarryDir, `scene-quarry@${s}x.png`), false);
}
writeImageSet("scene-quarry");
console.log("scene-quarry");

const meadowDir = path.join(OUT, "scene-meadow.imageset");
fs.mkdirSync(meadowDir, { recursive: true });
for (const s of SCALES) {
  render(page(meadowSceneSVG(style), "#F4EED8"), 393, 852, s, path.join(meadowDir, `scene-meadow@${s}x.png`), false);
}
writeImageSet("scene-meadow");
console.log("scene-meadow");

fs.rmSync(work, { recursive: true, force: true });
if (missing.length) {
  console.error(`Not drawn yet: ${missing.join(", ")}`);
  if (!partial) process.exit(1);
}
