# How the model is built

A working study of the Grandmaster Chime on the collection's own stack: geometry, kinematics and page in Elm, solids
through `shared/cad`, drawing through `shared/renderer`. What is known is in `MOVEMENT.md`, `PATENTS.md` and
`EXTERIOR.md`; this file says how the model uses it.

## Frame

Millimetres. x right, y up as seen from the **time** dial, origin at the arbor of the central hands. z points to the
viewer of the time dial: 0 at the calendar-side face of the movement, 10.7 at its time-side face. The studies measure
depth from the time face, so `z = 10.7 - depth`. Angles are counter-clockwise from +x in code, clockwise from 12 in text
about hands. The calendar face is the same model seen from -z: a point reads at (-x, y) there, and its dial is laid out
by one function that mirrors, never by hand.

## One table, many modules

`Layout` holds every shared number: axes, layers, arbors, wheels (teeth, module, height, arbor), meshes, rates, and the
evidence class of each. Modules read it and never restate a shared number. `Layout` changes only through the
orchestrating branch.

| Module | Holds |
|---|---|
| `Exterior.Case` | reversing case, lugs, crown, slide, pushers, crystals |
| `Exterior.TimeDial`, `Exterior.CalendarDial` | dials, print, windows, hands |
| `Going` | barrels, train, escapement, balance, motion work, second zone, day/night, moon |
| `Keyless` | crown positions R, A, H, winding of both barrel pairs, setting |
| `Strike` | strike barrels, train, governor, snails, racks, hammers, gongs, mode slide, isolation |
| `Alarm` | 24-hour setting train, trigger, release |
| `DateRepeater` | snails on the date star, its pieces and release |
| `Calendar` | 24-hour wheel, grand lever, day, date, month, leap year |
| `Year` | four-digit year train and its correctors |
| `Frame` | main plate, bridges, cocks, screws, jewels |

A module exposes `parts : List Part`, `pose : State -> List ( String, Pose )`, `fits` and `studies`. A `Part` has an id,
a name, a group, a solid, where it rests, a finish, an evidence class with a source key, the arbor or pivot it belongs
to, and any print. `Kit` holds the shapes modules share; `Modules` joins the lists, and every module is already in it.

## Who holds which space

z in millimetres from the calendar face. A module may pass a shaft through another's space only where this table says
so; two modules that must meet do so at a part named here.

| Space | Holder |
|---|---|
| z 9.4-10.7, within 7 mm of the centre and the right half to x 9 | `Going`: motion work, second zone, day/night |
| z 9.4-10.7, within 4.6 mm of (0, -8.6) | `Calendar`: moon disc and its corrector, date hand shaft |
| z 9.4-10.7, y above 5 outside the centre circle | `Alarm` |
| z 9.4-9.5, within 3.9 mm of the centre between bearings 180 and 230 degrees, and button 86's circle of 2.5 mm | `Strike`: button 86 on the quarter nut and ramp 87 of the hour stop, below `Going`'s cannon pinion |
| z 10.3-10.45, from (9.3, 9.4) to (12, 8.2); the lever's shaft below it at (11.5, 8.7), within 0.25 mm | `Strike`: isolator lever and flag of the window at (9.8, 9.9), an exception to `Alarm`'s space above |
| z 9.4-10.7, sectors at x beyond 9 mm either side and the two small hands at (-6.1, -6.15), (6.1, -6.15) | `Keyless`: reserves, crown position; `Strike`: mode hand |
| z 8.1-9.4 (snails and racks) | `Strike`, except: y above 9.5 and x below 3 for `Alarm`; within 2 mm of (0, -8.6) for the date shaft; x beyond 9.5 and y within 4.5 for `Keyless` |
| z 7.3-8.1 | `Frame`: main plate. Each module gives its openings in the plate as a list of solids, `seats`, which `Frame` cuts |
| z 4.1-7.3, trains and barrels | `Going` and `Strike` at the arbors in `Layout`; gongs beyond radius 16.95; stem along +x at z 4.9, y -0.3, from x 9 outward: `Keyless` |
| z 3.2-4.1 | bridges (`Frame`), governor drum and hammers (`Strike`) |
| z 0-3.2 | `Calendar`; its two lowest tenths-of-a-millimetre layers, z 0.3-0.9 within the year discs, and z 0.9-1.6 above y 0 near them: `Year`; y below -2 and x between 4 and 12 at z 1.6-3.2: `DateRepeater` |

Meeting points:

- **Centre arbor** (`Going`): turns with the hands, reaches z 2.9; the centre wheel and pinion drive it through a friction
  fit, so that setting the hands moves the arbor and everything driven from it while the train stands. `Calendar` drives
  the 24-hour subdial from its lower end.
- **Date shaft** at (0, -8.6), radius 0.2, z 0.9 to 11 (`Calendar`): passes between the going barrel and the balance and
  carries the time-side date hand.
- **Strike release**: the quarter nut and the quarter, minute and hour snails belong to `Strike` and sit on the centre
  arbor's tube and on an hour star.
- **Racks and hammers**: `Alarm` and `DateRepeater` let fall and gather pieces of `Strike`, or their own pieces on the same
  strike arbor; the hammers are common.

## Support

Every part is held: by a screw, pin or seat from the main plate, or by a bearing declared in `Frame.Supports` where one
moving part carries another that moves otherwise. The dial feet, the calendar plate's pillars and the holder ring stand
at the places in `Frame.Places`. `verify:cad` lists what floats or hangs only on a mesh.

## Motion

`State` is plain data: running time in seconds, calendar date, second-zone offset, strike mode, isolation, alarm setting,
barrel reserves, crown position, case side, and the strike in progress (what it strikes, and its phase). Every pose is a
pure function of `State`. Wheels turn by the ratios in `Layout`; jumps, racks, hammers and levers are functions of their
cam or snail, so that what a hand shows always follows from the part that drives it. A strike is a list of blows
computed from the racks' fall on the snails, and the sound plays that list: picture, sound and mechanism cannot differ.

## Checks

1. Arithmetic: whole teeth, one module per mesh, exact centre distances, rates, reserves.
2. Solids: each part is valid and single; no two parts share volume at rest beyond the declared fits, each of which has
   a reason.
3. Motion: every moving pair near one another is tested over its travel, including the strike, the midnight jump and the
   year change.
4. Function: what the hands show and the gongs strike, for every minute of twelve hours and a 400-year calendar, against
   plain arithmetic.
5. Exterior: dial features against `measurements/exterior.json`, in units of their error.

Each check has a planted fault. Evidence per part is generated into `EVIDENCE.md` from the parts themselves. Checks 1
and 4 are `npm test -w pp6300`; 2 and 3 are `npm run verify:cad -w pp6300`; check 5 comes with the dials.
