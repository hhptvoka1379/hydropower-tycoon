// Works the page as a person would: draw, reload, save, open, export. Run: node godot/tools/map/check.cjs [chromium|webkit|firefox] [folder for pictures]
const pw = require('playwright'), assert = require('assert'), fs = require('fs'), path = require('path'), os = require('os'), { toLayout } = require('./to-layout.cjs');
const [, , which = 'chromium', shots] = process.argv, tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'map-'));

(async () => {
  const b = await pw[which].launch(), ctx = await b.newContext({ viewport: { width: 1440, height: 860 }, acceptDownloads: true }), p = await ctx.newPage(), wrong = [];
  const watch = q => { q.on('console', m => ['error', 'warning'].includes(m.type()) && wrong.push(m.text())); q.on('pageerror', e => wrong.push(e.message)); q.on('request', r => /^http/.test(r.url()) && wrong.push('went online: ' + r.url())); };
  watch(p);
  const url = 'file://' + path.join(__dirname, 'index.html'); await p.goto(url);
  await p.evaluate(() => { window.showSaveFilePicker = undefined; }); // the native picker cannot be driven; the download can
  const see = () => p.evaluate(() => ({ map: JSON.parse(toFile(now)), view, undo: undo.length, sel, w: now.w, h: now.h, n: now.ink.length }));
  const at = async (x, z) => { const { view: v } = await see(); return [x * v.s + v.x, z * v.s + v.y]; };
  const pick = t => p.click(`[data-tool=${t}]`), shot = async n => shots && p.screenshot({ path: path.join(shots, n + '.jpg'), type: 'jpeg', quality: 80 });
  const wavy = (pts, n = 14) => pts.flatMap((a, i) => i ? Array.from({ length: n }, (_, k) => { const o = pts[i - 1], t = (k + 1) / n; return [o[0] + (a[0] - o[0]) * t + 2.2 * Math.sin(i * 5 + k * .9), o[1] + (a[1] - o[1]) * t + 1.8 * Math.sin(i * 3 + k * 1.3)]; }) : [a]);
  const draw = async (tool, pts, up = true) => { if (tool) await pick(tool); const q = wavy(pts); await p.mouse.move(...await at(...q[0])); await p.mouse.down(); for (const s of q) await p.mouse.move(...await at(...s)); if (up) await p.mouse.up(); };
  const drag = async (id, x, z) => { const o = await p.locator(`[data-id=${id}]`).boundingBox(); await p.mouse.move(o.x + 15, o.y + 15); await p.mouse.down(); await p.mouse.move(...await at(x, z), { steps: 5 }); await p.mouse.up(); };
  const get = async sel => { const [d] = await Promise.all([p.waitForEvent('download'), p.click(sel)]); const f = path.join(tmp, d.suggestedFilename()); await d.saveAs(f); return f; };
  const done = s => console.log('ok   ' + s);

  // The sheet starts the size of the valley. What follows was drawn for a narrower one.
  let s = await see(); assert.equal(s.w, 900); assert.equal(s.h, 930); await p.fill('#w', '450'); await p.press('#w', 'Tab'); await p.fill('#h', '900'); await p.press('#h', 'Tab'); await p.evaluate(() => document.activeElement.blur()); done('a new sheet is 900 by 930 metres, and can be changed');

  // Drawing: two strokes of stream carry on into one, and the hand's own points are kept.
  await draw('stream', [[250, 0], [215, 120], [262, 250], [205, 380], [235, 470]]); await draw(null, [[237, 476], [190, 600], [245, 740], [215, 900]]);
  s = await see(); assert.equal(s.n, 2); assert.equal(s.map.lines.length, 1); assert(s.map.ink[0].points.length > 40 && s.map.lines[0].points.length < s.map.ink[0].points.length + s.map.ink[1].points.length);
  assert.equal(s.map.lines[0].width, 14); done('a stream drawn in two strokes is one line of 14 metres, with the raw strokes beside it');

  // Click, move, click: no button held.
  await pick('packhorse'); await p.mouse.click(...await at(300, 890)); for (const q of wavy([[300, 890], [285, 700], [330, 560], [290, 430], [340, 230], [300, 10]])) await p.mouse.move(...await at(...q));
  await shot('walking-time'); await p.mouse.click(...await at(300, 10)); s = await see(); assert.equal(s.n, 3); assert.equal(s.map.lines[1].kind, 'packhorse'); done('click, move, click draws without holding');

  for (const [t, ...pts] of [['lane', [450, 470], [380, 455], [330, 480], [296, 440]], ['lane', [380, 456], [395, 330], [385, 180]], ['footpath', [285, 700], [350, 740], [420, 820]], ['footpath', [200, 385], [120, 330], [60, 200]],
    ['hedge', [20, 420], [90, 410], [185, 425]], ['hedge', [20, 600], [110, 612], [175, 600]], ['hedge', [350, 500], [440, 510]], ['ditch', [190, 440], [120, 470], [40, 465]], ['ditch', [185, 500], [110, 520], [40, 530]],
    ['meadow', [18, 425], [180, 432], [170, 590], [22, 592], [18, 440]], ['meadow', [25, 260], [150, 250], [185, 330], [170, 395], [30, 400], [25, 275]], ['grain', [345, 515], [440, 520], [435, 640], [350, 630], [345, 525]], ['wood', [40, 20], [170, 15], [195, 90], [130, 160], [45, 140], [38, 30]], ['wood', [290, 770], [345, 790], [390, 880], [300, 885], [290, 780]]]) await draw(t, pts);
  s = await see(); assert.equal(s.map.areas.length, 5); assert.equal(s.map.lines.filter(l => l.kind === 'lane').length, 2); done('lanes, footpaths, hedges, ditches, meadows, grain, woods; a fork stays two lines');

  // Dragging things on, every one of them.
  const spots = { jam1: [236, 470], jam2: [222, 330], jam3: [250, 215], jam4: [228, 95], mill: [165, 700], cottage: [415, 180], church: [395, 420], stall: [350, 445], crossing: [305, 462], ford: [205, 590], bridge: [232, 415], lookout: [70, 190], pools: [255, 760], horse: [285, 500], tomas: [90, 560], bog: [100, 340], barn: [400, 560], sheepfold: [400, 280], tree: [345, 330], gate: [430, 620], spring: [90, 300], well: [360, 400], stile: [100, 420] };
  for (const [id, xz] of Object.entries(spots)) await drag(id, ...xz);
  s = await see(); assert.equal(s.map.places.length, 23); const j = s.map.places.find(o => o.id === 'jam1'); assert(j.x === 0 && j.z === 0 && j.turn === 0);
  assert(s.map.places.find(o => o.id === 'church').x > 0 && s.map.places.find(o => o.id === 'mill').z > 0 && s.map.places.find(o => o.id === 'jam4').z < 0);
  assert(Math.abs(s.map.size.x0 + 236) < 1.5 && Math.abs(s.map.size.z0 + 470) < 1.5); done('all twenty-three things dragged on; the first jam is the origin, x east, z south');

  await p.click('[data-id=tree]'); await p.mouse.click(...await at(60, 660)); await drag('mill', 160, 705); s = await see();
  assert(s.map.places.some(o => o.id === 'tree2')); assert.equal(s.map.places.filter(o => o.id === 'mill').length, 1); done('click picks up, click sets down; a second tree is tree2, the mill only moves');

  // Move, turn by the knob, take off, undo, redo.
  await pick('hand'); await p.mouse.click(...await at(400, 560)); let k = await p.evaluate(() => knob(chosen())); await p.mouse.move(...await at(...k)); await p.mouse.down(); await p.mouse.move(...await at(340, 560), { steps: 4 }); await p.mouse.up();
  s = await see(); assert.equal(s.map.places.find(o => o.id === 'barn').turn, 90); done('the barn turned to face west is turn 90'); await shot('turning');
  await p.keyboard.press('Delete'); s = await see(); assert(!s.map.places.some(o => o.id === 'barn')); await p.keyboard.press('Meta+z'); s = await see(); assert.equal(s.map.places.find(o => o.id === 'barn').turn, 90);
  await p.keyboard.press('Meta+z'); s = await see(); assert.equal(s.map.places.find(o => o.id === 'barn').turn, 0); await p.keyboard.press('Meta+Shift+z'); s = await see(); assert.equal(s.map.places.find(o => o.id === 'barn').turn, 90); done('taking off, undo and redo');
  await p.mouse.move(...await at(400, 560)); await p.mouse.down(); await p.mouse.move(...await at(410, 575), { steps: 4 }); await p.mouse.up(); await p.locator('#turn').fill('45'); s = await see(); assert.equal(s.map.places.find(o => o.id === 'barn').turn, 45); done('moved, and turned with the slider');

  // The stream can be turned round and widened; the time a path takes is on the slip.
  await p.mouse.click(...await at(...await p.evaluate(() => now.ink[0].points[30]))); let first = (await see()).map.ink[0].points[0]; await p.click('#flip'); s = await see(); assert.deepEqual(s.map.ink[0].points.at(-1), first); await p.click('#undo');
  await p.mouse.click(...await at(...await p.evaluate(() => now.ink[2].points[30]))); await p.evaluate(() => new Promise(requestAnimationFrame)); assert.match(await p.textContent('#say'), /^Pack-horse path, \d+ metres, \d+ minutes( \d+ seconds?)? on foot$/); done(await p.textContent('#say')); await shot('path-chosen');
  assert.equal(await p.evaluate(() => onFoot(300)), '300 metres, 2 minutes on foot');

  await draw('ditch', [[-60, 640], [-40, 690], [60, 760], [470, 700], [480, 600]]); s = await see(); const over = s.map.ink.at(-1).points.map(q => [q[0] - s.map.size.x0, q[1] - s.map.size.z0]);
  assert(over[0][0] < .1 && over[0][1] > 690 && over.at(-1)[0] > 449.9 && over.at(-1)[1] > 690 && over.filter(q => q[0] < .1).length < 3); await p.keyboard.press('Meta+z'); done('a line drawn on from the table and off again starts and stops at the paper edge');

  // Close up with the pen: a little picture, a dot, and rubbing out.
  await p.mouse.move(...await at(330, 700)); await p.keyboard.down('Control'); for (let i = 0; i < 6; i++) await p.mouse.wheel(0, -30); await p.keyboard.up('Control'); assert((await see()).view.s > 1); await p.mouse.wheel(40, 30);
  let n = (await see()).n; await draw('pen', [[318, 690], [326, 676], [340, 672], [352, 680], [346, 694], [330, 698], [318, 690]]); await draw(null, [[318, 690], [308, 682], [309, 700], [318, 690]]); await draw(null, [[324, 712], [334, 706], [344, 712], [356, 707], [366, 712]]); await p.mouse.dblclick(...await at(344, 681));
  s = await see(); assert.equal(s.n, n + 4); assert(!s.map.lines.some(l => l.kind === 'pen')); await shot('pen-close-up'); await draw('rub', [[340, 700], [342, 716]]); assert.equal((await see()).n, n + 3); await p.keyboard.press('Meta+z'); assert.equal((await see()).n, n + 4); done('pinch, slide, scribble, dot, rub out');
  await p.click('#whole');
  n = (await see()).n; await draw('walk', [[300, 880], [285, 700], [200, 590]]); assert.equal((await see()).n, n); done('pacing out leaves no ink'); await pick('hand'); await shot('whole-map');

  // Nothing lost: reload, save, new sheet, open.
  const text = () => p.evaluate(() => toFile(now)), before = await text(); await p.reload(); await p.evaluate(() => { window.showSaveFilePicker = undefined; }); assert.equal(await text(), before); done('a reload loses nothing');
  const f = await get('#save'); assert.equal(fs.readFileSync(f, 'utf8'), before); JSON.parse(before);
  await p.click('#fresh'); assert.equal((await see()).n, 0); await shot('new-sheet'); await p.setInputFiles('#file', f); await p.waitForFunction(() => now.ink.length > 0); assert.equal(await text(), before); done('saved to map.json, opened again, the same to the last point');
  await p.click('#undo'); await p.click('#undo'); assert.equal(await text(), before); done('even New sheet can be undone');
  for (const bad of ['{', '{}', '{"size":{"x0":0,"z0":0,"w":9,"h":9},"places":[{"id":"mill"}]}']) { const q = path.join(tmp, 'bad.json'); fs.writeFileSync(q, bad); await p.setInputFiles('#file', q); await p.waitForFunction(() => /not a map/.test(document.getElementById('say').textContent)); assert.equal(await text(), before); await p.keyboard.press('Escape'); await p.evaluate(() => { notice = ''; draw(); }); await p.waitForFunction(() => !/not a map/.test(document.getElementById('say').textContent)); } done('a file that is not a map changes nothing');
  await p.evaluate(m => { now = fromFile(m); }, JSON.stringify({ ...JSON.parse(before), ink: undefined })); assert.equal((await see()).map.lines.length, JSON.parse(before).lines.length); await p.reload(); done('a map without ink still opens from its lines and areas');

  // The picture: 1440 on the long side, clear paper, black and nothing else.
  const png = await get('#png'), px = await p.evaluate(async d => { const i = new Image(); i.src = d; await i.decode(); const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; const g = c.getContext('2d'); g.drawImage(i, 0, 0); const a = g.getImageData(0, 0, c.width, c.height).data; let ink = 0, other = 0, clear = 0; for (let k = 0; k < a.length; k += 4) { if (!a[k + 3]) clear++; else { ink++; if (a[k] + a[k + 1] + a[k + 2]) other++; } } return { w: i.width, h: i.height, ink, other, clear }; }, 'data:image/png;base64,' + fs.readFileSync(png).toString('base64'));
  assert.equal(px.w, 720); assert.equal(px.h, 1440); assert.equal(px.other, 0); assert(px.ink > 20000 && px.clear > 500000); done(`the ink is ${px.w} by ${px.h}, black on clear`);
  if (shots) { fs.copyFileSync(png, path.join(shots, 'map-ink.png')); fs.copyFileSync(f, path.join(shots, 'map.json')); }

  await p.evaluate(() => { notice = ''; }); const two = await ctx.newPage(); watch(two); await two.goto(url); await two.click('[data-tool=hand]'); await two.focus('[data-id=bridge]'); await two.keyboard.press('Enter'); await p.evaluate(() => dispatchEvent(new Event('focus'))); assert(await p.evaluate(() => now.places.some(o => o.id === 'bridge2'))); done('set down from the keyboard; a second window keeps in step'); await two.close();
  const slow = await p.evaluate(() => { const one = now.ink[0], many = []; for (let i = 0; i < 1500; i++) many.push({ kind: 'pen', width: 1.5, points: one.points.map(q => [q[0] * .5 + i % 40 * 5, q[1] * .1 + i * .5]) }); now = { ...now, ink: [...now.ink, ...many] }; dirty = true; render(); const t0 = performance.now(); for (let i = 0; i < 10; i++) { dirty = true; render(); } g.getImageData(0, 0, 1, 1); return [(performance.now() - t0) / 10, JSON.stringify(now).length]; }); console.log(`     with 1500 more scribbles a redraw takes ${slow[0].toFixed(1)} ms; ${(slow[1] / 1e6).toFixed(1)} MB kept`);

  // The valley as it is: picked as a file, laid faintly under, its things set down where the game has them.
  const game = path.join(__dirname, '../../layout.json'), layout = JSON.parse(fs.readFileSync(game, 'utf8'));
  await p.evaluate(() => localStorage.clear()); await p.reload(); await p.evaluate(() => { window.showSaveFilePicker = undefined; });
  await p.setInputFiles('#layout', game); await p.waitForFunction(() => now.valley); s = await see(); const by = id => s.map.places.find(o => o.id === id);
  assert.equal(s.map.size.w, layout.map.w); assert.equal(s.map.size.h, layout.map.h); assert(['jam1', 'jam2', 'jam3', 'jam4', 'gate', 'crossing', 'lookout', 'spring', 'sheepfold', 'well', 'ford'].every(by));
  assert.deepEqual([by('well').x + layout.jam[0], by('well').z + layout.jam[1]], layout.well); assert.equal(s.map.ink.length, 0); await shot('valley');
  let out = toLayout(s.map, layout); assert.deepEqual([out.put, out.left, out.look], [[], [], []]); done('the valley opens under the sheet, and unchanged it puts nothing back');
  const faint = () => p.evaluate(() => { dirty = true; render(); const c = document.createElement('canvas').getContext('2d', { willReadFrequently: true }); c.canvas.width = cv.width; c.canvas.height = cv.height; c.drawImage(cv, 0, 0); const d = c.getImageData(0, 0, cv.width, cv.height).data; let n = 0; for (let k = 3; k < d.length; k += 4) if (d[k]) n++; return n; }), seen = await faint();
  await p.click('#hide'); assert(await faint() < seen / 3); await p.click('#hide'); await p.reload(); await p.evaluate(() => { window.showSaveFilePicker = undefined; }); assert(await faint() > seen * .9); done('it hides, shows, and is still there after a reload');

  const torn = path.join(tmp, 'torn.json'), kept = await p.evaluate(() => JSON.stringify([under, toFile(now)])); fs.writeFileSync(torn, JSON.stringify({ ...layout, lines: [{ kind: 'lane' }] }));
  await p.setInputFiles('#layout', torn); await p.waitForFunction(() => /cannot find the valley/.test(document.getElementById('say').textContent)); assert.equal(await p.evaluate(() => JSON.stringify([under, toFile(now)])), kept); await p.evaluate(() => { notice = ''; draw(); }); done('a damaged layout.json changes nothing');

  const o = [-s.map.size.x0, -s.map.size.z0], sheet = (x, z) => [o[0] + x - layout.jam[0], o[1] + z - layout.jam[1]];
  await drag('jam2', ...sheet(-42, -175)); await drag('well', ...sheet(150, 230)); await draw('footpath', [sheet(150, 40), sheet(190, 80)]); await draw('hedge', [sheet(175, 45), sheet(165, 80)]); await p.click('[data-id=stile]'); await p.mouse.click(...await at(...sheet(170, 60)));
  const saved = await get('#save'); await shot('valley-drawn-over'); if (shots) fs.copyFileSync(saved, path.join(shots, 'valley-map.json')); out = toLayout(JSON.parse(fs.readFileSync(saved, 'utf8')), layout);
  assert(Math.abs(out.layout.jams[1][1] + 175) < 2 && Math.abs(out.layout.well[0] - 150) < 2); assert.equal(out.layout.lines.length, layout.lines.length + 2); assert.deepEqual(out.left, []); assert(out.put.some(t => /stile/.test(t)));
  s = await see(); await p.setInputFiles('#file', saved); await p.waitForFunction(t => toFile(now) === t, fs.readFileSync(saved, 'utf8')); done('moved and drawn over the valley, it goes back into layout.json');

  const test = toLayout(JSON.parse(before), layout); assert.equal(test.layout.jam[0], layout.jam[0]); assert(test.left.some(t => /stream/.test(t)) && test.left.some(t => /^bog/.test(t))); assert(test.put.length > 20); done(`the test map: ${test.put.length} things put in, ${test.left.length} listed as not placed`);

  const place = (id, x, z) => ({ size: s.map.size, places: [{ id, x: x - layout.jam[0], z: z - layout.jam[1], turn: 0 }] }), edge = toLayout(place('church', 270, 262), layout), mill = toLayout(place('mill', 60, 200), layout);
  assert(/^church/.test(edge.left[0]) && edge.layout.church[0] === layout.church[0]); assert(mill.layout.mill[0] < 0 && mill.layout.mill[1] === 200 && /^mill/.test(mill.look[0])); done('a church too near the edge is refused, and the mill keeps to its bank');

  assert.deepEqual(wrong, []); done('no console errors, nothing fetched'); await b.close(); console.log('PASS ' + which);
})().catch(e => { console.error('FAIL', e); process.exit(1); });
