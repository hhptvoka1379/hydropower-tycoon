// Puts a saved map.json into a copy of layout.json and lists what it could not place. The game's own file is never touched.
//   node godot/tools/map/to-layout.cjs map.json [layout.json] [out.json] [--replace]
// What is drawn is added to what is there. With --replace, each kind that was drawn takes the place of the old of that kind.
const fs = require('fs'), path = require('path');

const WAYS = { packhorse: 'pack', lane: 'lane', footpath: 'path', hedge: 'hedge', ditch: 'ditch' };
const FIELDS = { wood: ['oakwood', 'oakwood', 'deepwood', 'alders'], meadow: ['meadow', 'meadow'], grain: ['barley', 'barley', 'wheat'] }; // first what it becomes, then what --replace takes out
const SPOTS = { mill: 'mill', cottage: 'cottage', church: 'church', stall: 'stall', crossing: 'crossing', gate: 'gate', ford: 'ford', bridge: 'bridge', lookout: 'lookout', spring: 'spring', sheepfold: 'sheepfold', barn: 'barn', well: 'well', horse: 'horse', tomas: 'tomas', tree: 'oak' };
const GROUND = [-292, -592, 292, 342];  // scripts/land.gd works out -300..300 by -600..350, and an area reaches 8 m past its edge
const WALK = [-284, -584, 284, 334];    // EDGE in scripts/land.gd
const SHELF = { church: 41, cottage: 21, lookout: 20, barn: 20, sheepfold: 18, mill: 18 };  // _shelves in land.gd levels the ground this far about them, and it must not run off the edge
const WET = ['ford', 'bridge'];         // these only work on the river

const r = n => Math.round(n * 10) / 10, gap = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]);
const inside = (p, [x0, z0, x1, z1]) => p[0] >= x0 && p[0] <= x1 && p[1] >= z0 && p[1] <= z1;

function cx(layout, z) { // as in scripts/land.gd
  const s = layout.stream, mid = layout.jam[1], t = Math.max(0, Math.min(1, (Math.abs(z - mid) - s.bends_from[0]) / (s.bends_from[1] - s.bends_from[0]))), on = t * t * (3 - 2 * t);
  return s.bends.reduce((x, b) => x + on * b[0] * Math.sin(z * b[1] + b[2]), s.amp * (Math.sin(z * s.freq + s.phase) - Math.sin(mid * s.freq + s.phase)));
}

function cut(points, box) { // what of an area lies on the worked-out ground
  const sides = [[0, box[0], 1], [1, box[1], 1], [0, box[2], -1], [1, box[3], -1]];
  return sides.reduce((ring, [k, edge, way]) => ring.flatMap((b, i) => {
    const a = ring[(i + ring.length - 1) % ring.length], ina = (a[k] - edge) * way >= 0, inb = (b[k] - edge) * way >= 0;
    const t = (edge - a[k]) / (b[k] - a[k]), m = ina !== inb ? [[0, 1].map(j => r(a[j] + (b[j] - a[j]) * t))] : [];
    return inb ? [...m, b] : m;
  }), points);
}

function meets(a, b, c, d) { // where two pieces of line cross, or nothing
  const x = b[0] - a[0], y = b[1] - a[1], u = d[0] - c[0], v = d[1] - c[1], n = x * v - y * u;
  if (!n) return null;
  const t = ((c[0] - a[0]) * v - (c[1] - a[1]) * u) / n, q = ((c[0] - a[0]) * y - (c[1] - a[1]) * x) / n;
  return t >= 0 && t <= 1 && q >= 0 && q <= 1 ? [a[0] + x * t, a[1] + y * t] : null;
}

