// web/ + build/data + three.js -> dist/site, a folder that can be served from any address
import fs from 'node:fs'; import path from 'node:path'; process.chdir(path.join(import.meta.dirname, '..'));
const O = 'dist/site/', three = 'node_modules/three/'; fs.rmSync('dist', { recursive: true, force: true }); fs.cpSync('web', O, { recursive: true }); fs.cpSync('build/data', O + 'data', { recursive: true });
for (const f of ['glyphs.json', 'strike.json']) fs.renameSync(O + f, O + 'data/' + f);
fs.cpSync('build/vendor', O + 'vendor', { recursive: true });
fs.copyFileSync('CREDITS.md', O + 'CREDITS.md'); console.log('dist/site', fs.readdirSync(O, { recursive: true }).length, 'files');
