// docs/EVIDENCE.md: what each part's shape and place rest on, from the parts.
import { writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { describeParts, root } from "./model.mjs";

export const file = resolve(root, "docs/EVIDENCE.md");

export async function evidenceDocument() {
  const { parts } = await describeParts();
  const classes = ["official", "photo", "patent", "report", "inferred"];
  const count = (name) => parts.filter((p) => p.evidence.class === name).length;
  const cell = (text) => text.replaceAll("|", "\\|");
  const groups = [...new Set(parts.map((p) => p.group))];
  return [
    "# Evidence per part",
    "",
    "Generated from the parts by `npm run evidence -w pp6300`; do not edit. The class is that of the strongest claim",
    "the note makes; everything not named in a note is our design. Source keys are those of `CREDITS.md`.",
    "",
    `${parts.length} parts: ` +
      classes.map((name) => `${count(name)} ${name}`).join(", ") +
      ".",
    ...groups.flatMap((group) => [
      "",
      `## ${group}`,
      "",
      "| Part | Name | Class | Source | Note |",
      "| --- | --- | --- | --- | --- |",
      ...parts
        .filter((p) => p.group === group)
        .map(
          ({ id, name, evidence }) =>
            `| \`${id}\` | ${cell(name)} | ${evidence.class} | ${evidence.source} | ${cell(evidence.note)} |`,
        ),
    ]),
    "",
  ].join("\n");
}

if (process.argv[1] === import.meta.filename)
  writeFileSync(file, await evidenceDocument());
