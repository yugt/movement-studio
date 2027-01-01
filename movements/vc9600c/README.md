# vc9600c

A working study of the Vacheron Constantin Les Cabinotiers Solaria Ultra Grand Complication, La Première (reference
9600C, calibre 3655): the whole watch in solids, running in real time. It is an independent study, not the maker's
drawings. `docs/DESIGN.md` says how the model is built and what is published, measured or inferred.

## Run

From the repository root, with `elm` on the path (`nix develop`, or `node_modules/.bin`):

```sh
npm run dev -- vc9600c      # then open /vc9600c/
npm run elm -w vc9600c      # after Elm edits; bakes only what changed
npm test -w vc9600c         # Elm tests and the bake tests
npm run build -w vc9600c
```

The page has Dial, Back, the exploded stack, the numbered tray and disassembly. Controls set the speed and the date
(Geneva winter time), work the chronograph, strike the time (full or hours only, with sound), wind, and hide groups.

## Bake

`npm run bake:cad -w vc9600c` (or `node cad/bake.mjs`) writes `public/cad-nominal.*`, which is not committed. Each solid
is cached in `elm-stuff/cad-cache` by its shape and the kernel source, and each overlap test by the pair, so a change
rebuilds only what it touched. It uses up to four worker threads (`CAD_WORKERS`).

`node cad/bake.mjs --only Base.Going,Back` bakes only those modules or part groups, into a partial bundle that the page
can show. Every bad solid (invalid, empty, or in several pieces) and every overlap is listed; the exit code is 1.
Two parts may share volume only if `src/Fits.elm` lists the pair with a limit in mm³ and a reason.

`npm run export:step -w vc9600c` writes `dist/vc9600c.step`.

## Add to a module

A module exposes `parts`, `pose`, `pivots`, `wheels` and `meshes`; `src/Assembly.elm` joins them.

- Solids: `src/Gear.elm` (wheels, pinions, rings, star, ratchet and column wheels, snails, arbors, screws, jewels,
  bridges, levers). Each function is documented in one line.
- Colour: a value of `src/Finish.elm`; it also selects the material.
- Level: the exploded layer, rising from back to front. Front parts come off from the highest level down, then the
  case, then the back from the lowest level up. This is the part numbering.
- Pose: a planar motion relative to `Model.rest`, which must be still. Parts turned by the stem are listed in
  `Assembly.turnedByStem`.
- Controls: `src/Drive.elm` holds what the buttons and the clock do to the State, including the strike's blows.
- New numbers of `Layout.elm` that a print needs go into `CadExport.layout`.

## Prints

Any file `src/prints/*.js` that exports a list of drawings is picked up; see `src/prints/example.js`. A drawing is
`{ part, side, radius or box, center, z, resolution, draw(ctx, layout) }` and moves with its part. The context is in
millimetres with y up, as seen from the side printed. Helpers are in `src/prints/kit.js`.

## Browser test

`tests/vc9600c-browser.mjs` (part of `npm run test:browser`) runs the built page over a small fixture, on a desktop and a
phone viewport. `CHROMIUM_PATH` names another Chromium than Playwright's own.
