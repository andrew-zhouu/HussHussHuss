// MENUS (round 3, design reference): the five everyday menus in the bright Glaze mode, on the
// 1280 x 720 design canvas. boards() returns { name: [html, width, height] } for render3.mjs.
// Every name, line and number comes from the game: Config.luau, Formulas.luau, Panels.luau,
// Rewards.luau, RetentionService.luau, VenueUI.luau, Venues/TrainingZones/WorldSpec. The mock
// player state (levels, streak, best show-off, playtime) is set in MOCK below.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const repo = path.resolve(here, '../../../../../..');
const uri = (svg) => 'data:image/svg+xml;base64,' + Buffer.from(svg).toString('base64');
const cache = {};
const I = (n) => (cache[n] ??= uri(fs.readFileSync(n === 'shopbag' ? path.join(here, '../round2/art/shopbag.svg') : path.join(repo, 'assets/ui/icons', n + '.svg'))));
const img = (n, cls = 'ic') => `<img class="${cls}" src="${I(n)}" alt="">`;

// ---- the game's formatting (Format.luau) ----
const SUF = ['', 'K', 'M', 'B', 'T', 'Qa', 'Qi', 'Sx', 'Sp', 'Oc', 'No', 'Dc'];
const trim = (s) => (s.includes('.') ? s.replace(/0+$/, '').replace(/\.$/, '') : s);
export function num(n) {
  if (n < 1000) return n < 100 && n % 1 !== 0 ? trim((Math.floor(n * 10) / 10).toFixed(1)) : String(Math.floor(n));
  const tier = Math.floor(Math.log10(n) / 3);
  let s = n / 10 ** (tier * 3);
  if (s >= 1000) s = 999.99;
  const t = s >= 100 ? String(Math.floor(s)) : s >= 10 ? trim((Math.floor(s * 10) / 10).toFixed(1)) : trim((Math.floor(s * 100) / 100).toFixed(2));
  return t + SUF[tier];
}
const mult = (x) => 'x' + trim(x.toFixed(2));
const pct = (x) => trim((x * 100).toFixed(1)) + '%';
const dur = (s) => (s >= 3600 ? `${Math.floor(s / 3600)}h ${Math.floor((s % 3600) / 60)}m` : `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`);

