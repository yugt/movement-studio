import "./style.css";
import { viewer } from "../../../shared/renderer/viewer.js";
import { print } from "./print.js";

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
  flags: { query: [...new URLSearchParams(location.search)] },
  ready: (parts) =>
    parts.forEach((part) => {
      print(part);
      // The dials are read through the sapphires, so these hardly veil them.
      if (part.entry.id.startsWith("crystal-"))
        part.pivot.children[0].children[0].userData.metal.opacity = 0.035;
      models.set(part.entry.id, {
        model: part.pivot.children[0],
        center: part.center,
      });
    }),
}).catch((error) => {
  document.getElementById("app").textContent = error.message;
  console.error(error);
});
