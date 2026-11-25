// Builds the three design-direction mockups for UI Overhaul 2.0 (review only, nothing here is in
// the game). node build.mjs  ->  glaze.html, slam.html, foil.html (one direction each, for
// rendering to images) and index.html (all three, self-contained, hover and press are live).
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const repo = path.resolve(here, '../../../../../..');
const INK = '#1b1035';
const uri = (svg) => 'data:image/svg+xml;base64,' + Buffer.from(svg).toString('base64');
const icon = (n) => uri(fs.readFileSync(path.join(repo, 'assets/ui/icons', n + '.svg')));
const IC = Object.fromEntries(
  ['power', 'energy', 'ball', 'upgrades', 'moves', 'venues', 'lockin', 'rewards', 'trophy', 'gem', 'gear', 'headphones', 'megaphone', 'check', 'locked', 'lungs']
    .map((n) => [n, icon(n)]));
const BG = 'data:image/jpeg;base64,' + fs.readFileSync(path.join(here, 'bg-party.jpg')).toString('base64');

// ---- item art (stand-ins for the final illustrations / 3D previews) ----
const sp = (x, y, r, f = '#fff') => `<path d="M${x} ${y - r}Q${x} ${y} ${x + r} ${y}Q${x} ${y} ${x} ${y + r}Q${x} ${y} ${x - r} ${y}Q${x} ${y} ${x} ${y - r}Z" fill="${f}"/>`;
const BALL = {
  worn: { c: ['#d99a6c', '#a8623a', '#6e3a1c'] }, street: { c: ['#ffc07a', '#ff7a1a', '#c84300'] },
  leather: { c: ['#ffd9a0', '#e08a3c', '#9a4f14'] }, chrome: { c: ['#ffffff', '#b9c4dd', '#56628a'] },
  gold: { c: ['#fff7b0', '#ffcc22', '#c27a00'] }, inferno: { c: ['#ffd36b', '#ff5a1f', '#b3140a'] },
  frost: { c: ['#f2fdff', '#7fdcff', '#2a7fe0'] }, plasma: { c: ['#ffc4ff', '#e040ff', '#7a12c8'] },
  galaxy: { c: ['#9a7bff', '#4a22b8', '#1c0d5c'], seam: '#cdb8ff' }, hole: { c: ['#3a2a55', '#120a22', '#000000'], seam: '#ff9a3c' },
  sun: { c: ['#ffffff', '#ffe14a', '#ff9a00'] }, pure: { c: ['#ffffff', '#d8fbff', '#7fe8ff'], seam: '#27b7e8' },
};
function ballSvg(k, flat = false) {
  const [l, b, d] = BALL[k].c, seam = BALL[k].seam || INK;
  let back = '', front = '';
  if (k === 'worn') front = `<g stroke="${INK}" stroke-width="3" fill="#f3e2c6"><rect x="70" y="72" width="26" height="12" rx="4" transform="rotate(-25 83 78)"/><rect x="77" y="65" width="12" height="26" rx="4" transform="rotate(-25 83 78)"/></g><g stroke="#5a2c12" stroke-width="3" stroke-linecap="round" opacity=".7"><path d="M34 80l10 6M30 90l8 4M46 96l6 2"/></g>`;
  if (k === 'chrome') front = `<path d="M22 58Q64 40 106 58" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".9"/><path d="M26 78Q64 94 102 78" fill="none" stroke="#39446b" stroke-width="5" stroke-linecap="round" opacity=".5"/>` + sp(96, 30, 11);
  if (k === 'gold') front = sp(98, 28, 13) + sp(26, 92, 8) + sp(104, 84, 6);
  if (k === 'inferno') back = `<g stroke="${INK}" stroke-width="6" stroke-linejoin="round"><path d="M64 0Q84 22 76 40Q100 20 104 44Q122 40 112 70L16 70Q6 40 24 44Q26 22 50 40Q44 20 64 0Z" fill="#ff7a1a"/></g><path d="M64 16Q76 30 70 44Q88 34 90 52L38 52Q40 34 58 44Q54 30 64 16Z" fill="#ffe14a"/>`;
  if (k === 'frost') { back = `<g fill="#d8f6ff" stroke="${INK}" stroke-width="6" stroke-linejoin="round"><path d="M64 2L76 30L52 30Z"/><path d="M108 20L100 48L86 32Z"/><path d="M20 20L42 32L28 48Z"/><path d="M124 64L100 76L100 52Z"/><path d="M4 64L28 52L28 76Z"/></g>`; front = sp(92, 34, 9) + `<g fill="#fff"><circle cx="34" cy="86" r="3"/><circle cx="46" cy="98" r="2.5"/><circle cx="90" cy="92" r="3"/></g>`; }
  if (k === 'plasma') { back = `<circle cx="64" cy="64" r="61" fill="#ff7bff" opacity=".5"/>`; front = `<g fill="none" stroke="#fff" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"><path d="M30 44l12 6-6 8 14 6"/><path d="M82 78l10 4-6 8 12 6"/></g>` + sp(94, 32, 9); }
  if (k === 'galaxy') front = `<g fill="#fff"><circle cx="40" cy="44" r="3"/><circle cx="86" cy="38" r="2.5"/><circle cx="92" cy="84" r="3"/><circle cx="44" cy="92" r="2"/><circle cx="66" cy="72" r="2"/></g><path d="M30 78Q64 52 98 62" fill="none" stroke="#ff9cf0" stroke-width="5" stroke-linecap="round" opacity=".7"/>` + sp(98, 28, 8);
  if (k === 'hole') { back = `<ellipse cx="64" cy="66" rx="60" ry="19" fill="none" stroke="${INK}" stroke-width="16" transform="rotate(-18 64 66)"/><ellipse cx="64" cy="66" rx="60" ry="19" fill="none" stroke="#ff9a3c" stroke-width="8" transform="rotate(-18 64 66)"/>`; front = `<path d="M8 84Q64 100 120 48" fill="none" stroke="${INK}" stroke-width="13" stroke-linecap="round"/><path d="M8 84Q64 100 120 48" fill="none" stroke="#ffd36b" stroke-width="6" stroke-linecap="round"/>`; }
  if (k === 'sun') { let r = ''; for (let i = 0; i < 12; i++) { const a = i * 30 * Math.PI / 180, p = (rr, da) => `${(64 + rr * Math.cos(a + da)).toFixed(1)} ${(64 + rr * Math.sin(a + da)).toFixed(1)}`; r += `<path d="M${p(48, -0.16)}L${p(63, 0)}L${p(48, 0.16)}Z"/>`; } back = `<g fill="#ffb300" stroke="${INK}" stroke-width="5" stroke-linejoin="round">${r}</g>`; front = sp(94, 32, 10); }
  if (k === 'pure') { back = `<circle cx="64" cy="64" r="61" fill="#8ff0ff" opacity=".55"/>`; front = sp(96, 30, 11) + sp(30, 94, 8) + sp(100, 92, 6); }
  const face = flat
    ? `<clipPath id="c"><circle cx="64" cy="64" r="50"/></clipPath><circle cx="64" cy="64" r="50" fill="${d}"/><circle cx="55" cy="53" r="52" fill="${b}" clip-path="url(#c)"/>`
    : `<radialGradient id="g" cx=".34" cy=".28" r=".85"><stop offset="0" stop-color="${l}"/><stop offset=".55" stop-color="${b}"/><stop offset="1" stop-color="${d}"/></radialGradient><circle cx="64" cy="64" r="50" fill="url(#g)"/>`;
  return uri(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">${back}<circle cx="64" cy="64" r="50" fill="${INK}" stroke="${INK}" stroke-width="12"/>${face}<g fill="none" stroke="${seam}" stroke-width="4.5" stroke-linecap="round"><path d="M64 14V114"/><path d="M14 64H114"/><path d="M30 26Q50 64 30 102"/><path d="M98 26Q78 64 98 102"/></g>${front}<ellipse cx="44" cy="36" rx="14" ry="8" transform="rotate(-30 44 36)" fill="#fff" opacity="${flat ? 0.92 : 0.6}"/></svg>`);
}
function moveSvg(k) {
  const O = `stroke="${INK}" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"`;
  const bm = (x, y, r) => `<circle cx="${x}" cy="${y}" r="${r}" fill="#ff8a1f" ${O}/><path d="M${x - r} ${y}H${x + r}M${x} ${y - r}V${y + r}" fill="none" stroke="${INK}" stroke-width="3"/>`;
  const art = {
    cross: `<path d="M12 40H70V22L112 50L70 78V60H12Z" fill="#33d6ff" ${O}/><path d="M116 76H58V58L16 86L58 114V96H116Z" fill="#ff3fae" ${O}/>`,
    spin: `<path d="M64 12A52 52 0 1 1 18 44" fill="none" stroke="${INK}" stroke-width="22" stroke-linecap="round"/><path d="M64 12A52 52 0 1 1 18 44" fill="none" stroke="#33d6ff" stroke-width="11" stroke-linecap="round"/><path d="M2 52L30 22L40 62Z" fill="#33d6ff" ${O}/>` + bm(64, 66, 22),
    ankle: `<path d="M8 108L40 98L58 112L86 100L120 110" fill="none" stroke="${INK}" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/><path d="M74 6L28 66H56L42 122L100 50H70Z" fill="#ffd51f" ${O}/>`,
    windmill: `<path d="M22 70A46 46 0 0 1 106 70" fill="none" stroke="${INK}" stroke-width="16" stroke-linecap="round"/><path d="M22 70A46 46 0 0 1 106 70" fill="none" stroke="#33d6ff" stroke-width="7" stroke-linecap="round" stroke-dasharray="2 14"/>` + bm(64, 36, 22) + `<ellipse cx="64" cy="98" rx="36" ry="11" fill="none" stroke="${INK}" stroke-width="15"/><ellipse cx="64" cy="98" rx="36" ry="11" fill="none" stroke="#ff3b4f" stroke-width="7"/><path d="M36 104L46 124M56 108L58 126M72 108L70 126M92 104L82 124" stroke="#fff" stroke-width="4" stroke-linecap="round"/>`,
    tornado: [[64, 22, 50, 13, '#eaf4ff'], [58, 46, 39, 11, '#cfe2f8'], [68, 68, 28, 10, '#b4cdee'], [60, 88, 18, 8, '#9ab8e2'], [66, 106, 9, 6, '#86a6d6']].map(([x, y, rx, ry, f]) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${f}" ${O}/>`).join('') + bm(106, 76, 13),
    meteor: `<path d="M8 10Q78 14 112 70Q116 110 80 116Q30 84 8 10Z" fill="#ff5a1f" ${O}/><path d="M26 26Q74 34 98 74Q94 98 78 100Q46 76 26 26Z" fill="#ffd51f"/>` + bm(84, 88, 24),
    galaxy: `<ellipse cx="64" cy="66" rx="58" ry="18" fill="none" stroke="${INK}" stroke-width="16" transform="rotate(-20 64 66)"/><ellipse cx="64" cy="66" rx="58" ry="18" fill="none" stroke="#ffcf6b" stroke-width="7" transform="rotate(-20 64 66)"/><circle cx="64" cy="64" r="32" fill="#8b4dff" ${O}/><path d="M38 76Q64 60 92 50" fill="none" stroke="#cfa4ff" stroke-width="6" stroke-linecap="round"/>` + sp(104, 24, 11) + sp(20, 34, 8) + sp(108, 100, 7),
    ascend: `<ellipse cx="64" cy="18" rx="26" ry="8" fill="none" stroke="${INK}" stroke-width="13"/><ellipse cx="64" cy="18" rx="26" ry="8" fill="none" stroke="#ffd51f" stroke-width="6"/><path d="M50 62Q20 28 4 62Q20 62 22 76Q34 70 40 84Q46 78 52 86Z" fill="#fff" ${O}/><path d="M78 62Q108 28 124 62Q108 62 106 76Q94 70 88 84Q82 78 76 86Z" fill="#fff" ${O}/>` + bm(64, 74, 24),
  }[k];
  return uri(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">${art}</svg>`);
}

// ---- the mock state: wallet 6.1B, balls 1-3 owned, Chrome in hand, Solid Gold next ----
const BALLS = [
  ['worn', 'Worn Rubber', 1, ''], ['street', 'Street Ball', 2, '1.2K'], ['leather', 'Indoor Leather', 4, '1.8M'], ['chrome', 'Chrome', 8, '260M'],
  ['gold', 'Solid Gold', 16, '5.7B'], ['inferno', 'Inferno', 35, '140B'], ['frost', 'Frostbite', 80, '6T'], ['plasma', 'Plasma', 180, '240T'],
  ['galaxy', 'Galaxy', 420, '9.6Qa'], ['hole', 'Black Hole', 1000, '420Qa'], ['sun', 'The Sun', 2500, '18Qi'], ['pure', 'Pure HUSS', 7000, '840Qi'],
].map(([k, name, mult, cost], i) => ({ k, name, mult, cost, n: i + 1, state: i < 3 ? 'owned' : i === 3 ? 'hand' : i === 4 ? 'next' : 'locked' }));
const B = (k, flat) => ballSvg(k, flat);
const img = (src, cls = 'ic') => `<img class="${cls}" src="${src}" alt="">`;

// =================== DIRECTION 1 · GLAZE ===================
function glaze() {
  const nb = (ic, lb) => `<button class="nb cand blue">${img(IC[ic])}<span class="lb o2">${lb}</span></button>`;
  const pb = (ic, lb, dot) => `<button class="pb cand green">${img(IC[ic])}<span class="lb o3">${lb}</span>${dot ? `<i class="dot o2">${dot}</i>` : ''}</button>`;
  const hud = `<section class="board hud g bgp" >
  <div class="nav">${nb('venues', 'VENUES')}${nb('lockin', 'LOCK IN')}
    <button class="nb wide cand blue">${img(IC.rewards)}<span class="lb o2">REWARDS</span><span class="sub">GIFT READY!</span><i class="dot o2">!</i></button>
    ${nb('gear', 'SETTINGS')}${nb('gem', 'SHOP')}</div>
  <div class="status"><div class="power">${img(IC.power)}<b class="o3">2.4M</b><span class="cp">HUSS POWER</span></div>
    <div class="rank">${img(IC.trophy)}<span class="o2">DIALED</span><i><u></u></i></div></div>
  <div class="goal">${img(IC.headphones)}<small>YOU'RE ON THE LIST</small><b class="o2">OVERTIME</b><em>x3 HUSS POWER »</em></div>
  <div class="boosts"><div class="boost">${img(IC.megaphone)}<b>x2</b><small>9:01</small></div><div class="boost c">${img(IC.energy)}<b>x2</b><small>4:06</small></div></div>
  <div class="prog">${pb('upgrades', 'UPGRADES', '4')}${pb('ball', 'BALLS')}${pb('moves', 'MOVES')}</div>
  <div class="actions"><button class="show cand pink"><span class="tab gr">+4M</span>${img(IC.venues)}<span class="lb o2">SHOW OFF</span><kbd>E</kbd></button>
    <button class="huss"><span class="tab">FULL</span><span class="t o3">HUSS!</span><kbd>F</kbd></button></div>
  <div class="energy"><div class="tube"><u></u><b class="o3">FULL!</b></div>${img(IC.energy)}<span class="cp">HUSS ENERGY</span></div>
  <div class="tag">MOCKUP · DIRECTION 1</div></section>`;

  const tag = (b) => b.state === 'owned' ? `<span class="tg">${img(IC.check, '')}OWNED</span>` : b.state === 'hand' ? `<span class="tg">IN HAND</span>`
    : b.state === 'next' ? `<span class="tg">${img(IC.power, '')}${b.cost}</span>` : `<span class="tg">${img(IC.locked, '')}${b.cost}</span>`;
  const cells = BALLS.map((b) => `<div class="cell ${b.state}${b.state === 'next' ? ' sel' : ''}"><span class="mx">×${b.mult}</span>${img(B(b.k), 'b')}<span class="nm">${b.name.toUpperCase()}</span>${tag(b)}</div>`).join('');
  const panel = `<section class="board dim g bgp" ><div class="panel">
  <div class="ptitle cand orange">${img(IC.ball)}<span class="o3">BASKETBALLS</span></div>
  <button class="pclose cand red"><span class="o2">✕</span></button>
  <div class="wallet">${img(IC.power)}<b class="o2">6.1B</b><small>HUSS POWER</small></div>
  <div class="phint">Every ball multiplies every HUSS.<br>Your best one is always in your hands.</div>
  <div class="hero"><div class="stage">${img(B('gold'), 'big')}</div>
    <div class="mult cand gold o3">×16<small>HUSS</small></div>
    <div class="nm">SOLID GOLD</div><div class="fl">Weighs 400 pounds. Great for the lungs.</div>
    <div class="cmp">×8 now <span>»</span> <b>×16</b> twice the HUSS</div>
    <button class="cta btn cand green">${img(IC.power)}<span class="o3">5.7B</span><small>BUY</small></button></div>
  <div class="grid">${cells}</div></div></section>`;

  const comp = `<section class="board comp g">
  <div class="col c1"><h4>A BUTTON, FOUR WAYS</h4><div class="states">
    <div class="st"><button class="btn cand green">${img(IC.power)}<span class="o2">BUY</span></button><small>REST</small></div>
    <div class="st"><button class="btn cand green hov">${img(IC.power)}<span class="o2">BUY</span></button><small>HOVER · lifts, grows 7%, tilts</small></div>
    <div class="st"><button class="btn cand green prs">${img(IC.power)}<span class="o2">BUY</span></button><small>PRESS · squashes in 70 ms</small></div>
    <div class="st"><button class="btn cand off">${img(IC.locked)}<span class="o2">13.2M</span></button><small>CAN'T AFFORD · no gloss</small></div></div>
    <p class="note"><b>Jelly.</b> Release springs back over 380 ms and overshoots once. Hover them in the live page.</p></div>
  <div class="col c2"><h4>UPGRADE CARD</h4><div class="ucard"><div class="tile cand pink">${img(IC.lungs)}</div><span class="lv">Lv 40</span>
    <div class="nm">LUNG POWER</div><div class="ds">HUSS Energy from every HUSS</div>
    <div class="dl">+1.91K » <b class="o2">+2.11K</b></div>
    <div class="bar"><u></u><em>40 / 250</em></div>
    <button class="btn cand green">${img(IC.power)}<span class="o2">132M</span></button></div>
    <p class="note"><b>The next value is the loud part.</b> On BUY the card pops, the level bar fills with a bounce and "+1" rises off the button.</p></div>
  <div class="col c3"><h4>MOVE CARD</h4><div class="mcard"><span class="no o2">5</span><span class="rb cand gold o2">NEXT MOVE</span>
    <div class="art">${img(moveSvg('tornado'))}</div><div class="nm o3">TORNADO<br>HANDLES</div>
    <div class="chips"><span><b class="o2">×4.2</b>POWER</span><span><b class="o2">×40</b>REACH</span></div>
    <button class="btn cand green">${img(IC.power)}<span class="o2">1.7B</span></button></div>
    <p class="note"><b>Every move gets its own art</b> on a turning sunburst (in the game: your avatar doing the move).</p></div>
  <div class="col c4"><h4>UNLOCK MOMENT</h4><div class="unlock">${img(B('gold'), 'big')}<div class="rib cand pink o2">NEW BASKETBALL!</div><div class="nm o3">SOLID GOLD</div></div>
    <p class="note"><b>The item is the announcement.</b> It bounces in on rays, then flies to the BALLS button.</p></div>
  </section>`;
  return { hud, panel, comp };
}

// =================== DIRECTION 2 · SLAM ===================
function slam() {
  const nb = (ic, lb) => `<button class="nb slab blue">${img(IC[ic], 'ic hard')}<span class="lb o2">${lb}</span></button>`;
  const pb = (ic, lb, dot) => `<button class="pb slab green str"><span class="bdg">${img(IC[ic])}</span><span class="lb o3">${lb}</span>${dot ? `<i class="dot">${dot}</i>` : ''}</button>`;
  let pts = ''; for (let i = 0; i < 36; i++) { const a = i * 10 * Math.PI / 180, r = i % 2 ? 78 : 97; pts += `${(98 + r * Math.cos(a)).toFixed(1)},${(98 + r * Math.sin(a)).toFixed(1)} `; }
  const burst = `<svg class="burst" viewBox="0 0 196 196"><polygon points="${pts}" fill="#ffd51f" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/></svg>`;
  const hud = `<section class="board hud s bgp" >
  <div class="nav">${nb('venues', 'VENUES')}${nb('lockin', 'LOCK IN')}
    <button class="nb wide slab blue str">${img(IC.rewards, 'ic hard')}<span class="lb o2">REWARDS</span><span class="sub">GIFT READY!</span><i class="dot">!</i></button>
    ${nb('gear', 'SETTINGS')}${nb('gem', 'SHOP')}</div>
  <div class="status"><div class="power slab navy">${img(IC.power, 'ic hard')}<b class="o3">2.4M</b><span class="cp">HUSS POWER</span></div>
    <div class="rank slab navy">${img(IC.trophy)}<span class="o2">DIALED</span><i><u class="on"></u><u></u><u></u><u></u><u></u></i></div></div>
  <div class="goal slab navy">${img(IC.headphones, 'ic hard')}<small>YOU'RE ON THE LIST</small><b class="o2">OVERTIME</b><em>x3 HUSS POWER ›››</em></div>
  <div class="boosts"><div class="boost slab navy">${img(IC.megaphone)}<b>x2</b><small>9:01</small></div><div class="boost c slab navy">${img(IC.energy)}<b>x2</b><small>4:06</small></div></div>
  <div class="prog">${pb('upgrades', 'UPGRADES', '4')}${pb('ball', 'BALLS')}${pb('moves', 'MOVES')}</div>
  <div class="actions"><button class="show slab pink"><span class="tab gr">+4M</span><span class="lb o3">SHOW<br>OFF!</span>${img(IC.venues, 'ic hard')}<kbd>E</kbd></button>
    <button class="huss">${burst}<span class="disc"></span><span class="tab">FULL</span><span class="t o3">HUSS!</span><kbd>F</kbd></button></div>
  <div class="energy"><div class="tube"><u></u></div><b class="o3">FULL!</b><span class="bdg">${img(IC.energy)}</span><span class="cp">HUSS ENERGY</span></div>
  <div class="tag">MOCKUP · DIRECTION 2</div></section>`;

  const st = (b) => b.state === 'owned' ? `<span class="st own">${img(IC.check, '')}OWNED</span>` : b.state === 'hand' ? `<span class="st hand o2">IN HAND</span>`
    : b.state === 'next' ? `<span class="st buy o2">${img(IC.power, '')}${b.cost}</span>` : `<span class="st lock o2">${img(IC.locked, '')}${b.cost}</span>`;
  const rows = BALLS.slice(2, 8).map((b) => `<div class="row slab cream${b.state === 'next' ? ' sel' : ''}${b.state === 'locked' ? ' locked' : ''}"><span class="n">${String(b.n).padStart(2, '0')}</span>${img(B(b.k, true), 'b hard')}<span class="nm">${b.name.toUpperCase()}</span><span class="mx">×${b.mult}<small>HUSS</small></span>${st(b)}</div>`).join('');
  const panel = `<section class="board dim s bgp" ><div class="panel">
  <div class="pin"><div class="hbg"></div></div>
  <div class="ptitle">${img(IC.ball, 'ic hard')}<span>BASKETBALLS</span></div>
  <button class="pclose slab red"><span class="o2">✕</span></button>
  <div class="wallet slab navy">${img(IC.power)}<b class="o2">6.1B</b></div>
  <div class="hero"><div class="lines"></div>${img(B('gold', true), 'big')}<div class="mult o3">×16</div><div class="multcap">EVERY HUSS</div>
    <div class="nm o3">SOLID GOLD</div><div class="fl">Weighs 400 pounds. Great for the lungs.</div>
    <button class="cta btn slab green">${img(IC.power, 'ic hard')}<span class="o3">5.7B</span><small>BUY</small></button></div>
  <div class="cols"><span>#</span><span></span><span>BALL</span><span>EVERY HUSS</span><span>PRICE</span></div>
  <div class="roster">${rows}</div><div class="scroll"><u></u></div></div></section>`;

  let seg = ''; for (let i = 0; i < 8; i++) seg += `<u${i < 1 ? ' class="on"' : ''}></u>`;
  const comp = `<section class="board comp s">
  <div class="col c1"><h4>A BUTTON, FOUR WAYS</h4><div class="states">
    <div class="st"><button class="btn slab green">${img(IC.power, 'ic hard')}<span class="o2">BUY</span></button><small>REST</small></div>
    <div class="st"><button class="btn slab green hov">${img(IC.power, 'ic hard')}<span class="o2">BUY</span></button><small>HOVER · lifts off its shadow</small></div>
    <div class="st"><button class="btn slab green prs">${img(IC.power, 'ic hard')}<span class="o2">BUY</span></button><small>PRESS · slams down in 50 ms</small></div>
    <div class="st"><button class="btn slab off">${img(IC.locked, 'ic hard')}<span class="o2">13.2M</span></button><small>CAN'T AFFORD</small></div></div>
    <p class="note"><b>Punch.</b> Release snaps back in 160 ms with one overshoot. Hover them in the live page.</p></div>
  <div class="col c2"><h4>UPGRADE ROW</h4><div class="ucard"><div class="body slab cream"></div><div class="lvb slab pink"><small>LEVEL</small><b class="o2">40</b></div>${img(IC.lungs, 'tic hard')}
    <div class="nm">LUNG POWER</div><div class="dl">+1.91K › <b>+2.11K</b><small>/ HUSS</small></div>
    <div class="seg">${seg}</div>
    <button class="btn slab green">${img(IC.power, 'ic hard')}<span class="o2">132M</span></button></div>
    <p class="note"><b>The level and the change are the headline.</b> On BUY the row shakes for three frames, the number rolls and a segment snaps on.</p></div>
  <div class="col c3"><h4>MOVE CARD</h4><div class="mcard"><div class="body slab purple"></div>${img(moveSvg('tornado'), 'ic art')}<div class="no">05</div>
    <div class="nm o3">TORNADO<br>HANDLES</div>
    <div class="bars"><div><span>POWER</span><i><u style="width:35%"></u></i><b class="o2">×4.2</b></div><div><span>REACH</span><i><u style="width:52%"></u></i><b class="o2">×40</b></div></div>
    <button class="btn slab green">${img(IC.power, 'ic hard')}<span class="o2">1.7B</span></button></div>
    <p class="note"><b>A fight card.</b> The art leans out of its frame; stats are meters you can compare at a glance.</p></div>
  <div class="col c4"><h4>UNLOCK MOMENT</h4><div class="unlock">${img(B('gold', true), 'big')}<div class="stamp">UNLOCKED!</div><div class="nm o3">SOLID GOLD</div></div>
    <p class="note"><b>A stamp slams down</b> with a three-frame shake; the name wipes in on a slanted band.</p></div>
  </section>`;
  return { hud, panel, comp };
}

// =================== DIRECTION 3 · FOIL ===================
const FRAME = {
  worn: ['linear-gradient(160deg,#e6b48a,#a8623a 40%,#f0c9a4 60%,#7a4526)', '#fff3e4', '#c98a5a'],
  street: ['linear-gradient(160deg,#ffd07a,#ff8a1f 40%,#ffe0a8 60%,#e05a00)', '#fff6dc', '#ff9a3c'],
  leather: ['linear-gradient(160deg,#ffe0b0,#d98a3c 40%,#ffe9c8 60%,#a85a1c)', '#fff3dc', '#e0a060'],
  chrome: ['linear-gradient(160deg,#ffffff,#9aa7c7 38%,#f4f7ff 58%,#6f7ba3)', '#ffffff', '#8f9cc4'],
  gold: ['linear-gradient(160deg,#fff7b0,#ffb300 38%,#fff3a0 58%,#e08a00)', '#fffbe0', '#ffc81f'],
  inferno: ['linear-gradient(160deg,#ffd36b,#ff3b1f 40%,#ffb14a 60%,#b3140a)', '#fff0c0', '#ff5a1f'],
  frost: ['linear-gradient(160deg,#f2fdff,#59c8ff 40%,#e9fbff 60%,#2a7fe0)', '#ffffff', '#7fdcff'],
};
function foil() {
  const nb = (cls, ic, lb, extra = '') => `<button class="nb n-${cls} gem blue">${img(IC[ic])}<span class="lb o2">${lb}</span>${extra}</button>`;
  const pb = (ic, lb, dot) => `<button class="pb gem green trim"><span class="coin">${img(IC[ic])}</span><span class="lb o3">${lb}</span>${dot ? `<i class="dot"><span>${dot}</span></i>` : ''}</button>`;
  const hud = `<section class="board hud f bgp" >
  <div class="nav">${nb('venues', 'venues', 'VENUES')}${nb('lockin', 'lockin', 'LOCK IN')}${nb('rewards', 'rewards', 'REWARDS', '<i class="dot"><span>!</span></i>')}
    <button class="nb n-shop gem trim shine"><i class="sp" style="left:12px;top:16px"></i><i class="sp s2" style="right:12px;top:74px"></i><i class="sp s3" style="left:20px;top:108px"></i>${img(IC.gem)}<span class="lb o2">SHOP</span><span class="sub">GAME PASSES</span></button>
    ${nb('settings', 'gear', 'SETTINGS')}</div>
  <div class="status"><div class="power"><span class="med">${img(IC.power)}</span><b class="au" data-t="2.4M">2.4M</b><span class="cp">HUSS POWER</span></div>
    <div class="rank">${img(IC.trophy)}<span>DIALED</span><i><u></u></i></div></div>
  <div class="goal">${img(IC.headphones)}<small>YOU'RE ON THE LIST</small><b>OVERTIME</b><em>x3 HUSS POWER »</em></div>
  <div class="boosts"><div class="boost">${img(IC.megaphone)}<b>x2</b><small>9:01</small></div><div class="boost c">${img(IC.energy)}<b>x2</b><small>4:06</small></div></div>
  <div class="prog">${pb('upgrades', 'UPGRADES', '4')}${pb('ball', 'BALLS')}${pb('moves', 'MOVES')}</div>
  <div class="actions"><button class="show gem pink trim"><span class="tab gr">+4M</span>${img(IC.venues)}<span class="lb o2">SHOW OFF</span><kbd>E</kbd></button>
    <button class="huss"><i class="sp" style="left:20px;top:26px"></i><i class="sp s2" style="right:22px;top:104px"></i><span class="tab">FULL</span><span class="t o3">HUSS!</span><kbd>F</kbd></button></div>
  <div class="energy"><div class="tube"><u></u><b class="o2">FULL!</b></div><span class="med">${img(IC.energy)}</span><span class="cp">HUSS ENERGY</span></div>
  <div class="tag">MOCKUP · DIRECTION 3</div></section>`;

  const card = (b, extra = '') => {
    const [frame, glow, deep] = FRAME[b.k];
    const no = `<span class="no">${String(b.n).padStart(2, '0')} / 12</span>`;
    const style = `style="--frame:${frame};--glow:${glow};--deep:${deep}"`;
    if (b.back) return `<div class="fcard back">${no}<div class="q o3">?</div><div class="nm">${b.name.toUpperCase()}</div><div class="stt lock o2">${img(IC.locked, '')}${b.cost}</div></div>`;
    const win = `<div class="win">${img(B(b.k), 'b')}</div><div class="nm o2${b.name.length > 11 ? " long" : ""}">${b.name.toUpperCase()}</div><div class="mx au" data-t="×${b.mult}">×${b.mult}</div>`;
    if (b.state === 'next') return `<div class="fcard sel" ${style}>${no}<i class="sp" style="left:-10px;top:36px"></i><i class="sp s2" style="right:-12px;top:120px"></i><i class="sp s3" style="right:18px;top:-12px"></i>${win}<div class="fl">Weighs 400 pounds.<br>Great for the lungs.</div><div class="stt">YOUR NEXT BALL</div></div>`;
    if (b.state === 'owned') return `<div class="fcard" ${style}>${no}<span class="seal">${img(IC.check, '')}</span>${win}<div class="stt own">COLLECTED</div></div>`;
    if (b.state === 'hand') return `<div class="fcard" ${style}>${no}<span class="seal">${img(IC.check, '')}</span>${win}<div class="stt hand o2">IN HAND</div></div>`;
    return `<div class="fcard dimmed" ${style}>${no}${win}<div class="stt lock o2">${img(IC.locked, '')}${b.cost}</div></div>${extra}`;
  };
  const shelf = [BALLS[2], BALLS[3], BALLS[4], BALLS[5], { ...BALLS[6], back: true }].map((b) => card(b)).join('');
  let pips = ''; BALLS.forEach((b, i) => { pips += `<u class="${i === 4 ? 'cur' : i < 4 ? 'on' : ''}"></u>`; });
  const panel = `<section class="board dim f bgp" ><div class="panel">
  <i class="stud" style="left:18px;top:18px"></i><i class="stud" style="right:18px;top:18px"></i><i class="stud" style="left:18px;bottom:18px"></i><i class="stud" style="right:18px;bottom:18px"></i>
  <div class="ptitle gem orange trim">${img(IC.ball)}<span class="o3">BASKETBALLS</span></div>
  <button class="pclose gem red"><span class="o2">✕</span></button>
  <div class="coll"><small>COLLECTED</small><i><u></u></i><b class="o2">4 / 12</b></div>
  <div class="wallet">${img(IC.power)}<b class="o2">6.1B</b></div>
  <div class="shelf">${shelf}</div>
  <button class="arrow gem blue" style="left:16px"><span class="o2">‹</span></button><button class="arrow gem blue" style="right:16px"><span class="o2">›</span></button>
  <div class="pips">${pips}</div>
  <button class="cta btn gem green trim">${img(IC.power)}<span class="o3">5.7B</span><small>BUY</small></button>
  <div class="hintr">Every ball multiplies every HUSS.<br>Your best one is always in your hands.</div></div></section>`;

  const [gf, gg, gd] = FRAME.gold;
  const comp = `<section class="board comp f">
  <div class="col c1"><h4>A BUTTON, FOUR WAYS</h4><div class="states">
    <div class="st"><button class="btn gem green trim">${img(IC.power)}<span class="o2">BUY</span></button><small>REST</small></div>
    <div class="st"><button class="btn gem green trim hov">${img(IC.power)}<span class="o2">BUY</span></button><small>HOVER · lifts, a light sweeps over</small></div>
    <div class="st"><button class="btn gem green trim prs">${img(IC.power)}<span class="o2">BUY</span></button><small>PRESS · dips and flashes, 60 ms</small></div>
    <div class="st"><button class="btn gem off">${img(IC.locked)}<span class="o2">13.2M</span></button><small>CAN'T AFFORD</small></div></div>
    <p class="note"><b>Shine.</b> Release eases back in 240 ms with a small overshoot. Hover them in the live page.</p></div>
  <div class="col c2"><h4>UPGRADE PLAQUE</h4><div class="ucard"><div class="in"></div><div class="win">${img(IC.lungs)}</div><span class="lv">LV 40</span>
    <div class="nm">LUNG POWER</div><div class="ds">HUSS Energy from every HUSS</div>
    <div class="dl">+1.91K » <b>+2.11K</b></div>
    <div class="bar"><u></u><em>40 / 250</em></div>
    <button class="btn gem green trim">${img(IC.power)}<span class="o2">132M</span></button></div>
    <p class="note"><b>Each upgrade is a framed plaque.</b> On BUY a light sweeps the frame, the gold bar fills and sparkles pop.</p></div>
  <div class="col c3"><h4>MOVE CARD</h4><div class="mrow"><div class="fcard"><span class="no">05 / 08</span><div class="win">${img(moveSvg('tornado'), 'b')}</div>
      <div class="nm o2 long">TORNADO HANDLES</div><div class="st2 o2"><b>×4.2</b> POWER<br><b>×40</b> REACH</div><div class="stt lock o2" style="background:linear-gradient(#b0ff72,#3fcf2c)">${img(IC.power, '')}1.7B</div></div>
    <div class="side"><p class="note"><b>Moves are foil cards too:</b> one collection, one language. Later cards wait face-down.</p></div></div></div>
  <div class="col c4"><h4>UNLOCK MOMENT</h4><div class="unlock"><div class="fcard" style="--frame:${gf};--glow:${gg};--deep:${gd}"><div class="win">${img(B('gold'), 'b')}</div><div class="nm o2">SOLID GOLD</div><div class="mx au" data-t="×16">×16</div></div>
      <i class="sp" style="left:44px;top:40px"></i><i class="sp s2" style="right:40px;top:90px"></i><i class="sp s3" style="left:70px;top:200px"></i><i class="sp" style="right:60px;top:210px"></i>
      <div class="rib gem gold trim o2">NEW BASKETBALL!</div></div>
    <p class="note"><b>The card flips face-up</b> in a burst of light, then slides into the collection.</p></div>
  </section>`;
  return { hud, panel, comp };
}

// ---- pages ----
const css = (n) => fs.readFileSync(path.join(here, n + '.css'), 'utf8');
const FONTS = `<link rel="preconnect" href="https://fonts.googleapis.com"><link href="https://fonts.googleapis.com/css2?family=Bangers&family=Fredoka:wght@600;700&family=Luckiest+Guy&family=Montserrat:wght@700;800&family=Oswald:wght@600;700&family=Titan+One&display=block" rel="stylesheet">`;
const DIRS = [
  { id: 'glaze', n: 1, name: 'GLAZE', color: '#ffc81f', build: glaze, line: 'Courtside Candy, inflated. Soft wet gloss, sticker-outlined art that breaks out of its frame, and a stage where the item you are looking at is the star.' },
  { id: 'slam', n: 2, name: 'SLAM', color: '#ff3fae', build: slam, line: 'Courtside Candy at an angle. Everything leans forward: two flat tones with a hard edge, hard shadows, giant italic numbers. Streetball arcade.' },
  { id: 'foil', n: 3, name: 'FOIL', color: '#8fd8ff', build: foil, line: 'Courtside Candy as a collector\'s set. Gem-cut buttons with a bright bezel, a dark display case, and every ball and move a foil card.' },
];
const section = (d) => { const b = d.build(); return `<div class="dir" id="${d.id}"><div class="dirhead"><h2 style="color:${d.color}">${d.n} · ${d.name}</h2><p>${d.line}</p></div>
<div class="cap">The HUD (mid-game, on the party stage)</div>${b.hud}
<div class="cap">The Basketballs menu (Solid Gold is the next ball, and you can afford it)</div>${b.panel}
<div class="cap">Buttons, an upgrade, a move, an unlock</div>${b.comp}</div>`; };
const page = (title, body, extra = '') => `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${title}</title>${FONTS}<style>${css('base')}${css('glaze')}${css('slam')}${css('foil')}:root{--bgp:url(${BG})}${extra}</style></head><body>${body}</body></html>`;
for (const d of DIRS) fs.writeFileSync(path.join(here, d.id + '.html'), page('HUSS UI 2.0 · ' + d.name, `<div class="page">${section(d)}</div>`));
// The live page: boards scale to the window; the page itself never scrolls sideways.
const fit = `<script>(function(){function f(){var s=Math.min(1,(document.documentElement.clientWidth-24)/1408);document.querySelectorAll('.page').forEach(function(p){p.style.zoom=s})}f();addEventListener('resize',f)})()</script>`;
fs.writeFileSync(path.join(here, 'index.html'), page('HUSS UI Directions', `<div class="page">${DIRS.map(section).join('')}</div>${fit}`, 'body{overflow-x:hidden}'));
console.log('built', DIRS.map((d) => d.id).join(', '), '+ index.html', (fs.statSync(path.join(here, 'index.html')).size / 1024 | 0) + ' KB');

export { DIRS, IC, ballSvg, moveSvg, BALLS, BALL };
