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
- The front axes are tied to the mechanism and were placed from earlier picture estimates: they ask for 1.8 %
  more than the factor above. The minute track, the chronograph scales and the upper sectors are **drawn at the
  axes' scale** (the last line the tool prints), so that the print keeps its measured ratio to the axes; the
  table's distances are from the measured values at the carried-over scale.
- The 6 o'clock rim at 16.6 mm is only the unit the front is solved in before that transfer.
- Origins are the dial centres. Rotation comes from printed marks.
- `ratio` in the table is d/sigma without the scale term (position relative to the reference ring).

## Not measured

- The tourbillon **cage axis** against the opening: one view puts the jewel 0.5 mm above the opening's centre,
  the oblique `tw_005` is consistent with concentric at a plausible jewel height. Listed, not judged.
  The model makes the two concentric: a design choice consistent with these views, not a measurement.
- The band and season ring radii are listed without a model value (compare by hand with `BAND` and `RS` in
  `blender/E_case/dials.py`).
- Hand lengths (the chronograph hands' tips, at the inner end of the fifth marks, were read off `tw_002` by eye),
  the crown window, the setting knob, anything on the case's thickness.
