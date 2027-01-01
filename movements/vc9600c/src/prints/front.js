// Everything printed on the civil face. The discs seen through its windows are
// in front-discs.js.
import "@fontsource-variable/noto-sans-display/wdth.css";
import dial from "./front/dial.js";
import counters from "./front/counters.js";
import hands from "./front/hands.js";
import rings from "./front/rings.js";
import solar from "./front/solar.js";

export default [...dial, ...counters, ...solar, ...rings, ...hands];
