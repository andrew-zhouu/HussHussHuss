// FOIL menus (round 3, design references): SHOW-OFF MOVES ("the marquee") and LOCK IN ("the
// ceremony"), built from the Basketballs Foil parts under the .fm scope. Every name, number and rule
// below is the game's own: ReplicatedStorage/Shared/Config.luau (Moves, REBIRTH_*, Transformations),
// Formulas.luau (rebirthMult, rebirthRequirement, transformation), ShopService.luau (buyMove,
// equipMove, rebirth) and the moves / lockin builders in StarterPlayerScripts/Client/UI/Panels.luau.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { IC } from '../mockups/build.mjs';
import { fmt } from '../round2/hybrid.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const repo = path.resolve(here, '../../../../../..');
const svg = (n) => 'data:image/svg+xml;base64,' + fs.readFileSync(path.join(repo, 'assets/ui/icons', n + '.svg')).toString('base64');
const I = { ...IC, crown: svg('crown'), whistle: svg('whistle'), star: svg('star'), venues: svg('venues'), arrow: svg('arrow'), close: svg('close') };
const ART = '../../art/png/';

// Config.Moves (power multiplies the payout, wow is "crowd reach" in the menu) + Moves.luau colours.
export const MOVES = [
  ['01_basic_crossover', 'Basic Crossover', 1, 1, 0, "Left. Right. That's it."],
  ['02_spin_cycle', 'Spin Cycle', 1.5, 2.5, 420, 'Spin until someone notices.'],
  ['03_ankle_breaker', 'Ankle Breaker', 2.1, 6, 230000, 'The floor moves. Not you.'],
  ['04_windmill_dunk', 'Windmill Dunk', 3, 15, 4e7, "There is no hoop here. Doesn't matter."],
  ['05_tornado_handles', 'Tornado Handles', 4.2, 40, 1.7e9, 'Weather warning issued.'],
  ['06_meteor_dunk', 'Meteor Dunk', 6, 110, 4.8e10, 'Re-entry from low orbit.'],
  ['07_galaxy_dribble', 'Galaxy Dribble', 8.5, 300, 1.9e12, 'Each bounce is a star being born.'],
  ['08_ascension', 'ASCENSION', 12, 900, 8.4e13, 'You are no longer at the party. You ARE the party.'],
].map(([a, n, p, w, c, d]) => ({ a, n, p, w, c, d }));
// light, base, dark, lip, window inner, window outer, the stage light (the game's move colour)
const FR = [
  ['#ffe2ad', '#ffaa46', '#d97812', '#7a3f00', '#fff7e8', '#ffd49a', '255,170,70'],
  ['#ccf6ff', '#5adcff', '#1d9bd4', '#0b4f78', '#f2fdff', '#a6ecff', '90,220,255'],
  ['#ffc6c6', '#ff5a5a', '#cc2a38', '#6e0c18', '#fff2f2', '#ffb2b2', '255,90,90'],
  ['#ffd59c', '#ff8c28', '#d25600', '#7a2e00', '#fff3e2', '#ffc78c', '255,140,40'],
  ['#e4fff1', '#8cf5bd', '#33bf80', '#136e45', '#f6fffa', '#bdf6da', '150,255,200'],
  ['#ffc4a4', '#ff6e28', '#c93a0a', '#701a00', '#fff1e6', '#ffb28c', '255,110,40'],
  ['#e0ccff', '#aa78ff', '#6a3dd4', '#33127c', '#f7f2ff', '#cfb7ff', '170,120,255'],
  ['#ffffff', '#fff1c0', '#e2bf5c', '#8a6410', '#ffffff', '#fff0b8', '255,244,200'],
];
const fr = (i) => { const [l, b, d, lip, wi, wo, lt] = FR[i]; return `--fl:${l};--fb:${b};--fd:${d};--flip:${lip};--wi:${wi};--wo:${wo};--lt:${lt}`; };
const mult = (x) => '×' + (Math.round(x * 100) / 100); // Format.mult, drawn with a real times sign
const two = (n) => String(n).padStart(2, '0');

// ShopService: buyMove buys Config.Moves[moveMax + 1] only, if power >= cost, and equips it at once;
// equipMove takes any id from 1 to moveMax. Panels.refresh names the states.
const mstate = (i, S) => { const id = i + 1; return id === S.move ? 'eq' : id <= S.max ? 'own' : id === S.max + 1 ? 'next' : 'lock'; };
const strip = (i, S) => {
  const st = mstate(i, S), m = MOVES[i];
  if (st === 'eq') return `<img src="${I.check}" alt=""><span class="o1">EQUIPPED</span>`;
  if (st === 'own') return `<img src="${I.check}" alt="">OWNED`;
  if (st === 'next') return `<img src="${I.power}" alt=""><span class="${S.wallet >= m.c ? 'o1' : ''}">${fmt(m.c)}</span>`;
  return `<img src="${I.locked}" alt="">${fmt(m.c)}`;
};

