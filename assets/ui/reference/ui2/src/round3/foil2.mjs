// FOIL, refined: the Basketballs collection (round 3, design reference). foil2() returns the board
// for a desktop (1280 x 720 design canvas) or a phone (1277 x 590), opening on the showcase or on
// the grid. FO_SCRIPT makes it work in the browser: browse, jump, switch view, buy.
import { IC } from '../mockups/build.mjs';
import { BALLS, fmt, fr } from '../round2/hybrid.mjs';

export const ART = ['01_worn_rubber', '02_street_ball', '03_indoor_leather', '04_chrome', '05_solid_gold', '06_inferno', '07_frostbite', '08_plasma', '09_galaxy', '10_black_hole', '11_the_sun', '12_pure_huss'];
// Pictures are referenced by path; `artBase` is where the 512 px PNGs are, relative to the page.
const art = (i, base) => `${base}${ART[i]}.png`;
const stateOf = (i, owned) => (i < owned - 1 ? 'owned' : i === owned - 1 ? 'hand' : i === owned ? 'next' : 'locked');
const footer = (st, can, cost) => st === 'owned' ? `<img src="${IC.check}" alt="">OWNED` : st === 'hand' ? `<span class="o1">IN HAND</span>`
  : st === 'next' ? `<img src="${IC.power}" alt=""><span class="pr${can ? ' o1' : ''}">${fmt(cost)}</span><span class="nb">YOUR NEXT BALL</span>` : `<img src="${IC.locked}" alt="">${fmt(cost)}`;
const pos = (d) => (d === 0 ? 'p0' : d === -1 ? 'p-1' : d === 1 ? 'p1' : d === -2 ? 'p-2' : d === 2 ? 'p2' : d < 0 ? 'pl' : 'pr');
const ratio = (a, b) => { const r = a / b; return (r >= 10 ? Math.round(r) : Math.round(r * 10) / 10) + '×'; };
const two = (n) => String(n).padStart(2, '0');

export function foil2({ phone = false, grid = false, owned = 4, wallet = 6.1e9, sel = 4, id = 'fo', artBase = '../art/png/' } = {}) {
  const W = phone ? 1277 : 1280, H = phone ? 590 : 720;
  const b = BALLS[sel], hand = BALLS[owned - 1];
  const cards = BALLS.map((x, i) => {
    const st = stateOf(i, owned), can = st === 'next' && wallet >= x.c;
    return `<button type="button" class="fc ${pos(i - sel)} st-${st}${can ? ' can' : ''}" data-i="${i}" data-fr="${fr(x.k)}" style="${fr(x.k)}" aria-label="${x.n}, times ${x.m}">
<span class="wn"></span><img class="art" src="${art(i, artBase)}" alt=""><span class="fo"></span><span class="no">${two(i + 1)}<small>/12</small></span>
<span class="nm o2">${x.n.toUpperCase()}</span><span class="mx o3">×${x.m}</span><span class="fl">${x.d}</span><span class="ft">${footer(st, can, x.c)}</span>
<i class="seal"><img src="${IC.check}" alt=""></i><i class="flag">NEXT</i><img class="lk" src="${IC.locked}" alt=""></button>`;
  }).join('');
  const minis = BALLS.map((x, i) => {
    const st = stateOf(i, owned), can = st === 'next' && wallet >= x.c;
    return `<button type="button" class="gc st-${st}${can ? ' can' : ''}${i === sel ? ' sel' : ''}" data-i="${i}" style="${fr(x.k)}" aria-label="${x.n}, times ${x.m}">
<span class="wn"></span><img class="art" src="${art(i, artBase)}" alt=""><span class="no">${i + 1}</span>
<span class="nm o1">${x.n.toUpperCase()}</span><span class="mx o2">×${x.m}</span><span class="ft">${footer(st, can, x.c)}</span>
<i class="seal"><img src="${IC.check}" alt=""></i><i class="flag">NEXT</i><img class="lk" src="${IC.locked}" alt=""></button>`;
  }).join('');
  return `<section class="board b2 fo2 ${phone ? 'ph' : 'dk'}${grid ? ' grid' : ''} dim bgp" data-fo2="${id}" data-w="${W}" style="width:${W}px;height:${H}px"><div class="win">
<i class="tex"></i><i class="spot"></i><i class="hair"></i>
<div class="cd orange ttl" style="--lp:10px"><img class="ic" src="${IC.ball}" alt=""><span class="o3">BASKETBALLS</span></div>
<div class="mt"><span class="ml">COLLECTION</span><span class="slots">${BALLS.map((x, i) => `<button type="button" class="slot${i < owned ? ' on' : ''}${i === owned ? ' nx' : ''}${i === sel ? ' cur' : ''}" aria-label="Show ${x.n}"></button>`).join('')}</span><b class="mc">${owned}<small>/12</small></b></div>
<div class="wal"><img class="ic" src="${IC.power}" alt=""><b class="o2">${fmt(wallet)}</b><small>HUSS POWER</small></div>
<button type="button" class="tg" aria-label="Show all twelve basketballs"><i>${'<b></b>'.repeat(9)}</i><span class="c"></span></button><i class="tgsep"></i>
<button type="button" class="cd red cls" aria-label="Close"><span class="o2">✕</span></button>
<div class="show"><i class="floor"></i><i class="ledge"></i>
  <div class="cards">${cards}</div>
  <button type="button" class="cd blue arw l" aria-label="Previous basketball"><span class="o2">‹</span></button>
  <button type="button" class="cd blue arw r" aria-label="Next basketball"><span class="o2">›</span></button>
  <div class="cmp">×${hand.m} in hand <i>»</i> <b>×${b.m}</b> ${ratio(b.m, hand.m)} the HUSS</div>
  <button type="button" class="cd green cta is-buy"><i class="swp"></i><img class="ic" src="${IC.power}" alt=""><span class="o3">${fmt(b.c)}</span><small>BUY</small></button>
  <div class="hint">Every ball multiplies every HUSS. Your best one is always in your hands.</div>
</div>
<div class="gridv"><div class="gg">${minis}</div><div class="gh">Pick any ball to see it up close.</div></div>
</div></section>`;
}

