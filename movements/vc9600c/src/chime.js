// The four gongs: B3, E4, F#4, G#4, an octave up as a repeater sounds them.
const pitch = [493.9, 659.3, 740, 830.6];
const partials = [
  [1, 1, 1.8],
  [2.76, 0.3, 0.6],
  [5.4, 0.1, 0.25],
];

export function gongs(app) {
  let context, output;
  let on = false;
  document.addEventListener(
    "click",
    (event) => {
      if (!event.target.closest("button[data-sound]") || !window.AudioContext)
        return;
      if (!context) {
        context = new AudioContext();
        output = context.createGain();
        output.gain.value = on ? 1 : 0;
        output.connect(context.destination);
      }
      context.resume().catch(() => {});
    },
    true,
  );
  app.ports.sound.subscribe((next) => {
    on = next;
    if (output) output.gain.value = on ? 1 : 0;
  });
  app.ports.chime.subscribe((blows) => {
    if (!context) return;
    for (const { seconds, gong } of blows) {
      const at = context.currentTime + 0.05 + seconds;
      for (const [ratio, level, decay] of partials) {
        const tone = context.createOscillator(),
          gain = context.createGain();
        tone.frequency.value = pitch[gong] * ratio;
        gain.gain.setValueAtTime(0, at);
        gain.gain.linearRampToValueAtTime(0.22 * level, at + 0.004);
        gain.gain.exponentialRampToValueAtTime(0.0001, at + decay);
        tone.connect(gain).connect(output);
        tone.start(at);
        tone.stop(at + decay);
      }
    }
  });
}
