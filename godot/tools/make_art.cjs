// Draws the woodcuts (the broadside of keys, the ink of the map) and the grain in textures/.
// Run: node godot/tools/make_art.cjs [sheet | map | paper | textures | <valley>]      a name redraws only that
// A valley's name (far) reads far.json and draws art/far-map.png.
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
const G = path.join(__dirname, '..');
const ARG = process.argv[2], VALLEY = ARG && !['sheet', 'map', 'paper', 'textures'].includes(ARG) ? ARG : 'layout';
const L = JSON.parse(fs.readFileSync(path.join(G, VALLEY + '.json')));
const font = f => 'data:font/woff2;base64,' + fs.readFileSync(path.join(G, 'fonts', f)).toString('base64');
const INK = '#1f1a15';
let seed = 7; const rnd = () => (seed = (seed * 48271) % 2147483647) / 2147483647;

const css = `@font-face{font-family:Fell;src:url(${font('fell.woff2')})}@font-face{font-family:Fell;font-style:italic;src:url(${font('fell-italic.woff2')})}
*{margin:0;box-sizing:border-box}body{background:transparent;color:${INK};font-family:Fell}`;
const rough = (id, f, s) => `<filter id="${id}" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency="${f}" numOctaves="3" seed="3"/><feDisplacementMap in="SourceGraphic" scale="${s}"/></filter>`;

// White cuts across a black block, clipped to a shape.
let n = 0;
function block(d, angle = 25, gap = 7, w = 2.2) {
  const id = 'c' + n++; let cuts = '';
  for (let i = -260; i < 460; i += gap) cuts += `<path d="M${-200} ${i} q ${120 + rnd() * 60} ${rnd() * 12 - 6} ${230 + rnd() * 190} ${rnd() * 6}" stroke-width="${w * (.6 + rnd() * .8)}"/>`;
  return `<clipPath id="${id}"><path d="${d}"/></clipPath><path d="${d}" fill="${INK}"/><g clip-path="url(#${id})"><g stroke="#e9dfc6" fill="none" transform="rotate(${angle} 100 100)">${cuts}</g></g><path d="${d}" fill="none" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>`;
}
const cut = body => `<svg viewBox="0 0 200 200" filter="url(#r)"><g stroke-linecap="round">${body}</g></svg>`;
const line = (d, w = 5) => `<path d="${d}" fill="none" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round"/>`;

