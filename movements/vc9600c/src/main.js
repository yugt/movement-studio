import { viewer } from "../../../shared/renderer/viewer.js";
import { gongs } from "./chime.js";
import { finish, polish } from "./materials.js";
import { prints } from "./prints/paint.js";
import { springs } from "./springs.js";
import "./style.css";

const showcase = document.body.classList.contains("showcase");
const tab = new URL(location.href).searchParams.get("tab");
// Keep existing links to the inspection tools working.
if (showcase && tab && !["dial", "back"].includes(tab)) {
  location.replace("./parts.html" + location.search + location.hash);
} else
  viewer({
    flags: (parts) => ({ parts, showcase }),
    initialZoom: showcase ? 1.56 : 1,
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
    const message = document.createElement("p");
    message.setAttribute("role", "alert");
    message.textContent = error.message;
    document.body.replaceChildren(message);
    console.error(error);
  });
