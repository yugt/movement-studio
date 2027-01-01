// Motion arrives as changes only, so none may be lost before the stage exists.
// `{ turn, moved: [[id, [qx, qy, qz, qw, x, y, z]]] }`
export function gather(port) {
  const poses = new Map();
  let turn = 0,
    listener;
  port.subscribe((next) => {
    turn = next.turn;
    for (const [id, pose] of next.moved) poses.set(id, pose);
    listener?.(next.moved, turn);
  });
  return {
    subscribe(next) {
      listener = next;
      next([...poses], turn);
    },
  };
}