// ---- the game's data (copied from Config.luau; the code is the authority) ----
const UPGRADES = [
  { id: 'lungs', name: 'Lung Power', desc: 'More HUSS Energy from every HUSS.', baseCost: 12, growth: 1.5, max: 250, icon: 'lungs', col: 'pink' },
  { id: 'capacity', name: 'Lung Capacity', desc: 'Hold more HUSS Energy for bigger show-offs.', baseCost: 16, growth: 1.5, max: 250, icon: 'battery', col: 'blue' },
  { id: 'auto', name: 'Auto-HUSS', desc: 'HUSS on your own, even while walking.', baseCost: 300, growth: 2, max: 20, icon: 'auto', col: 'purple' },
  { id: 'presence', name: 'Aura', desc: 'Inspire more partygoers and earn more per head.', baseCost: 150, growth: 1.8, max: 100, icon: 'aura', col: 'gold' },
  { id: 'showmanship', name: 'Showmanship', desc: 'Turn HUSS Energy into more HUSS Power.', baseCost: 200, growth: 1.8, max: 100, icon: 'mic', col: 'orange' },
  { id: 'focus', name: 'Lock-In Focus', desc: 'A bigger HUSS Energy bonus in every training zone.', baseCost: 600, growth: 2.2, max: 25, icon: 'focus', col: 'red' },
];
const PASSES = [
  { name: '2x HUSS Energy', icon: 'energy', col: 'cyan', desc: 'Every HUSS counts double. Forever.' },
  { name: '2x HUSS Power', icon: 'power', col: 'gold', desc: 'Double HUSS Power from every show-off. Forever.' },
  { name: 'Turbo Auto-HUSS', icon: 'timer', col: 'purple', desc: '+4 automatic HUSSes every second.' },
  { name: 'Giant Lungs', icon: 'battery', col: 'blue', desc: '2x Lung Capacity for massive show-offs.' },
  { name: 'VIP Hooper', icon: 'crown', col: 'pink', desc: '+25% HUSS Power, golden VIP aura and a VIP name tag.' },
];
const PRODUCTS = [
  { name: 'Energy Drink', icon: 'drink', col: 'cyan', desc: 'Instantly fill your HUSS Energy.' },
  { name: '2x Power (15 min)', icon: 'power', col: 'gold', desc: 'Double HUSS Power for 15 minutes.' },
  { name: '2x Energy (15 min)', icon: 'energy', col: 'cyan', desc: 'Double HUSS Energy for 15 minutes.' },
  { name: 'Pocket of Power', icon: 'moneybag', col: 'gold', desc: 'HUSS Power worth 10 of your best show-offs.' },
  { name: 'Vault of Power', icon: 'vault', col: 'gold', desc: 'HUSS Power worth 60 of your best show-offs.' },
  { name: 'Hype The Server', icon: 'megaphone', col: 'pink', desc: 'EVERYONE in the server gets 2x HUSS Power for 10 minutes.' },
];
const DAILY = [{ mult: 1.5 }, { mult: 2 }, { mult: 3 }, { mult: 4, boost: ['energy', 10] }, { mult: 6 }, { mult: 8 }, { mult: 15, boost: ['power', 20] }];
const DAILY_MIN = 60;
const GIFTS = [{ minutes: 3, mult: 1 }, { minutes: 8, mult: 2 }, { minutes: 15, mult: 3, boost: ['energy', 5] }, { minutes: 30, mult: 6 }, { minutes: 60, mult: 12, boost: ['power', 10] }];
const QUEST = { huss_big: { text: 'HUSS %d times', goal: 1500, reward: 10 }, show: { text: 'Show off %d times', goal: 8, reward: 5 }, inspire: { text: 'Inspire %d partygoers', goal: 120, reward: 6 } };
const CODES = { LOCKEDIN: { mult: 3, flat: 250, boost: ['power', 10] } };
const VENUES = [
  { id: 'party', name: 'THE PARTY', kind: 'House party', icon: 'party', noun: 'partygoers', crowd: 42, powerMult: 1, eventMult: 1.5, req: null,
    s: ['#ffb3e1', '#ff46aa', '#a3126a'], f: ['#ff8fd0', '#d61c86'] },
  { id: 'overtime', name: 'OVERTIME', kind: 'Nightclub', icon: 'headphones', noun: 'clubbers', crowd: 54, powerMult: 3, eventMult: 2, req: { totalPower: 15000, text: 'Earn 15K HUSS Power' },
    s: ['#ffe9a6', '#ffc446', '#b8640a'], f: ['#ffd877', '#d98a10'] },
];
const ZONES = [
  { name: 'LONELY COURT', blurb: 'Where it all started. Nobody else ever comes here.', col: 'orange', energyMult: 1.5, req: null },
  { name: 'ALLEY COURT', blurb: 'Behind OVERTIME, through the stage door. Performers only.', col: 'gold', energyMult: 2, req: 'Get on the OVERTIME guest list' },
];

// ---- Formulas.luau ----
const F = {
  cost: (u, lv) => Math.floor(u.baseCost * u.growth ** lv + 0.5),
  lungs: (l) => (1 + 0.25 * l) * 1.08 ** l,
  capacity: (l) => 30 * (1 + 0.25 * l) * 1.15 ** l,
  auto: (l) => (l <= 0 ? 0 : 0.5 + 0.25 * (l - 1)),
  npc: (l) => 0.03 + 0.003 * l,
  conv: (l) => 1 + 0.08 * l,
  train: (zm, l) => 1 + (zm - 1) * (1 + 0.2 * l),
};

// ---- the mock player: mid-game, Chrome in hand (x8), no LOCK IN yet, on the OVERTIME list ----
const MOCK = {
  wallet: 6.1e9,
  ballMult: 8,
  levels: { lungs: 45, capacity: 48, auto: 20, presence: 34, showmanship: 30, focus: 18 },
  bestShow: 1.2e8, // stats.bestShow: what daily, drills, gifts and codes are multiplied by
  streakDone: 3, // days 1-3 claimed, day 4 waiting today
  playSeconds: 11 * 60 + 20, // playtime today: gifts 1 and 2 opened, gift 3 at 15 min
};
const scaled = (m) => Math.floor(m * Math.max(DAILY_MIN, MOCK.bestShow));

