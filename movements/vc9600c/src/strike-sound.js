// The four gongs, synthesised: a steel bar clamped at its heel and wound round
// the case, so its partials are inharmonic. Each comes in a close pair that
// beats. Westminster tuning, hammer 1 the highest. Timbre is inferred.
export const notes = [830.61, 739.99, 659.26, 493.88]; // G#5 F#5 E5 B4

const partials = [
  // ratio to the note, level, decay time in seconds
  [1, 1, 1.5],
  [2.76, 0.45, 0.8],
  [5.4, 0.22, 0.4],
  [8.93, 0.08, 0.18],
];

export function gongSample(rate, hammer) {
  const f = notes[hammer - 1];
  const pcm = new Float32Array(Math.ceil(rate * 4));
  for (const [ratio, level, decay] of partials)
    for (const [detune, share] of [
      [1, 0.65],
      [1.0016, 0.35],
    ]) {
      const step = (2 * Math.PI * f * ratio * detune) / rate;
      if (step >= Math.PI) continue;
      for (let i = 0; i < pcm.length; i++)
        pcm[i] +=
          level * share * Math.sin(step * i) * Math.exp(-i / rate / decay);
    }
  // The steel hammer's click, and a soft end to the tail.
  let seed = hammer;
  for (let i = 0; i < pcm.length; i++) {
    seed = (Math.imul(1664525, seed) + 1013904223) >>> 0;
    const click = (seed / 2147483648 - 1) * Math.exp((-i / rate) * 900);
    const fade = Math.min(1, (pcm.length - i) / (rate * 0.3));
    pcm[i] = 0.28 * (pcm[i] + 0.25 * click) * fade;
  }
  return pcm;
}

const buffers = new WeakMap();

function gong(context, hammer) {
  if (!buffers.has(context)) buffers.set(context, []);
  const made = buffers.get(context);
  if (!made[hammer]) {
    const pcm = gongSample(context.sampleRate, hammer);
    made[hammer] = context.createBuffer(1, pcm.length, context.sampleRate);
    made[hammer].copyToChannel(pcm, 0);
  }
  return made[hammer];
}

/**
 * Sounds the blows of `Base.Strike.blows`: `time` in seconds from `startTime`
 * (a time of `context`), `hammer` 1 to 4. Blows already past are skipped.
 * Returns a function that silences the rest.
 */
export function play(blows, startTime, context, destination) {
  const sources = blows
    .filter(({ time }) => startTime + time >= context.currentTime)
    .map(({ time, hammer }) => {
      const source = context.createBufferSource();
      source.buffer = gong(context, hammer);
      source.connect(destination ?? context.destination);
      source.start(startTime + time);
      return source;
    });
  return () => sources.forEach((source) => source.stop());
}
