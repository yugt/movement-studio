# 57260 module build: rules for every builder
Film-grade artistic reconstruction of the Vacheron Constantin 57260 pocket watch. Your module must fit the others without discussion, so the boundaries are frozen.

**Files.** You write ONLY inside your own folder `modules/<your folder>/` (`module.py`, plus renders in `modules/<your folder>/out/`). Never edit `contract.py`, `kit.py`, `check.py`, `preview.py`, another folder, or anything outside `modules/`. No git commands. Do not open `studio/env.sh`. No web access is needed. If a boundary makes something impossible, do not work around it: build the best version that fits and report it.

**Read first (and the second-round rules at the end of this file):** `contract.py` (axes, rates, ALLOW = volumes you may fill, KEEP = volumes you must leave empty), `kit.py` (the only building calls), `../greybox/layout.py` (rough placement of everything; `F()`/`B()` turn front/back photo grid units into mm).

**Coordinates.** mm. +z = front (time side), +y = 12 o'clock, x to the right seen from the FRONT. Seen from the back, x is mirrored (use `text(..., mirror=True)` for writing on the back).

**Module file.** `from kit import *`, `M = Module('<key>')`, then parts. One part = one physical piece that would be handled on its own. Ids in English, the second argument is the Chinese name, the third is honest evidence: `photo` (you can see it in a photo), `patent`, or `inferred`. Rotating parts get `axis` and `rate`. `M.mesh(a, b)` declares gears that drive each other; `M.fits(a, b)` declares an INTENDED seat (arbor in bridge, screw in plate). `fits` is not for silencing real collisions: every use must be a seat a watchmaker would recognise.

**Acceptance (all must hold)**
1. `cd modules && $PY check.py <your folder>` prints `RESULT PASS`.
2. You looked at your own previews (front/back + one iso + zooms) next to the photos and fixed what looked wrong. A pass from the checker with a crude look is not done.
3. Detail level: like a real watch part, not a block. Bevelled edges, spoked wheels, screws with slots, jewels, chamfered bridges, holes where arbors pass. Keep below ~250k faces: no needless segments.
4. No brand names, logos, or engraved text copied from the photos. Photos are for measuring only and never go into the film.

**Tools**
- `PY=python3` (numpy, shapely, opencv). The system python3 is too old for check.py.
- Preview (CPU, ~1 min): `/packages/apps/blender/5.1.1/blender -b --python-exit-code 1 -P preview.py -- <folder>/out/x.png back:-14,-12,40 <folder>` ; view `front|back|iso|isoback[:x,y,width]`. One preview at a time: the machine is shared and has 16 GB. Do not submit Slurm jobs.
- Photos rectified to the grid: `<work>/gb/front_mm.png`, `back_mm.png` (1400 px = 76 grid units, centre = watch centre; `*_grid.png` have grid lines). Finished-watch images are in `<work>/ref/`.

**Report (short, English):** check output line, part count, what is photo-based and what is guessed, anything about the boundaries that was wrong or tight, and what still looks weak. Do not claim anything you did not run.

# Second round (B strike, C chronograph, D calendars): extra rules
- A, T and E are finished and frozen. `check.py <your folder>` loads them as context, so every clash with them is reported against you. `centre_arbor`, tourbillon and hands are already there: attach to them, never copy them.
- `contract.py` ends with the second-round section: height layers `B_Z C_Z D_Z DB_Z`, pillars `C_FEET D_FEET`, `HAMMER_FEET`, concentric centre tubes, and the arbors that must end under the dial stubs. Part ids written there in quotes are interfaces: use exactly those ids, radii, heights and rates.
- `FLOATING` now means: no chain of contact (gap < .08 mm) from your part to the main plate. Pillars must stand on z = 0 (front) and reach your layer.
- Parts that rock (levers, hammers, clicks) get `axis` and `p.swing = (deg0, deg1)`, the angles they swing through in the film; the checker sweeps them. Use small honest angles.
- Any two meshed gears also need free tooth phase: rotate one by `phase` so the outlines do not overlap at time 0 (test it with shapely; the checker does not).
- Your current `module.py` is only a stub written by the integrator to test the boundaries. Replace it.
- Other builders work at the same time in the neighbouring layers. Never read-modify anything of theirs. Leave ~.1 mm to the top and bottom of your layer unless the contract says you touch.
- More photos: `ref/ab_18.jpg` (star wheels, jumpers, levers on a calendar plate), `ref/ab_19.jpg` (large spoked gold wheel, bridges), `gb/front_mm.png` (front of the movement: strike and chronograph as visible).
- Shared machine: 2 CPU cores for everybody. One process at a time, no long searches (> 60 s).
