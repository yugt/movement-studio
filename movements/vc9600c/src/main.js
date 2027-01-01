import { viewer } from "../../../shared/renderer/viewer.js";
import { gongs } from "./chime.js";
import { finish } from "./materials.js";
import { prints } from "./prints/paint.js";
import { springs } from "./springs.js";
import "./style.css";

viewer({
  flip: "y",
  finishes: finish,
  ready: prints,
  connect: gongs,
  deform: springs,
}).catch((error) => {
  document.getElementById("app").textContent = error.message;
  console.error(error);
});
