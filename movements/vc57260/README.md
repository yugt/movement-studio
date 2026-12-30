# Vacheron Constantin Reference 57260

A study of the watch in 629 parts: gears, strike, split-seconds chronograph, calendars, both dials and the three-axis tourbillon. On the page it runs in real time, shows the real date, and strikes when asked.

This is an independent study, not the maker's drawings. The watch has 2826 components; what is seen in photographs, taken from a patent or inferred is listed part by part in [docs/EVIDENCE.md](docs/EVIDENCE.md).

## Layout

| | |
|---|---|
| `params.json` | what every hand shows, how fast, and which arbor carries it: one table for the model and the page |
| `blender/` | the parts, one folder per module; `kit.py` holds the few shapes they are made of |
| `web/` | the page (three.js), `params.js` is generated |
| `sound/` | the synthesised ticks and gongs (SuperCollider) |
| `cad/` | the same parts as exact solids: clearances and mass |
| `tools/` | export, packing, light tables, page tests |
| `checks/` | `node checks/all.mjs` runs every check that needs no graphics card |

## From sources to page

```sh
python3 tools/params.py                                    # params.json -> web/params.js
blender -b --factory-startup -P tools/export.py            # parts -> build/raw
node tools/pack.mjs .07 build                              # -> build/data
node tools/build.mjs                                       # -> dist/site, any static server will do
```

Built data are not in git. `assets.lock` lists them with their hashes; `node tools/assets.mjs fetch <address>` gets them. The page data carry a fingerprint of the model, and `python3 tools/stamp.py --check build/site` fails if they were made from other sources.

## What is not modelled

The mechanisms between a wheel and a hand that jumps or flies back, the setting work, and most of the levers' springs. Their wheels turn loosely on the arbors, so nothing pretends to be connected.
