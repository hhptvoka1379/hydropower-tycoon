// Rules for one debris jam. Pure: no DOM, renderer, clock or unseeded randomness.
// The jam is a grid seen from downstream. Row 0 sits on the stream bed. Water stands behind it,
// no higher than the lowest column, and pours through when a column is lowered.

export const RULES = {
  dayHours: 10,
  cap: 1.25,          // water the ditches below can carry at once
  drain: 0.25,        // how fast that clears, per hour
  sweptLoad: 0.25,    // each loose log washing down adds this much
  wage: 8,            // pence a day: from the steward on this first jam, from the mill toll once the wheel turns
  ladWage: 4,         // pence a day each
  maxLads: 2,
  brushHours: 2,      // your hours to strip one patch
  ladRate: 0.5,       // a lad does half your work in an hour
  prodRate: 0.1,      // rows of water one lad bleeds off per hour
  inflow: { dry: 0.35, wet: 1.0 },
};

export const LEVEL = {
  cols: 7,
  channel: [2, 3, 4], // these columns must be empty
  water: 3,
  patches: [
    { id: 'left', name: 'left bank', cols: [0, 1] },
    { id: 'mid', name: 'middle', cols: [2, 3, 4] },
    { id: 'right', name: 'right bank', cols: [5, 6] },
  ],
  pieces: [
    { id: 's1', kind: 'stone', col: 0, row: 0, len: 1 },
    { id: 'a', kind: 'log', col: 1, row: 0, len: 3 },
    { id: 'b', kind: 'log', col: 4, row: 0, len: 2 },
    { id: 's2', kind: 'stone', col: 6, row: 0, len: 1 },
    { id: 'c', kind: 'log', col: 0, row: 1, len: 2 },
    { id: 'd', kind: 'log', col: 2, row: 1, len: 3 },
    { id: 'e', kind: 'log', col: 5, row: 1, len: 2 },
    { id: 'f', kind: 'log', col: 0, row: 2, len: 2 },
    { id: 'g', kind: 'log', col: 2, row: 2, len: 2 },
    { id: 'h', kind: 'log', col: 4, row: 2, len: 3 },
    { id: 'i', kind: 'log', col: 1, row: 3, len: 3 },
    { id: 'j', kind: 'log', col: 4, row: 3, len: 2 },
    { id: 'k', kind: 'log', col: 1, row: 4, len: 3 },
  ],
};

export const SKILLS = {
  water: { name: 'Reading water', from: 'Wren', does: 'See what any log is holding, at no cost.' },
  levers: { name: 'Levers', from: 'Ilse', does: 'Pinned timber comes out much faster.' },
  ditching: { name: 'Ditching', from: 'Tomas', does: 'A relief channel takes a row and a half of water in 2 hours.' },
  ropes: { name: 'Ropes and horse', from: 'Bram', does: 'Long logs and stones haul in half the time.' },
};

const round = x => Math.round(x * 100) / 100;

function seededWet(seed, day) {
  let x = (Math.imul(seed ^ 0x9e3779b9, 2654435761) + Math.imul(day + 1, 40503)) >>> 0;
  x ^= x << 13; x >>>= 0; x ^= x >>> 17; x ^= x << 5; x >>>= 0;
  return x % 100 < 35;
}

export function createJam(opts = {}) {
  const level = opts.level ?? LEVEL;
  const skills = Object.assign({ water: false, levers: false, ditching: false, ropes: false }, opts.skills);
  return {
    seed: opts.seed ?? 7,
    skills,
    pieces: level.pieces.map(p => ({ ...p })),
    brush: Object.fromEntries(LEVEL.patches.map(p => [p.id, RULES.brushHours])),
    level: level.water,
    load: 0,
    day: 0,
    hour: 0,
    purse: 12,
    lads: [],
    relief: false,
    studied: [],
    floods: 0,
    soakings: 0,
    staked: false,
    done: false,
  };
}

export const clone = s => JSON.parse(JSON.stringify(s));
export const isWet = (s, day = s.day) => seededWet(s.seed, day);

const cells = p => Array.from({ length: p.len }, (_, i) => p.col + i);
const at = (pieces, col, row) => pieces.find(p => p.row === row && col >= p.col && col < p.col + p.len);

export function crests(pieces) {
  return Array.from({ length: LEVEL.cols }, (_, c) => {
    let r = 0;
    while (at(pieces, c, r)) r++;
    return r;
  });
}

export function hidden(s, p) {
  const mid = p.col + Math.floor((p.len - 1) / 2);
  const patch = LEVEL.patches.find(q => q.cols.includes(mid));
  return s.brush[patch.id] > 0;
}

export const isLoaded = (s, p) => cells(p).some(c => at(s.pieces, c, p.row + 1));
export const isSubmerged = (s, p) => s.level >= p.row + 1;
export const channelClear = s => !s.pieces.some(p => cells(p).some(c => LEVEL.channel.includes(c)));

export function pullHours(s, p) {
  let h = p.kind === 'stone' ? 3 : p.len;
  if (s.skills.ropes && (p.kind === 'stone' || p.len >= 3)) h *= 0.5;
  if (isLoaded(s, p)) h *= s.skills.levers ? 1.25 : 2;
  if (isSubmerged(s, p)) h += 1;
  return Math.ceil(h * 2) / 2;
}

