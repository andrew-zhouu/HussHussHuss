// Round 2 of UI Overhaul 2.0 (review only, nothing here is in the game): the revised Glaze HUD and
// the hybrid Basketballs menu, drawn on the game's design canvas. node build2.mjs writes one page
// per board into out/ for rendering to images; review2.mjs builds the published page from the same
// functions.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { IC, ballSvg, BALL } from '../mockups/build.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const uri = (svg) => 'data:image/svg+xml;base64,' + Buffer.from(svg).toString('base64');
export const SHOP = uri(fs.readFileSync(path.join(here, 'art/shopbag.svg')));
export const STORE = uri(fs.readFileSync(path.join(here, 'art/storefront.svg')));
const img = (src, style = '') => `<img class="ic" src="${src}" alt=""${style ? ` style="${style}"` : ''}>`;

// ---- the HUD's sizes: set B today, and the rebalanced set for Glaze (design pixels) ----
export const SET_B = { nav: [104, 96], navGap: 12, navIcon: 56, navText: 17, tile: [236, 86], tileGap: 10, tileIcon: 64, tileText: 28 };
export const GLAZE = {
  margin: 16,
  nav: [96, 88], navGap: 16, navLip: 10, navIcon: 58, navText: 15,
  tile: [220, 78], tileGap: 14, tileLip: 10, tileIcon: 72, tileText: 24,
  huss: 160, show: 124, pair: 22, stackGap: 40,
  energy: [580, 44], goal: [240, 54], badge: 44, power: [240, 56], rank: [220, 28],
};

// A button's CSS box from the rectangle the engine gives it (see r2.css).
const box = (x, y, w, h, lip = 0, b = 4) => `left:${x - b}px;top:${y - b}px;width:${w + 2 * b}px;height:${h - lip + 2 * b}px;--lp:${lip}px`;

