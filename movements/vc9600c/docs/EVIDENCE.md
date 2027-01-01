# What the model rests on

Made by `tools/evidence.mjs` (`npm run evidence -w vc9600c`). One line for every part: [evidence.csv](evidence.csv).
No photograph is in this repository; pictures were used for measuring and looking only.

**official**: a fact the maker states. **photo**: seen in a published photograph. **patent**: drawn from a patent.
**inferred**: not seen; made so that the watch works or holds together. A class says why a part is there, not that its
size or shape is known: heights and most tooth numbers are estimates throughout.

| Module | official | photo | patent | inferred | all |
|---|---|---|---|---|---|
| Astro.Calendar | 0 | 0 | 0 | 84 | 84 |
| Astro.Civil | 0 | 0 | 11 | 22 | 33 |
| Astro.Plates | 0 | 0 | 0 | 136 | 136 |
| Astro.Sun | 0 | 0 | 9 | 47 | 56 |
| Base.Chrono | 0 | 4 | 9 | 40 | 53 |
| Base.Going | 0 | 2 | 0 | 31 | 33 |
| Base.Plates | 0 | 30 | 0 | 171 | 201 |
| Base.Stars | 0 | 1 | 0 | 23 | 24 |
| Base.Strike | 0 | 4 | 52 | 12 | 68 |
| Base.Tourbillon | 0 | 23 | 0 | 29 | 52 |
| Exterior.Back | 1 | 10 | 0 | 2 | 13 |
| Exterior.Case | 0 | 39 | 0 | 24 | 63 |
| Exterior.Front | 2 | 34 | 0 | 2 | 38 |
| **all** | 3 | 147 | 81 | 623 | 854 |

## What is missing

- **Parts.** 854 are modelled of the 1521 published, so about 667 are not. The counts do not
  correspond one to one: a solid here may be several components of the watch, and the reverse.
- **Complications.** Of 41 ([COMPLICATIONS.md](COMPLICATIONS.md)): 32 worked, 4 shown, 4 partial, 1 missing. Partial or missing:
  - 1. Day and night of the reference city (partial)
  - 16. Tide level (partial)
  - 27. Sidereal hours (partial)
  - 28. Sidereal minutes (missing)
  - 41. Power reserve, outer disc over 190 degrees (partial)
