// Draws the woodcuts: the broadside of keys and the ink of the map. Run: node godot/tools/make_art.cjs
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
const G = path.join(__dirname, '..');
const L = JSON.parse(fs.readFileSync(path.join(G, 'layout.json')));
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

const row = (pic, key, head, text) => `<div class="row"><div class="pic">${PICS[pic]}</div><div class="key">${key}</div><div><h2>${head}</h2><p>${text}</p></div></div>`;
const sheet = `<style>${css}
body{width:1000px;height:1400px;padding:70px 78px}h1{font-weight:400;font-size:104px;line-height:.9;text-align:center;letter-spacing:-1px}
.sub{font-style:italic;font-size:36px;text-align:center;margin:12px 0 16px}hr{border:0;border-top:7px double ${INK};margin:10px 0 14px}
.row{display:grid;grid-template-columns:186px 80px 1fr;gap:22px;align-items:center;margin-bottom:12px}.pic svg{width:184px;height:184px;overflow:visible}
.key{font-size:92px;line-height:1;text-align:center}h2{font-weight:400;font-size:44px;line-height:1.05}p{font-size:32px;line-height:1.18}
.foot{font-size:31px;text-align:center;line-height:1.3}.foot i{font-size:29px}body>*{filter:url(#t)}</style>
<svg width="0" height="0" style="position:absolute">${rough('r', .045, 5)}${rough('t', .09, 2.2)}</svg>
<h1>The Labourer’s Ways</h1><div class="sub">or, how a Man may go about his Work with but two Hands</div><hr>
${row('pocket', 'I', 'Look in your pouch', 'It holds little. A satchel holds more, and Pike will sell you one.')}
${row('shout', 'U', 'Shout', 'Turn the wheel to choose your words. Those in earshot will heed you.')}
${row('tools', 'O', 'Take up another tool', 'The rod, the billhook, the lever, or the rope.')}
${row('map', 'P', 'Unfold your map', 'You draw it as you walk.')}
<hr><div class="foot">Walk with W A S D. &nbsp;Look with mouse, trackpad or arrows.<br>Click to use what is in your hands, or to deal with whoever is before you.<br><i>Click to fold this away. H unfolds it again.</i></div>`;