function action(S) {
  const i = S.sel, m = MOVES[i], st = mstate(i, S);
  if (st === 'eq') return `<div class="act plate eqp"><img class="ic" src="${I.check}" alt=""><span class="o2">EQUIPPED</span></div>`;
  if (st === 'own') return `<button type="button" class="cd purple act"><img class="ic" src="${I.moves}" alt=""><span class="o3">EQUIP</span></button>`;
  if (st === 'next' && S.wallet >= m.c) return `<button type="button" class="cd green act buy"><i class="swp"></i><img class="ic" src="${I.power}" alt=""><span class="o3">${fmt(m.c)}</span><small>BUY</small></button>`;
  if (st === 'next') return `<div class="cd grey act wait"><img class="ic" src="${I.power}" alt=""><span class="o3">${fmt(m.c)}</span><em>${fmt(m.c - S.wallet)} MORE HUSS POWER TO GO</em></div>`;
  return `<div class="act plate lck"><img class="ic" src="${I.locked}" alt=""><span>BUY ${MOVES[i - 1].n.toUpperCase()} FIRST</span></div>`;
}

export function moves({ phone = false, sel = 4, max = 4, move = 4, wallet = 6.1e9 } = {}) {
  const S = { sel, max, move, wallet }, W = phone ? 1277 : 1280, H = phone ? 590 : 720;
  const m = MOVES[sel], eq = MOVES[move - 1];
  const cards = MOVES.map((x, i) => `<button type="button" class="pc st-${mstate(i, S)}${S.wallet >= x.c && mstate(i, S) === 'next' ? ' can' : ''}${i === sel ? ' sel' : ''}" style="${fr(i)}" aria-label="${x.n}">
<span class="wn"></span><img class="art" src="${ART}${x.a}.png" alt=""><span class="no">${i + 1}</span>
<span class="nm o2">${x.n.toUpperCase()}</span><span class="ft">${strip(i, S)}</span><img class="lk" src="${I.locked}" alt=""></button>`).join('');
  const cmp = (now, v) => (sel + 1 === move ? 'EQUIPPED NOW' : `EQUIPPED: ${mult(now)}`);
  return `<section class="board b2 fm mv ${phone ? 'ph' : 'dk'} dim bgp" data-w="${W}" style="width:${W}px;height:${H}px"><div class="win">
<i class="tex"></i><i class="spot"></i><i class="hair"></i>
<div class="cd purple ttl" style="--lp:10px"><img class="ic" src="${I.moves}" alt=""><span class="o3">SHOW-OFF MOVES</span></div>
<div class="mt"><span class="ml">MOVES</span><span class="slots">${MOVES.map((x, i) => `<i class="slot${i < max ? ' on' : ''}${i === max ? ' nx' : ''}${i === sel ? ' cur' : ''}"></i>`).join('')}</span><b class="mc">${max}<small>/8</small></b></div>
<div class="wal"><img class="ic" src="${I.power}" alt=""><b class="o2">${fmt(wallet)}</b><small>HUSS POWER</small></div>
<button type="button" class="cd red cls" aria-label="Close"><span class="o2">✕</span></button>
<div class="stg st-${mstate(sel, S)}" style="${fr(sel)}"><i class="beam"></i><i class="glow"></i>
  <span class="sw"><i class="rays"></i></span><i class="disc"></i><img class="art" src="${ART}${m.a}.png" alt="">
  <span class="tag">MOVE ${sel + 1} OF 8</span>
  <span class="chip pw"><img class="ic" src="${I.power}" alt=""><b>${mult(m.p)}</b><small>POWER</small><em>${cmp(eq.p)}</em></span>
  <span class="chip cr"><img class="ic" src="${I.megaphone}" alt=""><b>${mult(m.w)}</b><small>CROWD REACH</small><em>${cmp(eq.w)}</em></span>
  <span class="nm o3">${m.n.toUpperCase()}</span><span class="ds">${m.d}</span>
</div>
${action(S)}
<div class="pg">${cards}</div>
<div class="hint">Bigger moves pay more and reach further into the crowd.</div>
</div></section>`;
}

// LOCK IN -------------------------------------------------------------------------------------------
const FORMS = [[0, 'Just A Guy'], [1, 'Sweatband Mode'], [2, 'Steam Lungs'], [3, 'Flame On'], [5, 'Thunder Chest'], [8, 'Halo Hooper'], [12, 'Final Form']];
const form = (r) => { let b = FORMS[0]; for (const f of FORMS) if (r >= f[0]) b = f; return b; }; // Formulas.transformation
const BASE = 7.5e10, GROWTH = 10; // Config.REBIRTH_BASE_REQUIREMENT, REBIRTH_REQUIREMENT_GROWTH
const figure = () => `<span class="fig"><i class="hd"></i><i class="tor"></i><i class="arm l"></i><i class="arm r"></i><i class="leg l"></i><i class="leg r"></i></span>`;

