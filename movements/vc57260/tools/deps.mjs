// walk every import from app.js and report files that are not there
import fs from 'node:fs'; import path from 'node:path';
const map = { three: './vendor/three.webgpu.js', 'three/webgpu': './vendor/three.webgpu.js', 'three/tsl': './vendor/three.tsl.js' }, seen = new Set(), todo = ['app.js'];
while (todo.length) { const f = todo.pop(); if (seen.has(f)) continue; seen.add(f); if (!fs.existsSync(f)) { console.log('MISSING', f); continue; }
  for (const m of fs.readFileSync(f, 'utf8').matchAll(/^\s*(?:import|export|\})[^'"\n]*?from\s*['"]([^'"]+)['"]|^import\s*['"]([^'"]+)['"]/gm)) { const s = m[1] || m[2]; todo.push(path.normalize(map[s] || (s.startsWith('three/addons/') ? 'vendor/jsm/' + s.slice(13) : path.join(path.dirname(f), s)))); } }
console.log([...seen].join('\n'));