// ---- the window ----
const X = String.fromCharCode(0x2715);
function win({ cls, w, h, top, title, icon, body, wallet = false, walletLeft = 0 }) {
  const left = Math.round((1280 - w) / 2);
  return `<section class="board b2 mn ${cls} dim bgp" data-w="1280" style="width:1280px;height:720px">
<div class="pn" style="left:${left}px;top:${top}px;width:${w}px;height:${h}px">
<div class="cd orange ttl">${img(icon)}<span class="o3">${title}</span></div>
<button type="button" class="cd red cls" aria-label="Close"><span class="o2">${X}</span></button>
${wallet ? `<div class="wal" style="left:${walletLeft}px;top:16px">${img('power')}<b class="o2">${num(MOCK.wallet)}</b><small>HUSS POWER</small></div>` : ''}
${body}
</div></section>`;
}
const boostChip = (b, cls = 'bst') => (b ? `<span class="chip ${b[0] === 'power' ? 'gold' : 'cyan'} ${cls}">${img(b[0], '')}2x ${b[0] === 'power' ? 'POWER' : 'ENERGY'} ${b[1]}m</span>` : '');

// ================= 1. UPGRADES =================
function upgradeCard(u) {
  const lv = MOCK.levels[u.id];
  const maxed = lv >= u.max;
  const frac = Math.max(0.04, lv / u.max);
  let was, now, unit;
  const g = MOCK.ballMult;
  if (u.id === 'lungs') [was, now, unit] = ['+' + num(F.lungs(lv) * g), '+' + num(F.lungs(lv + 1) * g), 'HUSS ENERGY<br>PER HUSS'];
  else if (u.id === 'capacity') [was, now, unit] = [num(F.capacity(lv) * g), num(F.capacity(lv + 1) * g), 'MAX<br>ENERGY'];
  else if (u.id === 'auto') [was, now, unit] = [num(F.auto(lv)) + '/s', num(F.auto(lv + 1)) + '/s', 'HUSSES<br>A SECOND'];
  else if (u.id === 'presence') [was, now, unit] = ['+' + pct(F.npc(lv)), '+' + pct(F.npc(lv + 1)), 'PER<br>PARTYGOER'];
  else if (u.id === 'showmanship') [was, now, unit] = [mult(F.conv(lv)), mult(F.conv(lv + 1)), 'HUSS<br>POWER'];
  else [was, now, unit] = [mult(F.train(2, lv)), mult(F.train(2, lv + 1)), 'IN THE<br>ALLEY COURT'];
  const cost = F.cost(u, lv);
  const can = MOCK.wallet >= cost;
  const fx = maxed
    ? `<div class="fx"><span class="cc gold"><span class="o2">${was}</span></span><em>MAXED OUT<br>${unit.replace('<br>', ' ')}</em></div>`
    : `<div class="fx"><span class="was">${was}</span><i>&raquo;</i><span class="cc green"><span class="o2">${now}</span></span><em>${unit}</em></div>`;
  const btn = maxed
    ? `<div class="plate goldp maxed">${img('star', '')}<span>MAXED</span></div>`
    : `<button type="button" class="cd ${can ? 'green' : 'grey'} buy">${img('power')}<span class="o2">${num(cost)}</span><small>${can ? 'BUY' : num(cost - MOCK.wallet) + ' TO GO'}</small></button>`;
  return `<div class="pl up${maxed ? ' max' : ''}">
<div class="tl ${u.col}">${img(u.icon)}</div>
<div class="nm">${u.name.toUpperCase()}</div>
<div class="lv"><span class="chip navy">LV ${lv}</span><i class="bar${maxed ? ' gold' : ''}"><u style="width:${(frac * 100).toFixed(1)}%"></u></i><small>${u.max}</small></div>
<p class="ds">${u.desc}</p>${fx}${btn}</div>`;
}
function upgrades() {
  const seg = `<div class="seg" style="right:56px;top:18px"><small>BUY</small><div class="trk"><b class="cd orange on"><span class="o2">x1</span></b><b class="cd navy"><span class="o2">x10</span></b><b class="cd navy"><span class="o2">MAX</span></b></div></div>`;
  return win({ cls: 'mn-up', w: 1184, h: 612, top: 84, title: 'UPGRADES', icon: 'upgrades', wallet: true, walletLeft: 436, body: `${seg}<div class="ug">${UPGRADES.map(upgradeCard).join('')}</div>` });
}

