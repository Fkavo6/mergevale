// The app icon, as an SVG string. It is drawn in a 200 by 200 box and shown at 1024 by 1024, so the soft filter on
// the cottage keeps the same look as in the game (its offsets scale with the box). The background is opaque: the App
// Store refuses an icon with transparency. iOS rounds the corners itself, so nothing important sits near them.
//
// Variants for Flynn's pick (docs/design/icon-preview.html):
//   vale  the cottage in the valley with the lumberyard pines, a road to its door and the sun (in the app now)
//   coins the same with the coin bubble over the roof
//   tile  the cottage on a frosted board tile over the meadow

function pine(x, base, h, w, fill, dark) {
  const trunk = `<rect x="${x - w * 0.07}" y="${base - h * 0.16}" width="${w * 0.14}" height="${h * 0.18}" fill="#7a4a26"/>`;
  let tiers = "";
  for (let i = 0; i < 3; i++) {
    const tw = w * (1 - i * 0.22), top = base - h * (0.42 + i * 0.27), bot = base - h * (0.12 + i * 0.25);
    tiers += `<path d="M${x} ${top} L${x + tw / 2} ${bot} Q${x} ${bot + h * 0.05} ${x - tw / 2} ${bot} Z" fill="${i % 2 ? dark : fill}"/>`;
  }
  return trunk + tiers;
}

const gradients =
  `<linearGradient id="icon-sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8FD0E8"/><stop offset="0.55" stop-color="#D3EEF2"/></linearGradient>` +
  `<linearGradient id="icon-meadow" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#A9D47E"/><stop offset="1" stop-color="#7FB255"/></linearGradient>`;

function valley() {
  let far = "";
  for (let i = 0; i < 11; i++) {
    const x = -4 + i * 21, h = 26 + ((i * 37) % 9);
    far += pine(x, 122 + ((i * 13) % 5), h, h * 0.62, "#88B985", "#7AAD78");
  }
  return `<rect width="200" height="200" fill="url(#icon-sky)"/>` +
    `<circle cx="168" cy="30" r="34" fill="#FFF3C4" fill-opacity="0.6"/>` +
    `<circle cx="168" cy="30" r="20" fill="#FFE38A"/>` +
    `<path d="M0 112 C40 100 80 110 120 102 C150 96 178 106 200 100 V200 H0 Z" fill="#BCDBA9"/>` +
    far +
    `<path d="M0 134 C50 126 110 140 160 130 C180 126 192 130 200 129 V200 H0 Z" fill="url(#icon-meadow)"/>` +
    pine(18, 150, 70, 40, "#4F8C52", "#457E48") + pine(186, 154, 76, 42, "#4F8C52", "#457E48");
}

// A sandy road from the bottom edge to the cottage door, the same color as the roads in the town.
const road = `<path d="M70 200 C74 184 82 176 84 166 L98 166 C100 178 98 188 104 200 Z" fill="#D9C29A"/>` +
  `<circle cx="88" cy="186" r="1.6" fill="#C4AA7C"/><circle cx="95" cy="174" r="1.4" fill="#C4AA7C"/>`;

const cottage = (x, y, useStyle) =>
  `<use href="#cottage" x="${x}" y="${y}" width="128" height="144" style="${useStyle}"/>`;

const coinBubble = (useStyle) =>
  `<g transform="translate(100 22)">` +
  `<rect x="-26" y="-12" width="52" height="24" rx="12" fill="#ffffff"/>` +
  `<use href="#coin" x="-24" y="-10" width="20" height="20" style="${useStyle}"/>` +
  `<text x="10" y="6.5" text-anchor="middle" font-family="Grandstander, sans-serif" font-weight="800" font-size="17" fill="#3A2414">30</text>` +
  `</g>`;

export const ICON_VARIANTS = ["vale", "coins", "tile"];

export function iconSVG(variant, defs, useStyle, size = 1024) {
  let body;
  if (variant === "vale") {
    body = valley() + road + cottage(36, 30, useStyle);
  } else if (variant === "coins") {
    body = valley() + road + cottage(36, 40, useStyle) + coinBubble(useStyle);
  } else if (variant === "tile") {
    body = `<rect width="200" height="200" fill="url(#icon-meadow)"/>` +
      `<rect x="22" y="22" width="156" height="156" rx="30" fill="#ffffff" fill-opacity="0.62"/>` +
      `<rect x="22" y="22" width="156" height="156" rx="30" fill="none" stroke="#ffffff" stroke-opacity="0.85" stroke-width="2"/>` +
      cottage(36, 24, useStyle);
  } else {
    throw new Error(`Unknown icon variant "${variant}"`);
  }
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${size}" height="${size}" viewBox="0 0 200 200">` +
    `<defs>${defs}${gradients}</defs>${body}</svg>`;
}
