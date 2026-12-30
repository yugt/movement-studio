// The running of the watch. Every wheel turns at its own rate from its tooth counts; the hands are set to the local time and date.
const rad = Math.PI / 180, ss = x => { x = Math.min(1, Math.max(0, x)); return x * x * x * (x * (6 * x - 15) + 10); };
export const balance = t => 210 * Math.sin(2 * Math.PI * 2.5 * t);
function extra(id, t) {                                                  // 2.5 Hz balance, lever, 5 steps a second
  if (id === 'balance') return balance(t);
  if (id === 'pallet_fork') return 6 * Math.max(-1, Math.min(1, 4 * Math.sin(2 * Math.PI * 2.5 * t)));
  if (id === 'escape_wheel') { const n = t * 5, k = Math.floor(n); return -12 * (k + ss((n - k) / .3)) + 60 * t; }
  return 0;
}
// clockwise angle at which each hand was modelled (seen from its own side); turning it back by this puts it on 12
const DRAWN = { hand_hour: 307, hand_hour_zone: 281, hand_minute: 41, hand_seconds: 36, hand_chrono: 124.6, hand_split: 235.4, hand_moon: 185, hand_date: 275, hand_back_sun: 110, hand_left_long: 319, hand_left_short: 62, hand_left_third: 195, hand_right_long: 137, hand_right_short: 341, hand_right_third: 67, hand_six_short: 251,
  hand_back_star: 325, hand_back_gauge: 163, hand_back_right_long: 41, hand_back_right_short: 119, hand_back_day: 271, hand_back_left_long: 194, hand_back_left_short: 271, hand_back_fan_l1: 209, hand_back_fan_l2: 263, hand_back_fan_r1: 151, hand_back_fan_r2: 97, sky_disc: 0 }, BACK = { has: id => id.startsWith('hand_back') || id === 'sky_disc' };