// ================= 2. SHOP =================
const ribbon = `<span class="ribw"><span class="rib">${img('star', '')}COMING SOON</span></span>`;
const item = (p, v) => `<div class="pl it ${v ? 'v' : 'h'}"><div class="tl ${p.col}">${img(p.icon)}</div><div class="nm">${p.name.toUpperCase()}</div><p class="ds">${p.desc}</p>${ribbon}</div>`;
function shop() {
  const W = 1184;
  const scallops = '<i></i>'.repeat(Math.ceil(W / 44) + 1);
  const body = `<div class="awn"></div><div class="scl">${scallops}</div>
<div class="soon" style="top:100px"><div class="sign">${img('calendar', '')}<b>NOT OPEN YET</b><span>Everything here will be available when the game launches.</span></div></div>
<div class="gh" style="left:30px;top:152px"><b class="o2">GAME PASSES</b><span class="chip gold">YOURS FOREVER</span></div>
<div class="pg" style="left:24px;right:24px;top:190px;grid-template-columns:repeat(5,1fr)">${PASSES.map((p) => item(p, true)).join('')}</div>
<div class="gh" style="left:30px;top:362px"><b class="o2">BOOSTS</b><span class="chip cyan">ONE-TIME</span></div>
<div class="pg" style="left:24px;right:24px;top:402px;grid-template-columns:repeat(3,1fr);gap:16px 18px">${PRODUCTS.map((p) => item(p, false)).join('')}</div>`;
  return win({ cls: 'mn-shop', w: W, h: 616, top: 70, title: 'SHOP', icon: 'shopbag', body });
}

// ================= 3. SETTINGS =================
const VOL = [
  { title: 'MUSIC', sub: 'The party, the court, the lock-in.', col: 'purple', icon: 'music', v: 0.7 },
  { title: 'EFFECTS', sub: 'Your HUSSes, the ball, the moves.', col: 'blue', icon: 'speaker', v: 1 },
  { title: 'CROWD', sub: 'The chant, the stomps, the roar.', col: 'orange', icon: 'megaphone', v: 0.8 },
];
function slider(s) {
  const ticks = Array.from({ length: 9 }, (_, i) => `<i class="tk" style="left:${(i + 1) * 10}%"></i>`).join('');
  return `<div class="sl ${s.col}"><div class="trk"><u style="width:${s.v * 100}%"></u>${ticks}</div><b class="cd white-k knob ${s.col}" style="left:${s.v * 100}%"></b></div>`;
}
function settings() {
  const rows = VOL.map((s, i) => `<div class="pl st" style="top:${50 + i * 112}px"><div class="tl ${s.col}">${img(s.icon)}</div><div class="nm">${s.title}</div><p class="ds">${s.sub}</p>${slider(s)}<span class="cc navy val"><span class="o2">${Math.round(s.v * 100)}%</span></span></div>`).join('');
  const reduce = `<div class="pl st" style="top:${50 + 3 * 112}px"><div class="tl green">${img('aura')}</div><div class="nm">REDUCE EFFECTS</div><p class="ds">Fewer particles, no flashes, no shake.</p>
<div class="tog"><b class="cd grey knob"></b><span>OFF</span></div></div>`;
  const code = 'LOCKEDIN';
  const got = scaled(CODES.LOCKEDIN.mult) + CODES.LOCKEDIN.flat;
  const codes = `<div class="pl codes" style="top:50px;height:434px"><div class="tl gold key">${img('key')}</div>
<h3>GOT A CODE?</h3><p class="sub">Type it in exactly. Big or small letters both work.</p>
<div class="fld">${code}<i></i></div>
<button type="button" class="cd green go">${img('check')}<span class="o3">REDEEM</span></button>
<div class="fb ok">${img('check', '')}<span><b>CODE REDEEMED</b>+${num(got)} HUSS Power + 2x HUSS Power for 10 min</span></div>
<p class="foot">Codes are posted with game updates by Genko Studios.</p></div>`;
  const body = `${rows}${reduce}${codes}<p class="credit" style="bottom:16px">HUSS HUSS HUSS Simulator &nbsp;&middot;&nbsp; by Genko Studios</p>`;
  const strip = `<div class="strip" style="left:${Math.round((1280 - 1084) / 2) + 6}px;top:${68 + 548 + 26}px"><small>CODE FEEDBACK, ALL THREE</small>
<div class="fb ok">${img('check', '')}<span><b>CODE REDEEMED</b>+${num(got)} HUSS Power + 2x HUSS Power for 10 min</span></div>
<div class="fb used">${img('timer', '')}<span><b>ALREADY USED</b>You already used that code.</span></div>
<div class="fb bad">${img('close', '')}<span><b>NOT A CODE</b>That code doesn't exist.</span></div></div>`;
  return win({ cls: 'mn-set', w: 1084, h: 548, top: 68, title: 'SETTINGS', icon: 'gear', body }).replace('</section>', strip + '</section>');
}