const PICS = {
  pocket: cut(
    `<path d="M66 60 C34 76 16 104 18 134 C20 172 56 190 100 190 C144 190 180 172 182 134 C184 104 166 76 134 60 C124 54 76 54 66 60 Z" fill="${INK}"/>
     <path d="M74 66 C46 80 30 106 32 133 C34 162 62 177 100 177 C138 177 166 162 168 133 C170 106 154 80 126 66 C116 62 84 62 74 66 Z" fill="#e9dfc6"/>` +
    line('M44 104 L60 84 M40 122 L74 78 M42 136 L88 76 M112 74 L160 128 M126 76 L163 116 M100 74 L156 140', 2) +
    line('M70 60 C62 40 48 30 38 20 L56 24 L64 12 L78 22 L92 8 L104 20 L120 8 L128 22 L146 14 L144 26 L162 22 C150 34 138 42 130 60', 5) +
    line('M78 54 L66 28 M90 54 L86 24 M102 54 L104 24 M114 54 L124 26', 3) +
    line('M64 58 C84 66 116 66 136 58 M66 52 C86 60 114 60 134 52', 5) + line('M134 56 C156 62 160 44 178 50 L190 42 M66 56 C44 62 40 44 22 50 L10 42', 5) +
    [[58, 160], [80, 166], [102, 168], [124, 165], [144, 158], [70, 146], [92, 150], [114, 150]].map(([x, y]) => `<ellipse cx="${x}" cy="${y}" rx="12" ry="8" fill="#e9dfc6" stroke="${INK}" stroke-width="4"/>${line(`M${x - 5} ${y} h10`, 2.5)}`).join('') +
    block('M112 134 C108 114 122 100 140 104 C156 108 160 124 152 136 C140 144 122 144 112 134 Z', 40, 9) +
    line('M52 136 L82 92 L90 98 L62 142 Z', 4) + `<path d="M82 92 L98 72 L102 84 L90 98 Z" fill="${INK}"/>` +
    line('M92 126 a13 13 0 1 0 1 0 M92 132 a7 7 0 1 0 1 0', 4)),
  shout: cut(block('M22 72 C24 44 44 34 70 34 C96 34 108 50 108 68 L104 82 L118 98 L106 106 L112 116 L98 122 L110 136 C104 150 84 152 74 148 L72 190 H14 L22 132 C14 112 18 92 22 72 Z', 15, 9) +
    block('M4 50 C40 34 90 36 128 54 C100 56 96 26 72 14 C48 6 34 22 30 40 Z', 5, 8) +
    `<circle cx="88" cy="74" r="6" fill="#e9dfc6"/>` +
    block('M96 150 C112 120 122 104 138 96 L146 106 C132 122 122 144 116 168 Z', 60, 8) +
    line('M154 92 L188 72 M156 112 L194 110 M152 132 L186 150', 6)),
  map: cut(`<path d="M18 52 L70 30 L128 54 L184 32 L180 148 L126 172 L72 148 L20 168 Z" fill="#efe6cf" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/>` +
    line('M70 30 L72 148 M128 54 L126 172', 4) + line('M34 62 C60 76 50 104 84 108 C120 112 108 140 160 140', 7) +
    line('M92 62 l8 -14 8 14 v14 h-16 z M150 72 l6 -14 6 14 M156 72 v12 M40 122 l5 -12 5 12 M45 122 v10', 4) + line('M134 64 l14 12 M148 64 l-14 12', 5)),
  tools: cut(block('M40 188 L46 104 L62 104 L58 188 Z', 80, 9) +
    block('M44 104 L42 34 C42 16 58 8 78 10 C96 12 106 24 104 42 C96 30 84 30 80 40 C76 54 72 76 64 104 Z', 12, 8) +
    line('M184 10 L128 188', 8) + line('M176 20 L192 24', 6) +
    line('M92 128 c-16 2 -14 34 6 32 s18 -34 0 -32 M90 138 c-14 6 -6 32 12 28', 5)),
  horse: cut(block('M20 92 C26 70 60 70 104 74 C120 64 126 44 138 30 L146 18 L152 30 C166 38 178 54 184 66 L176 76 L160 68 C156 84 152 100 144 112 L146 184 H132 L126 130 C102 138 78 136 60 128 L58 184 H44 L40 128 C28 122 20 108 20 92 Z', 10, 8) +
    line('M22 92 C6 104 10 130 6 146', 7) + line('M118 72 C132 88 134 106 126 126', 9) + line('M126 100 L20 116 L2 112', 4)),
};

