# Calibration: picture coordinates to dial positions, with uncertainties

```sh
python -B calibration/calibrate.py                       # per view fit, combined table, distance of the model
python -B calibration/calibrate.py --write               # the same into results.json
python -B calibration/calibrate.py --model <other tree>  # another column: a second checkout of the model
python -B calibration/calibrate.py --selftest            # synthetic watch through known cameras (run by npm test)
```

Needs numpy, scipy and shapely. No photograph is used or stored: `views.json` holds, per picture, its source
address, pixel size, shot, and the picked coordinates. All values are estimates.

## Method

- A picture whose picks all lie on one dial is solved as a homography (no focal length to guess); one with
  points at another height as a pinhole camera. No lens distortion term.
- The observations are samples on printed circles, marks at known angles (equinox and solstice lines, equal month
  lines, 6 degree minute marks), lines through a dial's centre, and named points. The fit is robust (soft L1).
- Close-ups that cannot see the rim take the month and zodiac ring radii (front: ring radii) from the straight-on
  render and are not counted for those.
- **Error inside one view.** Pick noise (0.5 px) is not what limits it: views of one dial differ by more. Each view also gets a
  smooth field of unknown displacements on the dial (registration, rendering, which edge of a line was picked; sd `TAU` =
  0.05 mm, correlation length `CORR` = 8 mm), and the error it causes is carried through the fit. A quantity among many
  picks keeps a small error; one near or beyond the edge of the picks that solved the view gets a larger one.
- Combined over **shots**, not pictures: crops and resizes of one render count once. Weights 1/sigma². `fit` is what the views'
  errors give the mean, `sd` the scatter between shots, `chi` its reduced chi2. sigma = fit x sqrt(max(1, chi)), then the scale
  term. `TAU` was set so that the views differ about as much as this allows: the run prints the median `chi`.
- **Disagreement is reported, not averaged away.** Quantities with `chi` over 4 (views differing by more than twice their
  errors) are listed by the run with each view's value, and their error is enlarged. No view is dropped by hand.
- **Picks on the wrong line** are reported: a ring of which more than a fifth of a view's picks lie over 0.3 mm from the circle
  fitted to them. Until this was looked for, `tw_003` and `tw_006` had picks of the hour and side rings on neighbouring lines of
  the same scale (outer and inner edge of a track, about 0.8 mm apart). Those rings were picked again, along the radius
  through a homography solved without them, from the start centre that fits best (swept over +-1.6 mm, not taken from another
  view). With the old picks the three views put the hour axis at 21.0, 20.0 and 20.2 mm; now at 21.0, 21.1 and 20.9.
- The carried-over front scale (1.6 %, 0.34 mm at 21 mm) hides a misplaced axis in the table's `d/s`, so the run also tests
  **each front axis against the scale fitted to the other three**.
- Known disagreements: the year and date windows and other sunk things read in an oblique view as if on the dial (parallax);
  the hour axis in x (about 0.3 mm between `tw_003` and `tw_006`).

## Which pictures are independent

Feature matching (a similarity transform fits to under 0.7 px) shows that the press render `63-b5...` (back),
the back halves or panels of the other press sheets, and several higher or lower resolution copies are one shot.
The same holds for the front render (`tw_002`) and its copies. Counted as separate: the two straight-on renders,
`tw_014`, `tw_007`, `tw_005` (back), `tw_009`, `tw_006`, `tw_003` (front). All are maker's renders or
press pictures as published, not independent photographs of the watch: agreement between them says the picking
and the camera solve are consistent, not that the renders match the metal.

## What is conditional on what

- **Back scale** is the calendar rim at 39.45 mm, a model value: that ring cannot be judged, and every back
  length carries 1.5 % (1 sigma).
- **Front scale** is carried over from the back by the case, which both straight-on renders show: through the
  outline (0.966; it lies 17 mm behind the dial, so this cancels only if both renders were taken from the same
  distance) and through three edges of the bezels (0.971 to 0.978; a few mm before the dial, so distance hardly
  matters, but it takes the two bezels to be alike). Factor 0.970, 0.5 % from their spread; with the back's own
  1.5 % that is 1.6 % (1 sigma). Lengths x 1 in this unit would be the model's old front radii; the two routes do
  not rest on any of them. The published 98 mm diameter would give lengths still smaller (1.4 % on the back).
