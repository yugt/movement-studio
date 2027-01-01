import assert from "node:assert/strict";
import { test } from "node:test";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { evidenceDocument, file } from "../cad/evidence.mjs";
import { describeParts, root } from "../cad/model.mjs";

test("docs/EVIDENCE.md is current", async () => {
  assert.equal(
    readFileSync(file, "utf8"),
    await evidenceDocument(),
    "run npm run evidence -w pp6300",
  );
});

test("every part's source is a key in CREDITS.md", async () => {
  const credits = readFileSync(resolve(root, "CREDITS.md"), "utf8");
  const keys = new Set(
    [...credits.matchAll(/^\| (\w+) \||^Key (\w+):/gm)].map(
      (m) => m[1] ?? m[2],
    ),
  );
  const { parts } = await describeParts();
  assert.deepEqual(
    parts
      .filter((p) => p.evidence.source && !keys.has(p.evidence.source))
      .map((p) => p.id),
    [],
  );
  assert.deepEqual(
    parts
      .filter((p) => p.evidence.class !== "inferred" && !p.evidence.source)
      .map((p) => p.id),
    [],
    "a class other than inferred needs a source",
  );
});
