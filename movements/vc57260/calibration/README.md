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
- Combined over **shots**, not pictures: crops and resizes of one render count once. `sd` is the scatter between
  shots, `fit` the error inside one. sigma = max(sd, hypot(fit, 0.15 mm)), then the scale term. With one shot
  there is no `sd`; the 0.15 mm floor is an assumption, not a measurement.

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
