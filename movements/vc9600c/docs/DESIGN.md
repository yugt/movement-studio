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

| z              | Holds                                                                                            | Module           |
| -------------- | ------------------------------------------------------------------------------------------------ | ---------------- |
| 12.55 to 13.70 | front crystal, domed                                                                             | `Exterior.Case`  |
| 11.42 to 12.50 | hands, Earth dome, Sun ball, applied markers                                                     | `Exterior.Front` |
| 10.96 to 11.36 | dial, radius 17.0; sapphire sun ring and day-length ring at radius 17.1 to 18.75; flange outside | `Exterior.Front` |
| 10.40 to 10.93 | discs read through the dial's windows                                                            | `Astro.*`        |
| 8.16 to 10.40  | module works and plates                                                                          | `Astro.*`        |
| 1.10 to 8.16   | base works and plates                                                                            | `Base.*`         |
| 0 to 1.05      | sky disc, counter disc, seconds, month and reserve rings                                         | `Exterior.Back`  |
| -0.65 to -0.05 | chronograph hands, star figures, star triangle                                                   | `Exterior.Back`  |
| -1.29 to -0.69 | back crystal, 0.6 thick (reported)                                                               | `Exterior.Case`  |

The movement's works stay within radius 18. The case middle is bored to 18.1 between z 0 and 10.9, with the recesses
that the gongs (radius 18.2 to 19.6, z 4 to 6.5) and the outer rings need.

## Base works

Measured arbors come from `measurements/movement.json`, the trains from `measurements/architecture.py` (inferred). In z:

| z            | Holds                                                                                      |
| ------------ | ------------------------------------------------------------------------------------------ |
| 1.10 to 1.75 | back bridges and cocks (`Base.Plates`)                                                     |
| 1.80 to 3.15 | chronograph, winding wheels, back pair of hammers                                          |
| 3.20 to 3.75 | train bridge (`Base.Plates`)                                                               |
| 3.80 to 4.95 | going train, sidereal train, stem (axis y 0, z 4.20)                                       |
| 5.00 to 5.70 | main plate (`Base.Plates`), open at the barrels and the tourbillon                         |
| 5.75 to 7.50 | barrels (from 5.05, through the plate), racks, snails, strike train, front pair of hammers |
| 7.55 to 8.13 | front bridges (`Base.Plates`)                                                              |

In plan (front view), what each module may use, besides its own arbors passing through a plate:

| Module            | Region                                                                                                                                                                                                                                                                                                                                                       |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `Base.Tourbillon` | radius 5.3 round (0, -12.35), z 1.3 to 6.9                                                                                                                                                                                                                                                                                                                   |
| `Base.Going`      | going barrel, radius 6.3 round (11.3, 0), z 5.05 to 7.50; the train at z 3.80 to 4.95; winding and setting work x over 3.5, y -4.5 to 4.5, z 1.80 to 4.95 outside what the train takes                                                                                                                                                                       |
| `Base.Stars`      | sidereal train and power reserve: x over 3, y over 4.7, z 1.80 to 4.95, and at z 0.70 to 1.03 the sky wheel on the centre (radius under 2.5, hidden by the star figures; its pipe, radius 0.62 to 0.85, carries the sky chart), its intermediate wheels in the same quarter, and a toothed ring (radius 15.3 to 17) that turns the reserve disc by its skirt |
| `Base.Chrono`     | z 1.80 to 3.15: radius 4.6 round the centre; the strip to the tourbillon; x under 3 and y over 4 as far as the minute counter; the strip y 0 to 4, x under -4.6; the left lower quarter with the column wheel at (-10.4, -7.7)                                                                                                                               |
| `Base.Strike`     | z 5.75 to 7.50 everywhere except the going barrel, the tourbillon and radius 2 round the centre below z 6; strike barrel at (-11.84, 0), z 3.20 to 7.50; back hammers near (-12.4, 9.2) and (-14, -6) in the chronograph band outside radius 12; gongs in the case recess                                                                                    |

The centre arbor of the going train turns once an hour and ends in a coupling at z 8.10 to 8.16. Strike snails are driven
from it (quarter and minute snails on it, hour star stepped by it).

Taken outside these regions, by agreement: the sidereal train starts on Going's `setting_wheel_2`, which turns with the
centre arbor, because no height is free on the arbor itself; the reserve output wheel (radius 3.55 at (10.7, 5.4),
z 0.73 to 1.00) lies under the back bridge; reserve wheels stand on the barrel axis at z 2.52 to 2.72 and 4.42 to 4.68.
The idler of the calendar's 24-hour train reaches to 2.9 from the centre.

On the centre, from the inside: chronograph arbor (radius 0.30), split tube (0.38 to 0.55), pipe of the sky chart (0.62 to 0.85).

## Module works

