# The outside of the watch

Measured from press pictures (see CREDITS.md). The numbers live in `measurements/exterior.json`; this file says what
they are and how far to trust them. Millimetres; x right, y up, origin the central axis of the face shown; angles
clockwise from 12. **Back** values are as seen from the back. Classes: **official** (maker's figure), **photo**
(measured here), **inferred**.

## Accuracy

- Both main pictures are the maker's renders, not photographs. Rings on each face are concentric within 0.1 mm, so the
  camera looks straight on.
- One scale per face, from the case outline as 45 mm: 29.0 px/mm front, 32.8 px/mm back. The outline is not at the
  depth of the dial, so allow 1.5 % on every length. Checks: the Earth dome comes out 4.92 mm (official 5), the crown
  6.72 mm on both faces.
- On top of that, fitted rings are good to about 0.05 mm, single picked points to 0.1 to 0.2 mm, hand widths and
  lettering positions to about 0.25 mm.

## Case (photo unless stated)

|                                     |                                                                                        |
| ----------------------------------- | -------------------------------------------------------------------------------------- |
| Diameter, height                    | 45, 14.99 (official)                                                                   |
| Polished bezel                      | radius 20.5 to 22.5                                                                    |
| Crystal edge (front), dial under it | about 19.7 (inferred from the step)                                                    |
| Circle on the back bezel            | radius 20.6; lettering stands on metal there, so the glass is smaller (modelled at 18.9) |
| Back screws                         | 8 on radius 21.47, every 45 degrees from 0, heads about 1.6 across                     |
| Lugs                                | 20.4 between (20.2 front, 20.7 back), 55.7 tip to tip, outline in `lugs`               |
| Crown                               | at 3, diameter 6.7, stands 3.1 beyond the case, fluted, Maltese cross on the end       |
| Pushers                             | at 300 and 255 degrees (10 and 8:30), diameter 3.5 and 3.4, stand 1.9 beyond the case  |
| Flank slide, marked H and M            | left flank at 228 degrees, 5.8 long: selects hours only or the full strike (inferred from the letters) |
| Two-lobed slide, marked L and O     | 204 degrees in front terms (on the back, lower right), 7.4 long: a selector (inferred) |
| Pointed lever                       | 139 degrees, 3.8 long: starts the repeater (inferred)                                   |
| Correctors                          | eight (official); positions not measured, see `notes`                                  |

Side heights, from one three-quarter view (`profile`, each +/- 0.8): front bezel side 1.5, case middle 6.7, step to the
back bezel edge 1.9; 10.1 together, leaving 4.9 of the 14.99 for the domed crystal and what stands proud at the back.

## Civil dial (photo)

Subdial axes: calendar (0.01, 10.37), second zone (8.78, 0.00), sun (0.00, -10.12), moon (-8.86, -0.01).

| Ring, radius from its own axis                         | mm                               |
| ------------------------------------------------------ | -------------------------------- |
| Flange minute track, 60 divisions (central)            | 18.88 to 19.34                   |
| Rotating sapphire ring, white                          | 17.26 to about 18.7              |
| Yellow sunrise and sunset arcs                         | 17.0                             |
| Calendar: edge, week ring, date ring                   | 6.95; 5.76 to 6.95; 4.33 to 5.76 |
| Zone: edge and minute track, 24-hour ring              | 5.67; 2.81 to 4.23               |
| Moon: edge, age track                                  | 5.74; 4.52                       |
| Sun: edge, height arc, equation ring, inner arc, Earth | 7.31; 6.00; 5.80; 3.94; 2.46     |

Scales (`scales`: angle of zero and degrees per unit):

- Date 31 to a turn with 31 at 12; week 52 to a turn with 52 at 12. Zone 24 hours (24 at 12) and 60 minutes.
- Moon age 0 at 9 o'clock to 29 1/2 at 3, over the top (6.1 degrees a day).
- Day length, sunrise and sunset share a 24-hour circle about the centre, 15 degrees an hour. Sunrise and sunset have
  noon at 12 (6 at 9 o'clock, 18 at 3). The day-length figures are turned differently: 9 h at 332 degrees,
  16 h at 77 degrees.
- Equation 6 degrees a minute, 0 at 324 degrees, plus clockwise, -15 to +15.
- Culmination 6 degrees a minute; 12:30 is at 180 degrees, shown 12:20 (120) to 12:50 (299).
- Height: the angle from 12 is the altitude itself, 20 to 68.
- Declination: the angle from 3 o'clock is the declination itself, -23.4 above, +23.4 below.

Applied markers (`markers`): long ones (2.6 to 3.4 by 0.65, outer end at radius 17.1) at 1, 2, 5, 7, 8, 11; short ones
at 3 and 9 (0.9) and at 4 and 10 (1.6), where scale figures stand. None at 6 and 12.

Windows (`polygons`): year 2.54 x 1.05 at (0.0, 13.7); day and month 2.65 x 1.4 at (-2.7, 10.3) and (2.7, 10.3); a
small one at (8.8, 10.3); tide and city apertures as polygons. A round window with the number of the weekday at
(-8.9, 10.3). Gold hemisphere for the Sun, fixed, at (5.74, -10.14), about 0.7 in radius; the Earth is a low silvered
dome of radius 2.46 with a red line for the equator. The moon disc shows a 1.74 radius moon behind two round covers.

Hands (`hands`): hour 11.0 long, 1.2 wide and minute 16.1 long, 1.0 wide, faceted swords in white gold; zone hands 4.7
and 3.5; week a needle with a green tip (6.3); date a serpentine with a red open ring (4.8 to the ring's middle); four
gold needles from under the Earth, 4.1 (equation, declination) and 6.1 (height, culmination).

## Back (photo, back view)

| Radius from the axis                                 | mm              |
| ---------------------------------------------------- | --------------- |
| Green circle, disc with the green triangle           | 1.45, 2.55      |
| Yellow circle (concentric)                           | 8.02            |
| Red ring, taken as the sky disc edge                 | 11.52           |
| White segmented ring                                 | to 12.06        |
| Sky hours, counter-clockwise, 0 (N) at 32 degrees    | figures at 12.8 |
| Seconds ring, 60 at 12                               | 13.59 to 15.09  |
| Month ring, January centred at 15 degrees, clockwise | 15.09 to 17.03  |
| Reserve channel, arc at 17.75                        | 17.03 to 18.77  |

- The grey curve on the sky disc is not a circle: an ellipse 8.26 x 7.81 centred (-0.24, 1.61) fits to 0.05. Which of
  the two curves is the ecliptic is not settled by the picture; the concentric yellow one looks like a celestial
  equator about the pole (inferred).
- 60-minute counter: disc of radius 4.54 centred (0, 12.09), under the seconds ring; 60 at 330 degrees on the disc,
  6 degrees a minute; read at the red triangle at 12.
- Green 24-hour disc: 15 degrees an hour counter-clockwise, 0 at 159 degrees.
- Cardinals N, E, S, W at 32, 302, 212, 122 degrees.
- Reserve: red arc from 265 to 215 degrees, green from there to 96 through the bottom; FULL at 9, EMPTY at 3.

## What the picture reads

The last column uses rough astronomical values from general knowledge, not computed here; the later checks against
`Sky` should replace them.

| Display                                      | Reads                                                   | Against 29 August 2025, Geneva                                                  |
| -------------------------------------------- | ------------------------------------------------------- | ------------------------------------------------------------------------------- |
| Hands, day, date, month, year, weekday, week | 10:09, FRI 29 AUG 2025, 5, week 35                      | agrees                                                                          |
| Zone                                         | 9:10, LOND                                              | one hour behind winter time in Geneva                                           |
| Moon                                         | about 4.6 days if the disc turns about the subdial axis | PyEphem gives 6.1: the render is behind, or the arbor is lower (inferred) |
| Equation                                     | +1.0 min                                                | about +0.8 as mean minus apparent                                               |
| Culmination                                  | 12:36                                                   | agrees                                                                          |
| Height                                       | 53 degrees                                              | agrees (noon altitude)                                                          |
| Declination                                  | +7.5 degrees (equator line tilted 7)                    | PyEphem gives +9.2: 2 degrees short                                                     |
| Sunrise, sunset, day length                  | 5:55, 19:20, 13 h 24                                    | winter time; sunrise and sunset about 7 minutes later than expected             |
| Tide                                         | HIGH, index by NT (neap)                                | first quarter is 31 August                                                      |
| Chronograph                                  | hands at 56.5 s and 4.0 s, counter 5 min, triangle 21 h | a demonstration pose                                                            |
| Sun disc on the sapphire ring                | at 340 degrees                                          | meaning not derived                                                             |

## Lettering and colours

Every text is transcribed in `texts` with the position of each back inscription in `points`. Dial and rings use a
condensed sans (white on dark, black on white); the back bezel has raised condensed capitals, with "Les Cabinotiers"
and "Piece Unique" in a script. Colours in `colours` are sampled from renders and carry their lighting: dial #2b2b2b to
#555555 (sunray), white rings #f9f9f9, red #d7211e, green #27bc97 and #79c29e, yellow #e1d04d, grey ring #9ea09f.
