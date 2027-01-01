# What the model rests on

Made by `tools/evidence.py`. One line for every part: [evidence.csv](evidence.csv). No photograph is in this repository; they were used for measuring and looking only.

**photo**: the part can be seen in a published photograph. **patent**: drawn from a patent figure. **inferred**: not seen; made so that the watch works or holds together.

| group | photo | patent | inferred |
|---|---|---|---|
| movement, back half | 101 | 0 | 47 |
| striking work | 43 | 0 | 53 |
| chronograph | 96 | 17 | 18 |
| calendars | 119 | 0 | 49 |
| case, dials, hands | 83 | 0 | 17 |
| tourbillon | 11 | 0 | 3 |
| **all 657** | 453 | 17 | 187 |

## Sources

- **S1** press photograph of calibre 3750, front, 1200 px (published by timetransformed / quillandpad, 2015)
- **S2** press photograph of calibre 3750, back, same origin
- **S3** photographs of loose and half-assembled parts, 860 px (ablogtowatch, 2015: images 57260-17, -18, -19)
- **S4** photograph of the tourbillon, 860 px (ablogtowatch, 2015: tourbillon-11)
- **S5** press photographs of both dials, set to 10 July 2015
- **P1** patent EP 3112956 B1, retrograde split-seconds chronograph (figures; whether the watch follows it exactly is not confirmed)
- **S6** film of the watch by The Watches TV, 2015 (youtube ubHre0yMH_c), for looking only
- **S7** straight-on views, annotated function diagrams, eight-view case sheet and band macro of the finished watch (timeandwatches.com listing, 2015)

## Numbers