function toLayout(map, old, replace) {
  const layout = JSON.parse(JSON.stringify(old)), put = [], left = [], look = [];
  const game = p => [r(p[0] + old.jam[0]), r(p[1] + old.jam[1])];
  const n = (count, what) => `${count} ${what}${count === 1 ? '' : 's'}`;

  const box = [...game([map.size.x0, map.size.z0]), r(map.size.w), r(map.size.h)], was = old.map;
  if ([was.x0, was.z0, was.w, was.h].some((v, i) => Math.abs(v - box[i]) > 1)) {
    layout.map = { x0: box[0], z0: box[1], w: box[2], h: box[3] };
    put.push(`map: the sheet is ${box[2]} by ${box[3]} m from ${box[0]}, ${box[1]}`);
  }

  // Lines
  const drawn = {};
  let streams = 0;
  for (const l of map.lines || []) {
    const kind = WAYS[l.kind], points = l.points.map(game);
    if (l.kind === 'stream') { streams++; continue; }
    if (!kind || points.length < 2) { left.push(`a ${l.kind} line of ${n(points.length, 'point')}`); continue; }
    (drawn[kind] ||= []).push({ kind, ...(kind !== 'hedge' && { width: l.width }), ...(kind === 'ditch' && { depth: 0.5 }), points });
    const off = points.filter(p => !inside(p, WALK)).length;
    if (off) look.push(`${l.kind} from ${points[0]}: ${off} of ${n(points.length, 'point')} lie beyond where anyone can walk`);
  }
  for (const [kind, ways] of Object.entries(drawn)) {
    if (replace) {
      const keep = layout.lines.filter(l => l.kind !== kind || l.bed); // the leats cut through the bank carry the water
      put.push(`lines: ${n(layout.lines.length - keep.length, `old ${kind} line`)} taken out`);
      layout.lines = keep;
    }
    layout.lines.push(...ways);
    put.push(`lines: ${n(ways.length, `${kind} line`)} added`);
  }
  if (streams) left.push(`the stream (${n(streams, 'line')}): the game works its river out from the numbers in "stream", one x for each z, and keeps no points`);

  // Areas
  const fields = {};
  for (const a of map.areas || []) {
    const to = FIELDS[a.kind], whole = a.points.map(game), points = to && whole.every(p => inside(p, GROUND)) ? whole : to && cut(whole, GROUND);
    if (!to || points.length < 3) { left.push(`a ${a.kind} area from ${whole[0]}${to ? ': it lies off the worked-out ground' : ''}`); continue; }
    if (points !== whole) look.push(`${a.kind} area from ${whole[0]}: cut at the edge of the worked-out ground`);
    (fields[a.kind] ||= []).push({ kind: to[0], points });
  }
  for (const [kind, areas] of Object.entries(fields)) {
    const [to, ...gone] = FIELDS[kind];
    if (replace) {
      const keep = layout.areas.filter(a => !gone.includes(a.kind));
      put.push(`areas: ${n(layout.areas.length - keep.length, `old ${kind} area`)} taken out`);
      layout.areas = keep;
    }
    layout.areas.push(...areas);
    put.push(`areas: ${n(areas.length, `${to} area`)} added`);
  }

  // Places
  const move = (name, at) => {
    const from = old[name];
    if (from && gap(from, at) < 1) return false; // where it was, give or take the rounding
    layout[name] = at; put.push(`${name}: ${from ? from.join(', ') : 'new'} -> ${at.join(', ')}`); return true;
  };
  const stiles = [], jams = layout.jams.map(j => [...j]), moved = [], behind = [];
  for (const p of map.places || []) {
    const at = game([p.x, p.z]), id = p.id, jam = /^jam([1-4])$/.exec(id);
    if (p.turn) look.push(`${id}: turned ${p.turn}°, and layout.json keeps no turn for it`);
    if (id.startsWith('stile')) { stiles.push([id, at]); continue; }
    if (id === 'jam1') { if (gap(at, old.jam) >= 1) left.push(`jam1 at ${at}: the first jam stays at ${old.jam}, the ground there was picked for it. Move the others about it`); continue; }
    if (!jam && !SPOTS[id]) {
      const why = id === 'bog' || id === 'pools' ? (id === 'bog' ? 'the bog is an area in "areas", which the sheet cannot draw' : 'a pool in "pools" needs a size and a level') : /\d$/.test(id) ? 'the game has only one of these' : 'the game has no name for it';
      left.push(`${id} at ${at}: ${why}`); continue;
    }
    if (!inside(at, WALK)) { left.push(`${id} at ${at}: beyond where anyone can walk`); continue; }
    const s = SHELF[id];
    if (s && !inside(at, [-300 + s, -600 + s, 300 - s, 350 - s])) { left.push(`${id} at ${at}: it needs ${s} m of worked-out ground all round`); continue; }
    const off = Math.abs(at[0] - cx(old, at[1]));
    if (id === 'mill') { // buildings.gd stands it on the west bank whatever x says, so x follows the river
      const x = r(cx(old, at[1]) + old.mill[0] - cx(old, old.mill[1])), far = Math.round(Math.abs(at[0] - x));
      if (Math.abs(at[1] - old.mill[1]) < 1 && far < 2) continue;
      if (far > 10) look.push(`mill: set down ${far} m from where its wheel meets the river, so only how far north was taken`);
      at[0] = x;
    }
    if (jam) {
      const i = jam[1] - 1, from = old.jams[i];
      if (gap(from, at) < 1) continue;
      jams[i] = [r(cx(old, at[1])), at[1]]; moved.push([id, from, jams[i], off]);
      continue;
    }
    if (move(SPOTS[id], at)) {
      if (WET.includes(id) && off > 10) look.push(`${id}: ${Math.round(off)} m from the river`);
      if (id === 'spring') for (const q of layout.pools) if (old.spring && gap(q, old.spring) < 1) { q[0] = at[0]; q[1] = at[1]; put.push('pools: the spring’s pool goes with it'); }
      if (old[SPOTS[id]]) behind.push(id);
    }
  }

  if (behind.length) look.push(`paths and hedges that led to the old spots have not moved: ${behind.join(', ')}`);

  // The jams are judged together: two may move past where the other used to be.
  if (moved.length && jams.some((j, i) => i && j[1] >= jams[i - 1][1])) left.push(`${moved.map(m => m[0]).join(', ')}: the jams must stay in order going north, so all stay where they were`);
  else for (const [id, from, to, off] of moved) {
    layout.jams = jams; put.push(`${id}: ${from.join(', ')} -> ${to.join(', ')} (on the river)`);
    if (off > 10) look.push(`${id}: set down ${Math.round(off)} m from the river, so only how far north was taken`);
    if (Math.abs(from[1] - to[1]) > 20) look.push(`${id}: moved ${Math.round(Math.abs(from[1] - to[1]))} m; "stream.falls" and the pools around it stay where they were`);
  }

  // A stile is not kept anywhere: the game makes one where a narrow footpath goes through a hedge, a field's own hedge too.
  const crossings = [], hedges = [...layout.lines.filter(l => l.kind === 'hedge').map(l => l.points), ...layout.areas.filter(a => a.hedge).map(a => [...a.points, a.points[0]])];
  for (const f of layout.lines.filter(l => l.kind === 'path' && l.width <= 2)) for (const h of hedges)
    for (let i = 1; i < f.points.length; i++) for (let j = 1; j < h.length; j++) { const q = meets(f.points[i - 1], f.points[i], h[j - 1], h[j]); if (q) crossings.push(q); }
  for (const [id, at] of stiles)
    if (!crossings.some(q => gap(q, at) < 6)) left.push(`${id} at ${at}: no footpath of 2 m or less goes through a hedge there. Draw both and the stile comes by itself`);
    else put.push(`${id}: a footpath goes through a hedge at ${at}, so the game puts a stile there`);

  const pens = (map.ink || []).filter(s => s.kind === 'pen').length;
  if (pens) left.push(`${n(pens, 'pen stroke')}: pictures and notes, for the held map only (map-ink.png)`);
  return { layout, put, left, look };
}

