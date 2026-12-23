// Playable page for one debris jam. All rules live in ../restore/jam.js.
import { RULES, LEVEL, SKILLS, createJam, act, preview, hidden, isLoaded, isSubmerged, isWet, pullHours, reliefPlan, channelClear, crests } from '../restore/jam.js';

const CW = 100, CH = 56, X0 = 30, BED = 330;
const $ = id => document.getElementById(id);
const esc = t => String(t).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

const fresh = skills => ({ jam: createJam({ skills }), sel: null, log: ['Ilse: "Nothing has reached my wheel in a fortnight. Clear me a way through, but gently. It all comes down to us."'] });
let G = fresh();

const names = () => {
  let n = 0, m = 0;
  return Object.fromEntries(LEVEL.pieces.map(p => [p.id, p.kind === 'stone' ? `stone ${++m}` : `log ${String.fromCharCode(65 + n++)}`]));
};
const NAME = names();
const many = (n, w) => `${n} ${w}${n === 1 ? '' : 's'}`;
const water = x => `${x} ${x === 1 ? 'row' : 'rows'}`;

function say(e) {
  if (e.type === 'pulled') {
    let t = `You haul out ${NAME[e.id]}.`;
    const dropped = e.falls.length - e.swept.length;
    if (dropped) t += ` ${many(dropped, 'piece')} above it ${dropped === 1 ? 'gives' : 'give'} way and can be kicked clear.`;
    if (e.swept.length) t += ` ${many(e.swept.length, 'piece')} wash off down the stream.`;
    if (e.release) t += ` ${water(e.release)} of water goes through.`;
    return t;
  }
  if (e.type === 'stripped') return e.by === 'you' ? `You strip the brush from the ${e.patch}.` : `The lads have the ${e.patch} stripped.`;
  if (e.type === 'soaked') return 'The rush catches the lads at the base. They go home soaked. Call them to the bank before a big pull.';
  if (e.type === 'flood') return 'The water tops the ditches. Tomas: "That is my barley under there." You lose the rest of the day and the next two mending banks.';
  if (e.type === 'relief') return `The relief channel takes ${water(e.amount)} of water round the side.`;
  if (e.type === 'morning') return e.wet ? 'It rained in the night. The stream has backed up behind the jam again.' : 'A dry night.';
  if (e.type === 'done') return 'Willow stakes are in and the race runs. Ilse: "There she goes. Hear that wheel?"';
  return '';
}

function doAct(a) {
  const before = G.jam.day;
  const r = act(G.jam, a);
  if (!r.ok) G.log.unshift(r.reason);
  else {
    const lines = r.events.map(say).filter(Boolean);
    if (G.jam.day !== before) lines.unshift(`— Day ${G.jam.day + 1} —`);
    G.log.unshift(...lines.reverse());
    if (a.type === 'pull') G.sel = null;
  }
  G.log.length = Math.min(G.log.length, 30);
  render();
}

const box = p => ({ x: X0 + p.col * CW, y: BED - (p.row + 1) * CH, w: p.len * CW, h: CH });

function pieceSvg(p, mark) {
  const { x, y, w, h } = box(p);
  const shape = p.kind === 'stone'
    ? `<path class="stone" d="M${x + 8} ${y + h - 3} L${x + 4} ${y + 24} L${x + 30} ${y + 5} L${x + 72} ${y + 8} L${x + w - 5} ${y + 30} L${x + w - 10} ${y + h - 3} Z"/>`
    : `<rect class="bark" x="${x + 3}" y="${y + 6}" width="${w - 6}" height="${h - 9}" rx="22"/>
       <path class="grain" d="M${x + 30} ${y + 20} h${w - 80} M${x + 44} ${y + 38} h${w - 96}"/>
       <ellipse class="end" cx="${x + w - 24}" cy="${y + h / 2 + 2}" rx="15" ry="21"/>
       <ellipse class="ring" cx="${x + w - 24}" cy="${y + h / 2 + 2}" rx="7" ry="10"/>`;
  const label = p.kind === 'stone' ? '' : `<text class="tag" x="${x + 20}" y="${y + h / 2 + 8}">${NAME[p.id].slice(-1)}</text>`;
  return `<g class="piece ${mark}" data-id="${p.id}" tabindex="0" role="button" aria-label="${NAME[p.id]}, row ${p.row + 1}" aria-pressed="${G.sel === p.id}">${shape}${label}</g>`;
}

