// Writes one page per round 2 board into out/ and renders each to a PNG with Edge.
// node render.mjs [board ...]
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { hud2, page, STORE } from './build2.mjs';
import { hybrid, stateKey, HY_SCRIPT } from './hybrid.mjs';
import { DIRS } from '../mockups/build.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const out = path.join(here, 'out');
fs.mkdirSync(out, { recursive: true });

// An original 1408 x 608 mockup board, placed unscaled on the 1280 x 720 canvas.
export const old = (html, cls) => `<section class="board b2 dim bgp" data-w="1280" style="width:1280px;height:720px"><div class="oldb ${cls}">${html.replace(/^<section class="[^"]*"\s*>/, '').replace(/<\/section>\s*$/, '')}</div></section>`;
export const originals = () => {
  const g = DIRS.find((d) => d.id === 'glaze').build(), f = DIRS.find((d) => d.id === 'foil').build();
  return { glaze: old(g.panel, 'g'), foil: old(f.panel, 'f'), glazeHud: g.hud };
};

export function boards() {
  const o = originals();
  return {
    hud2: [hud2(), 1280, 720], 'hud2-guides': [hud2({ guides: true }), 1280, 720], 'hud2-store': [hud2({ shop: STORE }), 1280, 720],
    hybrid: [hybrid(), 1280, 720], 'hybrid-phone': [hybrid({ phone: true, id: 'hyp' }), 1277, 590], key: [stateKey(), 1280, 376],
    'glaze-panel': [o.glaze, 1280, 720], 'foil-panel': [o.foil, 1280, 720],
  };
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const only = process.argv.slice(2);
  const edge = 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
  for (const [n, [html, w, h]] of Object.entries(boards())) {
    if (only.length && !only.includes(n)) continue;
    const file = path.join(out, n + '.html');
    fs.writeFileSync(file, page(html + `<script>${HY_SCRIPT}</script>`, w, h));
    try {
      execFileSync(edge, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1', `--window-size=${w},${h}`, '--virtual-time-budget=5000', `--screenshot=${path.join(out, n + '.png')}`, pathToFileURL(file).href], { stdio: 'ignore', timeout: 60000 });
    } catch (e) {
      console.log('render failed', n);
    }
    console.log(n, fs.existsSync(path.join(out, n + '.png')) ? 'ok' : 'missing');
  }
}