// One thing to a line, like the file by hand.
function write(layout) {
  const one = v => JSON.stringify(v).replace(/([,:])(?=[\["{\d-])/g, '$1 ');
  return '{\n' + Object.entries(layout).map(([k, v]) => `  ${one(k)}: ` + (Array.isArray(v) && typeof v[0] === 'object' && v.length > 3 ? '[\n' + v.map(i => '    ' + one(i)).join(',\n') + '\n  ]' : one(v))).join(',\n') + '\n}\n';
}

if (require.main === module) {
  const args = process.argv.slice(2).filter(a => a !== '--replace'), replace = process.argv.includes('--replace');
  const [from, base = path.join(__dirname, '../../layout.json'), out = from && path.join(path.dirname(from), 'layout-from-map.json')] = args;
  if (!from) { console.error('node godot/tools/map/to-layout.cjs map.json [layout.json] [out.json] [--replace]'); process.exit(2); }
  if (path.resolve(out) === path.resolve(base)) { console.error('Give another name to write to: ' + base + ' is left as it is.'); process.exit(2); }
  const read = f => JSON.parse(fs.readFileSync(f, 'utf8'));
  const { layout, put, left, look } = toLayout(read(from), read(base), replace);
  fs.writeFileSync(out, write(layout));
  for (const [head, list] of [['Put in', put], ['Could not place', left], ['Look at', look]]) if (list.length) console.log(`${head}:\n  ${list.join('\n  ')}`);
  console.log('Wrote ' + out);
}
module.exports = { toLayout };