function leaves(patch) {
  const c = crests(G.jam.pieces);
  let out = '';
  for (const col of patch.cols) {
    for (let row = 0; row < Math.max(1, c[col]); row++) {
      for (let k = 0; k < 7; k++) {
        const x = X0 + col * CW + 10 + ((k * 37 + row * 23 + col * 11) % 82);
        const y = BED - row * CH - 9 - ((k * 29 + col * 17) % 40);
        out += `<ellipse class="leaf l${(k + row + col) % 3}" cx="${x}" cy="${y}" rx="21" ry="12" transform="rotate(${(k * 53 + col * 19) % 180} ${x} ${y})"/>`;
      }
    }
  }
  return out;
}

function stage(view) {
  const s = G.jam;
  const known = view ? view : null;
  const wh = s.level * CH;
  const shown = s.pieces.filter(p => !hidden(s, p));
  const mark = p => [G.sel === p.id ? 'sel' : '', known && known.falls.includes(p.id) ? (known.swept.includes(p.id) ? 'swept' : 'falls') : ''].join(' ');
  const [a, b] = [LEVEL.channel[0], LEVEL.channel.at(-1)];
  return `<svg viewBox="0 0 760 372" role="group" aria-label="The jam seen from downstream">
    <rect class="water" x="${X0}" y="${BED - wh}" width="${LEVEL.cols * CW}" height="${wh}"/>
    <rect class="bed" x="0" y="${BED}" width="760" height="42"/>
    ${LEVEL.patches.filter(p => s.brush[p.id] > 0).map(leaves).join('')}
    ${shown.map(p => pieceSvg(p, mark(p))).join('')}
    ${s.level > 0 ? `<path class="surface" d="M${X0} ${BED - wh} H${X0 + LEVEL.cols * CW}"/><text class="note" x="${X0 + 4}" y="${BED - wh - 6}">water held: ${water(s.level)}</text>` : '<text class="note" x="34" y="20">The pool has drained.</text>'}
    <path class="channel" d="M${X0 + a * CW + 6} ${BED + 8} v8 H${X0 + (b + 1) * CW - 6} v-8"/>
    <text class="bedtext" x="${X0 + (a + b + 1) * CW / 2}" y="${BED + 33}">clear these three spans</text>
  </svg>`;
}

function meter() {
  const s = G.jam, max = RULES.cap * 2;
  const pct = Math.min(100, s.load / max * 100);
  return `<div class="stat"><span>Ditches below</span><div class="bar ${s.load > RULES.cap * 0.6 ? 'high' : ''}" role="meter" aria-valuemin="0" aria-valuemax="${RULES.cap}" aria-valuenow="${s.load}" aria-label="Water in the ditches"><i style="width:${pct}%"></i><b></b></div><small>${s.load} of ${RULES.cap} before they burst${s.load ? `, clear in ${Math.ceil(s.load / RULES.drain)} h` : ''}</small></div>`;
}

function selected(view) {
  const s = G.jam;
  const p = s.pieces.find(q => q.id === G.sel);
  if (!p || hidden(s, p)) return `<p class="hint">Pick a log or stone to look at it.</p>`;
  const h = pullHours(s, p);
  const facts = [isLoaded(s, p) ? 'pinned under other timber' : 'nothing resting on it', isSubmerged(s, p) ? 'under water' : ''].filter(Boolean).join(', ');
  let tell;
  if (view) {
    const bits = [view.falls.length ? `brings down ${view.falls.map(id => NAME[id]).join(', ')}` : 'brings nothing else down',
      view.release ? `lets ${water(view.release)} of water through` : 'lets no water through'];
    tell = `<p>Taking it out ${bits.join(' and ')}.</p>` +
      (view.floods ? '<p class="bad">The ditches cannot take that now. It will flood.</p>' : view.release || view.swept.length ? '<p>The ditches can take it.</p>' : '');
  } else {
    tell = '<p>You cannot tell what it is holding.</p><button data-a="study">Study it (1 h)</button>';
  }
  return `<h3>${NAME[p.id]}</h3><p class="hint">${facts}</p>${tell}
    <button class="main" data-a="pull">${view && view.floods ? 'Pull it anyway' : 'Pull it out'} (${h} h)</button>`;
}

function actions() {
  const s = G.jam;
  const strips = LEVEL.patches.filter(p => s.brush[p.id] > 0).map(p => `<button data-a="strip" data-patch="${p.id}">Strip brush: ${p.name} (${s.brush[p.id]} h)</button>`).join('');
  const relief = s.relief || s.level <= 0 ? '' : `<button data-a="relief">Cut a relief channel (${reliefPlan(s).hours} h)</button>`;
  const stake = channelClear(s) && !s.done ? '<button class="main" data-a="stake">Stake the banks with willow (2 h)</button>' : '';
  return `${stake}${strips}${relief}<button data-a="wait">Wait an hour</button><button data-a="rest">Rest till morning</button>`;
}

