# Grandmaster Chime, ref. 6300: the outside

Case, controls, both dials and hands. Numbers are in `../measurements/exterior.json`
(method in `../measurements/README.md`), sources in `../CREDITS.md`. Coordinates:
x to the right seen from that face, y up, origin the dial centre, mm.

Classes: **official** (Patek states it), **photo** (read or measured from a
picture), **inferred** (our reading or design).

## Target version

**6300G-010**: white gold, Clous de Paris case, blue opaline dials on both faces
(2019). Reasons: it is the white gold version with current press pictures (both
faces straight on, side elevations, macros); the straight-on renders are about
1280 to 2100 px wide, enough for colour and print.

The **geometry** is measured on Patek's own 1920 x 2691 straight-on renders of
the **6300GR-001** (white and rose gold, brown dials): they are about three times
finer than any 6300G picture, and the official figures (47.7 x 16.07 mm,
calibre 300) and the dial layout are the same. Renders of the 6300G-010 and
6300G-001 and photographs of the steel 6300A-010, registered on the print,
agree with it (see the overlays and `outliers` in exterior.json).

| Version                                | Differences that matter                                                                                                                                                         |
| -------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 6300G-001 (2016)                       | ebony black time dial, silvery white calendar dial; black leather strap                                                                                                         |
| 6300G-010 (2019, target)               | blue dials; silvered time-side subdial rings (24-hour, date) with dark figures; calendar subdials are blue with white print and a thin white ring; white gold hands; blue strap |
| 6300GR-001                             | brown dials, rose gold bezels and parts of the case, rose gold hands except the white lacquered skeleton hand                                                                   |
| 6300A-010 (Only Watch 2019, one piece) | steel; salmon time dial with dark hands and figures, black calendar dial with rose gold hands; "THE ONLY ONE" printed in the alarm dial                                         |
| 6300/400G, /403G                       | gem set, 49.4 x 16.32 mm: not used for geometry                                                                                                                                 |

## Sizes

|                                                   | mm                                        | Class                                                                                                       |
| ------------------------------------------------- | ----------------------------------------- | ----------------------------------------------------------------------------------------------------------- |
| Case diameter                                     | 47.7                                      | official (patek.com, 6300GR-001 page)                                                                       |
| Case thickness                                    | 16.07                                     | official; the side renders give 16.0 without the domed calendar-side crystal and 16.75 with it (sigma 0.25) |
| Movement diameter x height                        | 37 x 10.7                                 | official (instructions, patek.com)                                                                          |
| Water resistance                                  | none: "humidity- and dust-protected only" | official (patek.com); the instructions warn about the pushers and the slide                                 |
| Lug width (strap)                                 | 23.0 +- 0.4                               | photo; not published                                                                                        |
| Outer width over the lugs                         | 29.6 +- 0.3                               | photo                                                                                                       |
| Lug tip to lug tip                                | about 63 +- 2                             | photo; strap hides the tips in part                                                                         |
| Crown diameter                                    | 8.3 +- 0.2                                | photo                                                                                                       |
| Parts: movement 1,366; case 214, each lug over 30 |                                           | official (instructions, press booklet)                                                                      |

## Time side (hours, strikes)

Numbers in brackets are the display numbers of the instructions, p. 10.

