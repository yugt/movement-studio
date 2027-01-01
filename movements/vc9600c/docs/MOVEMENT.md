# The movement, calibre 3655

What the pictures show, and a proposed way to make it work. Positions are in the `DESIGN.md` frame: millimetres,
x right and y up seen from the **front dial**, z 0 at the back face of the movement. "Left" and "right" in base part
names (`bridge_upper_left`) are as seen from the back, where the crown is at left. Every item with outline, radius,
uncertainty and confidence is in `measurements/movement.json`.

## Published facts

The maker's site refuses automated access, so these are the maker's figures as the press reports them.
SJX [1], SJX interview [2], Monochrome [3], aBlogtoWatch [4], Swisswatches [5]; addresses in `CREDITS.md`.

| Fact | Value | Source |
|---|---|---|
| Movement | 36 x 10.96 mm, manual winding | 3 |
| Astronomical module | 2.8 mm, a single unit with an indexing system, fitted onto the base | 1, 3 |
| Parts, jewels | 1521, 204 | 3 (1521 also 1, 4, 5) |
| Beat, reserve | 21,600 an hour, 72 h | 3, 4 |
| Regulator | tourbillon, silicon balance | 1, 3 |
| Chronograph | split seconds, two column wheels, isolator, 60-minute counter disc at 12 on the back | 1, 3 |
| Repeater | Westminster, four hammers (steel with gold), four rectangular gongs fixed to the case middle; hours only or full strike; double-stop hammers | 1, 3, 4, 5 |
| Hammer placement | "in pairs on either side of the base plate" | 3 |
| Gear trains | separate civil, solar and sidereal trains | 3, 5 |
| Module coupling | "two sapphire components" pass the drive | 3 |
| Sun functions | one multi-cam wheel | 3 |

## How it was measured

- Base: `ablo_WW25-14` and `ablo_WW25-11` (two camera angles) and the straight-on back view through the sky disc
  (26.2 px/mm, taking the outer rim in that view as the 45 mm case). 36 jewels and screws seen in two or three of them fix both cameras and the height
  of each point: reprojection rms 0.7 px (about 0.03 mm). Scale is good to about 2 %.
- The chronograph arbor comes out at (0.0, -0.1) without being told, the two centre wheels agree with it in x within
  0.05 mm (their heights were chosen to make y agree too), and the bridges end at a radius of about 18 mm. These are
  the checks on the solution.
- Module: one picture. The pose comes from the plate edge, **taken as 36 mm**, and the 12, 3 and 9 o'clock arbors.
  Edge rms 0.27 mm; positions are good to about 0.5 to 1 mm. The equation-of-time engraving fixes 6 o'clock.
- Teeth were counted on rims unwrapped along the fitted circle. Only part of most rims shows.
- The back view through the sky disc looks like a maker's rendering; it agrees with the photographs.
- `measurements/movement_reduce.py` rebuilds the JSON from `movement_picks.json`; `--overlay` draws the result on the
  pictures. Heights of single-view items are assumed, and `u` in the JSON includes that.

## What is there

### Base movement (photo)

