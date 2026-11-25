// The hybrid Basketballs menu (round 2, review only). hybrid() returns the board for a desktop
// (1280 x 720 design canvas) or a phone (the 1277 x 590 canvas the game gives an 844 x 390 phone).
// HY_SCRIPT makes the cards, the meter and BUY work in the browser.
import { IC, ballSvg } from '../mockups/build.mjs';

// The real balls (ReplicatedStorage/Shared/Config.luau, 2026-11-25): key, name, multiplier, cost, flavour.
export const BALLS = [
  ['worn', 'Worn Rubber', 1, 0, "Found in a bush. It's flat on one side."],
  ['street', 'Street Ball', 2, 1200, 'Still has grip. Mostly.'],
  ['leather', 'Indoor Leather', 4, 1.8e6, 'Never touched asphalt.'],
  ['chrome', 'Chrome', 8, 2.6e8, 'You can see the party in it.'],
  ['gold', 'Solid Gold', 16, 5.7e9, 'Weighs 400 pounds. Great for the lungs.'],
  ['inferno', 'Inferno', 35, 1.4e11, 'Do not dribble indoors.'],
  ['frost', 'Frostbite', 80, 6e12, 'Ice in the veins. And the hands.'],
  ['plasma', 'Plasma', 180, 2.4e14, 'Technically not a solid.'],
  ['galaxy', 'Galaxy', 420, 9.6e15, 'Contains several small leagues.'],
  ['hole', 'Black Hole', 1000, 4.2e17, 'The rim fears it.'],
  ['sun', 'The Sun', 2500, 1.8e19, 'Outshines every party in town.'],
  ['pure', 'Pure HUSS', 7000, 8.4e20, 'The ball is breathing.'],
].map(([k, n, m, c, d]) => ({ k, n, m, c, d }));

// Each ball's card frame: light, base, dark, lip, and the art window's inner and outer colour.
const FRAME = {
  worn: ['#f6cfa8', '#cf8a58', '#93522a', '#5b2f12', '#fff1e0', '#f0c49c'],
  street: ['#ffd9a6', '#ff9434', '#dc5c00', '#8a3600', '#fff3e0', '#ffcf94'],
  leather: ['#ffe6c0', '#f0a556', '#b46a22', '#6e3b0c', '#fff6e6', '#ffdaa8'],
  chrome: ['#ffffff', '#c9d3ea', '#8090b8', '#465078', '#ffffff', '#d2dbf0'],
  gold: ['#fffbc8', '#ffd640', '#e69c00', '#8a5a00', '#fffbe0', '#ffe074'],
  inferno: ['#ffc878', '#ff6e2e', '#c62410', '#7a0f06', '#fff0d8', '#ffae6c'],
  frost: ['#f4feff', '#a2e7ff', '#3e98ee', '#1c5aa8', '#ffffff', '#c4f0ff'],
  plasma: ['#ffd6ff', '#ea62ff', '#8e22d4', '#52108a', '#fff0ff', '#f2b4ff'],
  galaxy: ['#bfaaff', '#6038d2', '#2c167c', '#170a4a', '#ece4ff', '#a08cee'],
  hole: ['#8a76b4', '#3a2860', '#150a2a', '#000000', '#dcd2f6', '#7464a4'],
  sun: ['#fffde4', '#ffe660', '#ffa618', '#b85e00', '#ffffff', '#ffee98'],
  pure: ['#ffffff', '#e2fdff', '#8cebff', '#35b6e0', '#ffffff', '#dcfcff'],
};
const fr = (k) => { const [l, b, d, lip, wi, wo] = FRAME[k]; return `--fl:${l};--fb:${b};--fd:${d};--flip:${lip};--wi:${wi};--wo:${wo}`; };

const SUF = [[1e18, 'Qi'], [1e15, 'Qa'], [1e12, 'T'], [1e9, 'B'], [1e6, 'M'], [1e3, 'K']];
export const fmt = (n) => { for (const [v, s] of SUF) if (n >= v) { const x = n / v; return (x >= 100 ? Math.round(x) : x >= 10 ? Math.round(x * 10) / 10 : Math.round(x * 100) / 100) + s; } return String(Math.round(n)); };
const stateOf = (i, owned) => (i < owned - 1 ? 'owned' : i === owned - 1 ? 'hand' : i === owned ? 'next' : 'locked');
const footer = (st, can, cost) => st === 'owned' ? `<img src="${IC.check}" alt="">OWNED` : st === 'hand' ? `<span class="o1">IN HAND</span>`
  : st === 'next' ? `<img src="${IC.power}" alt=""><span class="${can ? 'o1' : ''}">${fmt(cost)}</span>` : `<img src="${IC.locked}" alt="">${fmt(cost)}`;
