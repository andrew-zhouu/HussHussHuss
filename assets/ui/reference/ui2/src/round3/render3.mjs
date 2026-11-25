// Writes one page per round 3 board into out/ and renders each to a PNG with Edge.
// node render3.mjs [board ...]
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { FONTS, BG } from '../round2/build2.mjs';
import { foil2, FO_SCRIPT } from './foil2.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const out = path.join(here, 'out');
fs.mkdirSync(out, { recursive: true });
const read = (f) => fs.readFileSync(path.join(here, f), 'utf8');
const css = () => `${read('../mockups/base.css')}${read('../mockups/glaze.css')}${read('../round2/r2.css')}${read('foil2.css')}${['menus.css', 'foilmenus.css'].filter((f) => fs.existsSync(path.join(here, f))).map(read).join('')}:root{--bgp:url(${BG})}html,body{background:#0b0a16}`;
export const page = (body, w, h, script = '') => `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>round 3</title>${FONTS}<style>${css()}body{width:${w}px;height:${h}px;overflow:hidden}.board{border-radius:0}</style></head><body>${body}<script>${script}</script></body></html>`;

export function boards() {
  const A = '../../art/png/';
  return {
    'foil-show': [foil2({ artBase: A }), 1280, 720],
    'foil-grid': [foil2({ artBase: A, grid: true, id: 'fog' }), 1280, 720],
    'foil-phone': [foil2({ artBase: A, phone: true, id: 'fop' }), 1277, 590],
    'foil-phone-grid': [foil2({ artBase: A, phone: true, grid: true, id: 'fopg' }), 1277, 590],
  };
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const only = process.argv.slice(2);
  const edge = 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
  let all = boards();
  for (const m of ['menus.mjs', 'foilmenus.mjs']) if (fs.existsSync(path.join(here, m))) all = { ...all, ...(await import('./' + m)).boards() };
  for (const [n, [html, w, h]] of Object.entries(all)) {
    if (only.length && !only.includes(n)) continue;
    const file = path.join(out, n + '.html');
    fs.writeFileSync(file, page(html, w, h, FO_SCRIPT));
    try {
      execFileSync(edge, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1', `--window-size=${w},${h}`, '--virtual-time-budget=5000', `--screenshot=${path.join(out, n + '.png')}`, pathToFileURL(file).href], { stdio: 'ignore', timeout: 90000 });
    } catch (e) {
      console.log('render failed', n);
    }
    console.log(n, fs.existsSync(path.join(out, n + '.png')) ? 'ok' : 'missing');
  }
}