| Item | x, y | Size | Teeth | Reading | Confidence |
|---|---|---|---|---|---|
| Chronograph arbor, tri-arm cock | 0.0, 0.0 | | | centre | 0.9 |
| `wheel_centre_top`, 5 spokes | 0.0, 0.0 | r 3.8 | too fine to count | split-seconds wheel | 0.6 |
| `wheel_c`, deeper | 0.0, -0.2 | r 4.3 | 88 ± 3 | centre wheel | 0.4 |
| Tourbillon axis (fixed wheel) | -0.25, -12.35 | | | 6 o'clock | 0.9 |
| `fixed_fourth`, three screws | -0.25, -12.35 | r 2.9 | 72 ± 3 | fixed wheel of the tourbillon | 0.85 |
| `wheel_vc`, gold, 5 spokes | 11.3, 0.1 | r 3.5 | 84 ± 2 | barrel ratchet, on the stem line | 0.5 |
| `pinion_vc` | 7.1, -0.8 | r 0.9 | about 22 | meshes `wheel_vc` | 0.6 |
| Jewel of the 204 bridge | -11.8, 0.0 | | | second barrel, probably the strike's | 0.4 |
| `wheel_a` | 3.5, -5.0 | r 4.1 | 86 ± 2 | train wheel | 0.4 |
| `wheel_b` | 5.8, -8.8 | r 3.1 | 61 ± 2 | train wheel | 0.35 |
| `wheel_upper` | 4.1, 9.5 | r 3.3 | 53 ± 2 | unknown | |
| `wheel_right` | -7.6, -5.6 | r 3.1 | 70 ± 4 | unknown | |
| `rack_teeth_top`, under the top edge | 0.2, 11.7 | r 6.0 | very fine | minute-counter wheel | 0.4 |
| Minute counter disc | 0.0, 12.1 | numeral ring r 3.5 | | official function | 0.95 |
| `column_wheel`, Maltese-cross cap | -10.4, -7.7 | r 2.2 | | chronograph column wheel | 0.9 |
| `hammer_head`, gold on steel | -12.4, 9.2 | 4 mm long | | a repeater hammer of the back pair | 0.8 |
| Four jewels 6.1 mm from the 204 jewel | -9.6 to -14.8, about 6 | | | maybe the four hammer or rack levers | 0.25 |
| Stem | y = 0.0, about 4 mm below the back face | | | crown at 3 o'clock | 0.95 |

Also in the JSON: 27 jewels, 29 screws, 9 bridges and cocks (10 to 25 point outlines), levers, springs, case posts.

The bridges: the crescent engraved 3655 carries `wheel_vc`; the long S-shaped cock with two large jewels runs from
the centre towards 6; the large plate engraved 204 JEWELS carries the second barrel and a row of four jewels; the
tri-arm cock holds the centre arbor.

Heights are measured only for jewels and screws: the bridge faces are level within 0.5 mm, the jewel below the
minute counter lies about 2 mm lower and the two at lower right about 1 mm lower. Wheel, lever, spring and hammer
heights are assumptions, and a wrong one shifts that item by 0.7 mm in y for each mm.

### Tourbillon (photo of the removed parts)

Maltese-cross cage with four arms, each ending in two points, about 10 ± 1 mm across. On it a gold wheel of 100 ± 2
teeth with screwed hub and six or seven openings. Balance with gold rim, dark parts (taken to be the silicon) and four gold weights,
about 7 ± 1 mm; hairspring; a steel escape wheel with hooked teeth (not countable); a coarser toothed ring at the
bottom. The bridge lying beside the movement is a black skeleton arm with a wheel of 96 ± 2 teeth. The two diameters
are estimates: the parts are held or lie at another distance from the camera.

### Module, front face (photo, scale assumed)

| Item | x, y | Size | Teeth (rough) | Reading | Confidence |
|---|---|---|---|---|---|
| Arbor at 12 | 0.0, 9.8 | | | perpetual calendar | 0.8 |
| Arbor at 3, on a screwed disc | 8.8, 0.0 | disc r 2.0 | | second zone | 0.75 |
| Arbor at 9 | -8.0, 0.1 | | | moon | 0.75 |
| Arbor with feeler | 0.5, -8.9 | | | equation of time | 0.6 |
| Central tall arbor | 0.8, 0.3 | | | hands | 0.6 |
| `m_wheel_moon` | -8.1, -0.3 | r 5.2 | 135 | moon train | 0.5 |
| `m_wheel_equation`, engraved | 1.0, -9.5 | r 5.4 | 128 | yearly cam wheel | 0.85 |
| `m_wheel_small`, gold | 13.1, 0.9 | r 1.4 | 26 | unknown | |
| `m_wheel_lower` | -4.4, -8.3 | r 2.2 | 54 | unknown | |

Three long wavy bridges cross the upper half (calendar), a branching bridge sits over the large wheel at 9, a curved
cock over the cam at 6, and index posts stand around the edge. The gold disc in the tweezers is not mounted.
The arbor radii (9.8, 8.8, 8.0, 8.9 mm) depend on the assumed plate size; the dial measurements in `EXTERIOR.md`
should decide the model's axes.

