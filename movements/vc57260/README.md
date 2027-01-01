# Vacheron Constantin Reference 57260

A study of the watch in 657 parts: gears, strike, split-seconds chronograph, calendars, both dials and the three-axis tourbillon. On the page it runs in real time, shows the real date, and strikes when asked.

This is an independent study, not the maker's drawings. The watch has 2826 components; what is seen in photographs, taken from a patent or inferred is listed part by part in [docs/EVIDENCE.md](docs/EVIDENCE.md).

## Layout

| | |
|---|---|
| `params.json` | what every hand shows, how fast, and which arbor carries it: one table for the model and the page |
| `blender/` | the parts, one folder per module; `kit.py` holds the few shapes they are made of |
| `web/` | the running page (three.js), `params.js` is generated |
| `parts.html`, `src/` | the static parts viewer: Elm on the collection's shared viewer and renderer |
| `public/data/` | the packed model, light tables and sounds the page loads |
| `sound/` | the synthesised ticks and gongs (SuperCollider) |
| `cad/` | the same parts as exact solids: clearances and mass |
| `tools/` | export, packing, light tables, page tests |
| `checks/` | `node checks/all.mjs` runs every check that needs no graphics card; among them `landmarks.py` compares ring centres, radii, windows, pivots and rear scales of both dials, and the controls on the case band, with measurements from photographs (`landmarks.json`, numbers only) |

## Run

From the top of the repository, after `npm ci`:

```sh
npm run dev -- vc57260
npm run build -w vc57260        # -> movements/vc57260/dist/site
npm test -w vc57260             # needs python3 with numpy, scipy and shapely
```

Positions measured on the published renders, with their uncertainties: [`calibration/`](calibration/README.md).

## Solar hand and sky disc

The running page approximates the annual motion as one turn per local civil year. Its rate is uniform within a year: the nominal 365-day rate in `params.json` is scaled by 365/366 in a leap year. This keeps the original January 1 midnight offsets (solar hand −78 × 360/365°, sky disc −30°) without repeating a day at year end. The sky disc subtracts the same annual angle and one turn per local day. This is a display rule, not a reconstruction of a gear train or an astronomical ephemeris.

## Winding

The crown winds one barrel each way. Seen from the crown end:

| crown turned | winds | the other winding wheel |
|---|---|---|
| clockwise | the going barrel (great ratchet) | strike side: its clicks ride over their ratchet |
| counterclockwise | the striking barrel (small ratchet) | going side: its clicks ride over their ratchet |

Both winding wheels mesh the same wheel, so they always turn together. Each hangs loose on its arbor and carries two clicks that drive the ratchet on the arbor's square in one sense only. The two ratchets are cut in opposite senses, as on the straight photograph of the back: seen from the back the going one is driven clockwise and the striking one counterclockwise. A barrel is wound in the sense its drum runs, so the going train runs as before and the striking train of the back half runs clockwise seen from the front (no trip or governor depends on its sense; it is not yet connected to the rack arbor of the front).

That the clicks ride on the winding wheels is a reading of the photograph, supported by [this description](https://watchesbysjx.com/2015/09/explaining-the-most-complicated-timepiece-ever-the-vacheron-constantin-ref-57260-tivoli-with-57-complications.html) calling them grande sonnerie style winding clicks. What holds each arbor against its spring is not visible: a ratchet, click and spring behind the barrel bridge are inferred. `blender/checks/linkage.py` proves the action of every click from the outlines. The system that disengages the striking barrel when it is fully wound, the slipping of the springs and the winding itself on the running page are not modelled; the film shows the clockwise wind.

## Parts viewer

`/vc57260/parts.html` (the last button of the running page) takes the watch apart: layers, exploded stack, numbered tray and a step by step comparison. It is static; the hands stand as modelled and the calendar windows are empty. Apart from that link the running page at `/vc57260/` does not depend on it.

`tools/parts.mjs` puts the packed page model into the shared mesh format (`public/cad-nominal.*`, built on demand and not committed). It makes no shapes. The model has 657 parts, but the packer merges what never moves, so the viewer shows 151 groups; the two crystals are left out. The order of removal runs from the outside in and is an estimate, not a service procedure.

## After a change to the model

```sh
python3 tools/params.py                                    # params.json -> web/params.js
blender -b --factory-startup -P tools/export.py            # parts -> build/raw
npm run pack                                               # -> public/data
python3 tools/evidence.py                                  # -> docs
```

Commit `public/data` with the sources. The page data carry a fingerprint of the model, and `npm test` fails if they were made from other sources. The clearance check on exact solids (`cad/check.py`, needs build123d) takes minutes on many cores and is run by hand.

## What is not modelled

The mechanisms between a wheel and a hand that jumps or flies back, the setting work, and most of the levers' springs. Their wheels turn loosely on the arbors, so nothing pretends to be connected.

Of the controls on the case only two reach the movement: the winding crown (stem, right angle, an arbor through the main plate, the winding wheel, both ratchet wheels) and the repeater slide (a finger to the release lever). Both linkages are inferred and checked by `blender/checks/linkage.py`; neither moves on the running page, where winding is not simulated and the slide stands still. The split-seconds pusher, the chronograph button in the winding crown, the selector slides, the flush lower crown, the bow release and the calendar correctors end at the case. Winding is one-way, as below.
