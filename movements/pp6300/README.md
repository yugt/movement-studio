# pp6300

A working study of the Patek Philippe Grandmaster Chime, ref. 6300, calibre 300. Open `/pp6300/` via `npm run dev` in
the repository root. So far it holds the main plate blank, the going train from the barrel to the escape wheel, the
motion work, the case that turns in its lugs, both dials and their hands.

- `docs/DESIGN.md` says how the model is built; `CONTRIBUTING.md` how to add to it.
- `docs/MOVEMENT.md`, `docs/PATENTS.md` and `docs/EXTERIOR.md` hold what is known; `docs/EVIDENCE.md` what each part
  rests on.
- The page reads its state from the address: `?at=2027-02-28T23:59:50` (local time), `play=0`, `speed=5`,
  `mode=grande|petite|silent`, `zone=3`.
- `npm run bake:cad -w pp6300` rebuilds every solid; a normal build rebuilds only those that changed, in
  `public/cad-nominal.*` (not committed). `npm run export:step -w pp6300` writes `dist/pp6300.step`.

Geometry is nominal. The checks find shared volume; they say nothing about force, tolerance or timekeeping.