### Not seen

Gongs, governor, racks and snails, strike train, three of the four hammers, the second column wheel, the isolator,
both barrels, the escapement in place, the star tracker, power-reserve gearing, the back face of the module.

## Proposed architecture (inferred)

Nothing in this section is observed unless it says so. It is one consistent way to meet the facts, using measured
arbors where there are any. `measurements/architecture.py` places the arbors and checks centre distances
(module x (z1 + z2) / 2), rates, reserve and reach.

### Heights

| z (mm) | Base |
|---|---|
| 0.2 to 1.2 | back bridges and cocks, minute counter |
| 1.0 to 2.6 | chronograph wheels, column wheels, levers, back pair of hammers |
| 2.4 to 4.0 | going train |
| 4.0 to 5.0 | base plate; stem axis at about 4 |
| 5.0 to 7.0 | barrels, motion work, strike train, racks, snails, front pair of hammers |
| 7.0 to 8.16 | front cocks, module coupling |
| 0.3 to 6.0 | tourbillon, through an opening in the plate |

| z (mm) | Module |
|---|---|
| 8.16 to 8.8 | module plate |
| 8.8 to 10.2 | wheels, cams, feelers |
| 10.2 to 10.96 | bridges |

### Arbors and trains

| Arbor | x, y | Basis |
|---|---|---|
| centre | 0, 0 | photo |
| barrel | 11.3, 0 | photo (`wheel_vc`) |
| intermediate | 5.06, -3.22 | inferred |
| third | 1.31, -5.45 | inferred |
| tourbillon | 0, -12.35 | photo, x set to 0 |
| chronograph couplings | (1.16, -7.09), (-1.16, -5.26) | inferred |
| minute counter | 0, 12.1 | photo |
| strike barrel | -11.84, 0 | photo |
| strike 1, strike 2, governor | (-7.5, -3.4), (-7.2, -6.6), (-8.2, -9.5) | jewels seen there; the use is a guess |

- **Going.** Barrel 96 to pinion 12, wheel 48 to centre pinion 32, centre wheel 90 to third pinion 12, third wheel 96
  to cage pinion 12. The barrel turns once in 12 h, so six turns give 72 h; the cage turns once a minute, clockwise
  seen from the front. An intermediate arbor is needed because a barrel that fits cannot reach the centre.
- **Escapement.** Escape pinion 6 rolls on the fixed 72-tooth wheel: 12 turns a minute relative to the cage, and with
  a 15-tooth wheel 21,600 beats an hour. The escape axis is 3.1 mm from the cage axis.
- **Chronograph.** The 100-tooth gold wheel on the cage drives a 100-tooth centre wheel through two coupling wheels
  of 38: one turn a minute, clockwise on the back. The function of that cage wheel is a guess. Two column wheels
  (one seen) work the clutch, reset and the split isolator; the split wheel is coaxial. A finger on the chronograph
  arbor steps the minute counter once a minute.
- **Motion work.** Cannon pinion 12, minute wheel 36 and pinion 10, hour wheel 40.
- **Winding.** Crown wheel and pinions on the stem line drive the barrel through the 22-tooth pinion and `wheel_vc`.
- **Strike.** The slide winds the strike barrel; barrel 84 to 8, 48 to 7, 42 to 6 at the governor (504 turns per barrel
  turn). Hour and quarter snails turn with the motion work on the front side of the plate.
- **Hammers.** Back pair: the seen one at (-12.4, 9.2) and one towards (-14, -6), by the long springs. Front pair:
  on the other face of the plate, position free. Gongs run round the case middle.

### Where the pictures and this proposal disagree

`wheel_a` and `wheel_b` mesh well with each other, but their centres and sizes do not give a going train to the
tourbillon, so `third` is placed elsewhere. The 96-tooth wheel on the removed bridge matches the proposed third
wheel in teeth only; its position in the watch is not known.
