# Movement Studio

Interactive mechanical watches built with Elm, Three.js and Open CASCADE.
Each movement is an independent workspace with its own geometry, mechanical model, evidence and tests.

| Workspace | Movement | Reference |
| --- | --- | --- |
| [`seiko-7009`](movements/seiko-7009/) | Seiko 7009A · automatic, day/date | Manufacturer technical guide and registered photographs |
| [`st-36`](movements/st-36/) | Sea-Gull ST36 · hand wound, small seconds | Reconstructed disassembly, drawings and teardown footage |
| [`vc57260`](movements/vc57260/) | Vacheron Constantin 57260 · pocket watch, three-axis tourbillon | Press photographs and a patent; model in Python, running page in JavaScript, static parts viewer in Elm |
| [`vc9600c`](movements/vc9600c/) | Vacheron Constantin 9600C Solaria · astronomical grand complication | Press pictures, published facts and patents; model and page in Elm |

## Run

Use Node.js 22.13+ and npm, or run `nix develop` for the pinned toolchain, Elm packages and `elm-format`.

```sh
npm ci
npm run dev
```

Open the Vite URL in a WebGL 2 browser. The gallery is at `/` and each movement is at `/<id>/` (add `?tab=disassembly` for the guided view). Click the movement name to return to the collection.

The dev server serves gallery covers directly and starts each movement's Elm, CAD and Vite setup lazily on first visit. Unvisited movements have no child server or file watcher. After editing Elm, run `npm run elm -w <id>`.

## Build and test

```sh
npm run format:check
npm test
npm run build
```

Scope commands with `-w <id>`. Each workspace builds a standalone site to `movements/<id>/dist/site/`, and the root build assembles the gallery and movements under `dist/` (preview with `npm run preview`; deploy the directory with no SPA rewrite rules).

For Chromium end-to-end tests, run `npx playwright install chromium` once, then `npm run test:browser`.

With Nix, `nix flake check` validates formatting and tests, `nix build` writes the full site to `result/`, and `nix build .#<id>` builds and checks a single movement. Stage new files before invoking Nix.

Playback follows the simulated balance. Sound is off by default; escapement impacts, crown detents and movement-specific clicks are synthesized rather than recorded.

### CAD caching and CI

Each workspace caches its `public/cad-nominal.*` bundle against its exported geometry, CAD code and Open CASCADE version. Missing or stale bundles rebuild independently:

- Private geometry edits invalidate only that movement.
- Shared geometry, kernel or mesh-codec edits invalidate only movements that depend on them.
- UI and styling edits rebuild web assets without rebuilding solids.

CI builds only the affected workspace for movement-only diffs and runs full collection checks for shared changes. `npm run test:starter` verifies starter builds and cache invalidation. See each movement's `CONTRIBUTING.md` for geometry verification, CAD rebuilds and STEP export.

## Layout

- `shared/elm/Studio/`: shell, assembly viewer, navigation, layers, study panels, inspection and controls.
- `shared/elm/Watch/`: removal plans, escapement kinematics, tooth profiles, spring geometry, torque and sound events (rates are in vibrations per hour).
- `shared/elm/Cad/`: solid primitives, machining tools and JSON encoding.
- `shared/renderer/`, `shared/styles/`: WebGL stage, gestures, lighting, comparison passes, inspection shading and styles.
- `shared/cad/`: Elm worker compilation, Open CASCADE solid construction, fit and motion checks, tessellation, STEP export and fingerprints.
- `movements/<id>/`: calibre-specific Elm app, renderer, CAD baking, tests, assets and references.

## Add a movement

```sh
npm run new -- example-123
npm run dev -- example-123
```

Open `/example-123/`. The folder, workspace name and URL slug must match. The generator updates `package-lock.json` offline; for Nix, refresh `fetchNpmDeps` in `flake.nix` with `prefetch-npm-deps package-lock.json`.

The starter provides a minimal CAD assembly with Dial, Back, Complete stack, Numbered tray and Disassembly, plus solid-validity and static-interference checks. Replace `src/Assembly.elm`, update `package.json`, document sources in `CREDITS.md` and optionally add `public/cover.webp`.

### Extension points

- **Assembly viewer:** Start with `Studio.Viewer.application` and `shared/renderer/viewer.js` using numbered parts in removal order and exploded levels. A mesh can hold multiple pieces, and a removal can group multiple parts.
- **Working movement:** Use `Studio.Shell.application` and declare supported views once with `Navigation.capabilities`:

```elm
Navigation.capabilities Navigation.Dial
    [ Navigation.Back, Navigation.Exploded Exploded.Stack, Navigation.Meshing ]
```

  This drives tab order, startup routing, history replay (`Shell.Restore`) and orbit face changes (`Shell.Replace`). Typically `Session.elm`, `Simulation.elm`, `Presentation.elm` and `Main.elm` separate state, mechanics, view and wiring.

| Feature | Shared | Movement-supplied |
| --- | --- | --- |
| Assembly | `Studio.Layers`, `Studio.Exploded`, `Studio.Disassembly` | Layer order, groups, part codes, removal order |
| Power and setting | `Studio.Power`, `Studio.Crown`, `Studio.Transport` | Reserve model, winding, detents, calendar and lockouts |
| Escapement and timing | `Studio.Escapement`, `Studio.Timing` | Lever kinematics, lift angle, regulator and beat crossings |
| Gear study | `Studio.Meshing` | Gear pairs, profiles, phase and rendered geometry |
| Photo comparison | `Studio.Overlay`, `renderer/photo.js` | Credits, photos, calibrated cameras, pose and visibility |
| Inspection | `Studio.Inspection`, `renderer/inspection.js` | Verification checks, permitted edits and exports |

- **CAD checks:** Pass exact shapes to `describe(oc, shapes)` in `shared/cad/verification.mjs` (`seated`, `checkFit`, `checkSweep`, `singleSolid`) and `retained` in `shared/cad/retention.mjs` for axial capture. Sampled sweeps do not prove continuous clearance.
- **Rendering:** `shared/renderer/packed-stage.js` mounts Elm, loads packed meshes and builds the lit scene; `shared/renderer/shell.js` handles startup and history; `shared/renderer/loader.js` manages the download progress bar. Keep presentation dependencies out of CAD fingerprints.

Code is [MIT licensed](LICENSE). Third-party materials retain their own terms; see each movement's `CREDITS.md`.

### Cloudflare publication

Cloudflare builds `dist/pages/` with `bash scripts/pages.sh`. The root gallery links to
`/vc57260/` and `/vc9600c/`. Keep the publication list in that script explicit.
The other workspaces include third-party photographs and stay out of the public build.
The unfiltered local gallery still includes every workspace. After deployment, compare
`/version.txt` with the deployed Git commit.