// ================= 4. REWARDS =================
function tabs(on, left) {
  const T = [['DAILY', 'calendar'], ['DRILLS', 'whistle'], ['GIFTS', 'rewards']];
  return `<div class="tabs" style="left:${left}px;top:18px">${T.map(([t, i]) => `<button type="button" class="cd ${t === on ? 'gold on' : 'blue'}">${img(i)}<span class="o2">${t}</span></button>`).join('')}</div>`;
}
const RW = 1120;
function rewards() {
  const tw = 132, gap = 14, todayIdx = MOCK.streakDone;
  const total = 6 * tw + 150 + 6 * gap;
  let x = Math.round((RW - 10 - total) / 2);
  const tiles = DAILY.map((d, i) => {
    const done = i < todayIdx, today = i === todayIdx;
    const w = today ? 150 : tw;
    const el = `<div class="pl dy${done ? ' done' : ''}${today ? ' today' : ''}" style="left:${x}px">
${today ? '<i class="rays"></i><span class="chip pinkc now">TODAY</span>' : ''}
<div class="dn">DAY ${i + 1}</div>${img(i === 6 ? 'crown' : 'power', 'big')}
<div class="amt">+${num(scaled(d.mult))}</div>${boostChip(d.boost)}
${done ? `${img('check', 'seal')}<span class="tag">CLAIMED</span>` : ''}
${today ? `<button type="button" class="cd green claim"><span class="o2">CLAIM</span></button>` : ''}
${!done && !today ? `<span class="tag w">${i === todayIdx + 1 ? 'TOMORROW' : 'IN ' + (i - todayIdx) + ' DAYS'}</span>` : ''}</div>`;
    x += w + gap;
    return el;
  }).join('');
  const body = `${tabs('DAILY', 330)}
<p class="hl o3" style="top:92px">YOUR DAILY REWARD IS READY!</p>
<div style="position:absolute;left:0;right:0;top:160px;height:250px">${tiles}</div>
<div class="gh" style="left:0;right:0;top:424px;justify-content:center"><span class="chip navy">${img('fire', '')}STREAK ${todayIdx} DAYS</span><small style="letter-spacing:.2px;font:700 13px Montserrat;color:#eaf2ff">Rewards grow with your best show-off. Miss a day and the streak restarts.</small></div>`;
  return win({ cls: 'mn-rw', w: RW, h: 482, top: 128, title: 'REWARDS', icon: 'rewards', body });
}
function rewardsDrills() {
  const list = [
    { q: QUEST.huss_big, p: 1500, state: 'ready' },
    { q: QUEST.show, p: 5, state: 'go' },
    { q: QUEST.inspire, p: 120, state: 'done' },
  ];
  const rows = list.map(({ q, p, state }, i) => {
    const r = p / q.goal;
    const right = state === 'ready' ? `<button type="button" class="cd green cl">${img('rewards')}<span class="o2">CLAIM</span></button>`
      : state === 'done' ? `<div class="plate list">${img('check', '')}DONE</div>`
      : `<div class="plate navyp">${q.goal - p} MORE TO GO</div>`;
    return `<div class="pl dr${state === 'done' ? ' done' : state === 'ready' ? ' ready' : ''}" style="top:${132 + i * 120}px"><div class="tl orange">${img('whistle')}</div>
<div class="nm">${q.text.replace('%d', q.goal).toUpperCase()}</div>
<div class="mt"><i class="bar"><u style="width:${r * 100}%"></u></i><b>${num(p)} / ${num(q.goal)}</b></div>
<div class="rw">REWARD <span class="chip gold">${img('power', '')}+${num(scaled(q.reward))}</span></div>${right}</div>`;
  }).join('');
  const body = `${tabs('DRILLS', 330)}<p class="rule" style="left:0;right:0;top:92px;text-align:center;font-size:14px">Three new drills every day. Finish them for a pile of HUSS Power.</p>${rows}`;
  return win({ cls: 'mn-rw', w: RW, h: 516, top: 112, title: 'REWARDS', icon: 'rewards', body });
}
function rewardsGifts() {
  const s = MOCK.playSeconds;
  const claimed = GIFTS.filter((g) => g.minutes * 60 <= s).length; // opened as soon as ready, in this mock
  const gw = 176, gap = 34, total = 5 * gw + 4 * gap;
  const x0 = Math.round((RW - 10 - total) / 2);
  const cx = (i) => x0 + i * (gw + gap) + gw / 2;
  const nxt = GIFTS[claimed];
  const fillTo = cx(claimed - 1) + ((s - GIFTS[claimed - 1].minutes * 60) / ((nxt.minutes - GIFTS[claimed - 1].minutes) * 60)) * (gw + gap);
  const label = (m) => (m >= 60 ? `${m / 60} HOUR` : `${m} MIN`);
  const boxes = GIFTS.map((g, i) => {
    const done = i < claimed, next = i === claimed;
    const left = Math.round(Math.max(0, g.minutes * 60 - s));
    return `<div class="pl gf${done ? ' done' : ''}${next ? ' next' : ''}" style="left:${x0 + i * (gw + gap)}px;top:178px">
<span class="chip ${next ? 'pinkc' : done ? 'greenc' : 'white'} mn2">${label(g.minutes)}</span>
${img('rewards', 'big')}${done ? img('check', 'seal') : ''}<div class="amt">+${num(scaled(g.mult))}</div>${boostChip(g.boost)}
<div class="plate ${done ? 'list' : 'navyp'} stt">${done ? img('check', '') + 'OPENED' : img('timer', '') + dur(left)}</div></div>`;
  }).join('');
  const gl = 46;
  const body = `${tabs('GIFTS', 330)}
<p class="rule" style="left:0;right:0;top:92px;text-align:center;font-size:14px">Keep playing to open them. They start again every day.</p>
<div class="gl" style="top:296px;left:${cx(0)}px;right:${RW - 10 - cx(4)}px"><u style="width:${fillTo - cx(0)}px"></u></div>
${boxes}
<div class="nx" style="left:${Math.round((RW - 10) / 2) - 170}px;top:462px">${img('timer')}<small>NEXT GIFT IN</small><b class="o2">${dur(nxt.minutes * 60 - s)}</b></div>`;
  void gl;
  return win({ cls: 'mn-rw', w: RW, h: 548, top: 100, title: 'REWARDS', icon: 'rewards', body });
}

