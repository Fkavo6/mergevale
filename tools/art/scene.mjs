// The scenes behind the board, as SVG strings. sceneSVG is the lumberyard and forest, the same drawing as round 1 of
// docs/design/art-preview.html; the "ink" style outlines the near shapes, "soft" keeps every edge soft.
// quarrySceneSVG is the grey stone quarry, look A of docs/design/quarry-preview.html.
// meadowSceneSVG is the flower meadow with a trimmed hedge and a few round trees, shown while the Town Hall waits for
// its Park bed.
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

// A small five petal flower for the meadow: five round petals and a centre.
function bloom(cx, cy, r, petal, centre = "#F6D04D") {
  let s = "";
  for (let i = 0; i < 5; i++) {
    const a = ((-90 + i * 72) * Math.PI) / 180;
    s += `<circle cx="${(cx + Math.cos(a) * r * 0.62).toFixed(1)}" cy="${(cy + Math.sin(a) * r * 0.62).toFixed(1)}" r="${(r * 0.5).toFixed(1)}" fill="${petal}"/>`;
  }
  return s + `<circle cx="${cx}" cy="${cy}" r="${(r * 0.36).toFixed(1)}" fill="${centre}"/>`;
}

// A round leafy tree: a trunk and a crown of three overlapping circles, shaded at the lower right. Blossom dots are
// optional.
function roundTree(x, base, r, light, mid, dark, blossoms = []) {
  const cy = base - r * 1.9;
  return `<path d="M${x - r * 0.12} ${base} L${x - r * 0.08} ${cy + r * 0.4} H${x + r * 0.08} L${x + r * 0.12} ${base} Z" fill="#8A5A30"/>` +
    `<circle cx="${x - r * 0.5}" cy="${cy + r * 0.25}" r="${r * 0.72}" fill="${mid}"/>` +
    `<circle cx="${x + r * 0.5}" cy="${cy + r * 0.3}" r="${r * 0.72}" fill="${dark}"/>` +
    `<circle cx="${x}" cy="${cy - r * 0.2}" r="${r * 0.8}" fill="${mid}"/>` +
    `<path d="M${x + r * 0.15} ${cy - r * 0.98} A${r * 0.8} ${r * 0.8} 0 0 1 ${x + r * 0.78} ${cy + r * 0.05} A${r * 0.72} ${r * 0.72} 0 0 1 ${x + r * 0.5} ${cy + r * 1.02} A${r * 0.9} ${r * 0.9} 0 0 0 ${x + r * 0.15} ${cy - r * 0.98} Z" fill="${dark}"/>` +
    `<circle cx="${x - r * 0.32}" cy="${cy - r * 0.42}" r="${r * 0.3}" fill="${light}"/>` +
    blossoms.map(([dx, dy, c]) => `<circle cx="${x + dx * r}" cy="${cy + dy * r}" r="${(r * 0.085).toFixed(1)}" fill="${c}"/>`).join("");
}