Object.assign(PICS, {
  // a hand closed over the end of a log
  hold: cut(block('M8 134 L150 86 C172 80 190 96 188 114 C188 126 180 132 170 136 L32 184 C10 188 -4 150 8 134 Z', -16, 9) +
    `<ellipse cx="24" cy="160" rx="19" ry="27" transform="rotate(-19 24 160)" fill="#e9dfc6" stroke="${INK}" stroke-width="6"/>${line('M24 148 c10 6 10 20 0 24 c-7 -4 -7 -12 0 -16', 3)}` +
    `<path d="M92 34 L134 20 L146 58 C166 66 172 86 170 108 L164 134 C158 142 148 138 148 128 L146 116 L140 142 C134 152 122 148 124 136 L124 122 L116 146 C110 156 98 152 100 140 L102 124 L94 142 C86 150 76 144 80 132 L90 98 L86 78 L70 98 C60 104 54 94 60 86 L92 54 Z" fill="#e9dfc6" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/>` +
    block('M86 36 L84 4 L130 -4 L140 22 Z', 70, 8) + line('M148 96 L146 116 M124 98 L124 122 M102 100 L102 124', 4)),
  // three poles side by side, bound twice
  bunch: cut([44, 92, 140].map((y, i) => block(`M26 ${y} L168 ${y - 6} C186 ${y - 4} 186 ${y + 36} 168 ${y + 38} L26 ${y + 42} Z`, 6 + i * 3, 8) +
    `<ellipse cx="28" cy="${y + 21}" rx="14" ry="21" fill="#e9dfc6" stroke="${INK}" stroke-width="5"/>${line(`M28 ${y + 13} a5 8 0 1 0 1 0`, 3)}`).join('') +
    [62, 134].map(x => `<path d="M${x} 32 C${x + 14} 72 ${x + 14} 140 ${x} 188" fill="none" stroke="#e9dfc6" stroke-width="17"/>` +
      line(`M${x - 5} 34 C${x + 9} 72 ${x + 9} 140 ${x - 5} 186 M${x + 6} 34 C${x + 20} 72 ${x + 20} 140 ${x + 6} 186 M${x} 34 l-14 -20 M${x} 34 l12 -24`, 4)).join('')),
  // a bar under a great log, rocked on a stone
  pry: cut(block('M30 64 C34 30 70 18 108 22 C150 26 178 46 176 78 C172 108 140 122 100 118 C58 114 26 96 30 64 Z', 24, 9) +
    `<ellipse cx="52" cy="70" rx="22" ry="35" fill="#e9dfc6" stroke="${INK}" stroke-width="6"/>${line('M52 52 c12 6 12 30 0 36 c-10 -6 -10 -22 0 -26', 3)}` +
    block('M108 178 L120 146 C134 134 152 138 160 154 L166 178 Z', 50, 8) +
    line('M70 122 L196 176', 15) + line('M74 124 L192 175', 3).replace(INK, '#e9dfc6') +
    line('M8 182 H196 M180 118 q 16 14 10 34 M190 152 l1 -14 M190 152 l-12 -8', 5)),
});

const col = (pic, head, text) => `<div><div class="cut">${PICS[pic]}</div><h2>${head}</h2><p>${text}</p></div>`;
const row = (pic, key, head, text) => `<div class="row"><div class="pic">${PICS[pic]}</div><div class="key">${key}</div><div><h2>${head}</h2><p>${text}</p></div></div>`;
const sheet = `<style>${css}
body{width:1000px;height:1400px;padding:46px 70px 0}h1{font-weight:400;font-size:94px;line-height:.9;text-align:center;letter-spacing:-1px}
.sub{font-style:italic;font-size:34px;text-align:center;margin:10px 0 6px}hr{border:0;border-top:7px double ${INK};margin:8px 0}
.row{display:grid;grid-template-columns:134px 70px 1fr;gap:22px;align-items:center;height:144px}.pic svg{width:132px;height:132px;overflow:visible}
.key{font-size:80px;line-height:1;text-align:center}h2{font-weight:400;font-size:40px;line-height:1.05}p{font-size:29px;line-height:1.16}
h3{font-weight:400;font-style:italic;font-size:36px;text-align:center;line-height:1.1}
.three{display:grid;grid-template-columns:1fr 1fr 1fr;gap:26px;text-align:center;margin-top:6px}.three h2{font-size:36px;margin:6px 0 2px}.three p{font-size:28px}
.cut svg{width:158px;height:158px;overflow:visible}
.foot{font-size:29px;text-align:center;line-height:1.25}.foot i{font-size:27px}body>*{filter:url(#t)}</style>
<svg width="0" height="0" style="position:absolute">${rough('r', .045, 5)}${rough('t', .09, 2.2)}</svg>
<h1>The Labourer’s Ways</h1><div class="sub">or, how a Body may go about her Work with but two Hands</div><hr>
${row('pocket', 'I', 'Look in your pouch', 'It holds little. A satchel holds more, and Pike will sell you one.')}
${row('shout', 'U', 'Shout', 'Turn the wheel to choose your words. Those in earshot will heed you.')}
${row('tools', 'O', 'Take up another tool', 'The rod, the billhook, the lever, or the rope.')}
${row('map', 'P', 'Unfold your map', 'You draw it as you walk. The numbers are your jobs: press one, and you are there.')}
<hr><h3>Of Timber, when it is loose</h3><div class="three">
${col('hold', 'Take hold', 'Click a log and walk off with its end. Click again to let it lie.')}
${col('bunch', 'Bind it up', 'Lay three side by side, rope in hand, and click one. Click again for the horse.')}
${col('pry', 'Heavy ones', 'What you cannot drag, the lever will shift. Click, and it goes the way you face.')}
</div>
<hr><div class="foot">Walk with W A S D. &nbsp;Look with mouse, trackpad or arrows.<br>Click to use what is in your hands, or to deal with whoever is before you.<br>Or speak to them: 1 kindly, 2 drily, 3 rudely. Word gets round.<br>Or press \\ and write: \\go mill, \\jobs, \\next. &nbsp;\\help tells the rest.<br><i>Click to fold this away. H unfolds it again.</i></div>`;

