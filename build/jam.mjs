// Builds the playable single-jam page: dist/jam.html, one offline file.
import { build } from 'esbuild';
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { join, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { solve } from '../game/restore/solve.js';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const all = { water: true, levers: true, ditching: true, ropes: true };

const result = await build({
  entryPoints: [join(ROOT, 'game', 'jam', 'main.js')], bundle: true, format: 'iife', target: 'es2020',
  write: false, legalComments: 'none', logLevel: 'warning',
  define: { __PAR_NONE__: String(solve({}).hours), __PAR_ALL__: String(solve(all).hours) },
});
const css = readFileSync(join(ROOT, 'game', 'jam', 'page.css'), 'utf8');
const html = `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>The Mill Race Jam</title>
<meta name="claude:search" content="A small puzzle game: clear a jam of logs and stones from a stream without flooding the fields below. Pull timber in the right order, strip brush, hire help. An early playable test of a stream-clearing game set in 1670s England.">
<style>${css}</style></head>
<body>
<main>
  <header>
    <h1>The mill race jam</h1>
    <p>Clear the three middle spans so water reaches the wheel, without flooding the fields below.</p>
    <details><summary>How it works</summary>
      <ul>
        <li>The pool stands no higher than the lowest part of the jam. Lower a part and the difference rushes downstream.</li>
        <li>The ditches can carry 1.25 rows of water. It clears at a quarter of a row an hour. More than that floods, and costs you the rest of the day and two more.</li>
        <li>A log with less than half of itself resting on something gives way. If water reaches it, it washes downstream and adds to the flood.</li>
        <li>Pinned or sunken timber is slower to pull. Rain fills the pool back up, but only as high as the jam allows.</li>
      </ul>
    </details>
  </header>
  <div>
    <div class="card" id="status"></div>
    <div id="stage"></div>
    <div class="card" style="margin-top:12px"><h2>What happened</h2><ul id="log" aria-live="polite"></ul></div>
  </div>
  <aside>
    <div class="card" id="selected"></div>
    <div class="card"><h2>Your day</h2><div id="actions"></div><button data-a="again">Start over</button></div>
    <div class="card" id="lads"></div>
    <div class="card"><details open><summary>Skills from neighbours</summary><p class="hint">In the full game you earn these. Here, switch them on to compare.</p><div id="skills"></div></details></div>
  </aside>
</main>
<script>${result.outputFiles[0].text.replace(/<\/(script|style)/gi, '<\\/$1')}</script>
</body></html>
`;
mkdirSync(join(ROOT, 'dist'), { recursive: true });
writeFileSync(join(ROOT, 'dist', 'jam.html'), html);
console.log(`wrote dist/jam.html (${Buffer.byteLength(html)} bytes)`);