const nameHtml = (n) => n.toUpperCase().replace(' ', '<br>');

const card = (i, { owned, wallet, sel, tag = 'button', force } = {}) => {
  const b = BALLS[i], st = force ? force.st : stateOf(i, owned), can = force ? !!force.can : st === 'next' && wallet >= b.c;
  return `<${tag} class="cx st-${st}${can ? ' can' : ''}${i === sel ? ' sel' : ''}" data-i="${i}" data-fr="${fr(b.k)}" style="${fr(b.k)}"${tag === 'button' ? ` type="button" aria-pressed="${i === sel}" aria-label="${b.n}, times ${b.m}"` : ''}>
<span class="fo"></span><span class="win"></span><img class="bl" src="${ballSvg(b.k)}" alt=""><span class="no">${i + 1}</span>
<span class="nm o1">${nameHtml(b.n)}</span><span class="mx o2">×${b.m}</span><span class="ft">${footer(st, can, b.c)}</span>
<i class="seal"><img src="${IC.check}" alt=""></i><i class="flag">NEXT</i><img class="lk" src="${IC.locked}" alt=""></${tag}>`;
};

const ratio = (a, b) => { const r = a / b; return (r >= 10 ? Math.round(r) : Math.round(r * 10) / 10) + '×'; };

export function hybrid({ phone = false, owned = 4, wallet = 6.1e9, sel = 4, id = 'hy' } = {}) {
  const b = BALLS[sel], hand = BALLS[owned - 1];
  const W = phone ? 1277 : 1280, H = phone ? 590 : 720;
  const cta = phone ? [8, 322, 290 - 16 + 16, 76] : [8, 360, 286, 68];
  return `<section class="board b2 hy ${phone ? 'ph' : 'dk'} dim bgp" data-hy="${id}" data-w="${W}" style="width:${W}px;height:${H}px"><div class="pn">
<div class="cd orange ttl" style="--lp:10px"><img class="ic" src="${IC.ball}" alt=""><span class="o3">BASKETBALLS</span></div>
<button class="cd red cls" type="button" style="--lp:8px" aria-label="Close"><span class="o2">✕</span></button>
<div class="wal"><img class="ic" src="${IC.power}" alt=""><b class="o2">${fmt(wallet)}</b><small>HUSS POWER</small></div>
<div class="hint">Every ball multiplies every HUSS. Your best one is always in your hands.</div>
<div class="mt"><span class="ml">COLLECTED</span><span class="pips">${BALLS.map((x, i) => `<button type="button" class="pip${i < owned ? ' on' : ''}${i === owned ? ' nx' : ''}${i === sel ? ' cur' : ''}" aria-label="Show ${x.n}"></button>`).join('')}</span><b class="mc">${owned}<small>/12</small></b></div>
<div class="hr" style="${fr(b.k)}"><span class="fo"></span>
  <div class="st"><i class="ped"></i><img class="hb" src="${ballSvg(b.k)}" alt=""><i class="sp" style="left:14%;top:20%"></i><i class="sp" style="right:12%;top:12%;animation-delay:.7s;width:13px;height:13px"></i><i class="sp" style="right:22%;top:56%;animation-delay:1.3s;width:11px;height:11px"></i><span class="hno">No. ${sel + 1} <small>of 12</small></span></div>
  <div class="cd gold hm"><b class="o3">×${b.m}</b><small>EVERY HUSS</small></div>
  <div class="pl"><div class="hn">${b.n.toUpperCase()}</div><div class="hf">${b.d}</div>
    <div class="hc">×${hand.m} in hand <i>»</i> <b>×${b.m}</b> ${ratio(b.m, hand.m)} the HUSS</div></div>
  <button type="button" class="cd green cta is-buy"><i class="swp"></i><img class="ic" src="${IC.power}" alt=""><span class="o3">${fmt(b.c)}</span><small>BUY</small></button>
</div>
<div class="tray"></div>
<div class="grid">${BALLS.map((x, i) => card(i, { owned, wallet, sel })).join('')}</div>
${phone ? '<div class="less">‹</div><div class="more">›</div>' : ''}
</div></section>`;
}