// ---- map ink, in world metres ----
const { map: M, stream: S } = L, K = 12;
const cx = z => S.amp * (Math.sin(z * S.freq + S.phase) - Math.sin(-2 * S.freq + S.phase));
const X = x => (x - M.x0) * K, Z = z => (z - M.z0) * K;
const pathAt = (f, a, b) => { let d = ''; for (let z = a; z <= b; z += 1.5) d += `${d ? 'L' : 'M'}${X(f(z)).toFixed(1)} ${Z(z).toFixed(1)} `; return d; };
const at = (p, s, body) => `<g transform="translate(${X(p[0])} ${Z(p[1])}) scale(${s}) translate(-50 -80)">${body}</g>`;
const stroke = (d, w = 4) => `<path d="${d}" fill="none" stroke="${INK}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const hatch = (x, y, w, h, g) => { let d = ''; for (let i = 0; i < w + h; i += g) d += `M${x + Math.min(i, w)} ${y + Math.max(0, i - w)} L${x + Math.max(0, i - h)} ${y + Math.min(i, h)} `; return stroke(d, 1.8); };
const house = stroke('M14 80 V44 L36 18 H78 L94 44 V80 Z M14 44 H94 M36 18 L52 44 V80 M26 80 V60 H38 V80') + hatch(54, 46, 38, 32, 7);
const tree = stroke('M50 80 V56 M50 58 C22 60 22 36 36 34 C32 14 62 8 66 28 C86 30 82 60 50 58', 5) + hatch(48, 28, 22, 26, 6);
let ink = stroke(pathAt(z => cx(z) - 4.4, -45, 45), 6) + stroke(pathAt(z => cx(z) + 4.4, -45, 45), 6);
for (let z = -43; z < 45; z += 2.2) if (Math.abs(z + 2) > 2.5) ink += stroke(`M${X(cx(z) - 2.6 + rnd() * 1.5)} ${Z(z)} q 9 -7 18 0 t 18 0`, 2.6);
ink += `<path d="${pathAt(z => cx(z) + 8.5, -45, 45)}" fill="none" stroke="${INK}" stroke-width="4.5" stroke-dasharray="13 11"/>`;
ink += stroke(Array.from({ length: 13 }, () => `M${X(-4.6 + rnd() * 2)} ${Z(-4 + rnd() * 4)} L${X(2.6 + rnd() * 2)} ${Z(-4 + rnd() * 4)}`).join(' '), 7);
for (let i = 0; i < 6; i++) for (let j = 0; j < 7; j++) ink += stroke(`M${X(-52)} ${Z(-26 + i * 9.4 + j)} Q ${X(-32)} ${Z(-26 + i * 9.4 + j + rnd() - .5)} ${X(-13)} ${Z(-26 + i * 9.4 + j)}`, j ? 1.8 : 5);
ink += at(L.mill, 1.25, house + stroke('M112 66 m-22 0 a22 22 0 1 0 44 0 a22 22 0 1 0 -44 0 M112 44 V88 M90 66 H134 M97 51 L127 81 M127 51 L97 81', 4));
ink += at(L.cottage, 1.1, house) + at(L.church, 1.35, stroke('M10 80 V48 H56 V80 Z M10 48 L20 30 H56 M56 80 V22 L72 -8 L88 22 V80 Z M72 -8 V-26 M64 -19 H80 M66 40 v14 h12 v-14 z') + hatch(58, 58, 28, 22, 6));
ink += at(L.stall, .95, stroke('M16 80 V34 M84 80 V34 M8 34 H92 L80 14 H20 Z M16 58 H84 M36 14 L30 34 M64 14 L70 34')) + at([L.horse[0] + 2, L.horse[1] + 1], .5, `<g transform="translate(-50 -100)">${line('M20 92 C26 70 60 70 104 74 C120 64 126 44 138 30 L146 18 L152 30 C166 38 178 54 184 66 L176 76 L160 68 C156 84 152 100 144 112 L146 184 H132 L126 130 C102 138 78 136 60 128 L58 184 H44 L40 128 C28 122 20 108 20 92 Z', 8)}</g>`);
for (const [x, z] of [[20, -34], [27, -37], [35, -28], [44, -14], [52, -8], [38, 2], [47, 10], [55, 22], [40, 27], [30, 34], [22, 38], [50, 37], [-22, -38], [-34, -36], [-46, -39], [-24, 39], [-38, 38], [-50, 35], [17, -24], [30, 14]]) ink += at([x, z], .55 + rnd() * .25, tree);
const map = `<style>${css}</style><svg width="${M.w * K}" height="${M.h * K}"><defs>${rough('r', .03, 6)}</defs><g filter="url(#r)">${ink}</g></svg>`;

const sheetPaper = `<style>*{margin:0}</style><svg width="700" height="700"><filter id="p"><feTurbulence type="fractalNoise" baseFrequency=".012 .02" numOctaves="5" seed="8"/><feColorMatrix values="0 0 0 0 .86  0 0 0 0 .79  0 0 0 0 .64  .5 .4 0 0 -.18"/></filter><rect width="700" height="700" fill="#e9dfc6"/><rect width="700" height="700" filter="url(#p)" opacity=".75"/></svg>`;

(async () => {
  const b = await chromium.launch();
  for (const [name, html, w, h] of [['sheet', sheet, 1000, 1400], ['map', map, M.w * K, M.h * K], ['paper', sheetPaper, 700, 700]]) {
    const p = await b.newPage({ viewport: { width: w, height: h } });
    await p.setContent(html); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(200);
    await p.screenshot({ path: path.join(G, 'art', name + '.png'), omitBackground: true }); await p.close();
  }
  await b.close();
})();
