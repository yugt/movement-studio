// Each beat has three short transients: unlocking, impulse and drop.
export function tickSample(rate, contact, bank, { pitch, decay }) {
  const frequency = [3010, 5370, 1970][contact] * pitch * (bank ? 0.92 : 1);
  const life = [0.0032, 0.0013, 0.0068][contact] * decay;
  const pcm = new Float32Array(Math.ceil(rate * 0.06));
  let seed = 13 + contact + bank * 3;
  for (let i = 0; i < pcm.length; i++) {
    const t = i / rate;
    const phase = 2 * Math.PI * frequency * t;
    seed = (Math.imul(1664525, seed) + 1013904223) >>> 0;
    const attack = (seed / 2147483648 - 1) * Math.exp(-2700 * t);
    const ring = (partial, damping) =>
      Math.sin(phase * partial) * Math.exp((-t * damping) / life);
    pcm[i] =
      0.35 * attack +
      (1 - Math.exp(-64000 * t)) *
        (0.29 * ring(1, 1) +
          0.18 * ring(1.72, 1.65) +
          0.12 * ring(2.43, 2.3) +
          0.09 * ring(0.49, 0.91));
  }
  return pcm;
}

// The jumper drops into its notch: a sharp contact, the ring of the plate it is
// cut from, a low knock through the case, then two short bounces.
export function detentSample(rate, out, pitch = 1) {
  const pcm = new Float32Array(Math.ceil(rate * 0.14));
  const tone = 2 * Math.PI * pitch * (out ? 1.07 : 0.93);
  const body = out ? 0.3 : 0.42;
  let seed = out ? 7 : 11;
  for (let i = 0; i < pcm.length; i++) {
    const t = i / rate;
    seed = (Math.imul(1664525, seed) + 1013904223) >>> 0;
    const noise = seed / 2147483648 - 1;
    const hit = (u) =>
      u < 0
        ? 0
        : noise * Math.exp(-1500 * u) * 0.42 +
          Math.sin(tone * 3350 * u) * Math.exp(-420 * u) * 0.24 +
          Math.sin(tone * 1720 * u) * Math.exp(-170 * u) * 0.3 +
          Math.sin(tone * 690 * u) * Math.exp(-95 * u) * body +
          Math.sin(tone * 235 * u) * Math.exp(-60 * u) * body * 0.7;
    pcm[i] = 0.62 * (hit(t) + 0.3 * hit(t - 0.0085) + 0.1 * hit(t - 0.0155));
  }
  return pcm;
}

// A hammer on a wire gong: a hard contact, then partials out of tune with one
// another that die away, the high ones first.
export function gongSample(rate, frequency) {
  const pcm = new Float32Array(Math.ceil(rate * 1.6));
  let seed = 29;
  for (let i = 0; i < pcm.length; i++) {
    const t = i / rate;
    seed = (Math.imul(1664525, seed) + 1013904223) >>> 0;
    const strike = (seed / 2147483648 - 1) * Math.exp(-1800 * t);
    const ring = (partial, level, decay) =>
      level *
      Math.sin(2 * Math.PI * frequency * partial * t) *
      Math.exp(-t * decay);
    pcm[i] =
      0.12 * strike +
      (1 - Math.exp(-9000 * t)) *
        (1 - t / 1.6) *
        (ring(1, 0.42, 3.2) +
          ring(2.756, 0.2, 6) +
          ring(5.404, 0.1, 11) +
          ring(1.004, 0.14, 3.6));
  }
  return pcm;
}

// The hits of the batches after number `heard`, oldest first.
export const unheard = (batches, heard) =>
  batches
    .filter(({ id }) => id > heard)
    .sort((a, b) => a.id - b.id)
    .flatMap(({ events }) => events);

export function installAudio(profile, extraSamples) {
  let context, output, samples;
  function unlock() {
    if (!window.AudioContext) return;
    if (!context) {
      context = new AudioContext({ latencyHint: "interactive" });
      output = context.createGain();
      output.connect(context.destination);
      const rate = context.sampleRate;
      samples = [
        ...Array.from({ length: 6 }, (_, i) =>
          tickSample(rate, i % 3, Math.floor(i / 3), profile),
        ),
        detentSample(rate, true, profile.pitch),
        detentSample(rate, false, profile.pitch),
        ...extraSamples(rate),
      ].map((pcm) => {
        const buffer = context.createBuffer(1, pcm.length, rate);
        buffer.copyToChannel(pcm, 0);
        return buffer;
      });
    }
    if (context.state !== "running") context.resume().catch(() => {});
  }
  function play(clip, gain, delay, rate = 1) {
    if (context?.state !== "running" || !output.gain.value || document.hidden)
      return;
    const source = context.createBufferSource(),
      level = context.createGain();
    source.buffer = samples[clip];
    source.playbackRate.value = rate;
    level.gain.value = gain;
    source.connect(level).connect(output);
    source.start(context.currentTime + delay);
  }

  customElements.define(
    "watch-audio",
    class extends HTMLElement {
      connectedCallback() {
        document.addEventListener("click", this.gesture, true);
      }
      disconnectedCallback() {
        document.removeEventListener("click", this.gesture, true);
        context?.close();
        context = null;
        output = null;
      }
      gesture = (event) => {
        if (event.target.closest("button[data-sound]")) unlock();
      };
      set enabled(value) {
        if (output) output.gain.value = value ? 1 : 0;
      }
      // What was queued before this element stood on the page is past.
      set queue({ batches }) {
        const latest = Math.max(0, ...batches.map(({ id }) => id));
        for (const { clip, gain, delay } of unheard(
          batches,
          this.heard ?? latest,
        ))
          play(clip, gain, delay);
        this.heard = Math.max(this.heard ?? 0, latest);
      }
    },
  );
  return play;
}