The module carries its own motion work, as the maker lists a "civil time display module coupled to the base". Its plate
is z 8.16 to 8.60, its works 8.63 to 9.95, its bridges 9.98 to 10.36, its discs 10.40 to 10.93.

| Module           | Region                                                                                                                                               |
| ---------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Astro.Civil`    | centre (radius 3.4) with cannon, minute wheel and hour wheel; right side x over 3.4: second zone and city disc                                       |
| `Astro.Calendar` | y over 3.2 and left side: calendar at 12, day, month, year, weekday number, leap year, week, moon and tide at 9                                      |
| `Astro.Sun`      | y under -3.2: year wheel with cams, equation, culmination, height, declination, zodiac; rings outside radius 16.9 (sun, day length, sunrise, sunset) |

The hour wheel carries `Layout.hourDrive` (60 teeth, module 0.10, two turns a day): the 24-hour wheels of the calendar
and the sun works mesh with it. No module uses another's arbor otherwise.

## Displays

`Show.elm` supplies reference readings. The date and week hands follow their arbors through the last minute of
the day, including the extra steps at short month ends. Compare their settled readings with `Show`, not a
part-way change with the integer date.

## Contract

This is the target division of work. `Base.Strike`, `Astro.Sun`, `Base.Plates` and `Astro.Plates` are placeholders
in the first model. See the [current scope](../README.md#scope-of-the-first-model).

`Model.elm` holds the types and `Layout.elm` every number used by more than one module: axes, z bands, regions, rates.
Only the integrating branch edits these two, `Assembly.elm` and this file. A module that needs a change asks for it in
its report and works around it until then.

| Module                        | Holds                                                                                           |
| ----------------------------- | ----------------------------------------------------------------------------------------------- |
| `Base.Going`                  | barrel, train to the cage, winding and setting work                                             |
| `Base.Tourbillon`             | cage, balance, spring, lever, escape wheel, fixed wheel                                         |
| `Base.Stars`                  | sidereal train to the sky disc, power-reserve differential                                      |
| `Base.Chrono`                 | chronograph, split seconds, two column wheels, isolator, drive of the minute counter            |
| `Base.Strike`                 | repeater slide, strike barrel, racks, snails, four hammers, gongs, governor, hour-only selector |
| `Astro.Civil`                 | motion work, second zone, world time                                                            |
| `Astro.Calendar`              | perpetual calendar, four-digit year, week, moon, tide                                           |
| `Astro.Sun`                   | sun-time train, equation, culmination, height, declination, zodiac, sunrise, sunset, day length |
| `Sky`                         | the arithmetic of sun, moon, sidereal time and calendar; no geometry                            |
| `Exterior.Case`               | case, lugs, crown, pushers, slide, correctors, crystals                                         |
| `Exterior.Front`              | dial, applied markers, apertures, hands, printed rings of the civil face                        |
| `Exterior.Back`               | sky disc, month, seconds and reserve rings, counter disc, chronograph hands                     |
| `Base.Plates`, `Astro.Plates` | plates, bridges, cocks, screws and jewels for the pivots the other modules declare              |

A module exposes `parts : List Part`, `pose : State -> List ( String, Pose )`, `pivots : List Pivot`,
`wheels : List Wheel` and `meshes : List Mesh`. `Assembly` joins them. Parts are at their `State` = `Model.rest` pose.

## Motion

Every pose is a pure function of `State`. The cage, going train and first coupling share the escapement release
angle, including recoil. Only the balance clock and the remaining run time advance uniformly. The civil reading
and engaged chronograph accumulate the change in cage angle at six degrees per indicated second.
`Drive.blows` computes a list of blows from the time at activation, not from physical racks or snails.
A `Pose` is a planar rigid motion with a lift, so poses compose (the escape wheel rides the tourbillon cage).

## Print

Lettering and scales are not solids. `src/prints/*.js` draw them in millimetres on a canvas that the renderer lays on
the face of a named part, and they move with that part. Positions come from the layout in the baked metadata.

## Verification targets

These are design goals, not a record of completed checks. For example, there is no internal strike motion to test yet.

1. Arithmetic: whole teeth, one module per mesh, centre distances, rates, reserve.
2. Solids: every part valid and single; no two parts share volume at rest beyond declared fits, each with a reason.
3. Motion: moving neighbours tested over their travel, including the strike, the midnight jump and the year change.
4. Function: hands and blows against plain arithmetic for every minute of twelve hours, a 400-year calendar, and the sun
   against published ephemeris values for Geneva.
5. Exterior: dial features against `measurements/exterior.json` in units of their error.

Use planted faults to check that a test can fail. The CAD manifest records each part's evidence and source.
Evidence classes: **official** (the maker states it), **photo** (seen or measured in a picture), **patent**, **inferred**.