- The front axes are tied to the mechanism: they ask for 1.6 % more than the factor above. The minute track, the
  chronograph scales, the upper sectors and the rings of the 6, 9 and 3 o'clock dials changed in #24 are **drawn at the
  axes' scale** (the last line the tool prints), so that the print keeps its measured ratio to the axes; the table's
  distances are from the measured values at the carried-over scale. (The upper sectors were placed at the earlier
  1.8 %; the 0.05 mm between the two is not redrawn. The hour dial's rings stay at the carried-over scale, up to
  0.25 mm inside the axes' scale.)
- The 6 o'clock rim at 16.6 mm is only the unit the front is solved in before that transfer.
- Origins are the dial centres. Rotation comes from printed marks.
- `ratio` in the table is d/sigma without the scale term (position relative to the reference ring).

## The hour axis (#21)

At the carried-over scale the printed rings of the hour dial are centred 21.0 mm above the dial centre (21.03 straight,
21.09 `tw_006`, 20.86 `tw_003`; 0.14 mm between shots), 21.4 at the axes' scale. The model had 20.4 (copied from a fit to
the hands' raised pivots, whose central one is seen 0.7 mm off its print): 6 sigma against the scale fitted to the other
three axes, while `d/s` in the table, which includes the 1.6 % of the carried-over scale, showed 1.9 before and shows 1.3
after. The model now has 21.4. What moved with it: the motion wheel (both centre distances unchanged), the top idle wheel,
the day wheel and its collar, date idler and steel wheels, the 24-hour wheel and its bridge, the hands, stub, dial holes
and print. The 24-hour wheel meshes the day wheel (on the hour axis) and, by its pinion, the left dial wheel: with 10 and 70
teeth the two centre distances (16.2 and 12.0 mm) add to 28.2 mm, less than the 28.8 mm now between the axes, so the pair is
11 and 77 (the same ratio, module unchanged, 16.2 + 13.2 mm).

The 6 o'clock and side axes were left for #24, below.

## The 6 o'clock and side axes (#24)

Measured at the carried-over scale: 6 o'clock 19.79 mm below the centre, the side axes 18.70 and 18.75 mm aside and
+0.04 and -0.01 mm from level. The model had 20.6, +-19 and 0.3 below. Against the scale fitted to the other three, the
6 o'clock axis was 15 sigma out, and with it in that fit the scale of the axes (1.022) was too large. The set now is
**hour 21.4, sides +-19 aside and level, 6 o'clock 20.1**: the four ask for scales of 1.018, 1.016, 1.013 and 1.016, so
one scale, **1.016**, holds all of them within 0.07 mm (reduced chi2 1.0; 100 before). 0.001 is the error of that fit
alone; the case's 1.6 % is common to all of them and is not reduced. Each axis against the other three is now 1.4 sigma or
less. Not chosen: sides +-19.1 with 6 o'clock 20.2 (scale 1.020), which the pictures allow about equally well; it would
move two more axes by less than the rounding of the set. An independent check is the raised hubs of another straight view
(checks/landmarks.json, fitted turn, scale and shift): 20.05 below and -0.02 and -0.03 from level.

All of it moved cleanly, and no tooth count changed. 6 o'clock: the seconds wheel keeps both centre distances (80:10
and 75:10) by moving 1.0 mm aside, with its bridge and the plate of the chronograph layer. Sides: the 24-hour wheel and
the date reduction wheel keep theirs by moving 0.6 and 0.4 mm, with the steel wheels and bridges that follow them;
10 and 70 teeth still do not reach (28.2 mm against 28.6 mm between the hour and left axes), so 11 and 77 stay. The
minute track and retrograde scales came in by 0.2 to 0.25 mm and the 6 o'clock dial's radii by 1.5 % (rim 16.35 mm),
both to the new scale; the inner ring of the 9 o'clock dial and the circle of names of the 3 o'clock dial are drawn at
6.85 mm (measured 6.75 at the carried-over scale, 6.86 at the axes'). The year window stays at 27.75 mm below the
centre: the straight view has it 7.7 mm below its axis, as now drawn (the oblique views read the sunk window high).

## Not measured

- The tourbillon **cage axis** against the opening: one view puts the jewel 0.5 mm above the opening's centre,
  the oblique `tw_005` is consistent with concentric at a plausible jewel height. Listed, not judged.
  The model makes the two concentric: a design choice consistent with these views, not a measurement.
- The band and season ring radii are listed without a model value (compare by hand with `BAND` and `RS` in
  `blender/E_case/dials.py`).
- Hand lengths (the chronograph hands' tips, at the inner end of the fifth marks, were read off `tw_002` by eye),
  the crown window, the setting knob, anything on the case's thickness.