export const FO_SCRIPT = `(function(){
var B=${JSON.stringify(BALLS.map(({ n, m, c, d }) => ({ n, m, c, d })))};
var IC={bolt:${JSON.stringify(IC.power)},check:${JSON.stringify(IC.check)},lock:${JSON.stringify(IC.locked)}};
var SUF=[[1e18,'Qi'],[1e15,'Qa'],[1e12,'T'],[1e9,'B'],[1e6,'M'],[1e3,'K']];
function fmt(n){for(var i=0;i<SUF.length;i++){if(n>=SUF[i][0]){var x=n/SUF[i][0];return(x>=100?Math.round(x):x>=10?Math.round(x*10)/10:Math.round(x*100)/100)+SUF[i][1]}}return String(Math.round(n))}
function ratio(a,b){var r=a/b;return(r>=10?Math.round(r):Math.round(r*10)/10)+'\\u00d7'}
function again(el,c){el.classList.remove(c);void el.offsetWidth;el.classList.add(c)}
function P(d){return d===0?'p0':d===-1?'p-1':d===1?'p1':d===-2?'p-2':d===2?'p2':d<0?'pl':'pr'}
document.querySelectorAll('.fo2[data-fo2]').forEach(function(root){
  var S,start=root.classList.contains('grid');
  var cards=[].slice.call(root.querySelectorAll('.fc')),minis=[].slice.call(root.querySelectorAll('.gc')),slots=[].slice.call(root.querySelectorAll('.slot'));
  var cta=root.querySelector('.cta'),mc=root.querySelector('.mc'),cmp=root.querySelector('.cmp'),win=root.querySelector('.win'),tg=root.querySelector('.tg');
  var L=root.querySelector('.arw.l'),R=root.querySelector('.arw.r');
  function st(i){return i<S.owned-1?'owned':i===S.owned-1?'hand':i===S.owned?'next':'locked'}
  function can(i){return i===S.owned&&S.wallet>=B[i].c}
  function foot(i){var s=st(i);return s==='owned'?'<img src="'+IC.check+'" alt="">OWNED':s==='hand'?'<span class="o1">IN HAND</span>':s==='next'?'<img src="'+IC.bolt+'" alt=""><span class="pr'+(can(i)?' o1':'')+'">'+fmt(B[i].c)+'</span><span class="nb">YOUR NEXT BALL</span>':'<img src="'+IC.lock+'" alt="">'+fmt(B[i].c)}
  function render(){
    cards.forEach(function(c,i){var keep=c.classList.contains('pop')?' pop':'';c.className='fc '+P(i-S.sel)+' st-'+st(i)+(can(i)?' can':'')+keep;c.querySelector('.ft').innerHTML=foot(i)});
    minis.forEach(function(c,i){c.className='gc st-'+st(i)+(can(i)?' can':'')+(i===S.sel?' sel':'');c.querySelector('.ft').innerHTML=foot(i)});
    slots.forEach(function(p,i){p.className='slot'+(i<S.owned?' on':'')+(i===S.owned?' nx':'')+(i===S.sel?' cur':'')});
    mc.firstChild.nodeValue=S.owned;root.querySelector('.wal b').textContent=fmt(S.wallet);
    root.classList.toggle('grid',S.view==='grid');tg.setAttribute('aria-label',S.view==='grid'?'Back to the showcase':'Show all twelve basketballs');
    L.disabled=S.sel===0;R.disabled=S.sel===11;
    var i=S.sel,b=B[i],s=st(i),hand=B[S.owned-1];
    cmp.innerHTML=s==='hand'?'In your hands now: <b>\\u00d7'+b.m+'</b>':s==='owned'?'\\u00d7'+b.m+' <i>\\u00b7</i> you carry \\u00d7'+hand.m+' now':'\\u00d7'+hand.m+' in hand <i>\\u00bb</i> <b>\\u00d7'+b.m+'</b> '+ratio(b.m,hand.m)+' the HUSS';
    if(s==='next'&&can(i)){cta.className='cd green cta is-buy';cta.innerHTML='<i class="swp"></i><img class="ic" src="'+IC.bolt+'" alt=""><span class="o3">'+fmt(b.c)+'</span><small>BUY</small>'}
    else if(s==='next'){cta.className='cd grey cta is-wait';cta.innerHTML='<img class="ic" src="'+IC.bolt+'" alt=""><span class="o3">'+fmt(b.c)+'</span><em>'+fmt(b.c-S.wallet)+' MORE HUSS POWER TO GO</em>'}
    else if(s==='owned'){cta.className='cd cta is-info';cta.innerHTML='<img class="ic" src="'+IC.check+'" alt=""><span>OWNED</span>'}
    else if(s==='hand'){cta.className='cd cta is-info hand';cta.innerHTML='<span class="o2">IN YOUR HANDS</span>'}
    else{cta.className='cd cta is-info lock';cta.innerHTML='<img class="ic" src="'+IC.lock+'" alt=""><span>BUY '+B[i-1].n.toUpperCase()+' FIRST</span>'}
  }
  function pick(i){i=Math.max(0,Math.min(11,i));var moved=i!==S.sel;S.sel=i;S.view='show';render();if(moved){again(cards[i].querySelector('.art'),'in');again(cards[i],'sw')}}
  function reset(){S={owned:4,wallet:6.1e9,sel:4,view:start?'grid':'show'};cards.forEach(function(c){c.classList.remove('pop')});render()}
  cards.forEach(function(c,i){c.addEventListener('click',function(){pick(i)})});
  minis.forEach(function(c,i){c.addEventListener('click',function(){pick(i)})});
  slots.forEach(function(p,i){p.addEventListener('click',function(){pick(i)})});
  L.addEventListener('click',function(){pick(S.sel-1)});R.addEventListener('click',function(){pick(S.sel+1)});
  tg.addEventListener('click',function(){S.view=S.view==='grid'?'show':'grid';render()});
  root.addEventListener('keydown',function(e){if(e.key==='ArrowLeft'){pick(S.sel-1);e.preventDefault()}else if(e.key==='ArrowRight'){pick(S.sel+1);e.preventDefault()}});
  var x0=null;root.addEventListener('touchstart',function(e){x0=e.touches[0].clientX},{passive:true});
  root.addEventListener('touchend',function(e){if(x0===null||S.view!=='show')return;var dx=e.changedTouches[0].clientX-x0;x0=null;if(Math.abs(dx)>36)pick(S.sel+(dx<0?1:-1))},{passive:true});
  cta.addEventListener('click',function(){
    var i=S.sel;if(!(i===S.owned&&S.wallet>=B[i].c))return;
    var f=document.createElement('div');f.className='fly';f.textContent='\\u00d7'+B[i].m+'!';f.style.left=(cta.offsetLeft+cta.offsetWidth/2-34)+'px';f.style.top=(cta.offsetTop-150)+'px';cta.parentNode.appendChild(f);setTimeout(function(){f.remove()},950);
    S.wallet-=B[i].c;S.owned+=1;render();again(cards[i],'pop');if(i>0)again(cards[i-1],'pop');again(mc,'tick');
    setTimeout(function(){cards[i].classList.remove('pop');if(i>0)cards[i-1].classList.remove('pop');if(S.owned<12)pick(S.owned)},950);
  });
  var rs=document.querySelector('[data-fo2-reset="'+root.getAttribute('data-fo2')+'"]');if(rs)rs.addEventListener('click',reset);
  S={owned:4,wallet:6.1e9,sel:4,view:start?'grid':'show'};
});
})();`;