// What happens if this piece comes out now. Does not change the state.
export function preview(s, id) {
  const target = s.pieces.find(p => p.id === id);
  let rest = s.pieces.filter(p => p !== target);
  const falls = [];
  for (;;) {
    // A piece with less than half of itself resting on something gives way.
    const loose = rest.filter(p => p.row > 0 && cells(p).filter(c => at(rest, c, p.row - 1)).length < Math.ceil(p.len / 2));
    if (!loose.length) break;
    falls.push(...loose);
    rest = rest.filter(p => !loose.includes(p));
  }
  const level = Math.min(s.level, ...crests(rest));
  const release = round(s.level - level);
  const swept = falls.filter(p => s.level >= p.row + 0.5);
  const load = round(s.load + release + swept.length * RULES.sweptLoad);
  return { rest, falls: falls.map(p => p.id), swept: swept.map(p => p.id), release, level, load, floods: load > RULES.cap };
}

export function reliefPlan(s) {
  return s.skills.ditching ? { hours: 2, amount: 1.5 } : { hours: 6, amount: 0.5 };
}

// Time passes: the ditches clear, and lads work alongside you.
function pass(s, hours, events) {
  for (let t = 0; t < hours - 1e-9; t += 0.5) {
    const step = Math.min(0.5, hours - t);
    s.load = round(Math.max(0, s.load - RULES.drain * step));
    for (const lad of s.lads) {
      if (lad === 'brush') {
        const patch = LEVEL.patches.find(p => s.brush[p.id] > 0);
        if (patch) {
          s.brush[patch.id] = round(Math.max(0, s.brush[patch.id] - RULES.ladRate * step));
          if (!s.brush[patch.id]) events.push({ type: 'stripped', patch: patch.name, by: 'lads' });
        }
      } else if (lad === 'prod' && s.level > 0) {
        const bled = Math.min(s.level, RULES.prodRate * step);
        s.level = round(s.level - bled);
        s.load = round(s.load + bled);
      }
    }
    s.hour = round(s.hour + step);
  }
}

const fail = reason => ({ ok: false, reason, events: [] });
const enoughDay = (s, h) => s.hour + h <= RULES.dayHours + 1e-9;

export function act(s, a) {
  if (s.done) return fail('The jam is cleared and the banks are staked.');
  const events = [];
  const need = h => (enoughDay(s, h) ? null : fail(`That takes ${h} h and there is not enough daylight left. Rest until morning.`));

  switch (a.type) {
    case 'strip': {
      const patch = LEVEL.patches.find(p => p.id === a.patch);
      if (!patch || !s.brush[patch.id]) return fail('Nothing left to strip there.');
      const h = s.brush[patch.id];
      if (!enoughDay(s, h)) return need(h);
      pass(s, h, events);
      if (s.brush[patch.id]) events.push({ type: 'stripped', patch: patch.name, by: 'you' });
      s.brush[patch.id] = 0;
      break;
    }
    case 'study': {
      const p = s.pieces.find(q => q.id === a.id);
      if (!p || hidden(s, p)) return fail('You cannot see that one yet.');
      if (s.skills.water || s.studied.includes(p.id)) return fail('You already know what it holds.');
      if (!enoughDay(s, 1)) return need(1);
      pass(s, 1, events);
      s.studied.push(p.id);
      break;
    }
    case 'pull': {
      const p = s.pieces.find(q => q.id === a.id);
      if (!p || hidden(s, p)) return fail('You cannot get at that one yet.');
      const h = pullHours(s, p);
      if (!enoughDay(s, h)) return need(h);
      pass(s, h, events);
      const out = preview(s, p.id);
      s.pieces = out.rest;
      s.level = out.level;
      s.load = out.load;
      s.studied = [];
      events.push({ type: 'pulled', id: p.id, falls: out.falls, swept: out.swept, release: out.release });
      if (s.lads.includes('prod') && (out.release >= 0.5 || out.swept.length)) {
        s.lads = s.lads.filter(j => j !== 'prod');
        s.soakings++;
        events.push({ type: 'soaked' });
      }
      if (out.floods) {
        // The rest of today and the next two days go on shoring ditch banks, with no toll from the mill.
        s.floods++;
        s.day += 3;
        s.hour = 0;
        s.load = 0;
        s.lads = [];
        events.push({ type: 'flood' });
      }
      break;
    }
    case 'relief': {
      if (s.relief) return fail('The relief channel is already cut.');
      if (s.level <= 0) return fail('There is no water left to draw off.');
      const plan = reliefPlan(s);
      if (!enoughDay(s, plan.hours)) return need(plan.hours);
      pass(s, plan.hours, events);
      s.level = round(Math.max(0, s.level - plan.amount));
      s.relief = true;
      events.push({ type: 'relief', amount: plan.amount });
      break;
    }
    case 'wait': {
      if (!enoughDay(s, 1)) return need(1);
      pass(s, 1, events);
      break;
    }
    case 'hire': {
      if (s.lads.length >= RULES.maxLads) return fail('Two lads is all the village can spare.');
      if (s.purse < RULES.ladWage) return fail('You cannot pay a lad today.');
      s.purse -= RULES.ladWage;
      s.lads.push('bank');
      break;
    }
    case 'assign': {
      if (s.lads[a.lad] === undefined) return fail('No such lad.');
      if (!['brush', 'prod', 'bank'].includes(a.job)) return fail('Unknown job.');
      s.lads[a.lad] = a.job;
      break;
    }
    case 'rest': {
      const wet = isWet(s, s.day + 1);
      s.day++;
      s.hour = 0;
      s.load = 0;
      s.lads = [];
      s.level = round(Math.min(s.level + (wet ? RULES.inflow.wet : RULES.inflow.dry), ...crests(s.pieces)));
      s.purse += RULES.wage;
      events.push({ type: 'morning', wet });
      break;
    }
    case 'stake': {
      if (!channelClear(s)) return fail('Clear the channel first.');
      if (!enoughDay(s, 2)) return need(2);
      pass(s, 2, events);
      s.staked = true;
      s.done = true;
      events.push({ type: 'done' });
      break;
    }
    default:
      return fail('Unknown action.');
  }
  return { ok: true, events };
}
