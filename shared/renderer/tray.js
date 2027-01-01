// The button grid and the orthographic canvas share one cell layout.
// With `scroll`, a tray whose cells would fall below CELL pixels keeps them that
// big and scrolls instead of shrinking every part to a dot.
export const CELL = 72;

export function trayLayout(labels, count, width, height, scroll = false) {
  let columns =
    width <= 640
      ? Math.min(6, Math.max(3, Math.floor(width / 84)))
      : Math.min(
          15,
          Math.max(5, Math.round(Math.sqrt(((count * width) / height) * 0.94))),
        );
  const long = scroll && height / Math.ceil(count / columns) < CELL;
  if (long) columns = Math.max(3, Math.floor(width / CELL));
  // With hundreds of parts those columns leave no height for them: use square
  // cells and let the label lie over the part's foot.
  const dense = !long && height / Math.ceil(count / columns) < 44;
  if (dense) columns = Math.ceil(Math.sqrt((count * width) / height));
  const rows = Math.ceil(count / columns);
  const cw = width / columns,
    ch = long ? CELL : height / rows;
  const diameter = dense
    ? Math.min(cw, ch) * 0.85
    : Math.max(1, Math.min(cw * 0.79, (ch - 22) * 0.91));
  const raise = dense ? 5 : 10;
  labels.style.gridTemplateColumns = `repeat(${columns},1fr)`;
  labels.style.gridTemplateRows = long
    ? `repeat(${rows},${ch}px)`
    : `repeat(${rows},1fr)`;
  labels.style.overflowY = long ? "auto" : "";
  labels.style.pointerEvents = long ? "auto" : "";
  return (pivot, index, size, dial, screw = false) => {
    pivot.position.set(
      ((index % columns) + 0.5) * cw - width / 2,
      height / 2 -
        (Math.floor(index / columns) + 0.5) * ch +
        raise +
        (long ? labels.scrollTop : 0),
      0,
    );
    pivot.rotation.set(screw ? -0.81 : -0.42 + (dial ? Math.PI : 0), 0.12, 0);
    pivot.scale.setScalar(
      (diameter * (0.36 + 0.64 * Math.min(1, Math.sqrt(size / 19)))) / size,
    );
  };
}
