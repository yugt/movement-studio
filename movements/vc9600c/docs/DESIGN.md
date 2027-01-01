# How the model is built

A working study of Les Cabinotiers Solaria Ultra Grand Complication, La Première (reference 9600C/000G-231C,
calibre 3655). Geometry, kinematics and page are in Elm, solids go through `shared/cad`, drawing through
`shared/renderer`. Facts are in `MOVEMENT.md`, `PATENTS.md` and `EXTERIOR.md`; this file says how the model uses them.
It is an independent study, not the maker's drawings.

## Published facts the model must meet

Case 45 x 14.99 mm. Movement 36 x 10.96 mm, of which the astronomical module is 2.8 mm. 1521 components, 204 jewels,
3 Hz (21,600 half-swings an hour), 72 h, tourbillon, silicon balance. Split-seconds chronograph with two column
wheels and a split isolator. Westminster minute repeater, four hammers, four gongs fixed to the case middle, choice of
hours only or the full strike. 41 complications.

## Frame

Millimetres. x right, y up as seen from the **civil dial** (front), origin at the central hands. z points to the viewer
of the front: 0 at the back face of the movement, 10.96 at its front face. The astronomical module is z 8.16 to 10.96.
Angles are counter-clockwise from +x in code; clockwise from 12 in text about hands. The back is the same model seen from
-z: a point reads at (-x, y) there. One function mirrors it (`Frame9600.back`); nothing is mirrored by hand.

## Depth

Total 14.99. Only the movement's 10.96 and the module's 2.8 are published; the rest is inferred. Each band belongs to one
module; stay 0.03 or more inside it. Constants are in `Layout`.

| z | Holds | Module |
|---|---|---|
| 12.55 to 13.70 | front crystal, domed | `Exterior.Case` |
| 11.42 to 12.50 | hands, Earth dome, Sun ball, applied markers | `Exterior.Front` |
| 10.96 to 11.36 | dial, radius 17.0; sapphire sun ring and day-length ring at radius 17.1 to 18.75; flange outside | `Exterior.Front` |
| 10.40 to 10.93 | discs read through the dial's windows | `Astro.*` |
| 8.16 to 10.40 | module works and plates | `Astro.*` |
| 1.10 to 8.16 | base works and plates | `Base.*` |
| 0 to 1.05 | sky disc, counter disc, seconds, month and reserve rings | `Exterior.Back` |
| -0.65 to -0.05 | chronograph hands, star figures, star triangle | `Exterior.Back` |
| -1.29 to -0.69 | back crystal, 0.6 thick (reported) | `Exterior.Case` |

The movement's works stay within radius 18. The case middle is bored to 18.1 between z 0 and 10.9, with the recesses
that the gongs (radius 18.2 to 19.6, z 4 to 6.5) and the outer rings need.

## Displays

`Show.elm` gives the angle of every display. Hands and discs are posed from it. A mechanism computes its own angle from
its train and cams, and a test holds it to `Show`.

## Contract

`Model.elm` holds the types and `Layout.elm` every number used by more than one module: axes, z bands, regions, rates.
Only the integrating branch edits these two, `Assembly.elm` and this file. A module that needs a change asks for it in
its report and works around it until then.

| Module | Holds |
|---|---|
| `Base.Going` | barrel, train, tourbillon, balance, keyless work, motion work, power reserve |
| `Base.Chrono` | chronograph, split seconds, two column wheels, isolator, minute counter, star tracker |
| `Base.Strike` | repeater slide, strike barrel, racks, snails, four hammers, gongs, governor, hour-only selector |
| `Astro.Calendar` | perpetual calendar, four-digit year, week, moon, tide |
| `Astro.Sun` | sun-time train, equation, culmination, height, declination, zodiac, sunrise, sunset, day length, world time, second zone |
| `Sky` | the arithmetic of sun, moon, sidereal time and calendar; no geometry |
| `Exterior.Case` | case, lugs, crown, pushers, slide, correctors, crystals |
| `Exterior.Front` | dial, applied markers, apertures, hands, printed rings of the civil face |
| `Exterior.Back` | sky disc, month, seconds and reserve rings, counter disc, chronograph hands |
| `Base.Plates`, `Astro.Plates` | plates, bridges, cocks, screws and jewels for the pivots the other modules declare |

A module exposes `parts : List Part`, `pose : State -> List ( String, Pose )`, `pivots : List Pivot`,
`wheels : List Wheel` and `meshes : List Mesh`. `Assembly` joins them. Parts are at their `State` = `Model.rest` pose.

## Motion

Every pose is a pure function of `State`. Wheels turn by their tooth numbers; what a hand shows follows from the part
that drives it. Jumps, racks, hammers and levers are functions of their cam or snail. A strike is a list of blows read
from the racks' fall on the snails, and the sound plays that list: picture, sound and mechanism cannot differ.
A `Pose` is a planar rigid motion with a lift, so poses compose (the escape wheel rides the tourbillon cage).

## Print

Lettering and scales are not solids. `src/prints/*.js` draw them in millimetres on a canvas that the renderer lays on
the face of a named part, and they move with that part. Positions come from the layout in the baked metadata.

## Checks

1. Arithmetic: whole teeth, one module per mesh, centre distances, rates, reserve.
2. Solids: every part valid and single; no two parts share volume at rest beyond declared fits, each with a reason.
3. Motion: moving neighbours tested over their travel, including the strike, the midnight jump and the year change.
4. Function: hands and blows against plain arithmetic for every minute of twelve hours, a 400-year calendar, and the sun
   against published ephemeris values for Geneva.
5. Exterior: dial features against `measurements/exterior.json` in units of their error.

Each check has a planted fault that it must catch. Evidence per part is generated into `EVIDENCE.md` from the parts.
Evidence classes: **official** (the maker states it), **photo** (seen or measured in a picture), **patent**, **inferred**.
