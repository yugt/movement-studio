import { play } from "./strike-sound.js";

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
    const leadMs = context ? 50 : 0;
    const epoch = Date.now() + leadMs;
    if (context)
      play(blows, context.currentTime + leadMs / 1000, context, output);
    app.ports.strikeStarted.send(epoch);
  });
}
