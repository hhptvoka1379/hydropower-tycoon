// Finds the quickest way through a jam without flooding, working alone. Used to tune and test the level.
import { RULES, LEVEL, createJam, clone, act, channelClear, hidden } from './jam.js';

function push(heap, item) {
  heap.push(item);
  for (let i = heap.length - 1; i > 0;) {
    const up = (i - 1) >> 1;
    if (heap[up].t <= heap[i].t) break;
    [heap[up], heap[i]] = [heap[i], heap[up]];
    i = up;
  }
}
function pop(heap) {
  const top = heap[0], last = heap.pop();
  if (heap.length) {
    heap[0] = last;
    for (let i = 0; ;) {
      let m = i;
      for (const k of [2 * i + 1, 2 * i + 2]) if (k < heap.length && heap[k].t < heap[m].t) m = k;
      if (m === i) break;
      [heap[m], heap[i]] = [heap[i], heap[m]];
      i = m;
    }
  }
  return top;
}

const time = s => s.day * RULES.dayHours + s.hour;
const key = s => [s.pieces.map(p => p.id).join(''), LEVEL.patches.map(p => s.brush[p.id] ? 1 : 0).join(''),
  s.level, s.load, s.hour, s.day, s.relief ? 1 : 0].join('|');

export function solve(skills, seed = 7, level) {
  const start = createJam({ skills, seed, level });
  const heap = [{ t: 0, s: start, path: [] }];
  const seen = new Set();
  while (heap.length) {
    const { s, path } = pop(heap);
    if (channelClear(s)) return { hours: time(s), path, state: s };
    const k = key(s);
    if (seen.has(k)) continue;
    seen.add(k);
    const moves = [{ type: 'rest' }, { type: 'wait' }, { type: 'relief' },
      ...LEVEL.patches.map(p => ({ type: 'strip', patch: p.id })),
      ...s.pieces.filter(p => !hidden(s, p)).map(p => ({ type: 'pull', id: p.id }))];
    for (const m of moves) {
      if (m.type === 'rest' && (s.hour === 0 || s.day >= 6)) continue;
      const n = clone(s);
      if (!act(n, m).ok || n.floods) continue;
      push(heap, { t: time(n), s: n, path: [...path, m.id ? `pull ${m.id}` : m.patch ? `strip ${m.patch}` : m.type] });
    }
  }
  return null;
}
