import { viewer } from "../../../shared/renderer/viewer.js";
import "./style.css";

viewer({ flip: "y" }).catch((error) => {
  document.getElementById("app").textContent = error.message;
  console.error(error);
});