// The HUD on a W x H design canvas, arranged as Layout.luau's H1 Split arranges it on a desktop.
export function hud2({ W = 1280, H = 720, guides = false, shop = SHOP, label = 'MOCKUP · GLAZE, REVISED' } = {}) {
  const t = GLAZE, M = t.margin, R = W - M, Bm = H - M;
  const [nw, nh] = t.nav, ng = t.navGap;
  const navH = 3 * nh + 2 * ng, nx = M, ny = Math.round((H - navH) / 2);
  const cell = (c, r) => [nx + c * (nw + ng), ny + r * (nh + ng)];
  const nb = (c, r, ic, lb) => { const [x, y] = cell(c, r); return `<button class="cd blue nv" style="${box(x, y, nw, nh, t.navLip)}">${img(ic)}<span class="lb o2">${lb}</span></button>`; };
  const [rx, ry] = cell(0, 1);
  const hx = R - t.huss, hy = Bm - t.huss, sx = hx - t.pair - t.show, sy = Bm - t.show;
  const [tw, th] = t.tile, stackH = 3 * th + 2 * t.tileGap, tx = R - tw, ty = hy - t.stackGap - stackH;
  const pt = (i, ic, lb, dot) => `<button class="cd green pt" style="${box(tx, ty + i * (th + t.tileGap), tw, th, t.tileLip)};--r:22px">${img(ic)}<span class="lb o3">${lb}</span>${dot ? `<i class="dot o2">${dot}</i>` : ''}</button>`;
  const [ew, eh] = t.energy, ex = Math.round((W - ew) / 2), ey = Bm - eh;
  const [pw, ph] = t.power, px = Math.round((W - pw) / 2), py = M;
  const [kw, kh] = t.rank, kx = Math.round((W - kw) / 2), ky = py + ph + 16;
  const [gw, gh] = t.goal, gx = R - gw, gy = M;
  const by = gy + gh + 8 + 12, bx = (i) => R - t.badge - i * (t.badge + 10);
  const gd = (x, y, w, h, n) => `<div class="gd" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px"><b>${n}</b></div>`;
  const g = guides ? [
    gd(nx, ny, 2 * nw + ng, navH, `MENU ${2 * nw + ng} x ${navH} · cell ${nw} x ${nh}, gap ${ng}`),
    gd(tx, ty, tw, stackH, `PROGRESSION ${tw} x ${stackH} · tile ${tw} x ${th}, gap ${t.tileGap}`),
    gd(sx, hy, R - sx, t.huss, `ACTIONS · HUSS ${t.huss}, SHOW OFF ${t.show}`),
    gd(ex, ey, ew, eh, `ENERGY ${ew} x ${eh}`), gd(gx, gy, gw, by + t.badge - gy, 'GOAL AND BOOSTS'),
  ].join('') : '';
  return `<section class="board b2 h2 bgp${guides ? ' guides' : ''}" data-w="${W}" style="width:${W}px;height:${H}px">
  ${nb(0, 0, IC.venues, 'VENUES')}${nb(1, 0, IC.lockin, 'LOCK IN')}
  <button class="cd blue nv wide" style="${box(rx, ry, 2 * nw + ng, nh, t.navLip)}">${img(IC.rewards)}<span class="lb o2">REWARDS</span><span class="sub">GIFT READY!</span><i class="dot o2">!</i></button>
  ${nb(0, 2, IC.gear, 'SETTINGS')}${nb(1, 2, shop, 'SHOP')}
  <div class="cd navy pw" style="${box(px, py, pw, ph, 9)};--r:22px">${img(IC.power)}<b class="o3">2.4M</b><span class="pillcap">HUSS POWER</span></div>
  <div class="cd navy rk" style="${box(kx, ky, kw, kh, 7, 3)};border-width:3px">${img(IC.trophy)}<span class="o2">DIALED</span><i><u></u></i></div>
  <div class="cd navy gl" style="${box(gx, gy, gw, gh, 9)};--r:18px">${img(IC.headphones)}<small>YOU'RE ON THE LIST</small><b class="o2">OVERTIME</b><em>x3 HUSS POWER »</em></div>
  <div class="cd navy bs" style="${box(bx(1), by, t.badge, t.badge, 7, 3)};border-width:3px">${img(IC.megaphone)}<b>x2</b><small>9:01</small></div>
  <div class="cd navy bs c" style="${box(bx(0), by, t.badge, t.badge, 7, 3)};border-width:3px">${img(IC.energy)}<b>x2</b><small>4:06</small></div>
  ${pt(0, IC.upgrades, 'UPGRADES', '4')}${pt(1, IC.ball, 'BALLS')}${pt(2, IC.moves, 'MOVES')}
  <button class="cd pink so" style="${box(sx, sy, t.show, t.show, 11)};--r:30px"><span class="tab gr">+4M</span>${img(IC.venues)}<span class="lb o2">SHOW OFF</span><kbd>E</kbd></button>
  <button class="hs" style="${box(hx, hy, t.huss, t.huss, 13, 5)}"><span class="tab">FULL</span><span class="t o3">HUSS!</span><kbd>F</kbd></button>
  <div class="en" style="left:${ex}px;top:${ey}px;width:${ew}px;height:${eh}px"><div class="tube"><u></u></div><b class="o3">FULL!</b>${img(IC.energy)}<span class="pillcap">HUSS ENERGY</span></div>
  <div class="tg" style="left:${M}px;bottom:${M - 6}px">${label}</div>${g}</section>`;
}

// ---- pages ----
const css = (f) => fs.readFileSync(path.join(here, f), 'utf8');
const mock = (n) => fs.readFileSync(path.join(here, '../mockups', n + '.css'), 'utf8');
export const FONTS = `<link href="https://fonts.googleapis.com/css2?family=Bangers&family=Fredoka:wght@600;700&family=Luckiest+Guy&family=Montserrat:wght@500;600;700;800&family=Oswald:wght@600;700&family=Titan+One&display=block" rel="stylesheet">`;
export const BG = 'data:image/jpeg;base64,' + fs.readFileSync(path.join(here, '../mockups/bg-party.jpg')).toString('base64');
export const allCss = () => `${mock('base')}${mock('glaze')}${mock('foil')}${css('r2.css')}${fs.existsSync(path.join(here, 'hy.css')) ? css('hy.css') : ''}:root{--bgp:url(${BG})}html,body{background:#0b0a16}`;
export const page = (body, w, h) => `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>round 2</title>${FONTS}<style>${allCss()}body{width:${w}px;height:${h}px;overflow:hidden}.board{border-radius:0}</style></head><body>${body}</body></html>`;

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  fs.mkdirSync(path.join(here, 'out'), { recursive: true });
  const w = (n, html, W, H) => fs.writeFileSync(path.join(here, 'out', n + '.html'), page(html, W, H));
  w('hud2', hud2(), 1280, 720);
  w('hud2-guides', hud2({ guides: true }), 1280, 720);
  w('hud2-wide', hud2({ W: 1783, H: 720 }), 1783, 720);
  w('hud2-store', hud2({ shop: STORE }), 1280, 720);
  console.log('round 2 boards written');
}