| Feature                   | Where                                          | Shows                                               | Scale, print, orientation                                                                                                                                                                                               | In the GR render                        |
| ------------------------- | ---------------------------------------------- | --------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------- |
| Hour hand (1)             | centre                                         | time set by the crown                               | pear with pointed nose, solid                                                                                                                                                                                           | 10:08                                   |
| Minute hand (2)           | centre                                         |                                                     | leaf; minute track of 60 white blocks at r 17.7 to 19.0, longer gap marks every 5                                                                                                                                       |                                         |
| Second time zone hand (4) | centre, under the hour hand                    | hours of the other zone, stepped by the +/- pushers | skeleton pear with a ring, white                                                                                                                                                                                        | 8 h                                     |
| Hour numerals             | r 15.8                                         |                                                     | applied Breguet figures 1 to 12, all upright-readable ("12" and neighbours partly covered by the top subdial)                                                                                                           |                                         |
| 24-hour alarm dial (3, 5) | axis 0, +8.6; rim r 7.25                       | alarm time, set in position A                       | silvered ring: 24, 2, 4, ... 22 clockwise from the top, 24 at top; long strokes at the odd hours; 96 quarter-hour boxes between r 4.9 and 5.8. Figures radial, tops outward in the upper half, inward in the lower half | hand at 24                              |
| Alarm on/off (6)          | bell-shaped window in that dial, 3.6, 8.6      | white off, red armed                                | 2.0 mm                                                                                                                                                                                                                  | white                                   |
| Strikework isolator (7)   | tilted window, 9.8, 9.9                        | white: strikes enabled; red: barrel run down        | 1.6 x 0.9 mm, long side at 45 degrees                                                                                                                                                                                   | white (red in the 010 and 001 pictures) |
| Second zone day/night (8) | square window, 7.6, 2.6                        | white day, blue night                               | 1.25 mm opening                                                                                                                                                                                                         | white                                   |
| Movement reserve (9)      | pivot -13.8, 0                                 | retrograde-like sector, up = full                   | arc r 3.3 to 4.1, bearing 7.5 to 171.5 degrees clockwise from 12, 10 blocks, "MOUVEMENT" inside the arc reading upward                                                                                                  | hand low (empty end)                    |
| Strikework reserve (10)   | pivot 13.7, 0                                  | up = full (30 h in grande sonnerie)                 | mirror of the above, "SONNERIE"                                                                                                                                                                                         | hand near the top                       |
| Strike mode (11)          | pivot -6.1, -6.2 (under the date ring)         | S silence, G grande, P petite                       | letters S, G, P at bearings 244, 223, 205 degrees from the pivot, radius about 4                                                                                                                                        | G                                       |
| Crown position (12)       | pivot 6.1, -6.1                                | R winding, A alarm, H hands                         | letters R, A, H at bearings 157, 136, 117 degrees                                                                                                                                                                       | R                                       |
| Moon phase (13)           | aperture in the upper half of the date subdial | age of the moon                                     | disc r 4.26 under a two-hump aperture, two moons and stars                                                                                                                                                              |                                         |
| Date (14)                 | axis 0, -8.6; rim r 7.0                        | date                                                | silvered ring: 31, 1, 3, ... 29 with a dot for each even day, 31 equal places, "31" and "1" either side of the top; figures tops outward above, inward below; one leaf hand                                             | 18                                      |
| Print                     |                                                |                                                     | "PATEK" x -5.3 and "PHILIPPE" x 5.2 on a raised bar at y 0; "GENEVE" (with grave accent) under the date axis, y -10.4; "SWISS", a small applied curve, "MADE" at y -16.2                                                |                                         |
| Dial relief               |                                                |                                                     | hand-guilloched hobnail in the four fields between subdials, bar and reserve sectors                                                                                                                                    |                                         |

## Calendar side

| Feature                        | Where                                                        | Shows                          | Scale, print, orientation                                                                                                                                                                                                | In the GR render |
| ------------------------------ | ------------------------------------------------------------ | ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ---------------- |
| 24-hour and minute subdial (3) | axis 0, +10.65; rim r 7.4                                    | local time (follows the crown) | hour ring: 24 at the **bottom**, 2, 4, ... 22 clockwise, dots between; minute ring of 60 strokes, long every 5, from r 6.0 out; "PATEK PHILIPPE GENEVE" in an arc in the lower half; pear hour hand and leaf minute hand | 10:08            |
| Day (16)                       | axis -10.6, +0.1; ring r 4.1 to 6.15                         | weekday, instantaneous         | LUN at top, MAR, MER, JEU, VEN, SAM, DIM clockwise at 360/7, dots between                                                                                                                                                | SAM              |
| Month (17)                     | axis +10.5, 0; same ring                                     | month                          | 12 places: JAN at top, dot, MAR, dot, MAI, dot, JUI (July), dot, SEP, dot, NOV, dot                                                                                                                                      | MAR              |
| Date (15)                      | axis 0, -9.5; ring r 4.7 to 6.9                              | date, also on the time side    | as the time-side date ring                                                                                                                                                                                               | 18               |
| Leap year (19)                 | same axis                                                    | cycle 1 to 4, 4 = leap         | cross of two lines (half length 3.7); 1 upper right, 2 lower right, 3 lower left, 4 upper left; short stick hand, moves gradually                                                                                        | 3 (year 2023)    |
| Year (18)                      | window at the centre, 5.8 x 2.6 mm frame, digits 5.05 x 1.74 | four digits                    | arbors at x -4.6 and +4.6 in the movement render, taken to carry the figure discs (inferred)                                                                                                                             | 2023             |
| Print                          |                                                              |                                | "SWISS MADE" at the bottom                                                                                                                                                                                               |                  |

Word orientation on the round scales: readable, tops outward in the upper half,
tops toward the centre in the lower half.

The two date hands are on **different axes** (time side 8.6 mm below centre,
calendar side 9.5 mm): both agree with the arbors in Patek's movement renders.

## Controls

Manual numbers are those of the side drawings, instructions p. 6. "Where" is
y along the flank from the case axis and z from the mid-plane (+ toward the time
dial); sigma about 0.4 mm. Flank names are as seen with the time dial up.

