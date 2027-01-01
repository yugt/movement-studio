import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { test } from "node:test";
import { elmLoader } from "../../../shared/cad/elm.mjs";
import { documents } from "../tools/evidence.mjs";

const root = resolve(import.meta.dirname, "..");
const read = (file) => readFileSync(resolve(root, file), "utf8");

test("the evidence documents are up to date: npm run evidence -w vc9600c", async () => {
  const data = await elmLoader(root)("CadExport");
  for (const [file, text] of Object.entries(documents(data)))
    assert.equal(read(file), text, file);
});

test("all 41 complications are listed once", () => {
  const numbers = read("docs/COMPLICATIONS.md").match(/^\| \d+ \|/gm);
  assert.deepEqual(
    numbers.map((n) => Number(n.match(/\d+/)[0])),
    Array.from({ length: 41 }, (_, i) => i + 1),
  );
});

test("the display test covers every display of Show", () => {
  const displays = [
    ...read("src/Show.elm").matchAll(/^(\w+) : State -> Float/gm),
  ]
    .map((m) => m[1])
    // arithmetic on the way to a display, not a display
    .filter((name) => !["hours", "starHours", "flyBack"].includes(name));
  const table = read("tests/DisplayTest.elm");
  assert.deepEqual(
    displays.filter((name) => !table.includes(`Show.${name},`)),
    [],
  );
});
