// The two springs change shape with the state; the rest of the movement only moves.
import { flex } from "../../../shared/renderer/hairspring.js";
import { transferRibbon } from "../../../shared/renderer/mainspring.js";

export function springs(parts, { flexed }) {
  const mesh = (id) =>
    parts.find((p) => p.entry.id === id)?.pivot.children[0].children[0];
  const { mainspring, hairspring } = flexed;
  const ribbon = mesh(mainspring.part);
  if (ribbon) transferRibbon(ribbon, mainspring, mainspring);
  const coil = mesh(hairspring.part);
  if (coil) flex(coil, hairspring, hairspring.angle, hairspring.rig);
}
