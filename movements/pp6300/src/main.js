import "./style.css";
import { finish } from "./finish.js";
import { gongSample, installAudio } from "../../../shared/renderer/audio.js";
import { polish } from "../../../shared/renderer/polish.js";
import { viewer } from "../../../shared/renderer/viewer.js";
import { print } from "./print.js";

// The three gongs, low, middle and high, as clips 8 to 10. Their pitches are
// ours: none is published.
installAudio({ pitch: 1, decay: 1 }, (rate) =>
  [784, 988, 1175].map((pitch) => gongSample(rate, pitch)),
);

// A hook for tests: where a part is now, as [qx, qy, qz, qw, x, y, z].
const models = new Map();
window.study = {
  pose(id) {
    const { model, center } = models.get(id) ?? {};
    return (
      model && [
        ...model.quaternion.toArray(),
        ...model.position.clone().add(center).toArray(),
      ]
    );
  },
};

viewer({
  flip: "y",
  pivot: [0, 0, 5.35],
  fit: true,
  scrollTray: true,
  flags: { query: [...new URLSearchParams(location.search)] },
  ready: (parts, stage) => {
    parts.forEach((part) => {
      print(part);
      finish(part);
      // The dials are read through the sapphires, so these hardly veil them.
      if (part.entry.id.startsWith("crystal-"))
        part.pivot.children[0].children[0].userData.metal.opacity = 0.035;
      models.set(part.entry.id, {
        model: part.pivot.children[0],
        center: part.center,
      });
    });
    polish(parts, stage);
  },
}).catch((error) => {
  document.getElementById("app").textContent = error.message;
  console.error(error);
});