function lads() {
  const s = G.jam;
  const jobs = [['bank', 'Stand on the bank'], ['brush', 'Strip brush'], ['prod', 'Prod the base']];
  const rows = s.lads.map((job, i) => `<div class="lad"><span>Lad ${i + 1}</span>${jobs.map(([j, label]) => `<button data-a="assign" data-lad="${i}" data-job="${j}" aria-pressed="${job === j}">${label}</button>`).join('')}</div>`).join('');
  const hire = s.lads.length < RULES.maxLads ? `<button data-a="hire" ${s.purse < RULES.ladWage ? 'disabled' : ''}>Hire a lad for today (${RULES.ladWage}d)</button>` : '';
  return `<h2>Young lads</h2><p class="hint">They work while you do. Prodding bleeds the pool slowly; call them back before a big pull.</p>${rows}${hire}`;
}

function summary() {
  const s = G.jam;
  if (!s.done) return '';
  const used = Object.keys(SKILLS).filter(k => s.skills[k]).map(k => SKILLS[k].name.toLowerCase());
  return `<div class="done"><h2>The race runs</h2><p>Finished on day ${s.day + 1}, ${s.day * RULES.dayHours + s.hour} working hours in. ${many(s.floods, 'flood')}, ${many(s.soakings, 'soaking')}. Skills: ${used.join(', ') || 'none'}.</p>
    <p class="hint">Quickest clean run found, working alone: ${PAR.none} h with no skills, ${PAR.all} h with all four.</p></div>`;
}

const PAR = { none: __PAR_NONE__, all: __PAR_ALL__ };

function render() {
  const s = G.jam;
  const sel = s.pieces.find(q => q.id === G.sel && !hidden(s, q));
  const view = sel && (s.skills.water || s.studied.includes(sel.id)) ? preview(s, sel.id) : null;
  const focus = document.activeElement && document.activeElement.closest('[data-id],[data-a]');
  const keep = focus && (focus.dataset.id ? `[data-id="${focus.dataset.id}"]` : `[data-a="${focus.dataset.a}"]`);
  $('status').innerHTML = `<div class="stat"><span>Day ${s.day + 1}</span><div class="bar" aria-hidden="true"><i style="width:${s.hour / RULES.dayHours * 100}%"></i></div><small>${RULES.dayHours - s.hour} h of daylight left</small></div>
    ${meter()}
    <div class="stat"><span>Purse ${s.purse}d</span><small>${RULES.wage}d a day from the steward</small><small>Tomorrow looks ${isWet(s, s.day + 1) ? '<strong>wet</strong>' : 'dry'}</small></div>`;
  $('stage').innerHTML = stage(view) + summary();
  $('selected').innerHTML = s.done ? '' : selected(view);
  $('actions').innerHTML = s.done ? '' : actions();
  $('lads').innerHTML = s.done ? '' : lads();
  $('log').innerHTML = G.log.map(l => `<li>${esc(l)}</li>`).join('');
  if (keep) { const el = document.querySelector(keep); if (el) el.focus(); }
}

function choose(id) { G.sel = id; render(); }

document.addEventListener('click', e => {
  const piece = e.target.closest('[data-id]');
  if (piece) return choose(piece.dataset.id);
  const b = e.target.closest('button[data-a]');
  if (!b) return;
  const a = b.dataset.a;
  if (a === 'again') { G = fresh(G.jam.skills); return render(); }
  if (a === 'pull' || a === 'study') return doAct({ type: a, id: G.sel });
  if (a === 'strip') return doAct({ type: a, patch: b.dataset.patch });
  if (a === 'assign') return doAct({ type: a, lad: +b.dataset.lad, job: b.dataset.job });
  doAct({ type: a });
});
document.addEventListener('keydown', e => {
  const piece = e.target.closest && e.target.closest('[data-id]');
  if (piece && (e.key === 'Enter' || e.key === ' ')) { e.preventDefault(); choose(piece.dataset.id); }
});
$('skills').innerHTML = Object.entries(SKILLS).map(([k, v]) => `<label><input type="checkbox" data-skill="${k}"> <b>${v.name}</b> <span>from ${v.from}. ${v.does}</span></label>`).join('');
$('skills').addEventListener('change', e => { G.jam.skills[e.target.dataset.skill] = e.target.checked; render(); });

function start(saved) {
  if (saved && saved.jam) G = saved;
  for (const box of document.querySelectorAll('[data-skill]')) box.checked = G.jam.skills[box.dataset.skill];
  render();
}
window.claude?.hot?.snapshot(() => G);
if (window.claude?.hot?.ready) window.claude.hot.ready(start); else start(window.claude?.hot?.data);
