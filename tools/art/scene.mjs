// The lumberyard and forest scene behind the board, as an SVG string. Same drawing as round 1 of
// docs/design/art-preview.html. The "ink" style outlines the near shapes; "soft" keeps every edge soft.
// The view box is one iPhone screen in points (393 by 852); the app fills the screen with it.

function pine(x, base, h, w, fill, dark, outline) {
  const st = outline ? ` stroke="#3a2414" stroke-width="2" stroke-linejoin="round"` : "";
  const trunk = `<rect x="${x - w * 0.07}" y="${base - h * 0.16}" width="${w * 0.14}" height="${h * 0.18}" fill="#7a4a26"${st}/>`;
  let tiers = "";
  for (let i = 0; i < 3; i++) {
    const tw = w * (1 - i * 0.22), top = base - h * (0.42 + i * 0.27), bot = base - h * (0.12 + i * 0.25);
    tiers += `<path d="M${x} ${top} L${x + tw / 2} ${bot} Q${x} ${bot + h * 0.05} ${x - tw / 2} ${bot} Z" fill="${i % 2 ? dark : fill}"${st}/>`;
  }
  return trunk + tiers;
}

function logEnd(cx, cy, r, outline) {
  const st = outline ? ` stroke="#3a2414" stroke-width="2.2"` : "";
  return `<circle cx="${cx}" cy="${cy}" r="${r}" fill="#EDB772"${st}/>` +
    `<circle cx="${cx}" cy="${cy}" r="${r * 0.62}" fill="none" stroke="#C98A45" stroke-width="1.4"/>` +
    `<circle cx="${cx}" cy="${cy}" r="${r * 0.28}" fill="none" stroke="#C98A45" stroke-width="1.4"/>`;
}

export function sceneSVG(style) {
  const ink = style === "ink";
  const st = (w) => ink ? ` stroke="#3a2414" stroke-width="${w}" stroke-linejoin="round"` : "";
  let far = "";
  for (let i = 0; i < 20; i++) {
    const x = -8 + i * 22, h = 44 + ((i * 37) % 17);
    far += pine(x, 268 + ((i * 13) % 7), h, h * 0.62, "#88B985", "#7AAD78", false);
  }
  const near =
    pine(20, 318, 170, 92, "#4F8C52", "#457E48", ink) + pine(62, 305, 118, 70, "#5C9A5C", "#508C50", ink) +
    pine(372, 322, 178, 96, "#4F8C52", "#457E48", ink) + pine(332, 300, 110, 66, "#5C9A5C", "#508C50", ink);
  const props =
    // log pile, bottom left
    `<g>${logEnd(34, 818, 17, ink)}${logEnd(68, 818, 17, ink)}${logEnd(102, 818, 17, ink)}${logEnd(51, 789, 17, ink)}${logEnd(85, 789, 17, ink)}${logEnd(68, 760, 17, ink)}</g>` +
    // sawhorse with a plank, bottom right
    `<g${st(2.2)}>` +
    `<path d="M262 842 L282 790 L288 792 L270 844 Z" fill="#B97A3E"/>` +
    `<path d="M352 842 L334 790 L328 792 L344 844 Z" fill="#B97A3E"/>` +
    `<path d="M262 786 H360 V796 H262 Z" fill="#C98A45"/>` +
    `<path d="M240 778 L384 770 L386 780 L242 788 Z" fill="#F0C27A"/>` +
    `</g>` +
    // stump and axe
    `<g${st(2.2)}>` +
    `<path d="M160 846 V818 Q160 812 184 812 Q208 812 208 818 V846 Z" fill="#9A5B2A"/>` +
    `<ellipse cx="184" cy="816" rx="24" ry="7" fill="#EDB772"/>` +
    `<path d="M188 815 L206 780 L210 782 L193 816 Z" fill="#EBC07E"/>` +
    `<path d="M200 778 L214 772 L218 786 L208 786 Z" fill="#A3AEBA"/>` +
    `</g>` +
    // wood chips
    `<g fill="#F0C27A"><rect x="128" y="838" width="7" height="3" rx="1" transform="rotate(-20 128 838)"/><rect x="224" y="832" width="6" height="3" rx="1" transform="rotate(25 224 832)"/><rect x="146" y="826" width="5" height="2.5" rx="1"/></g>`;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="393" height="852" viewBox="0 0 393 852">` +
    `<defs>` +
    `<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#9FD8EC"/><stop offset="0.25" stop-color="#CBEBF0"/><stop offset="0.34" stop-color="#F4EED8"/></linearGradient>` +
    `<linearGradient id="meadow" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#A9D47E"/><stop offset="1" stop-color="#86B95A"/></linearGradient>` +
    `</defs>` +
    `<rect width="393" height="852" fill="url(#sky)"/>` +
    `<circle cx="384" cy="10" r="74" fill="#FFF3C4" fill-opacity="0.55"/>` +
    `<circle cx="384" cy="10" r="46" fill="#FFE38A"${st(2)}/>` +
    `<path d="M0 246 C60 214 118 232 180 216 C250 198 318 226 393 206 V852 H0 Z" fill="#BCDBA9"/>` +
    far +
    `<path d="M0 292 C90 280 170 298 260 286 C320 278 360 288 393 284 V852 H0 Z" fill="url(#meadow)"${st(2)}/>` +
    near +
    `<path d="M0 742 C120 730 260 748 393 736 V852 H0 Z" fill="#C9A26A"${st(2)}/>` +
    props +
    `</svg>`;
}
