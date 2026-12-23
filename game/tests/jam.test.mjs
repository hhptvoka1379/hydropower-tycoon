import { test } from 'node:test';
import assert from 'node:assert/strict';
import { LEVEL, RULES, SKILLS, act, channelClear, clone, crests, createJam, hidden, preview } from '../restore/jam.js';
import { solve } from '../restore/solve.js';

const ALL = Object.fromEntries(Object.keys(SKILLS).map(k => [k, true]));
const hours = s => s.day * RULES.dayHours + s.hour;
const inChannel = p => LEVEL.channel.some(c => c >= p.col && c < p.col + p.len);
const orRest = (s, a) => { if (!act(s, a).ok) assert.ok(act(s, { type: 'rest' }).ok); };

// Plays one policy: strip everything, then keep pulling whatever `pick` chooses.
function play(skills, pick, careful) {
  const s = createJam({ skills });
  for (let i = 0; i < 500 && !channelClear(s); i++) {
    const patch = LEVEL.patches.find(p => s.brush[p.id] > 0);
    if (patch) { orRest(s, { type: 'strip', patch: patch.id }); continue; }
    const can = s.pieces.filter(p => inChannel(p) && !(careful && preview(s, p.id).floods));
    if (!can.length) { orRest(s, { type: 'wait' }); continue; }
    orRest(s, { type: 'pull', id: pick(can).id });
  }
  return s;
}
const highest = c => [...c].sort((a, b) => b.row - a.row)[0];
const lowest = c => [...c].sort((a, b) => a.row - b.row)[0];

test('the layout is sound: nothing falls by itself and the pool sits at the lowest column', () => {
  const s = createJam();
  assert.equal(s.level, Math.min(...crests(s.pieces)));
  const ghost = { id: 'x', kind: 'log', col: 0, row: 9, len: 1 };
  assert.deepEqual(preview({ ...s, pieces: [...s.pieces, ghost] }, 'x').falls, []);
});

test('solvable without skills, and planning ahead at least halves unplanned careful play', () => {
  const best = solve({});
  const plain = play({}, highest, true);
  assert.ok(best && channelClear(plain) && plain.floods === 0);
  assert.ok(best.hours * 2 <= hours(plain), `${best.hours} vs ${hours(plain)}`);
});

test('tearing out the lowest log floods and costs more than careful play', () => {
  const rash = play({}, lowest, false);
  assert.ok(rash.floods >= 1);
  assert.ok(hours(rash) > hours(play({}, highest, true)));
});

test('levers, ditching and ropes each save time alone, and all four save more', () => {
  const none = solve({}).hours, all = solve(ALL).hours;
  for (const k of ['levers', 'ditching', 'ropes']) {
    const h = solve({ [k]: true }).hours;
    assert.ok(h < none, `${k}: ${h} vs ${none}`);
    assert.ok(all < h, `all: ${all} vs ${k}: ${h}`);
  }
});

test('reading water replaces an hour of study', () => {
  const a = createJam(), b = createJam({ skills: { water: true } });
  for (const s of [a, b]) act(s, { type: 'strip', patch: 'mid' });
  assert.ok(act(a, { type: 'study', id: 'a' }).ok);
  assert.equal(a.hour, b.hour + 1);
  assert.equal(act(b, { type: 'study', id: 'a' }).ok, false);
});

test('waiting never clears the jam', () => {
  const s = createJam();
  for (let i = 0; i < 60; i++) act(s, { type: 'rest' });
  assert.equal(channelClear(s), false);
});

test('lads bleed the pool, and are soaked if left at the base during a big pull', () => {
  const s = createJam();
  act(s, { type: 'hire' }); act(s, { type: 'hire' });
  act(s, { type: 'assign', lad: 0, job: 'prod' });
  act(s, { type: 'strip', patch: 'right' });
  assert.ok(s.level < LEVEL.water);
  const called = clone(s);
  assert.ok(act(s, { type: 'pull', id: 'e' }).ok);
  assert.equal(s.soakings, 1);
  act(called, { type: 'assign', lad: 0, job: 'bank' });
  assert.ok(act(called, { type: 'pull', id: 'e' }).ok);
  assert.equal(called.soakings, 0);
});

test('random play never gets stuck and is repeatable', () => {
  const run = seed => {
    let x = seed;
    const r = n => (x = (x * 48271) % 2147483647) % n;
    const s = createJam({ seed });
    for (let i = 0; i < 3000 && !s.done; i++) {
      const acts = [{ type: 'rest' }, { type: 'wait' }, { type: 'hire' }, { type: 'relief' }, { type: 'stake' },
        { type: 'assign', lad: r(2), job: ['brush', 'prod', 'bank'][r(3)] }, { type: 'strip', patch: LEVEL.patches[r(3)].id },
        ...s.pieces.filter(p => !hidden(s, p)).map(p => ({ type: 'pull', id: p.id }))];
      act(s, acts[r(acts.length)]);
      assert.ok(s.level >= 0 && s.load >= 0 && s.purse >= 0 && s.hour <= RULES.dayHours);
      assert.ok(s.level <= Math.min(...crests(s.pieces)) + 1e-9);
    }
    assert.ok(s.done, `seed ${seed} stuck`);
    return clone(s);
  };
  for (let seed = 1; seed <= 100; seed++) assert.deepEqual(run(seed), run(seed));
});
