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