// The meadow: soft far hills with a row of round trees, a long trimmed hedge dotted with roses, the same green meadow
// floor as the lumberyard (so the frosted board looks the same on every scene), a round tree at each side (the right
// one in blossom), flower clumps along the hedge, and a gravel strip with a flower barrow, a watering can and potted
// tulips. It draws nothing style dependent, so style is accepted only to match sceneSVG.
export function meadowSceneSVG(style) {
  let farTrees = "";
  for (let i = 0; i < 15; i++) {
    const x = 6 + i * 27 + ((i * 11) % 9), r = 9 + ((i * 7) % 5);
    const y = 236 - Math.sin(i * 0.7) * 6 + ((i * 5) % 4);
    farTrees += `<rect x="${x - 1.5}" y="${y}" width="3" height="${r * 0.9}" fill="#9A8A64"/>` +
      `<circle cx="${x}" cy="${y - r * 0.2}" r="${r}" fill="${i % 2 ? "#A3CE90" : "#98C686"}"/>`;
  }
  // the hedge: a flat trimmed top with soft bumps, three round topiaries rising from it
  const hedgeTop = "M0 256 C14 250 28 250 42 254 C60 250 78 250 96 253 C116 249 136 249 156 252 C178 248 200 248 222 252 C244 249 266 249 288 253 C308 249 328 250 348 254 C364 250 380 250 393 254";
  let roses = "";
  const roseSpots = [[18, 268, "#F28AA0"], [52, 274, "#FFF1C4"], [84, 266, "#F28AA0"], [118, 276, "#F6D04D"], [150, 267, "#FFF1C4"],
    [186, 273, "#F28AA0"], [214, 265, "#FFF1C4"], [246, 275, "#F28AA0"], [276, 266, "#F6D04D"], [306, 274, "#FFF1C4"], [338, 268, "#F28AA0"], [372, 273, "#FFF1C4"]];
  for (const [x, y, c] of roseSpots) roses += `<circle cx="${x}" cy="${y}" r="3.2" fill="${c}"/>`;
  const topiary = (x, r) => `<circle cx="${x}" cy="${252 - r * 0.7}" r="${r}" fill="#5C9A5C"/>` +
    `<path d="M${x + r * 0.2} ${252 - r * 1.68} A${r} ${r} 0 0 1 ${x + r * 0.7} ${252 + r * 0.02} A${r * 1.1} ${r * 1.1} 0 0 0 ${x + r * 0.2} ${252 - r * 1.68} Z" fill="#4F8C52"/>` +
    `<circle cx="${x - r * 0.38}" cy="${252 - r * 1.1}" r="${r * 0.28}" fill="#7DB86A"/>`;
  // flower clumps along the foot of the hedge, kept above the board
  const clump = (x, y, a, b) => `<ellipse cx="${x}" cy="${y + 4}" rx="17" ry="6" fill="#7DB65A"/>` +
    bloom(x - 9, y, 5, a) + bloom(x + 1, y - 3, 5.4, b) + bloom(x + 10, y + 1, 4.6, a);
  const clumps = clump(110, 302, "#F28AA0", "#FFF1C4") + clump(196, 298, "#A985DB", "#F6D04D") + clump(282, 304, "#FFF1C4", "#EE6E56");
  const blossom = [[-0.55, -0.1, "#F7B6C4"], [-0.2, -0.65, "#FBD3DC"], [0.3, -0.45, "#F7B6C4"], [0.6, 0.1, "#F28AA0"], [-0.1, 0.1, "#FBD3DC"],
    [0.15, 0.55, "#F7B6C4"], [-0.6, 0.5, "#F28AA0"], [0.5, -0.9, "#FBD3DC"], [-0.4, -0.95, "#F28AA0"], [0.85, 0.6, "#FBD3DC"]];
  const near =
    roundTree(28, 332, 44, "#8CC57E", "#6FAE5F", "#5C9A5C") + roundTree(84, 314, 24, "#9ACF86", "#7DB86A", "#6AA55A") +
    roundTree(362, 336, 46, "#A6D392", "#86C27A", "#72AE66", blossom) + roundTree(306, 312, 22, "#9ACF86", "#7DB86A", "#6AA55A");
  const props =
    // a wooden barrow full of flowers, bottom left
    `<path d="M20 790 H122 L110 826 H34 Z" fill="#C98A45"/>` +
    `<path d="M24 800 H118 M28 812 H114" stroke="#A86B33" stroke-width="2"/>` +
    `<path d="M96 790 H122 L110 826 H92 Z" fill="#A86B33" fill-opacity="0.45"/>` +
    `<path d="M118 800 L156 838" stroke="#9A5B2A" stroke-width="6" stroke-linecap="round"/>` +
    `<path d="M40 826 L36 848 M100 826 L104 846" stroke="#7A4A26" stroke-width="5" stroke-linecap="round"/>` +
    `<circle cx="72" cy="836" r="14" fill="#5A4636"/><circle cx="72" cy="836" r="5" fill="#D8C7A8"/>` +
    `<path d="M18 792 C20 772 40 764 54 770 C64 758 88 760 96 770 C110 764 126 776 124 792 Z" fill="#5E9E3A"/>` +
    bloom(34, 778, 9, "#F28AA0") + bloom(56, 770, 10, "#F6C83E", "#C9772C") + bloom(80, 774, 9, "#A985DB") +
    bloom(104, 780, 9, "#EE6E56") + bloom(66, 786, 7, "#FFF1C4") + bloom(44, 790, 6, "#79A9E3", "#F6E7A8") +
    // a watering can in the middle
    `<path d="M200 820 L228 790 L234 794 L210 826 Z" fill="#5582C0"/>` +
    `<path d="M224 786 L236 780 L240 790 L230 796 Z" fill="#79A9E3"/>` +
    `<path d="M176 808 C176 790 214 790 214 812" fill="none" stroke="#5582C0" stroke-width="5" stroke-linecap="round"/>` +
    `<rect x="160" y="808" width="48" height="36" rx="6" fill="#79A9E3"/>` +
    `<rect x="190" y="808" width="18" height="36" rx="5" fill="#5582C0"/>` +
    `<rect x="156" y="804" width="56" height="8" rx="3" fill="#9CC2EC"/>` +
    // potted tulips, bottom right
    `<path d="M262 812 H306 L300 848 H268 Z" fill="#D2693C"/><path d="M290 812 H306 L300 848 H286 Z" fill="#B5512B"/><rect x="258" y="806" width="52" height="10" rx="3" fill="#E07A4A"/>` +
    `<path d="M326 822 H362 L357 850 H331 Z" fill="#D2693C"/><path d="M349 822 H362 L357 850 H346 Z" fill="#B5512B"/><rect x="322" y="817" width="44" height="9" rx="3" fill="#E07A4A"/>` +
    `<path d="M274 806 C272 788 276 778 278 770 M284 806 C286 790 290 782 294 776 M296 806 C298 794 300 788 304 784 M336 817 C334 802 338 794 340 790 M350 817 C352 804 356 798 358 794" fill="none" stroke="#5FA53A" stroke-width="3" stroke-linecap="round"/>` +
    `<path d="M268 802 C264 790 270 784 276 790 Z M300 804 C306 794 312 794 310 802 Z M330 814 C326 804 332 798 338 804 Z" fill="#79BD4B"/>` +
    [[278, 764, "#EE6E56"], [294, 770, "#F6C83E"], [304, 778, "#F28AA0"], [340, 784, "#A985DB"], [358, 788, "#EE6E56"]]
      .map(([x, y, c]) => `<path d="M${x - 7} ${y - 6} L${x - 3.5} ${y - 2} L${x} ${y - 8} L${x + 3.5} ${y - 2} L${x + 7} ${y - 6} C${x + 7} ${y + 4} ${x + 4} ${y + 8} ${x} ${y + 8} C${x - 4} ${y + 8} ${x - 7} ${y + 4} ${x - 7} ${y - 6} Z" fill="${c}"/>`).join("") +
    // a few pebbles in the gravel
    `<g fill="#C4B08A"><ellipse cx="146" cy="778" rx="5" ry="3"/><ellipse cx="236" cy="836" rx="6" ry="3.5"/><ellipse cx="380" cy="770" rx="5" ry="3"/><ellipse cx="248" cy="768" rx="3.5" ry="2.2"/></g>`;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="393" height="852" viewBox="0 0 393 852">` +
    `<defs>` +
    `<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#9FD8EC"/><stop offset="0.25" stop-color="#CBEBF0"/><stop offset="0.34" stop-color="#F4EED8"/></linearGradient>` +
    `<linearGradient id="meadow" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#A9D47E"/><stop offset="1" stop-color="#86B95A"/></linearGradient>` +
    `</defs>` +
    `<rect width="393" height="852" fill="url(#sky)"/>` +
    `<circle cx="384" cy="10" r="74" fill="#FFF3C4" fill-opacity="0.55"/><circle cx="384" cy="10" r="46" fill="#FFE38A"/>` +
    // far hills with a row of round trees, then a nearer hill
    `<path d="M0 240 C50 216 110 226 160 214 C220 200 290 226 393 206 V300 H0 Z" fill="#C9E3B5"/>` +
    farTrees +
    `<path d="M0 258 C70 244 140 256 210 246 C280 236 340 252 393 242 V300 H0 Z" fill="#B5D89D"/>` +
    // the trimmed hedge
    `<path d="${hedgeTop} V300 H0 Z" fill="#5C9A5C"/>` +
    `<path d="${hedgeTop} V264 C300 259 100 259 0 264 Z" fill="#6FAE5F"/>` +
    `<path d="M0 284 C100 280 300 280 393 284 V300 H0 Z" fill="#4F8C52"/>` +
    topiary(128, 12) + topiary(196, 15) + topiary(264, 12) +
    `<path d="M24 274 q4 -4 8 0 M70 270 q4 -4 8 0 M120 276 q4 -4 8 0 M166 270 q4 -4 8 0 M230 276 q4 -4 8 0 M262 270 q4 -4 8 0 M318 275 q4 -4 8 0 M356 270 q4 -4 8 0" fill="none" stroke="#4F8C52" stroke-width="2" stroke-linecap="round"/>` +
    roses +
    // the meadow in front of the hedge
    `<path d="M0 292 C90 280 170 298 260 286 C320 278 360 288 393 284 V852 H0 Z" fill="url(#meadow)"/>` +
    `<path d="M150 300 q4 -10 8 0 q4 -12 8 0 M236 296 q4 -9 8 0 q3 -10 7 0" fill="#8DBF62"/>` +
    clumps +
    near +
    // gravel strip with props
    `<path d="M0 742 C120 730 260 748 393 736 V852 H0 Z" fill="#D8C59C"/>` +
    props +
    `</svg>`;
}
