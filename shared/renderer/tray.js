// Screen-independent ordering; the layout keeps a readable label below each part.
export function trayLayout(labels, count, width, height) {
  let columns =
    width <= 640
      ? Math.min(6, Math.max(3, Math.floor(width / 84)))
      : Math.min(
          15,
          Math.max(5, Math.round(Math.sqrt(((count * width) / height) * 0.94))),
        );
  // With hundreds of parts those columns leave no height for them: use square
  // cells and let the label lie over the part's foot.
  const dense = height / Math.ceil(count / columns) < 44;
  if (dense) columns = Math.ceil(Math.sqrt((count * width) / height));
  const rows = Math.ceil(count / columns);
  const cw = width / columns,
    ch = height / rows;
  const diameter = dense
    ? Math.min(cw, ch) * 0.85
    : Math.max(1, Math.min(cw * 0.79, (ch - 22) * 0.91));
  const raise = dense ? 5 : 10;
  labels.style.gridTemplateColumns = `repeat(${columns},1fr)`;
  labels.style.gridTemplateRows = `repeat(${rows},1fr)`;
  return (pivot, index, size, dial, screw = false) => {
    pivot.position.set(
      ((index % columns) + 0.5) * cw - width / 2,
      height / 2 - (Math.floor(index / columns) + 0.5) * ch + raise,
      0,
    );
    pivot.rotation.set(screw ? -0.81 : -0.42 + (dial ? Math.PI : 0), 0.12, 0);
    pivot.scale.setScalar(
      (diameter * (0.36 + 0.64 * Math.min(1, Math.sqrt(size / 19)))) / size,
    );
  };
}