// The five states as a key.
export function stateKey() {
  const cols = [
    [1, { st: 'owned' }, 'Owned', 'A green seal and a quiet white strip. Full colour: it is yours.'],
    [3, { st: 'hand' }, 'In hand', 'A cyan ring and a blue strip. One card at a time has it.'],
    [4, { st: 'next', can: true }, 'Next, and you can buy it', 'A NEXT flag, a gold glow that breathes, a green price and a light sweep.'],
    [5, { st: 'next' }, 'Next, not yet', 'The NEXT flag stays. The price goes navy and nothing moves.'],
    [8, { st: 'locked' }, 'Locked', 'Its own colours, dimmed, with a padlock. The art still shows what is ahead.'],
  ];
  return `<section class="board b2 hy dk key" data-w="1280" style="width:1280px;height:376px">${cols.map(([i, f, t, p], n) => `<div class="kc" style="left:${50 + n * 242}px">${card(i, { force: f, tag: 'div' })}<p><b>${t}</b>${p}</p></div>`).join('')}</section>`;
}

// ---- the browser side: pick a card, jump with the meter, buy ----
export const HY_SCRIPT = `(function(){
var B=${JSON.stringify(BALLS.map(({ n, m, c, d }) => ({ n, m, c, d })))};
var IC={bolt:${JSON.stringify(IC.power)},check:${JSON.stringify(IC.check)},lock:${JSON.stringify(IC.locked)}};
var SUF=[[1e18,'Qi'],[1e15,'Qa'],[1e12,'T'],[1e9,'B'],[1e6,'M'],[1e3,'K']];
function fmt(n){for(var i=0;i<SUF.length;i++){if(n>=SUF[i][0]){var x=n/SUF[i][0];return(x>=100?Math.round(x):x>=10?Math.round(x*10)/10:Math.round(x*100)/100)+SUF[i][1]}}return String(Math.round(n))}
function ratio(a,b){var r=a/b;return(r>=10?Math.round(r):Math.round(r*10)/10)+'\\u00d7'}
function again(el,c){el.classList.remove(c);void el.offsetWidth;el.classList.add(c)}
document.querySelectorAll('.hy[data-hy]').forEach(function(root){
  var S,cards=[].slice.call(root.querySelectorAll('.grid .cx')),pips=[].slice.call(root.querySelectorAll('.pip'));
  var hero=root.querySelector('.hr'),cta=root.querySelector('.cta'),grid=root.querySelector('.grid'),mc=root.querySelector('.mc');
  function st(i){return i<S.owned-1?'owned':i===S.owned-1?'hand':i===S.owned?'next':'locked'}
  function can(i){return i===S.owned&&S.wallet>=B[i].c}
  function foot(i){var s=st(i);return s==='owned'?'<img src="'+IC.check+'" alt="">OWNED':s==='hand'?'<span class="o1">IN HAND</span>':s==='next'?'<img src="'+IC.bolt+'" alt=""><span class="'+(can(i)?'o1':'')+'">'+fmt(B[i].c)+'</span>':'<img src="'+IC.lock+'" alt="">'+fmt(B[i].c)}
  function render(move){
    cards.forEach(function(c,i){var keep=c.classList.contains('pop')?' pop':'';c.className='cx st-'+st(i)+(can(i)?' can':'')+(i===S.sel?' sel':'')+keep;c.querySelector('.ft').innerHTML=foot(i);c.setAttribute('aria-pressed',i===S.sel)});
    pips.forEach(function(p,i){p.className='pip'+(i<S.owned?' on':'')+(i===S.owned?' nx':'')+(i===S.sel?' cur':'')});
    mc.firstChild.nodeValue=S.owned;root.querySelector('.wal b').textContent=fmt(S.wallet);
    var i=S.sel,b=B[i],s=st(i),hand=B[S.owned-1],hb=hero.querySelector('.hb');
    hero.setAttribute('style',cards[i].getAttribute('data-fr'));
    hero.querySelector('.hno').innerHTML='No. '+(i+1)+' <small>of 12</small>';
    hb.src=cards[i].querySelector('.bl').src;
    hero.querySelector('.hm b').textContent='\\u00d7'+b.m;
    hero.querySelector('.hn').textContent=b.n.toUpperCase();hero.querySelector('.hf').textContent=b.d;
    hero.querySelector('.hc').innerHTML=s==='hand'?'In your hands now: <b>\\u00d7'+b.m+'</b> every HUSS':s==='owned'?'\\u00d7'+b.m+' every HUSS <i>\\u00b7</i> you carry \\u00d7'+hand.m+' now':'\\u00d7'+hand.m+' in hand <i>\\u00bb</i> <b>\\u00d7'+b.m+'</b> '+ratio(b.m,hand.m)+' the HUSS';
    if(s==='next'&&can(i)){cta.className='cd green cta is-buy';cta.innerHTML='<i class="swp"></i><img class="ic" src="'+IC.bolt+'" alt=""><span class="o3">'+fmt(b.c)+'</span><small>BUY</small>'}
    else if(s==='next'){cta.className='cd grey cta is-wait';cta.innerHTML='<img class="ic" src="'+IC.bolt+'" alt=""><span class="o3">'+fmt(b.c)+'</span><em>'+fmt(b.c-S.wallet)+' MORE HUSS POWER TO GO</em>'}
    else if(s==='owned'){cta.className='cd cta is-info';cta.innerHTML='<img class="ic" src="'+IC.check+'" alt=""><span>OWNED</span>'}
    else if(s==='hand'){cta.className='cd cta is-info hand';cta.innerHTML='<span class="o2">IN YOUR HANDS</span>'}
    else{cta.className='cd cta is-info lock';cta.innerHTML='<img class="ic" src="'+IC.lock+'" alt=""><span>BUY '+B[i-1].n.toUpperCase()+' FIRST</span>'}
    if(move){again(hb,'in');again(hero.querySelector('.hm'),'stamp')}
  }
  function pick(i,scroll){S.sel=i;render(true);again(cards[i],'sw');if(scroll&&grid.scrollWidth>grid.clientWidth+4){var c=cards[i];grid.scrollTo({left:c.offsetLeft-(grid.clientWidth-c.offsetWidth)/2,behavior:'smooth'})}}
  function reset(){S={owned:4,wallet:6.1e9,sel:4};cards.forEach(function(c){c.classList.remove('pop')});render(false)}
  cards.forEach(function(c,i){c.addEventListener('click',function(){pick(i,false)})});
  pips.forEach(function(p,i){p.addEventListener('click',function(){pick(i,true)})});
  cta.addEventListener('click',function(){
    var i=S.sel;if(!(i===S.owned&&S.wallet>=B[i].c))return;
    var f=document.createElement('div');f.className='fly';f.textContent='\\u00d7'+B[i].m+'!';f.style.left=(hero.offsetLeft+hero.offsetWidth/2-30)+'px';f.style.top=(hero.offsetTop+150)+'px';hero.parentNode.appendChild(f);setTimeout(function(){f.remove()},950);
    S.wallet-=B[i].c;S.owned+=1;render(false);again(cards[i],'pop');if(i>0)again(cards[i-1],'pop');again(mc,'tick');
    setTimeout(function(){cards[i].classList.remove('pop');if(i>0)cards[i-1].classList.remove('pop');if(S.owned<12)pick(S.owned,true)},900);
  });
  var rs=document.querySelector('[data-hy-reset="'+root.getAttribute('data-hy')+'"]');if(rs)rs.addEventListener('click',reset);
  S={owned:4,wallet:6.1e9,sel:4};
  function edges(){root.classList.toggle('at0',grid.scrollLeft<6);root.classList.toggle('at1',grid.scrollLeft>grid.scrollWidth-grid.clientWidth-6)}
  if(grid.scrollWidth>grid.clientWidth+4){var c0=cards[S.sel];grid.scrollLeft=c0.offsetLeft-(grid.clientWidth-c0.offsetWidth)/2;grid.addEventListener('scroll',edges,{passive:true})}
  edges();
});
})();`;

export { FRAME, fr };
