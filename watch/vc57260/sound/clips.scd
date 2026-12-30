// Offline timbres for the web watch: every clip is its own short score, rendered by scsynth without a sound card.
(
var out = "OUTDIR".getenv, sr = 48000, opt = ServerOptions.new.numOutputBusChannels_(1).sampleRate_(sr), jobs, next;
var defs = [
  // escapement: jewel click (two very near contacts) ringing a small steel body
  SynthDef(\tick, { |f = 5200, body = 1900, amp = 0.5, seed = 1|
    var hit, y; RandSeed.ir(1, seed);
    hit = (Impulse.ar(0) + (0.55 * DelayN.ar(Impulse.ar(0), 0.02, 0.0042)) + (0.3 * DelayN.ar(Impulse.ar(0), 0.02, 0.0095)));
    hit = LPF.ar(hit, 9000) + (WhiteNoise.ar(0.05) * Decay.ar(hit, 0.003));
    y = DynKlank.ar(`[[f, f * 1.47, f * 2.09, body, body * 0.61], [1.6, 1.3, 0.9, 0.3, 0.15], [0.016, 0.013, 0.009, 0.02, 0.026]], hit);
    Out.ar(0, y * amp) }),
  // coiled gong: a bar wound in a ring, inharmonic partials in close pairs that beat; the hammer is soft steel
  SynthDef(\gong, { |f = 660, amp = 0.2, seed = 1|
    var r = [1, 2.003, 2.76, 4.07, 5.40, 6.81, 8.93], a = [1, 0.42, 0.5, 0.2, 0.22, 0.08, 0.07], d = [4.6, 3.2, 2.6, 1.5, 1.1, 0.6, 0.4], hit, y; RandSeed.ir(1, seed);
    hit = LPF.ar(Impulse.ar(0), 7000) + (WhiteNoise.ar(0.02) * EnvGen.ar(Env.perc(0.0005, 0.006)));
    y = Klank.ar(`[(r ++ (r * 1.0016)) * f, a ++ (a * 0.6), d ++ (d * 0.9)], hit);
    y = y + (HPF.ar(WhiteNoise.ar, 3000) * EnvGen.ar(Env.perc(0.0003, 0.008)) * 0.03);
    Out.ar(0, y * amp * EnvGen.ar(Env([1, 1, 0], [4.4, 0.55]))) }),
  // winding click: pawl dropping off a tooth on a hollow barrel
  SynthDef(\ratchet, { |f = 2600, amp = 0.5, seed = 1|
    var hit = Impulse.ar(0) + (0.4 * DelayN.ar(Impulse.ar(0), 0.03, 0.013)), y; RandSeed.ir(1, seed);
    y = DynKlank.ar(`[[f, f * 1.83, f * 2.71, 840, 1310], [0.5, 0.3, 0.2, 0.7, 0.5], [0.02, 0.014, 0.008, 0.045, 0.03]], LPF.ar(hit, 8000) + (WhiteNoise.ar(0.08) * Decay.ar(hit, 0.005)));
    Out.ar(0, y * amp) })
];
jobs = List.new;
[[5200, 1900], [5050, 1870], [5330, 1935]].do { |p, i| jobs.add(["tick%".format(i), \tick, [\f, p[0], \body, p[1], \seed, i + 1], 0.25]) };
[[4300, 1620], [4180, 1595], [4420, 1650]].do { |p, i| jobs.add(["tock%".format(i), \tick, [\f, p[0], \body, p[1], \seed, i + 11], 0.25]) };
[80, 83, 78, 76, 71].do { |m, i| jobs.add(["gong%".format(i), \gong, [\f, m.midicps, \seed, i + 21], 5.0]) };   // hammer 0..4, the notes of the film
[2600, 2480, 2710].do { |f, i| jobs.add(["ratchet%".format(i), \ratchet, [\f, f, \seed, i + 31], 0.3]) };
next = { |k| if (k >= jobs.size) { "CLIPSDONE".postln; 0.exit } {
  var j = jobs[k], s = defs.collect { |d| [0.0, [\d_recv, d.asBytes]] } ++ [[0.0, [\s_new, j[1], 1000, 0, 0] ++ j[2]], [j[3], [\c_set, 0, 0]]];
  Score(s).recordNRT(out +/+ j[0] ++ ".osc", out +/+ j[0] ++ ".wav", nil, sr, "WAV", "float", opt, "", j[3], { next.(k + 1) }) } };
next.(0);
)
