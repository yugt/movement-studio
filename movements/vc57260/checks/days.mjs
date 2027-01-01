// every day of 2025-2044: do the hands stay on their scales, do they step by the right amount, is the calendar right?
const m = await import(process.argv[2]); const P = await import(process.argv[2].replace('motion.js', 'params.js')), on = [P.FANS.from - .1, P.FANS.to + .1], K = P.GAUGE.deg_per_minute, [e0, e1] = P.GAUGE.minutes; const F = new Intl.DateTimeFormat('en-u-ca-hebrew-nu-latn', { month: 'long', day: 'numeric' }), bad = {}, n = {}; const put = (k, s) => { n[k] = (n[k] || 0) + 1; (bad[k] ??= []).length < 3 && bad[k].push(s); }; let p = null, days = 0; const mod = x => ((x % 360) + 360) % 360, dif = (a, b) => mod(a - b + 180) - 180;
for (let i = 0; i < 7305; i++) { const d = new Date(2025, 0, 1 + i, 12, 0, 10), h = m.clock(+d).hands, w = m.iso(d), j = m.hebrew(d), t = d.toDateString(); days++;
  if (h.hand_back_star < -87 || h.hand_back_star > 87) put('date off scale', t); for (const [k, left] of [['hand_back_fan_r1'], ['hand_back_fan_r2'], ['hand_back_fan_l1', 1], ['hand_back_fan_l2', 1]]) { const a = left ? 360 - h[k] : h[k]; if (a < on[0] || a > on[1]) put(k + ' off scale', t); } const e = (h.hand_back_gauge - 180) / K; if (e < e0 - .5 || e > e1 + .5) put('equation off scale', t); if (e <= e0 - .49 || e >= e1 + .49) put('equation clamped', t);
  if (w.week === 53) put('week 53', t); if (h.hand_six_short < -118 || h.hand_six_short > 118) put('Yom Kippur off scale', t); if (/Tishri/.test(F.format(d)) && j.date === 10) { const D = ['04.10', '23.09', '12.10', '30.09', '19.09', '09.10', '28.09', '16.09', '05.10', '25.09', '12.10', '02.10', '21.09', '11.10', '30.09', '19.09', '07.10', '27.09', '15.09'][(j.year - 5775) % 19], real = String(d.getDate()).padStart(2, '0') + '.' + String(d.getMonth() + 1).padStart(2, '0'); if (D !== real) put('Yom Kippur date differs', real + '.' + d.getFullYear() + ' dial ' + D); }
  if (p) {
    if (Math.abs(dif(h.hand_back_day, p.h.hand_back_day) - 360 / 7) > 1e-6) put('weekday step', t);
    const s = dif(h.hand_back_sun, p.h.hand_back_sun);
    if (Math.abs(s - 360 / 365) > .01) put('sun hand step', t + ' ' + s.toFixed(2));
    if (Math.abs(dif(h.sky_disc, p.h.sky_disc) + s) > 1e-9) put('sky disc step', t);
    const y = dif(h.hand_back_left_short, p.h.hand_back_left_short); if (Math.abs(y) > 1e-6 && Math.abs(y - 15) > 1e-6) put('month step', t + ' ' + y);
    const g = dif(h.hand_date, p.h.hand_date); if (Math.abs(g - 12) > 1e-6 && Math.abs(g - 24) > 1e-6) put('Jewish date step', t + ' ' + g);
  }
  p = { h }; }

// Check the last second of the outgoing civil day, including the two sides
// of 29 February. A noon-to-noon check alone can miss a brief reversal.
for (const year of [2000, 2027, 2028, 2032, 2036, 2040, 2044, 2100]) {
  const leap = year % 4 === 0 && (year % 100 !== 0 || year % 400 === 0);
  const step = 360 / ((leap ? 366 : 365) * 86400);
  const start = m.clock(+new Date(year, 0, 1)).hands;
  if (Math.abs(dif(start.hand_back_sun, -78 * 360 / 365)) > 1e-9 ||
      Math.abs(dif(start.sky_disc, -30)) > 1e-9) put('annual alignment', String(year));
  const boundaries = [new Date(year, 2, 1), new Date(year + 1, 0, 1)];
  if (leap) boundaries.push(new Date(year, 1, 29));
  for (const day of boundaries) {
    const a = m.clock(+day - 1000).hands, b = m.clock(+day).hands;
    for (const [id, expected] of [['hand_back_sun', step], ['sky_disc', -1 / 240 - step]]) {
      const delta = dif(b[id], a[id]);
      if (!(Math.abs(delta - expected) < 1e-9)) put(id + ' midnight step', day.toDateString() + ' ' + delta);
    }
  }
}
console.log(JSON.stringify(Object.fromEntries(Object.keys(bad).map(k => [k, [n[k], ...bad[k]]]))));
