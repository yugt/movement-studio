// credits and the licences of the served libraries go out with the page
import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'; process.chdir(path.join(import.meta.dirname, '..'));
const need = createRequire(import.meta.url), folder = n => { let d = path.dirname(need.resolve(n)); while (!fs.existsSync(d + '/package.json') || JSON.parse(fs.readFileSync(d + '/package.json')).name !== n) d = path.dirname(d); return d; };
const text = n => { const d = folder(n), f = fs.readdirSync(d).find(f => /^licen[cs]e/i.test(f)); return `${n} ${JSON.parse(fs.readFileSync(d + '/package.json')).version}\n\n${f ? fs.readFileSync(path.join(d, f), 'utf8') : 'MIT License'}`; };
fs.copyFileSync('CREDITS.md', 'dist/site/CREDITS.md'); fs.writeFileSync('dist/site/LICENSE.txt', ['three', 'meshoptimizer'].map(text).concat('This watch\n\n' + fs.readFileSync('LICENSE', 'utf8')).join('\n\n----\n\n'));
