# vc9600c

An independent, partial study of the Vacheron Constantin Les Cabinotiers Solaria Ultra Grand Complication, La Première
(reference 9600C, calibre 3655). `docs/DESIGN.md` distinguishes published facts, measurements and inferences.

The gallery opens the running watch at `/vc9600c/`. Drag to rotate or use the bottom controls to switch faces.
Choose **Part by part** to open the layers, exploded view and disassembly at `/vc9600c/parts.html`.

## Scope of the model

The case and dials surround a running tourbillon, going and winding work, split-seconds chronograph, calendar,
second zone, sky and reserve mechanisms. Their internal layouts are reconstructions, not factory drawings.
The 860 modelled parts and their removal order describe this assembly, not the manufacturer's service sequence.

- The repeater follows the maker's patents (`docs/STRIKE.md`): racks on snails, four hammers, four gongs. The page
  plays the blows that the racks give, with synthesized gongs. Its train, angles and speed are inferred, and so is
  the winding lock during a strike.
- One year wheel with closed grooves drives the solar displays (`Astro.Sun`), after a patent of the maker; its axes and
  train are inferred.
- Plates, bridges and jewels are made for the pivots that the mechanisms declare. Back bridges and the module's wavy
  bridges follow photographs; the others are inferred. Every hammer arbor of the repeater is carried at both ends. Two of the eight correctors work
  a lever; the others serve nothing in the model.
- The two chronograph pushers follow their respective levers. The inferred 0.10 mm radial travel leaves 0.05 mm
  between head and tube at full press. This is synchronized motion, not a contact or force simulation.
- The bake checks the rest pose. `npm run check:motion -w vc9600c` then cuts all parts in 1829 sampled states (running,
  midnights, a year, zones, winding and setting, chronograph, strike) and finds no collision deeper than 0.02 mm beyond
  the contacts listed with their reasons in `cad/contacts.mjs`; `npm test` runs every third state. Motion between the
  samples is not covered, and strip springs are drawn rigid.

## Run

From the repository root, with `elm` on the path (`nix develop`, or `node_modules/.bin`):

```sh
npm run dev -- vc9600c      # then open /vc9600c/
npm run elm -w vc9600c      # after Elm edits; bakes only what changed
npm test -w vc9600c         # Elm tests and the bake tests
npm run build -w vc9600c
```

`docs/EVIDENCE.md` and `docs/evidence.csv` say what every part rests on; remake them with `npm run evidence -w vc9600c`
after a part changes (a test checks); the same command updates the part count above. `docs/COMPLICATIONS.md` lists the 41 complications and the gaps.

The page has Dial, Back, the exploded stack, the numbered tray and disassembly. Controls set the speed and the date
(Geneva winter time), work the chronograph, strike the time (full or hours only, sound off by default), wind, and hide groups. Tapping a part in the exploded stack, or choosing it in the tray, shows its name, evidence
class and source.

`tests/landmarks.mjs` compares the exterior with `measurements/exterior.json` in units of each measurement's error;
the deviations it accepts are listed with their cause in `tests/landmarks.test.mjs`.

## Cover

`npm run build -w vc9600c && npm run cover -w vc9600c` renders `public/cover.webp` (920 x 920) from the page itself
(`CHROMIUM_PATH` for another Chromium). Commit the file.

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
- Controls: `src/Drive.elm` holds what the buttons and the clock do to the State.
- New numbers of `Layout.elm` that a print needs go into `CadExport.layout`.

## Prints

Any file `src/prints/*.js` that exports a list of drawings is picked up; see `src/prints/example.js`. A drawing is
`{ part, side, radius or box, center, z, resolution, draw(ctx, layout) }` and moves with its part. The context is in
millimetres with y up, as seen from the side printed. Helpers are in `src/prints/kit.js`.

## Browser test

`node --test tests/vc9600c-browser.mjs` after a build (also part of `npm run test:browser`) loads the shipped CAD
bundle on desktop and phone viewports. `CHROMIUM_PATH` names another Chromium than Playwright's own.