| value | basis | remark |
|---|---|---|
| case diameter 98 mm, 2826 components | published by the maker |  |
| balance 2.5 Hz (18 000 half-swings an hour) | published by the maker |  |
| three-axis tourbillon with a spherical hairspring | published by the maker; seen in S4 |  |
| scale of the movement: engraved ring = case middle, 0.089 mm per pixel | inferred | fits the plate edge, the dial axles and the size of the clamp wheel |
| all heights and thicknesses | inferred | no side view of the open movement is public |
| tooth numbers | counted where a photo shows the whole wheel, otherwise inferred from the speed and the distance of the axles | they are consistent with each other (checks/audit.py), not known to be the maker’s |
| tourbillon cage speeds and order of axes | inferred |  |
| escapement: 15 club teeth, lock 1.9°, lift 26° each side, amplitude 210° | inferred | ordinary values for a Swiss lever; solved by contact |
| layout of the calendar plates | inferred | no published picture shows them in place |
| materials and densities | inferred |  |
| sound | synthetic | no recording of the watch was used |
| back dial: axes of the star chart (16.1 mm above centre) and the two subdials (22.5 mm aside, 1.6 up), ring radii, window centres | estimated | rings fitted to a [press photograph](https://www.thejewelleryeditor.com/images/vacheron-constantin-pocket-watch-second-dial) rectified to the dial plane, scaled on the 39.45 mm calendar ring: about ±0.2 mm, up to 3 % more if scaled on the case; recorded in checks/landmarks.json and compared with the model by checks/landmarks.py |
| idler wheels of the back trains: 51 and 44 teeth (star chart to subdials), 32 and 32 (second time zone) | inferred | sized to reach the axes above; an idler changes no ratio |
| places of the back arbors, cocks, star wheels and jumpers | inferred | no published picture shows them; arranged so that nothing touches |
| back dial: the two fans beside the tourbillon, pivots 11.15 mm aside and 10 down; 41 and 23 marks over 94.3° to 159.5°, six to the hour; day 9–15 h, night 9–15 h, sunrise 4–7, sunset 16–19 | estimated | pivots and angles from the lines the printed marks of the [press photograph](https://www.thejewelleryeditor.com/images/vacheron-constantin-pocket-watch-second-dial) aim at; the page reads the same table (params.json) |
| back dial: equation of time, -15 to +16 minutes, 3.04° a minute, about a pivot concentric with the dial | estimated | fitted to the marks of the same photograph; common marks 5.53 to 6.70 mm from the centre, every fifth to 7.2 |
| tourbillon opening: centre 19.8 mm below the dial centre, radius of its polished edge 12.43 mm | estimated | mean of two press pictures (calibration/results.json); the cage axis is put at the same place as a design choice: the one straight view of the cage jewel (y -19.34, depth unknown) does not fix it |
| chronograph scales: 300 divisions in 60 s (fifths of a second) | seen in photographs | the [listing](https://www.timeandwatches.com/2015/09/vacheron-constantin-reference-57260.html) they were taken from calls it a retrograde fifths of a second chronograph |
| chronograph scales: sweep 138.5°, 0 at 159° (right) and 201° (left) | estimated | ellipse fitted to the scale in one of those photographs: right 158.4° to 20.0°, left 200.3° to 338.8°; made symmetric here |
| week ring of the back dial: 52 divisions, every fourth heavier | seen in photographs | [listing](https://www.timeandwatches.com/2015/09/vacheron-constantin-reference-57260.html) |
| seconds at 6 o’clock: 120 divisions, every fifth heavier | seen in photographs | counted on two photographs of the front in the [listing](https://www.timeandwatches.com/2015/09/vacheron-constantin-reference-57260.html) |
| front dial: minute track (38.8 and 39.8 mm) and retrograde chronograph scales (marks 36.9 and 36.3 to 37.9, figures 35.25, hand tips 37.1) | estimated | measured in the straight views of the front (calibration/) and drawn at the scale of the model’s own front axes, so the print keeps its measured ratio to them; with the picture scale carried over from the back (case outline and bezel edges, ±1.6 %) every radius would be 1.6 % smaller |
| front dial: the four subsidiary axes: hour and moon 21.4 mm above the centre, the two at the sides 19 mm aside and level with it, 6 o’clock 20.1 below | estimated | the centres of the printed rings in one straight and three oblique views (calibration/results.json): 21.0, 18.7 and 19.8 mm at the picture scale carried over from the back, 1.6 % more at the scale of the model’s own axes, where the four agree with each other to 0.1 mm |
| front dial: the two upper sectors, pivots 27.65 mm aside and 13.95 up | estimated | printed outlines in the straight front view of the [listing](https://www.timeandwatches.com/2015/09/vacheron-constantin-reference-57260.html), at the same scale; about ±0.5 mm in place |
| front dial: radii round the 6 o’clock axis, the inner ring of the 9 o’clock dial and the circle of names of the 3 o’clock dial | estimated | the printed rings in the views of calibration/, drawn at the scale of the model’s own front axes; about ±0.2 mm |
| front dial: the windows of 4 and 8 o’clock, the upper right sector | estimated | printed marks of a straight photograph of the front in the [listing](https://www.timeandwatches.com/2015/09/vacheron-constantin-reference-57260.html); about ±0.5 mm in place far from the centre; recorded in checks/landmarks.json |
| winding: stem, pinion, right-angle teeth, two wheels, an arbor through the main plate and a wheel under the barrel bridge to the winding wheel; 8:16, 16:16, 12:21, then 44 to the 90 and 67 tooth ratchet wheels (7.16 and 5.33 turns of the crown for one of them) | inferred | the photograph of the front shows toothed wheels under the stem, not this layout; crown teeth drawn with straight flanks; no clutch is simulated, and the wheels do not turn on the running page |
| winding ratchets: 38 teeth, tips 6.9 and 5.2 mm from the arbor, two clicks and their seats on each winding wheel, the going and striking ratchets cut in opposite senses (seen from the back the going one is driven clockwise, the striking one counterclockwise) | estimated | measured on the straight photograph of the back in the [listing](https://www.timeandwatches.com/2015/09/vacheron-constantin-reference-57260.html), radii about ±0.2 mm, angles about ±3°; that the clicks ride on the winding wheels is read from the photograph and from [a description](https://watchesbysjx.com/2015/09/explaining-the-most-complicated-timepiece-ever-the-vacheron-constantin-ref-57260-tivoli-with-57-complications.html) of them as grande sonnerie style winding clicks |
| clockwise at the crown winds the going barrel, counterclockwise the striking barrel; the striking train of the back half runs clockwise seen from the front | inferred | follows from the ratchets, the going train and the inferred winding train under the stem; not from any source about the watch |
| a ratchet, click and spring behind the barrel bridge hold each barrel arbor against its spring | inferred | not visible; without them a wound barrel would run back through the other |
| repeater trigger: a finger fixed to the slide reaches the tail of the release lever; the slide's .6 mm stroke, counterclockwise seen from the front, turns the lever 7.4° | inferred | the slide's place is estimated from photographs; the finger, its stroke and the slot in the case band are not seen; checks/linkage.py |
| controls that stop at the case: split-seconds pusher, chronograph button in the crown, the four selector slides, the flush lower crown, the bow release, the calendar correctors | inferred | nothing behind them is modelled that they would be known to move; see README.md |
| case band: angles of the pushers, slides, crown-position window and flush crown | estimated | degrees and tolerances in checks/landmarks.json, compared with the model by checks/landmarks.py; the flush crown to about 4°, the others to about 2°; which control does what is from the annotated diagrams; sizes are not measured |

## What moves the hands

| | hands |
|---|---|
| driven by modelled gears | 12 h; 60 min; 60 s; 60 min, second time zone |
| set by hand, stands still | alarm time; C mode; M mode |
| flies back; the mechanism is not modelled | 60 s on a retrograde scale; 60 s on a retrograde scale; date 1-31 |
| turns evenly; its train is not modelled | 29.53 days; 12 h counter; 1 year; 12 h, second time zone |
| jumps; the mechanism is not modelled | Hebrew date; 60 min counter; 12 or 13 months; year in the 19-year cycle; date of Yom Kippur; weekday; ISO week; month, two-year ring |
| follows a cam that is not modelled | equation of time; day length; sunrise; night length; sunset |

Wheels named `*_dial_wheel`, `back_date_wheel`, `chrono_wheel` and `split_wheel` ride loosely on the arbor of a hand that jumps or flies back. In a real watch a cam and a rack, or a star wheel, would stand between the two; here the gap is left open on purpose.
