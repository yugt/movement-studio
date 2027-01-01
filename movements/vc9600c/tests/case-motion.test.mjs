// No moving control of the case may cut into another case part anywhere in its travel, and the
// repeater slide must run in its slot with clearance. Exact solids, posed at each sample.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { test } from "node:test";
import vm from "node:vm";
import initOC from "replicad-opencascadejs";
import { boundingBox, buildSolid } from "../../../shared/cad/kernel.mjs";
import { intersection } from "../../../shared/cad/verification.mjs";

const root = resolve(import.meta.dirname, "..");
// mm3: below this is a touching face.
const tolerance = 1e-5;
// mm: the least gap round the repeater slide.
const clearance = 0.04;
const slide = "case_repeater_slide";
const fixedToSlot = ["case_middle", "case_lug_lower_right", "case_back"];

async function load() {
  const out = join(root, "elm-stuff/CaseMotion.js");
  execFileSync(
    "elm",
    ["make", "tests/CaseMotion.elm", "--optimize", `--output=${out}`],
    { cwd: root, stdio: ["ignore", "pipe", "inherit"] },
  );
  const sandbox = { console, setTimeout, clearTimeout };
  vm.runInNewContext(readFileSync(out, "utf8"), sandbox);
  return new Promise((done) =>
    sandbox.Elm.CaseMotion.init().ports.caseOutput.subscribe(done),
  );
}

const oc = await initOC();
const data = await load();
const shapes = new Map(data.parts.map((p) => [p.id, buildSolid(oc, p.solid)]));
const posed = new Map();

function place(id, pose) {
  const key = id + " " + (pose?.join() ?? "");
  if (!posed.has(key)) {
    let shape = shapes.get(id);
    if (pose) {
      const [angle, x, y, z] = pose;
      const turn = new oc.gp_Trsf();
      const origin = new oc.gp_Pnt(0, 0, 0);
      const up = new oc.gp_Dir(0, 0, 1);
      turn.SetRotation(new oc.gp_Ax1(origin, up), angle);
      const move = new oc.gp_Trsf();
      move.SetTranslation(new oc.gp_Vec(x, y, z));
      move.Multiply(turn);
      shape = new oc.BRepBuilderAPI_Transform(shape, move, true).Shape();
    }
    posed.set(key, { shape, box: boundingBox(oc, shape) });
  }
  return posed.get(key);
}

const meet = (a, b) =>
  ["x", "y", "z"].every(
    (k) => a[k + "Min"] <= b[k + "Max"] && b[k + "Min"] <= a[k + "Max"],
  );

const still = (pose) => !pose || pose.every((v) => Math.abs(v) < 1e-9);

test("every control stays clear of the case over its full travel", () => {
  const seen = new Set();
  const found = new Map();
  for (const sample of data.samples)
    for (const [a, pose] of Object.entries(sample)) {
      if (still(pose)) continue;
      const first = place(a, pose);
      for (const b of shapes.keys()) {
        const other = still(sample[b]) ? null : sample[b];
        const key = [a, pose, b, other].join(" ");
        if (a === b || seen.has(key)) continue;
        seen.add(key);
        const second = place(b, other);
        if (!meet(first.box, second.box)) continue;
        const volume = intersection(oc, first.shape, second.shape);
        const pair = a + " x " + b;
        if (volume > Math.max(tolerance, found.get(pair) ?? 0))
          found.set(pair, volume);
      }
    }
  assert.deepEqual([...found], []);
});

test("the repeater slide runs in its slot with clearance", () => {
  const distance = (a, b) => {
    const measure = new oc.BRepExtrema_DistShapeShape();
    measure.LoadS1(a);
    measure.LoadS2(b);
    measure.Perform(new oc.Message_ProgressRange());
    assert.ok(measure.IsDone());
    return measure.Value();
  };
  const poses = new Map(
    data.samples.map((s) => [
      s[slide].join(),
      still(s[slide]) ? null : s[slide],
    ]),
  );
  const close = [];
  for (const pose of poses.values())
    for (const id of fixedToSlot) {
      const gap = distance(place(slide, pose).shape, place(id).shape);
      if (gap < clearance) close.push([id, pose?.[0] ?? 0, gap]);
    }
  assert.deepEqual(close, []);
});

test("a selector turned the wrong way is caught", () => {
  const first = place("case_selector_hm", [-0.1, 0, 0, 0]);
  assert.ok(
    intersection(oc, first.shape, place("case_middle").shape) > tolerance,
  );
});
