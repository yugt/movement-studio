# movement-template

Open `/movement-template/` via `npm run dev` in the repository root.

This is a four-part example, not a reconstruction of a particular calibre. Replace the dimensions, labels, materials and exploded levels in `src/Assembly.elm`. The first item is removed first. Use stable IDs: the scene, selection and step navigation share them.

- `src/Main.elm` configures `Studio.Viewer.application`. Set `group` to return `Just "Group name"` for adjacent parts removed together, or `Nothing` for separate steps. Set `repository` only when a source URL is available.
- `src/main.js` maps part IDs to optional ruby finishes (`bearing`, `pallet`, `cap`) and imports `src/style.css`. Pass `flip: "y"` to turn a pocket watch over its pendant instead of its stem. The shared viewer supplies the camera, layer selection, tray, exploded stack, split comparison and keyboard navigation. When growing into a working movement via `Studio.Shell`, follow the shared module names (`Session.elm`, `Simulation.elm`, `Presentation.elm`, `Inspection.elm`, `Bench.elm`, `Mesh.elm`, `Crown.elm`, `cad/pool.mjs`).
- Update `src/Profile.elm` and the `studio` title and summary in `package.json`. Keep the workspace name and directory equal to the URL slug.
- Document references and distinguish estimates from measurements in `CREDITS.md`. A service manual is not required.
- Put an optional transparent square render at `public/cover.webp` for the collection page.
- Run `npm run elm -w movement-template` after Elm edits. Normal builds reuse the mesh bundle while the Elm export, kernel and packing code match. Explicit verification rebuilds the solids and checks static interference. It does not certify moving clearances, forces or tolerances.
- Run `npm test -w movement-template` for ID checks, `npm run verify:cad -w movement-template` for the solid checks and `npm run export:step -w movement-template` for `dist/movement-template.step`.
