// the four big files the page needs are not in git: assets.lock names them with size and sha256.
// node tools/assets.mjs lock   writes the list from build/data;   check   compares;   fetch <base url>   downloads what is missing
import fs from 'node:fs'; import path from 'node:path'; import { createHash } from 'node:crypto';
process.chdir(path.join(import.meta.dirname, '..')); const D = 'build/data/', sha = b => createHash('sha256').update(b).digest('hex'), [cmd = 'check', url] = process.argv.slice(2);
const list = () => fs.readdirSync(D, { recursive: true }).map(String).filter(f => fs.statSync(D + f).isFile()).sort();
if (cmd === 'lock') { fs.writeFileSync('assets.lock', JSON.stringify(Object.fromEntries(list().map(f => { const b = fs.readFileSync(D + f); return [f, { bytes: b.length, sha256: sha(b) }]; })), null, 1) + '\n'); console.log('locked', list().length); process.exit(); }
let bad = 0; for (const [f, w] of Object.entries(JSON.parse(fs.readFileSync('assets.lock')))) {
  const have = () => fs.existsSync(D + f) && sha(fs.readFileSync(D + f)) === w.sha256; if (have()) continue;
  if (cmd === 'fetch') { const r = await fetch(url.replace(/\/$/, '') + '/' + f.replaceAll('/', '_')); if (r.ok) { fs.mkdirSync(path.dirname(D + f), { recursive: true }); fs.writeFileSync(D + f, Buffer.from(await r.arrayBuffer())); } if (r.ok && have()) continue; }
  bad++; console.log('missing or different:', f); }
console.log('RESULT', bad ? 'FAIL' : 'PASS', 'assets'); process.exit(bad ? 1 : 0);