// ---- map ink, in world metres. Drawn about 900 high in the valley's own shape and printed twice as fine.
// White strokes are read as bare paper by paper.gdshader. ----
const { map: M, stream: S } = L, FINE = 2;
const ease = (a, b, x) => { x = Math.min(1, Math.max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x); };
// Keep in step with Land.cx.
const cx = z => S.amp * (Math.sin(z * S.freq + S.phase) - Math.sin(L.jam[1] * S.freq + S.phase)) + ease(...S.bends_from, Math.abs(z - L.jam[1])) * S.bends.reduce((t, [a, f, p]) => t + a * Math.sin(z * f + p), 0);
const WIDE = Math.round(Math.min(1200, 900 * M.w / M.h)), TALL = Math.round(WIDE * M.h / M.w);
const X = x => (x - M.x0) * WIDE / M.w, Z = z => (z - M.z0) * TALL / M.h;
const HALF = S.bank_half - .5, BROAD = S.bank_half / 8;
const pt = ([x, z]) => `${X(x).toFixed(1)} ${Z(z).toFixed(1)}`;
const stroke = (d, w = 2) => `<path d="${d}" fill="none" stroke="${INK}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const at = (p, s, body) => !p ? '' : `<g transform="translate(${X(p[0])} ${Z(p[1])}) scale(${s}) translate(-50 -80)"><g fill="none" stroke="${INK}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round">${body}</g></g>`;
const p_ = (d, w = 5) => `<path d="${d}" stroke-width="${w}"/>`;
const solid = d => `<path d="${d}" fill="${INK}"/>`;
const hatch = (x, y, w, h, g) => { let d = ''; for (let i = 0; i < w + h; i += g) d += `M${x + Math.min(i, w)} ${y + Math.max(0, i - w)} L${x + Math.max(0, i - h)} ${y + Math.min(i, h)} `; return p_(d, 2.4); };
const smooth = q => { let d = `M${pt(q[0])} `; for (let i = 0; i < q.length - 1; i++) { const a = q[i - 1] || q[i], b = q[i], c = q[i + 1], e = q[i + 2] || c; d += `C${pt([b[0] + (c[0] - a[0]) / 6, b[1] + (c[1] - a[1]) / 6])} ${pt([c[0] - (e[0] - b[0]) / 6, c[1] - (e[1] - b[1]) / 6])} ${pt(c)} `; } return d; };
const within = (x, z, q) => { let t = false; for (let i = 0, j = q.length - 1; i < q.length; j = i++) if ((q[i][1] > z) !== (q[j][1] > z) && x < (q[j][0] - q[i][0]) * (z - q[i][1]) / (q[j][1] - q[i][1]) + q[i][0]) t = !t; return t; };
const house = p_('M14 80 V44 L36 18 H78 L94 44 V80 Z M14 44 H94 M36 18 L52 44 V80 M26 80 V60 H38 V80') + hatch(54, 46, 38, 32, 8);
const tree = p_('M50 80 V56 M50 58 C22 60 22 36 36 34 C32 14 62 8 66 28 C86 30 82 60 50 58', 6) + hatch(48, 28, 22, 26, 7);
const bush = p_('M30 80 C18 62 36 50 46 56 C54 44 74 54 68 66 C80 72 72 82 60 80 Z', 6) + hatch(50, 60, 16, 16, 6);
const spots = (q, gap, draw) => { const xs = q.map(p => p[0]), zs = q.map(p => p[1]); for (let z = Math.min(...zs); z < Math.max(...zs); z += gap * .8) for (let x = Math.min(...xs); x < Math.max(...xs); x += gap) { const a = x + (rnd() - .5) * gap * .8, b = z + (rnd() - .5) * gap * .6; if (within(a, b, q)) draw(a, b); } };
let ink = '';
const shore = side => { let d = ''; for (let z = M.z0; z <= M.z0 + M.h; z += 4) d += `${d ? 'L' : 'M'}${pt([cx(z) + side * HALF, z])} `; return stroke(d, 3.4); };
ink += shore(-1) + shore(1);
for (let z = M.z0 + 7; z < M.z0 + M.h; z += 11) if (!L.jams.some(j => Math.abs(j[1] - z) < 9)) ink += stroke(`M${X(cx(z) + (rnd() * 3 - 4) * BROAD)} ${Z(z)} q 2.5 -2.4 5 0 t 5 0`, 1.3);
for (const j of L.jams) ink += stroke(Array.from({ length: 9 }, () => `M${pt([j[0] - (10 - rnd() * 5) * BROAD, j[1] - 5 + rnd() * 10])} L${pt([j[0] + (6 + rnd() * 5) * BROAD, j[1] - 5 + rnd() * 10])}`).join(' '), 3);
for (const l of L.lines) {
  if (l.kind === 'hedge') { for (let i = 0; i < l.points.length - 1; i++) { const [a, b] = [l.points[i], l.points[i + 1]], n = Math.ceil(Math.hypot(b[0] - a[0], b[1] - a[1]) / 9); for (let k = 0; k < n; k++) ink += at([a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n + 2], .13, bush); } continue; }
  const d = smooth(l.points);
  if (l.kind === 'ditch' || l.kind === 'rill') ink += stroke(d, 1.2);
  else if (l.kind === 'lane' || l.kind === 'road') ink += `<path d="${d}" fill="none" stroke="${INK}" stroke-width="6.5"/><path d="${d}" fill="none" stroke="#fff" stroke-width="3.6"/>`;
  else if (l.kind === 'sunken' || l.kind === 'hollow') ink += `<path d="${d}" fill="none" stroke="${INK}" stroke-width="9" stroke-dasharray="1.4 4"/><path d="${d}" fill="none" stroke="#fff" stroke-width="4"/>` + stroke(d, 1.6);
  else ink += `<path d="${d}" fill="none" stroke="${INK}" stroke-width="${l.kind === 'pack' ? 2.6 : 1.9}" stroke-dasharray="${{ pack: '8 5', overgrown: '.6 5' }[l.kind] || '4 4.5'}" stroke-linecap="round"/>`;
}
const clear = (x, z) => ![...L.jams, L.lookout, L.sheepfold, L.spring, L.barn, L.oak, L.cottage].filter(Boolean).some(p => Math.hypot(p[0] - x, p[1] - z) < 22) && Math.abs(x - cx(z)) > S.bank_half + 6;
for (const a of L.areas) {
  const q = a.points;
  if (a.hedge) { ink += stroke(q.map((p, i) => (i ? 'L' : 'M') + pt(p)).join(' ') + 'Z', 2);
    const zs = q.map(p => p[1]), lo = Math.min(...zs), hi = Math.max(...zs), xs = q.map(p => p[0]);
    for (let z = lo + 5; z < hi; z += a.kind === 'fallow' ? 11 : 6.5) { let run = null; for (let x = Math.floor(Math.min(...xs) / 3) * 3; x <= Math.max(...xs) + 3; x += 3) { const inn = within(x, z + (x % 40) * .03, q) && within(x + 3, z, q); if (inn && run === null) run = x; if (!inn && run !== null) { ink += stroke(`M${pt([run + 3, z])} Q${pt([(run + x) / 2, z + rnd() * 3 - 1.5])} ${pt([x - 3, z])}`, a.kind === 'fallow' ? 2 : 1); run = null; } } } }
  else if (a.kind === 'oakwood' || a.kind === 'deepwood') spots(q, 21, (x, z) => { if (clear(x, z)) ink += at([x, z], .24 + rnd() * .07, tree); });
  else if (a.kind === 'orchard') spots(q, 14, (x, z) => { ink += at([x, z], .16, tree); });
  else if (a.kind === 'alders' || a.kind === 'withies') spots(q, 13, (x, z) => { if (clear(x, z)) ink += at([x, z], .19, bush); });
  else if (a.kind === 'bog') spots(q, 13, (x, z) => { ink += stroke(`M${X(x) - 5} ${Z(z)} h10 M${X(x) - 2} ${Z(z)} l-2 -5 M${X(x)} ${Z(z)} v-6 M${X(x) + 2} ${Z(z)} l2 -5`, 1.3); });
  else if (a.kind === 'meadow' || a.kind === 'dry') spots(q, 15, (x, z) => { ink += stroke(`M${X(x) - 2.5} ${Z(z)} l-1.5 -4 M${X(x)} ${Z(z)} v-5 M${X(x) + 2.5} ${Z(z)} l1.5 -4`, 1.1); });
}
// the hills either side, as a traveller would sketch them
for (const s of [-1, 1]) for (let i = 0; i < 9; i++) { const x = M.x0 + M.w / 2 + s * M.w * (318 + (i * 2 % 3) * 34 + rnd() * 24) / 900, z = M.z0 + 50 + i * (M.h - 130) / 8 + rnd() * 40, w = 30 + rnd() * 30, up = w * (.7 + rnd() * .7);
  ink += stroke(`M${pt([x - w, z])} Q${pt([x - w * .35, z - up])} ${pt([x, z - up * .72])} T${pt([x + w, z])}`, 2.8) + stroke([.15, .3, .45, .6, .75].map(t => `M${pt([x + w * t, z - up * (.66 - t * .58)])} l${7 + rnd() * 4} ${13 - t * 8}`).join(' '), 1.3); }
ink += at(L.oak, .5, tree) + at(L.mill, .42, house + p_('M112 66 m-22 0 a22 22 0 1 0 44 0 a22 22 0 1 0 -44 0 M112 44 V88 M90 66 H134 M97 51 L127 81 M127 51 L97 81', 4));
ink += at(L.cottage, .36, house) + (L.houses || []).map(h => at(h, .25, house)).join('');
if (L.church) ink += at([L.church[0] + 6, L.church[1] + 8], .52, p_('M10 80 V48 H56 V80 Z M10 48 L20 30 H56 M56 80 V10 H88 V80 Z M56 10 V2 H63 V10 M69 10 V2 H76 V10 M82 10 V2 H88 V10 M66 34 v14 h12 v-14 z') + hatch(58, 52, 28, 28, 7));
ink += at(L.stall, .24, p_('M16 80 V34 M84 80 V34 M8 34 H92 L80 14 H20 Z M16 58 H84 M36 14 L30 34 M64 14 L70 34', 7));
if (L.horse) ink += `<g transform="translate(${X(L.horse[0] + 20)} ${Z(L.horse[1] - 6)}) scale(.12) translate(-100 -100)" fill="none" stroke="${INK}" stroke-width="13" stroke-linejoin="round"><path d="M20 92 C26 70 60 70 104 74 C120 64 126 44 138 30 L146 18 L152 30 C166 38 178 54 184 66 L176 76 L160 68 C156 84 152 100 144 112 L146 184 H132 L126 130 C102 138 78 136 60 128 L58 184 H44 L40 128 C28 122 20 108 20 92 Z"/></g>`;
ink += at(L.sheepfold, .3, p_('M20 60 C20 40 80 40 80 60 C80 84 60 84 54 84 M40 83 C24 80 20 74 20 60 M28 50 v10 M44 46 v10 M60 46 v10 M72 52 v10', 7)) + at(L.barn, .34, p_('M10 80 L34 34 L58 80 M34 34 L84 58 L96 80 M58 80 L84 58 M20 60 H48 M46 80 L70 50', 6));
ink += at(L.spring, .26, p_('M22 70 a28 12 0 1 0 56 0 a28 12 0 1 0 -56 0 M50 58 V30 M50 38 C40 30 34 34 32 42 M50 38 C60 30 66 34 68 42', 7)) + at(L.lookout, .36, p_('M8 80 Q50 34 92 80 M50 56 V6 M50 8 L78 18 L50 28', 6));
if (L.ford) ink += stroke(Array.from({ length: 7 }, (_, i) => { const x = L.ford[0] + (i * 2.7 - 8) * BROAD; return `M${pt([x, L.ford[1]])} l.1 0`; }).join(' '), 3.4);
if (L.bridge) { const z = L.bridge[1], x = cx(z), w = S.bank_half + 2; ink += stroke(`M${pt([x - w, z - 3])} L${pt([x + w, z - 3])} M${pt([x - w, z + 3])} L${pt([x + w, z + 3])}`, 2.2); }
const map = `<style>${css}</style><svg width="${WIDE}" height="${TALL}"><defs>${rough('r', .045, 3)}</defs><g filter="url(#r)">${ink}</g></svg>`;

const sheetPaper = `<style>*{margin:0}</style><svg width="700" height="700"><filter id="p"><feTurbulence type="fractalNoise" baseFrequency=".012 .02" numOctaves="5" seed="8"/><feColorMatrix values="0 0 0 0 .86  0 0 0 0 .79  0 0 0 0 .64  .5 .4 0 0 -.18"/></filter><rect width="700" height="700" fill="#e9dfc6"/><rect width="700" height="700" filter="url(#p)" opacity=".75"/></svg>`;

// ---- grain for the ground and the buildings: grey, tiling, coloured by the shader or the mesh ----
const lattice = (s) => { let q = s; const v = Array.from({ length: 4096 }, () => (q = (q * 48271) % 2147483647) / 2147483647); return (x, y, n) => v[(((x % n) + n) % n * 57 + ((y % n) + n) % n * 131 + n * 7) & 4095]; };
const noise = (s) => { const g = lattice(s); return (u, v, n, tall = n) => { const x = u * n, y = v * tall, i = Math.floor(x), j = Math.floor(y), J = ((j % tall) + tall) % tall, K = (J + 1) % tall, e = t => t * t * (3 - 2 * t), a = e(x - i), b = e(y - j); return (g(i, J, n) * (1 - a) + g(i + 1, J, n) * a) * (1 - b) + (g(i, K, n) * (1 - a) + g(i + 1, K, n) * a) * b; }; };
const fbm = (s, o = 5) => { const f = noise(s); return (u, v, n) => { let t = 0, a = .5, m = 0; for (let i = 0; i < o; i++, n *= 2, a *= .55) { t += f(u, v, n) * a; m += a; } return t / m; }; };
const cells = (s) => { const g = lattice(s), h = lattice(s + 9), c = lattice(s + 17); return (u, v, n, tall = n) => { const x = u * n, y = v * tall, i = Math.floor(x), j = Math.floor(y); let a = 9, b = 9, id = 0; for (let p = -1; p < 2; p++) for (let q = -1; q < 2; q++) { const I = ((i + p) % n + n) % n, J = ((j + q) % tall + tall) % tall, d = Math.hypot(i + p + .1 + .8 * g(I, J, 997) - x, j + q + .1 + .8 * h(I, J, 991) - y); if (d < a) { b = a; a = d; id = c(I, J, 983); } else if (d < b) b = d; } return [a, b, id]; }; };
const crc = (() => { const t = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ n >>> 1 : n >>> 1; return n >>> 0; }); return b => { let c = ~0; for (const x of b) c = t[(c ^ x) & 255] ^ c >>> 8; return ~c >>> 0; }; })();
function png(name, n, ch, f) {      // written straight out, because a browser canvas spoils colour where alpha is low
  const row = n * ch + 1, raw = Buffer.alloc(row * n);
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) [].concat(f(x / n, y / n, x, y)).forEach((v, k) => raw[y * row + 1 + x * ch + k] = Math.max(0, Math.min(255, v * 255)));
  const part = (t, d) => { const b = Buffer.concat([Buffer.from(t), d]), o = Buffer.alloc(b.length + 8); o.writeUInt32BE(d.length); b.copy(o, 4); o.writeUInt32BE(crc(b), b.length + 4); return o; };
  const head = Buffer.alloc(13); head.writeUInt32BE(n); head.writeUInt32BE(n, 4); head[8] = 8; head[9] = ch === 4 ? 6 : 0;
  fs.mkdirSync(path.join(G, 'textures'), { recursive: true });
  fs.writeFileSync(path.join(G, 'textures', name + '.png'), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), part('IHDR', head), part('IDAT', require('zlib').deflateSync(raw, { level: 9 })), part('IEND', Buffer.alloc(0))]));
}
function textures() {
  // ground: r blades of grass, g mud, b stones, a turned earth
  const N = 1024, turf = new Float32Array(N * N), base = fbm(3), a = fbm(11), b = fbm(23), c = cells(31), e = cells(47), c2 = cells(77);
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) turf[y * N + x] = .16 + .3 * base(x / N, y / N, 9);
  for (let i = 0; i < 42000; i++) {      // blades laid over one another, the later ones lighter
    let x = rnd() * N, y = rnd() * N; const t = rnd() * 6.283, l = 9 + rnd() * 22, v = .22 + .5 * (i / 42000) * (.55 + .45 * rnd()) + .22 * base(x / N, y / N, 9);
    let dx = Math.cos(t), dy = Math.sin(t); const bend = (rnd() - .5) * .09;
    for (let k = 0; k < l; k++) { x += dx; y += dy; [dx, dy] = [dx - dy * bend, dy + dx * bend]; for (const o of k < l * .6 ? [0, 1] : [0]) turf[((y | 0) + N) % N * N + ((x + o | 0) + N) % N] = v * (.72 + .4 * k / l); }
  }
  png('ground', N, 4, (u, v, x, y) => {
    const q = c(u, v, 34), s = c2(u, v, 13), crack = Math.min(1, (s[1] - s[0]) * 14 + a(u, v, 14) * .7);
    const w = e(u, v, 26), near = Math.min(1, (q[1] - q[0]) * 3.2);
    return [turf[y * N + x], (.32 + .5 * a(u, v, 8)) * (.62 + .38 * crack) + (b(u, v, 120) - .5) * .12,
      (.2 + near * (.35 + .4 * q[2])) * (.85 + .3 * b(u, v, 60)), .08 + Math.min(1, (w[1] - w[0]) * 3) * (.1 + .2 * w[2]) + .62 * a(u, v, 15) + (b(u, v, 128) - .5) * .24];
  });
  const st = cells(5), f = fbm(61), g = fbm(71, 3);
  png('stone', 512, 1, (u, v) => { const j = f(u, v, 5) * .06, q = st(u + j, v + j, 6, 11); return (.3 + Math.min(1, (q[1] - q[0]) * 6) * (.45 + .28 * q[2])) * (.8 + .4 * f(u, v, 18)); });
  png('thatch', 512, 1, (u, v) => { const k = noise(83); const s = k(u, v + g(u, v, 4) * .4, 180, 9) * .5 + k(u, v, 90, 9) * .3 + g(u, v, 9) * .35; return (.18 + .72 * s) * (.8 + .2 * Math.min(1, ((v * 5 + g(u, v, 8) * .5) % 1) * 4)); });
  png('wood', 512, 1, (u, v) => { const k = noise(91), w = g(u, v, 3) * .06; return .42 + .3 * k(u + w, v, 64, 4) + .22 * k(u + w, v, 160, 16) - .3 * Math.max(0, k(u + w * .5, v, 40, 2) - .78) * 4; });
  png('lime', 512, 1, (u, v) => .66 + .26 * f(u, v, 6) + .12 * (b(u, v, 60) - .5) - .16 * Math.max(0, .1 - Math.abs(f(u + .4, v, 4) - .5)) * 6);
}

(async () => {
  if (!ARG || ARG === 'textures') textures();
  const b = await chromium.launch();
  for (const [name, html, w, h, fine] of [['sheet', sheet, 1000, 1400, 1], [VALLEY === 'layout' ? 'map' : VALLEY + '-map', map, WIDE, TALL, FINE], ['paper', sheetPaper, 700, 700, 1]]) {
    if (VALLEY !== 'layout' ? !name.endsWith('-map') : ARG && ARG !== name) continue;
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: fine });
    await p.setContent(html); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(200);
    await p.screenshot({ path: path.join(G, 'art', name + '.png'), omitBackground: true }); await p.close();
  }
  await b.close();
})();
