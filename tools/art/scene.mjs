// The scenes behind the board, as SVG strings. sceneSVG is the lumberyard and forest, the same drawing as round 1 of
// docs/design/art-preview.html; the "ink" style outlines the near shapes, "soft" keeps every edge soft.
// quarrySceneSVG is the grey stone quarry, look A of docs/design/quarry-preview.html.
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

// A cut stone block for the quarry: front, top and right side.
function block(x, y, w, h) {
  const d = 7;
  return `<path d="M${x} ${y} L${x + d} ${y - d} H${x + w + d} L${x + w} ${y} Z" fill="#E4E8EB"/>` +
    `<path d="M${x + w} ${y} L${x + w + d} ${y - d} V${y + h - d} L${x + w} ${y + h} Z" fill="#A6AEB5"/>` +
    `<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="#C9CED3"/>`;
}

// The quarry: grey cliffs cut in steps, a lower terrace, the same green meadow floor as the lumberyard (so the
// frosted board looks the same on both scenes), a rock with a pine, a wooden hoist, cut blocks, a clay pit and a
// pickaxe. It draws nothing style dependent, so style is accepted only to match sceneSVG.
export function quarrySceneSVG(style) {
  const rock = "#8E99A3", cliffTop = "#D6DDE3";
  const steps = "M0 238 H44 V216 H104 V198 H178 V212 H240 V192 H306 V208 H393";
  return `<svg xmlns="http://www.w3.org/2000/svg" width="393" height="852" viewBox="0 0 393 852">` +
    `<defs>` +
    `<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#9FD8EC"/><stop offset="0.25" stop-color="#CBEBF0"/><stop offset="0.34" stop-color="#F4EED8"/></linearGradient>` +
    `<linearGradient id="meadow" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#A9D47E"/><stop offset="1" stop-color="#86B95A"/></linearGradient>` +
    `</defs>` +
    `<rect width="393" height="852" fill="url(#sky)"/>` +
    `<circle cx="384" cy="10" r="74" fill="#FFF3C4" fill-opacity="0.55"/><circle cx="384" cy="10" r="46" fill="#FFE38A"/>` +
    // far quarry wall, cut in steps
    `<path d="${steps} V300 H0 Z" fill="#AEB8C1"/>` +
    `<path d="M70 216 V238 M140 198 V224 M210 212 V236 M272 192 V216 M352 208 V232 M24 238 V256 M120 222 V246 M300 214 V240" stroke="#96A1AB" stroke-width="1.6"/>` +
    `<path d="${steps}" fill="none" stroke="${cliffTop}" stroke-width="3" stroke-linejoin="round"/>` +
    // lower terrace
    `<path d="M0 270 H66 V256 H160 V264 H262 V250 H393 V300 H0 Z" fill="#C3CBD2"/>` +
    `<path d="M0 270 H66 V256 H160 V264 H262 V250 H393" fill="none" stroke="${cliffTop}" stroke-width="2.5" stroke-linejoin="round"/>` +
    // the meadow in front of the quarry
    `<path d="M0 292 C90 282 170 298 260 288 C320 282 360 290 393 286 V852 H0 Z" fill="url(#meadow)"/>` +
    `<path d="M120 296 q4 -10 8 0 q4 -12 8 0 M228 292 q4 -9 8 0 q3 -10 7 0" fill="#8DBF62"/>` +
    // near left: a rock outcrop with a pine on top
    `<path d="M0 336 V182 Q14 158 38 166 Q58 148 76 168 Q96 186 88 220 Q104 248 92 280 Q100 312 84 336 Z" fill="${rock}"/>` +
    `<path d="M10 330 V198 Q20 180 38 186 Q50 176 62 190 Q72 206 66 234 Q76 258 68 286 Q72 310 62 330 Z" fill="#AEB8C0" fill-opacity="0.55"/>` +
    pine(48, 172, 66, 40, "#4F8C52", "#457E48", false) +
    // near right: a wooden hoist with a block on its rope, over a rock
    `<path d="M300 340 Q306 312 330 316 Q352 302 372 320 Q393 316 393 340 Z" fill="${rock}"/>` +
    `<path d="M326 340 L351 130 L359 130 L338 340 Z" fill="#B97A3E"/><path d="M392 340 L367 130 L359 130 L380 340 Z" fill="#A86B33"/>` +
    `<rect x="333" y="252" width="54" height="7" rx="2" fill="#C98A45"/>` +
    `<circle cx="359" cy="134" r="8" fill="#7A4A26"/><circle cx="359" cy="134" r="3" fill="#A3AEBA"/>` +
    `<path d="M359 142 V200" stroke="#6B4A2A" stroke-width="2"/>` +
    block(344, 200, 26, 20) +
    // ground strip with props: a stack of cut blocks, a clay pit with a shovel, a pickaxe on a rock
    `<path d="M0 742 C120 730 260 748 393 736 V852 H0 Z" fill="#BEB29C"/>` +
    block(12, 806, 40, 28) + block(56, 806, 40, 28) + block(100, 806, 40, 28) +
    block(34, 778, 40, 28) + block(78, 778, 40, 28) + block(56, 750, 40, 28) +
    `<ellipse cx="318" cy="816" rx="60" ry="18" fill="#B5603A"/><ellipse cx="314" cy="814" rx="46" ry="11" fill="#C9774C"/>` +
    `<ellipse cx="318" cy="816" rx="60" ry="18" fill="none" stroke="#8E4A2C" stroke-width="2"/>` +
    `<path d="M342 758 L320 806" stroke="#B97A3E" stroke-width="5" stroke-linecap="round"/><path d="M310 800 L327 808 L322 823 L305 816 Z" fill="#A3AEBA"/>` +
    `<path d="M156 848 Q158 824 182 822 Q204 818 212 834 Q216 848 212 848 Z" fill="${rock}"/>` +
    `<path d="M178 842 L206 792" stroke="#B97A3E" stroke-width="4" stroke-linecap="round"/><path d="M190 790 Q205 779 224 786 L222 791 Q207 786 195 797 Z" fill="#8A939E"/>` +
    `</svg>`;
}