export function lockin({ phone = false, r = 0, run = 4.13e10, confirm = false } = {}) {
  const W = phone ? 1277 : 1280, H = phone ? 590 : 720;
  const req = BASE * GROWTH ** r, ok = run >= req, now = form(r), nxt = form(r + 1);
  const ratio = Math.min(1, run / req);
  const ladder = FORMS.map(([lv, n]) => {
    const c = lv <= r ? 'on' : nxt[0] === lv && nxt !== now ? 'nx' : 'off';
    return `<span class="md ${c}"><i class="coin"><b>${lv}</b></i><span class="mn">${n.toUpperCase()}</span></span>`;
  }).join('<i class="rung"></i>');
  const reached = FORMS.filter(([lv]) => lv <= r).length;
  const btn = !ok
    ? `<div class="lk-btn plate no"><img class="ic" src="${I.locked}" alt=""><span>LOCK IN</span><em>EARN ${fmt(req - run)} MORE THIS RUN</em></div>`
    : `<button type="button" class="cd red lk-btn${confirm ? ' again' : ''}"><i class="swp"></i><img class="ic" src="${I.lockin}" alt=""><span class="o3">${confirm ? 'TAP AGAIN!' : 'LOCK IN'}</span>${confirm ? '<i class="tmr"></i>' : ''}</button>`;
  const chip = (ic, t) => `<span class="it"><img src="${I[ic]}" alt="">${t}</span>`;
  return `<section class="board b2 fm li ${phone ? 'ph' : 'dk'}${ok ? ' ok' : ''}${confirm ? ' cf' : ''} dim bgp" data-w="${W}" style="width:${W}px;height:${H}px"><div class="win">
<i class="tex"></i><i class="spot"></i><i class="hair"></i><i class="flr"></i>
<div class="cd red ttl" style="--lp:10px"><img class="ic" src="${I.lockin}" alt=""><span class="o3">LOCK IN</span></div>
<button type="button" class="cd red cls" aria-label="Close"><span class="o2">✕</span></button>
<div class="lad"><span class="lc"><b>${reached}<small>/${FORMS.length}</small></b>FORMS</span><span class="rail">${ladder}</span></div>
<div class="ped now"><span class="pt">NOW</span><span class="bay"><i class="cone"></i><i class="base"></i>${figure()}</span><span class="fn">${now[1].toUpperCase()}</span></div>
<div class="ped nxt"><span class="pt">NEXT</span><span class="bay"><i class="cone"></i><i class="base"></i>${figure()}</span><span class="fn o2">${nxt[1].toUpperCase()}</span><span class="big">You also get bigger</span></div>
<div class="cen">
  <div class="hl o2">${r === 0 ? 'READY TO REALLY LOCK IN?' : 'LOCK-IN LEVEL ' + r}</div>
  <div class="sub">Start your training arc over and come back <b>permanently stronger</b>.</div>
  <div class="mx"><span class="a o3">×${1 + r}</span><i class="chev"><b></b><b></b><b></b></i><span class="b">×${2 + r}</span></div>
  <div class="cap">HUSS MULTIPLIER · FOR GOOD</div>
</div>
<div class="gk give"><span class="gh"><img src="${I.close}" alt="">RESETS</span><span class="row">${chip('power', 'HUSS POWER')}${chip('upgrades', 'UPGRADES')}${chip('ball', 'BASKETBALL')}${chip('moves', 'MOVES')}</span></div>
<div class="gk keep"><span class="gh"><img src="${I.check}" alt="">KEEPS</span><span class="row">${chip('venues', 'VENUES')}${chip('whistle', 'TRAINING ZONES')}${chip('crown', 'RANK')}${chip('trophy', 'STATS')}</span></div>
<div class="req"><img class="ic" src="${I.power}" alt=""><span class="bar"><i style="width:${(ratio * 100).toFixed(1)}%"></i><b class="o2">${fmt(run)} / ${fmt(req)} earned this run</b></span></div>
${btn}
</div></section>`;
}

export function boards() {
  return {
    moves: [moves(), 1280, 720],
    'moves-equip': [moves({ sel: 1 }), 1280, 720],
    'moves-equipped': [moves({ sel: 3 }), 1280, 720],
    'moves-locked': [moves({ sel: 6 }), 1280, 720],
    'moves-phone': [moves({ phone: true }), 1277, 590],
    lockin: [lockin(), 1280, 720],
    'lockin-ready': [lockin({ run: 8.26e10 }), 1280, 720],
    'lockin-confirm': [lockin({ run: 8.26e10, confirm: true }), 1280, 720],
    'lockin-phone': [lockin({ phone: true }), 1277, 590],
  };
}