// the Jewish calendar of the front dial: day of the week, month, day, year; place in the 19-year cycle; 12 or 13 months; Yom Kippur
const HE = new Intl.DateTimeFormat('en-u-ca-hebrew-nu-latn', { day: 'numeric', year: 'numeric' }), HM = new Intl.DateTimeFormat('he-u-ca-hebrew', { month: 'long' }); let seen = '', jew = null;
export function hebrew(d) {
  const key = d.toDateString(); if (key === seen) return jew; seen = key; const f = Object.fromEntries(HE.formatToParts(d).map(x => [x.type, x.value])), year = parseInt(f.year ?? f.relatedYear), golden = (year - 1) % 19 + 1;
  return jew = { date: parseInt(f.day), year, golden, months: (7 * year + 1) % 19 < 7 ? 13 : 12, month: HM.format(d), day: ['א׳', 'ב׳', 'ג׳', 'ד׳', 'ה׳', 'ו׳', 'שבת'][d.getDay()] };
}
// the sun over New York, home of the real watch, in its standard time (GMT-5, as the scales are drawn); hours, and minutes by which the sundial is ahead
export function sun(doy, lat = 40.71, lon = -74.01) {
  const g = 2 * Math.PI * (doy - 1) / 365, c = Math.cos, s = Math.sin, ahead = 229.18 * (.000075 + .001868 * c(g) - .032077 * s(g) - .014615 * c(2 * g) - .040849 * s(2 * g)), dec = .006918 - .399912 * c(g) + .070257 * s(g) - .006758 * c(2 * g) + .000907 * s(2 * g) - .002697 * c(3 * g) + .00148 * s(3 * g), L = lat * rad;
  const half = Math.acos(c(90.833 * rad) / (c(L) * c(dec)) - Math.tan(L) * Math.tan(dec)) / rad / 15, noon = 12 - lon / 15 - 5 - ahead / 60; return { ahead, rise: noon - half, set: noon + half, day: 2 * half };
}
// ISO 8601: day 1 = Monday; week 1 holds the year's first Thursday. The dial ends at 52, so a 53rd week stays there
export function iso(d) { const n = (d.getDay() + 6) % 7, th = Date.UTC(d.getFullYear(), d.getMonth(), d.getDate() - n + 3), y = new Date(th).getUTCFullYear(); return { day: n + 1, week: Math.floor((th - Date.UTC(y, 0, 1)) / 6048e5) + 1 }; }
// the two chronograph hands climb the 0-60 scales on either side together and fly back to 0 when the minute is full; the steel hands count minutes and hours
const BACK_IN = .25, sweep = s => s < BACK_IN ? 60 + (s - 60) * ss(s / BACK_IN) : s;
export const abroad = ms => { const x = new Date(ms); return ((x.getUTCHours() + x.getUTCMinutes() / 60 - 5) + 24) % 24; };      // the hour in the second time zone, GMT-5
export function clock(ms = Date.now()) {
  const d = new Date(ms), day = d.getHours() * 3600 + d.getMinutes() * 60 + d.getSeconds() + d.getMilliseconds() / 1000, zone = (day + d.getTimezoneOffset() * 60 - 5 * 3600) % 86400, doy = Math.round((Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) - Date.UTC(d.getFullYear(), 0, 1)) / 864e5) + 1;
  const moon = ((ms - Date.UTC(2000, 0, 6, 18, 14)) / 864e5 % 29.530589 + 29.530589) % 29.530589;
  const o = sun(doy), w = iso(d), light = h => 95 + 9.6 * (h - 9), hour = h => 97 + 15 * (h - 4), date = 210 + 360 * (doy - 1 + day / 86400) / 365, j = hebrew(d), s = sweep(day % 60), full = Math.floor(day / 60) - 1 + ss(day % 60 / BACK_IN);
  return { t: ((d.getDay() + 6) % 7) * 86400 + day, hands: { hand_hour: day / 120, hand_hour_zone: 281, hand_minute: day / 10, hand_seconds: day * 6, hand_chrono: 158 - 136 * s / 60, hand_split: 202 + 136 * s / 60, hand_left_short: 6 * full, hand_right_third: day / 120, hand_left_third: j.months === 13 ? 165.4 : 194.6, hand_right_short: 18 + 18 * j.golden, hand_six_short: 13 * ((j.year - 5775) % 19) - 117, hand_left_long: 319, hand_right_long: 137, hand_moon: moon / 29.530589 * 360, hand_date: 12 * j.date, hand_back_star: -86.5 + 173 * (d.getDate() - 1) / 30, hand_back_gauge: 180 + 3.2 * Math.max(-15.5, Math.min(15.5, o.ahead)), hand_back_right_long: day / 10, hand_back_right_short: zone / 120, hand_back_day: 360 * d.getDay() / 7,
    hand_back_left_long: 360 * Math.min(52, w.week) / 52, hand_back_left_short: 15 * d.getMonth() + (d.getFullYear() % 2 ? 180 : 0), hand_back_fan_l1: 360 - light(o.day), hand_back_fan_l2: 360 - hour(o.rise), hand_back_fan_r1: light(24 - o.day), hand_back_fan_r2: hour(o.set - 12),
    sky_disc: 180 - day / 240 - date, hand_back_sun: (doy + day / 86400 - 79) / 365 * 360 } };
}
export const raw = { t: 0, hands: null };                                // the pose of the film's reference pictures
const mul = (a, b, o) => { for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) o[c * 4 + r] = a[r] * b[c * 4] + a[4 + r] * b[c * 4 + 1] + a[8 + r] * b[c * 4 + 2] + a[12 + r] * b[c * 4 + 3]; return o; };
export function pose(p, now) {
  let M = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]; const n = p.chain.length;
  for (let i = 0; i < n; i++) { const [q, ax, a0, rate] = p.chain[i], set = now.hands && p.id in DRAWN; let a = set ? (BACK.has(p.id) ? now.hands[p.id] - DRAWN[p.id] : DRAWN[p.id] - now.hands[p.id]) : a0 + rate * now.t + (i === n - 1 ? extra(p.id, now.t) : 0); a = (a % 360) * rad; const c = Math.cos(a), s = Math.sin(a);
    M = mul(M, ax === 'x' ? [1, 0, 0, 0, 0, c, s, 0, 0, -s, c, 0, ...q, 1] : ax === 'y' ? [c, 0, -s, 0, 0, 1, 0, 0, s, 0, c, 0, ...q, 1] : [c, s, 0, 0, -s, c, 0, 0, 0, 0, 1, 0, ...q, 1], new Array(16)); }
  return M;
}
const H = 2.6, A0 = .33;                                                 // hairspring: the stud end stays, the collet end follows the balance
export function twist(rest, nrest, angle, out, nout) {
  for (let i = 0, k = 0; i < rest.length; i += 3, k += 4) { const v = Math.min(1, Math.max(0, (Math.acos(Math.min(1, Math.max(-1, -rest[i + 2] / H))) - A0) / (Math.PI - 2 * A0))), a = angle * rad * v, c = Math.cos(a), s = Math.sin(a);
    out[i] = rest[i] * c - rest[i + 1] * s; out[i + 1] = rest[i] * s + rest[i + 1] * c; nout[k] = nrest[k] * c - nrest[k + 1] * s; nout[k + 1] = nrest[k] * s + nrest[k + 1] * c; }
}
