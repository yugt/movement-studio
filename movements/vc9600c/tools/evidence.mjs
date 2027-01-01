// Writes docs/evidence.csv (every part), docs/EVIDENCE.md (the counts) and the part count in README.md from
// the Elm parts and docs/COMPLICATIONS.md. tests/evidence.test.mjs fails while any of them is out of date.
import { readFileSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { elmLoader } from "../../../shared/cad/elm.mjs";

const root = resolve(import.meta.dirname, "..");
// Components of the watch, as published.
const published = 1521;
const classes = ["official", "photo", "patent", "inferred"];

const field = (text) =>
  /[",\n]/.test(text) ? `"${text.replaceAll('"', '""')}"` : text;

const complications = () =>
  readFileSync(resolve(root, "docs/COMPLICATIONS.md"), "utf8")
    .split("\n")
    .filter((line) => /^\| \d+ \|/.test(line))
    .map((line) => {
      const [, number, name, , status] = line.split("|").map((c) => c.trim());
      return { number, name, status };
    });

export function documents(data) {
  const parts = data.parts;
  const csv = [
    ["id", "name", "module", "class", "source"],
    ...parts.map((p) => [p.id, p.name, p.module, p.evidence, p.source]),
  ]
    .map((row) => row.map(field).join(","))
    .join("\n");

  const count = (list, name) => list.filter((p) => p.evidence === name).length;
  const row = (name, list) =>
    `| ${name} | ${classes.map((c) => count(list, c)).join(" | ")} | ${list.length} |`;
  const modules = [...new Set(parts.map((p) => p.module))].sort();
  const list = complications();
  const gaps = list.filter((c) => /partial|missing/.test(c.status));
  const states = ["worked", "shown", "partial", "missing"];

  const md = `# What the model rests on

Made by \`tools/evidence.mjs\` (\`npm run evidence -w vc9600c\`). One line for every part: [evidence.csv](evidence.csv).
No photograph is in this repository; pictures were used for measuring and looking only.

**official**: a fact the maker states. **photo**: seen in a published photograph. **patent**: drawn from a patent.
**inferred**: not seen; made so that the watch works or holds together. A class says why a part is there, not that its
size or shape is known: heights and most tooth numbers are estimates throughout.

| Module | ${classes.join(" | ")} | all |
|---|---|---|---|---|---|
${modules
  .map((m) =>
    row(
      m,
      parts.filter((p) => p.module === m),
    ),
  )
  .join("\n")}
${row("**all**", parts)}

## What is missing

- **Parts.** ${parts.length} are modelled of the ${published} published, so about ${published - parts.length} are not. The counts do not
  correspond one to one: a solid here may be several components of the watch, and the reverse.
- **Complications.** Of ${list.length} ([COMPLICATIONS.md](COMPLICATIONS.md)): ${states
    .map((s) => `${list.filter((c) => c.status === s).length} ${s}`)
    .join(", ")}. Partial or missing:
${gaps.map((c) => `  - ${c.number}. ${c.name} (${c.status})`).join("\n")}
`;
  const readme = readFileSync(resolve(root, "README.md"), "utf8").replace(
    /\d+ modelled parts/,
    `${parts.length} modelled parts`,
  );
  return {
    "docs/evidence.csv": csv + "\n",
    "docs/EVIDENCE.md": md,
    "README.md": readme,
  };
}

if (process.argv[1] === import.meta.filename) {
  const data = await elmLoader(root)("CadExport");
  for (const [file, text] of Object.entries(documents(data)))
    writeFileSync(resolve(root, file), text);
}