| Control                          | Manual  | Where                                                                      | Action                                                                                                                                                                                                                                                    |
| -------------------------------- | ------- | -------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Crown                            | R, A, H | 3 o'clock, y -0.65, z -0.5; d 8.3, knurled part r 23.7 to 26.7, end r 29.1 | pushed home (R): clockwise winds the going barrels, counterclockwise the strikework barrels; out one step (A): sets the alarm hand, ends a ringing alarm after about 5 s; out two (H): sets the time, both directions, date follows forward past midnight |
| Pusher in the crown              | RM      | on the crown axis                                                          | minute repeater: press fully and release                                                                                                                                                                                                                  |
| Pusher with bell                 | 7       | about 2 o'clock, y +11.7, z 0, 4.3 x 6.3                                   | arms the alarm                                                                                                                                                                                                                                            |
| Pusher "Date"                    | 9       | about 4 o'clock, y -12.7, z 0                                              | date repeater                                                                                                                                                                                                                                             |
| Pusher "+"                       | 1       | about 10 o'clock, y +15, z +1.0, 4.8 x 7.5                                 | second zone +1 h                                                                                                                                                                                                                                          |
| Pusher "-"                       | 6       | about 8 o'clock, y -15, z +1.0                                             | second zone -1 h                                                                                                                                                                                                                                          |
| Slide                            | 2, S    | 9 o'clock, slot 18 mm, knob 13.4 mm, z -0.3                                | middle: grande sonnerie; toward 12: petite sonnerie; toward 6: silence (travel about 2.3 each way)                                                                                                                                                        |
| Corrector "JOURS"                | 8       | 3 o'clock flank, y +6.7, z -4.3 (calendar side)                            | day +1                                                                                                                                                                                                                                                    |
| Corrector "QUANTIEME"            | 10      | y -17.1, z -4.1                                                            | date +1                                                                                                                                                                                                                                                   |
| Corrector "LUNE"                 | 11      | y -18.3, z +2.3                                                            | moon +1 day                                                                                                                                                                                                                                               |
| Corrector "MOIS"                 | 3       | 9 o'clock flank, y -2, z -4.2                                              | month +1                                                                                                                                                                                                                                                  |
| Correctors "MILLESIME +" and "-" | 4, 5    | y -11.2 and -13.9, z -4.2                                                  | year and leap cycle +1 / -1                                                                                                                                                                                                                               |

Correctors are pressed with a stylus. No correction of the time while the alarm
window is red; no hand setting while a repeater strikes or for 5 s after.

## Case

Seen from the side (profile of revolution in exterior.json, `case.profile_z_radius`):

- mid-case with hand-guilloched hobnail flank, radius 23.85, carrying pushers,
  crown, slide and correctors;
- one polished band and one knurled (fluted) ring at each side, knurls at
  |z| 5.4 to 6.35, radius about 22;
- a stepped polished bezel on each face (radius 22.45, then 20.2 at the crystal
  opening on the time side);
- sapphire crystal on both faces; flat on the time side, domed about 0.75 mm on
  the calendar side. Calendar dial opening radius 19.3.
- inside the time-side crystal: minute track r 17.7 to 19.0.

## Lugs and reversing mechanism

From the press booklet (pp. 58 to 65) and the instructions:

- The case turns about the 12-6 axis on a swivel hinge in each lug pair.
- Pull the two strap halves gently away from the case (the fold-over clasp keeps
  the strap a closed ring): a spreader in each lug draws back **two pins per
  side** (four in all) that latch the case to the lug pods. The case then hangs
  on the two rotary shafts only; turn it 180 degrees by a finger; release, the
  springs push the pins back and they drop into their bores when the case is
  level. No tool, no need to remove the strap.
- Each lug is more than 30 parts; the whole case 214.
- Seen from outside: each lug pair is two curved white gold pods (about 3.2 mm
  wide, outer edges 29.6 apart) bridged by a stepped yoke, curving toward the
  wrist (outline: `case.lug_outline_3h_z_y` in exterior.json, sigma 0.5).
- Patent numbers and internal drawings of the latch were not read here.

## Open points

1. Which of the two hour hands is "local": the instructions call the skeleton
   hand the second time zone; patek.com calls the solid hand "home" and the
   skeleton "local". Mechanically the same: the pushers step the skeleton hand.
2. The instructions call the isolator window "small square" at 1:30 in one
   sentence and "round" in the next; its two colour states are read from them.
3. Hand widths and outlines come from one render (sigma 0.15); thickness and
   height above the dial of hands, dials and rings are **not measured**.
4. Depth of the dial below the crystals, recess of the subdials: not measured.
5. Side elevations: taken to be at the same scale as the face renders (lug and
   pusher spans agree to 0.5 %, the crown to 1.7 %); the official thickness
   matches them only without the dome.
6. The 6300G-010 bezel and flank are assumed identical to the GR's; only its
   colours differ in the pictures.
7. Lug depth (z) and the swivel axis position are not measured.
