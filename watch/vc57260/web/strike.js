// The striking work. One long strike (12:59) was solved from the contact of the real outlines; every other time is its tail, because all depends on how far the hour rack has come back.
// strike.json: how far each rack falls on its snail, at which rack angle each hammer lets go, trip levers / pawls / hook against rack angle
const T = await fetch(new URL('./data/strike.json', import.meta.url)).then(r => r.json()), V = 4.8, FALL = 420, REL = 1.0, RUN = REL + .7, DT = 1 / 120, PITCH = 360 / 34;
const SWING = [[0, 0, 0, 0, 0, -.29, -1.09, -1.94, -2.79, -3.64, -4.44, -5.24, -5.59, -5.13, .6, .08, .02, .06, .01, 0], [0, 0, 0, 0, 0, 0, -.09, -.49, -.94, -1.34, -1.74, -1.99, -1.96, -1.19, .6, .08, .02, .06, .01, 0], [0, 0, 0, 0, 0, -.39, -1.19, -1.94, -2.74, -3.54, -4.34, -5.09, -5.44, -4.99, .6, .08, .02, .06, .01, 0], [0, 0, 0, 0, 0, 0, .8, 1.74, 2.63, 3.45, 4.23, 4.92, 5.13, 4.49, -.6, -.08, -.02, -.06, -.01, 0], [0, 0, 0, 0, 0, .38, 1.03, 1.67, 2.4, 3.07, 3.77, 4.36, 4.45, 3.52, -.6, -.08, -.02, -.06, -.01, 0]], REST = [3.174, 3.644, 4.246, -3.768, -1.918];
const TRAIN = { rack_gear: 1, train_1: -34 / 14, train_2: 34 / 14 * 3, train_3: -34 / 14 * 3 * 2.8, fly: 34 / 14 * 3 * 2.8 * 3 };
let run = null, turned = 0, slip = 0; export let blows = [], from = 0;     // blows: [seconds after `from` (ms), hammer]; hammer -1 = winding click
const table = (a, th) => { const x = (th - T.first) / T.step, i = Math.floor(x); return i < 0 ? a[0] : i >= a.length - 1 ? a.at(-1) : a[i] + (a[i + 1] - a[i]) * (x - i); };
export function strike(ms, full = true) {                                 // full: hours, quarters, minutes on request; else the quarters in passing (on the hour: the hours)
  if (run) { const g = now(ms).g; turned += g; } const d = new Date(ms), h = d.getHours() % 12 || 12, m = d.getMinutes(), q = Math.floor(m / 15), hours = full || q === 0 ? h : 0, mins = full ? m % 15 : 0;
  const D = { H: hours ? T.drop.H[hours] : -46.4, Q: T.drop.Q[q], M: T.drop.M[m % 15] }, L = [], mute = [], need = [[q, 3], [mins, 14], [q, 3], [q, 3]];
  need.forEach(([n, N], i) => { T.blows[i].forEach((a, k) => k >= N - n && L.push([a, i])); mute[i] = n < N ? T.blows[i][N - n - 1] + .1 : -99; });
  T.blows[4].forEach((a, k) => (k < 12 ? k >= 12 - hours : k >= 15 - q) && L.push([a, 4])); mute[4] = null; L.sort((a, b) => a[0] - b[0]);
  const path = [D.H], out = []; let th = D.H, v = 0, k = 0, t = 0; while (th < 0 && t < 60) { const far = k < L.length ? L[k][0] - th : 9, want = Math.min(22, V + Math.max(0, far - 5.4) * 6); v += Math.max(-150 * DT, Math.min(40 * DT, want - v)); const b = th + v * DT; while (k < L.length && b >= L[k][0]) { out.push([RUN + t + DT * (L[k][0] - th) / (b - th), L[k][1]]); k++; } th = Math.min(0, b); t += DT; path.push(th); }     // the fly holds the pace while there is work, silent teeth run past faster
  blows = [...(full ? Array.from({ length: 11 }, (_, i) => [.1 + i * .072, -1]) : []), ...out]; from = ms; slip = Math.ceil(-D.H / PITCH) * PITCH; run = { D, path, mute, q, hours, end: RUN + t }; return blows;
}
let memo = {}, at = null;
function now(ms) {                                                       // where everything stands
  if (memo && at === ms && memo.run === run) return memo; at = ms; if (!run) return memo = { run, H: 0, Q: 0, M: 0, th: 0, g: 0, rel: 0, hook: 0, wind: 1 };
  const s = (ms - from) / 1000, { D, path } = run, f = s < REL ? 0 : -.5 * FALL * (s - REL) ** 2, x = (s - RUN) / DT, i = Math.floor(x), th = s < RUN ? Math.max(D.H, f) : i >= path.length - 1 ? 0 : path[i] + (path[i + 1] - path[i]) * (x - i), up = s < RUN, rel = 7 * Math.max(0, Math.min(1, (s - REL + .25) / .175, (REL + .8 - s) / .175));
  return memo = { run, s, th, up, H: th, Q: up ? Math.max(D.Q, f) : Math.max(D.Q, th), M: up ? Math.max(D.M, f) : Math.max(D.M, th), g: up ? 0 : th - D.H, rel, hook: Math.min(-8.15 / 7 * rel, up || th === 0 ? 0 : table(T.hook, th)), wind: Math.max(0, Math.min(1, (s - .1) / .75)) };
}
const tripOff = (i, n) => !n.run || n.up || n.th === 0 || (i < 4 ? n.th < run.mute[i] : n.th > T.blows[4][11] + .1 ? run.q < 3 && n.th < T.blows[4][14 - run.q] + .1 : n.th < (run.hours < 12 ? T.blows[4][11 - run.hours] + .1 : -99));
export function hammer(i, ms) { const s = (ms - from) / 1000, W = SWING[i]; let a = 0; for (const [t, h] of blows) if (h === i) { const k = (s - t) * 30 + 14; if (k > 0 && k < 19) { const n = Math.floor(k), v = W[n] + (W[n + 1] - W[n]) * (k - n); if (Math.abs(v) > Math.abs(a)) a = v; } } return REST[i] + a; }
// degrees for every joint of a part of the striking work at that moment; null = not one of them. week: seconds since Monday
export function joints(id, ms, week) {
  const n = now(ms); let m;
  if ((m = /^hammer(?:_arm)?_(\d)$/.exec(id))) return +m[1] < 5 ? [hammer(+m[1], ms)] : null;
  if (id === 'rack_hour') return [n.H]; if (id === 'rack_quarter') return [n.Q]; if (id === 'rack_minute') return [n.M]; if (id === 'rack_hook') return [n.hook]; if (id === 'release_lever') return [n.rel];
  if ((m = /^(trip|pawl)_(\d)$/.exec(id))) { const i = +m[2], off = tripOff(i, n), q = off ? 0 : table(T.trip[i], n.th); return m[1] === 'trip' ? [q] : [q, off ? 0 : table(T.pawl[i], n.th)]; }
  if (id in TRAIN) return [TRAIN[id] * (turned + n.g) - (id === 'rack_gear' ? slip * n.wind : 0)];
  if (id === 'snail_hour' || id === 'snail_hour_arbor') return [(Math.floor(week / 3600) % 12 - 3) * 30];
  return null;
}
export const clockwork = /^(snail_(minute|quarter|arbor)|surprise_(star|arm|spring)|strike_cannon|hour_finger)$/, DRAWN_AT = 3510;      // these turn with the minute hand and were drawn at 58.5 minutes past
export const striking = ms => run !== null && (ms - from) / 1000 < run.end + .5; export const state = ms => ({ ...now(ms), run: undefined });
