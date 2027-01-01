import { viewer } from "../../../shared/renderer/viewer.js";
import { gongs } from "./chime.js";
import { polish } from "../../../shared/renderer/polish.js";
import { finish } from "./materials.js";
import { prints } from "./prints/paint.js";
import { springs } from "./springs.js";
import "./style.css";

viewer({
  flip: "y",
  finishes: finish,
  ready: (parts, stage) => {
    polish(parts, stage);
    return prints(parts, stage);
  },
  connect: gongs,
  deform: springs,
  fit: true,
  cull: true,
  minPixelRatio: 1,
}).catch((error) => {
  document.getElementById("app").textContent = error.message;
  console.error(error);
});
