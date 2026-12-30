// Sound of the watch: SuperCollider clips, placed by the watch's own time. Silent until asked.
import { blows, from, striking } from './strike.js';
export const log = [];                                                   // what was played, for the test
let ctx, out, low, clips = null, on = false, done = 0, heard = 0, beat = null, seen = -1e9, was = '', skew = 0;
const NAMES = ['tick', 'tock', 'ratchet'].flatMap(n => [0, 1, 2].map(i => n + i)).concat([0, 1, 2, 3, 4].map(i => 'gong' + i));
export const audible = () => on;
export async function toggle(v = !on) {
  on = v; if (!on) { if (ctx) out.gain.setTargetAtTime(0, ctx.currentTime, .03); return; }
  if (!ctx) { ctx = new (window.AudioContext || window.webkitAudioContext)(); out = ctx.createGain(); out.gain.value = 0; low = ctx.createDynamicsCompressor(); low.threshold.value = -10; low.ratio.value = 6; out.connect(low).connect(ctx.destination); }
  const up = ctx.resume(); clips ??= Promise.all(NAMES.map(async n => [n, await ctx.decodeAudioData(await (await fetch(`data/snd/${n}.wav`)).arrayBuffer())])).then(Object.fromEntries).then(c => { clips = c; }); await Promise.all([up, clips]); if (on) out.gain.setTargetAtTime(1, ctx.currentTime, .05);
}
function play(name, when, gain, cut, pan) { const s = ctx.createBufferSource(), g = ctx.createGain(), f = ctx.createBiquadFilter(), p = ctx.createStereoPanner(); s.buffer = clips[name]; g.gain.value = gain; f.type = 'lowpass'; f.frequency.value = cut; p.pan.value = pan; s.connect(f).connect(g).connect(p).connect(out); s.start(Math.max(ctx.currentTime, when)); log.push([name, +when.toFixed(4), +gain.toFixed(3)]); if (log.length > 400) log.shift(); }
// once a frame. ms, t: the watch's time; near: 0..1 how large it is on screen; face: 0..1 how far the tourbillon looks at us; what: the view (a new one is heard afresh)
export function sound(ms, t, near, face, what, live) {
  if (heard !== from) { heard = from; done = 0; }
  if (what !== was) { was = what; seen = performance.now(); } if (!on || !ctx || ctx.state !== 'running' || !clips || clips instanceof Promise) { beat = null; done = 0; return; }
  if (!live) { beat = null; return; } const late = ctx.outputLatency || ctx.baseLatency || 0, gap = ctx.currentTime - ms / 1000; skew = Math.abs(gap - skew) > .08 ? gap : skew + (gap - skew) * .01;      // both clocks are read unevenly: follow their difference slowly
  const at = dt => ms / 1000 + skew + dt - late, fresh = Math.exp(-(performance.now() - seen) / 6000), AHEAD = .16 + late;
  const last = Math.floor((t + AHEAD) * 5); if (beat === null || last - beat > 5 || last < beat) beat = Math.ceil(t * 5) - 1;     // the balance passes its middle five times a second
  const s0 = (ms - from) / 1000, duck = striking(ms) ? .45 : 1; while (beat < last) { beat++; play((beat % 2 ? 'tock' : 'tick') + (beat * 7 >> 1) % 3, at(beat / 5 - t), (.12 + .88 * near) * (.35 + .65 * face) * (.4 + .6 * fresh) * duck, 1800 + 14000 * face * near, 0); }
  while (done < blows.length && blows[done][0] < s0 + AHEAD) { const [w, h] = blows[done++]; if (w < s0 - .1) continue; h < 0 ? play('ratchet' + done % 3, at(w - s0), .35 * (.5 + .5 * near), 12000, .15) : play('gong' + h, at(w - s0), .8 * (.65 + .35 * near), 15000, (h - 2) * .15); }
}
