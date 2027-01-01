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
  flags: { query: [...new URLSearchParams(location.search)] },
  decorate: (part) => {
    print(part);
    models.set(part.entry.id, {
      model: part.pivot.children[0],
      center: part.center,
    });
  },
}).catch((error) => {
  document.getElementById("app").textContent = error.message;
  console.error(error);
});
