// Dial print (src/Kit/Print.elm) as a transparent picture lying on its part, so
// it stays sharp, turns with the part and adds no solids.
import * as T from "three";

const DENSITY = 80; // pixels per mm, less when the picture would pass LIMIT
const LIMIT = 2048;
const FONT = '"Jost Variable", sans-serif';
const css = (ink) => "#" + ink.toString(16).padStart(6, "0");

function extent(marks) {
  const box = new T.Box2();
  const cover = (x, y, r = 0) => {
    box.expandByPoint(new T.Vector2(x - r, y - r));
    box.expandByPoint(new T.Vector2(x + r, y + r));
  };
  for (const m of marks)
    if (m.kind === "text") cover(...m.at, m.size * 0.6 * (m.text.length + 1));
    else if (m.kind === "arc") cover(...m.at, m.radius + m.width);
    else for (const p of m.points) cover(...p, m.width ?? 0);
  return box;
}

// Model x and y to the pixels seen by someone facing the printed side.
function draw(context, marks, x, y, scale) {
  const line = (points) => {
    context.beginPath();
    points.forEach((p, i) =>
      context[i ? "lineTo" : "moveTo"](x(p[0]), y(p[1])),
    );
  };
  for (const m of marks) {
    context.fillStyle = context.strokeStyle = css(m.ink);
    context.lineWidth = (m.width ?? 0) * scale;
    if (m.kind === "text") {
      context.save();
      context.translate(x(m.at[0]), y(m.at[1]));
      context.rotate(-m.turn);
      // `size` is the height of the capitals.
      context.font = `${(m.size * scale) / 0.7}px ${FONT}`;
      context.fillText(m.text, 0, 0);
      context.restore();
    } else if (m.kind === "line") {
      line(m.points);
      context.stroke();
    } else if (m.kind === "fill") {
      line(m.points);
      context.fill();
    } else {
      // Sampled, so that the mirrored face needs no case of its own.
      line(
        Array.from({ length: 65 }, (_, i) => {
          const a = m.from + ((m.to - m.from) * i) / 64;
          return [
            m.at[0] + m.radius * Math.cos(a),
            m.at[1] + m.radius * Math.sin(a),
          ];
        }),
      );
      context.stroke();
    }
  }
}

function layer(face, marks, geometry) {
  const box = extent(marks);
  const size = box.getSize(new T.Vector2());
  const middle = box.getCenter(new T.Vector2());
  const scale = Math.min(DENSITY, LIMIT / Math.max(size.x, size.y));
  const canvas = document.createElement("canvas");
  canvas.width = Math.ceil(size.x * scale);
  canvas.height = Math.ceil(size.y * scale);
  const side = face === "calendar" ? -1 : 1;
  const texture = new T.CanvasTexture(canvas);
  texture.colorSpace = T.SRGBColorSpace;
  texture.anisotropy = 8;
  const paint = () => {
    const context = canvas.getContext("2d");
    context.clearRect(0, 0, canvas.width, canvas.height);
    context.textAlign = "center";
    context.textBaseline = "middle";
    context.lineCap = "butt";
    draw(
      context,
      marks,
      (x) => canvas.width / 2 + side * (x - middle.x) * scale,
      (y) => canvas.height / 2 - (y - middle.y) * scale,
      scale,
    );
    texture.needsUpdate = true;
  };
  paint();
  document.fonts.load(`16px ${FONT}`).then(paint);
  const plane = new T.Mesh(
    new T.PlaneGeometry(canvas.width / scale, canvas.height / scale),
    new T.MeshBasicMaterial({
      map: texture,
      transparent: true,
      depthWrite: false,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    }),
  );
  const { min, max } = geometry.boundingBox;
  plane.position.set(
    middle.x,
    middle.y,
    side > 0 ? max.z + 0.004 : min.z - 0.004,
  );
  if (side < 0) plane.rotation.y = Math.PI;
  return plane;
}

// A child of the mesh, so it follows the part's placement and motion.
export function print(part) {
  const mesh = part.pivot.children[0].children[0];
  for (const { face, marks } of part.entry.print)
    if (marks.length) mesh.add(layer(face, marks, mesh.geometry));
}