// ================= 5. VENUES =================
function banner(v) {
  const lights = [[14, 22, 7], [78, 14, 5], [30, 10, 4], [64, 30, 6], [88, 40, 4], [8, 44, 4], [48, 8, 5]].map(([l, t, r]) => `<i style="left:${l}%;top:${t}%;width:${r}px;height:${r}px"></i>`).join('');
  const win2 = (spots) => spots.map(([l, t]) => `<b style="left:${l}px;top:${t}px"></b>`).join('');
  const blds = v.id === 'party'
    ? `<i class="bld" style="left:8%;width:24%;height:46px;border-radius:8px 8px 0 0">${win2([[10, 10], [30, 10], [50, 10], [10, 28], [50, 28]])}</i><i class="bld" style="right:7%;width:26%;height:58px;clip-path:polygon(0 30%,50% 0,100% 30%,100% 100%,0 100%)">${win2([[14, 26], [36, 26], [58, 26], [14, 42], [58, 42]])}</i>`
    : `<i class="bld" style="left:5%;width:22%;height:74px">${win2([[10, 10], [30, 10], [50, 10], [10, 28], [30, 28], [50, 46], [10, 46]])}</i><i class="bld" style="right:5%;width:24%;height:60px">${win2([[12, 10], [34, 10], [56, 10], [12, 28], [56, 28], [34, 44]])}</i>`;
  return `<div class="bn" style="--s1:${v.s[0]};--s2:${v.s[1]};--s3:${v.s[2]};--f1:${v.f[0]};--f2:${v.f[1]}"><i class="sun"></i><div class="sky">${lights}</div>${blds}<i class="fl"></i>${img(v.icon, 'big')}</div>`;
}
function venueCard(v, i, st) {
  const left = 24 + i * 380;
  let row;
  if (st.locked) {
    row = `<div class="req"><small>${v.req.text.toUpperCase()}</small><i class="bar gold"><u style="width:${st.progress * 100}%"></u><b>${st.counter}</b></i></div>
<button type="button" class="cd blue gm">${img('venues')}<span class="o2">GUIDE ME</span></button>`;
  } else {
    const p1 = v.req ? `<div class="plate list">${img('check', '')}ON THE LIST</div>` : `<div class="plate list">${img('check', '')}OPEN TO EVERYONE</div>`;
    const p2 = st.here ? `<div class="plate here">${img('star', '')}YOU ARE HERE</div>` : `<button type="button" class="cd blue gm">${img('venues')}<span class="o2">GUIDE ME</span></button>`;
    row = p1 + p2;
  }
  return `<div class="pl vn${st.locked ? ' locked' : ''}" style="left:${left}px">${banner(v)}<span class="no">VENUE ${i + 1}</span>
<div class="cd gold mx"><b class="o3">x${v.powerMult}</b><small>HUSS POWER</small></div>
<div class="nm">${v.name}</div><p class="kd">${v.kind} &middot; <b>${v.crowd} ${v.noun}</b> to convert</p>
<span class="chip redc ev">${img('lockin', '')}LOCK IT IN: x${v.eventMult} FOR EVERYONE</span>
<div class="stt">${row}</div></div>`;
}
function zoneCard(z, i, st) {
  const m = st.open ? F.train(z.energyMult, st.focus) : z.energyMult;
  const plate = st.open ? `<div class="plate list">${img('check', '')}${z.req ? 'YOURS FOR GOOD' : 'OPEN TO EVERYONE'}</div>` : `<div class="plate navyp" style="font-size:11.5px;white-space:normal;line-height:1.1;height:40px;text-align:center;padding:0 6px">${img('locked', '')}${z.req.toUpperCase()}</div>`;
  return `<div class="pl zn${st.open ? '' : ' locked'}" style="left:${24 + i * 571}px;top:454px"><div class="tl ${z.col}">${img('ball')}</div>
<div class="nm">${z.name}</div><p class="ds">${z.blurb}</p>
<div class="en"><span class="cc cyan">${img('energy', '')}<span class="o2">${mult(m)}</span></span><small>HUSS<br>ENERGY</small></div>
<div class="stt">${plate}${true ? `<button type="button" class="cd blue gm">${img('venues')}<span class="o2">GUIDE ME</span></button>` : ''}</div></div>`;
}
function venues({ early = false } = {}) {
  const vst = early
    ? [{ here: true }, { locked: true, progress: 8200 / 15000, counter: '8.2K / 15K' }]
    : [{ here: false }, { here: true }];
  const zst = early ? [{ open: true, focus: 0 }, { open: false }] : [{ open: true, focus: MOCK.levels.focus }, { open: true, focus: MOCK.levels.focus }];
  const soon = `<div class="pl vn soon" style="left:${24 + 2 * 380}px">${img('bricks', 'cone')}<div class="t o2">MORE ON THE WAY</div><p>More venues and training zones are being built past the roadworks on Buzzer Boulevard.</p></div>`;
  const body = `<p class="rule" style="left:430px;top:30px">Anyone can watch anywhere. Get on a venue's list once to perform there for good.</p>
${VENUES.map((v, i) => venueCard(v, i, vst[i])).join('')}${soon}
<div class="gh" style="left:30px;top:416px"><b class="o2">TRAINING ZONES</b><small>HUSS BY HAND INSIDE ONE TO LOCK IN. ANYWHERE ELSE IS x1.</small></div>
${ZONES.map((z, i) => zoneCard(z, i, zst[i])).join('')}`;
  return win({ cls: 'mn-vn', w: 1184, h: 604, top: 86, title: 'VENUES', icon: 'venues', body });
}

export function boards() {
  return {
    upgrades: [upgrades(), 1280, 720],
    shop: [shop(), 1280, 720],
    settings: [settings(), 1280, 720],
    rewards: [rewards(), 1280, 720],
    'rewards-drills': [rewardsDrills(), 1280, 720],
    'rewards-gifts': [rewardsGifts(), 1280, 720],
    venues: [venues(), 1280, 720],
    'venues-early': [venues({ early: true }), 1280, 720],
  };
}
