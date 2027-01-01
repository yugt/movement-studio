# Outside measurements

```sh
python -B measurements/reduce.py             # summary of exterior.json from picks.json
python -B measurements/reduce.py --write     # rewrite exterior.json
python -B measurements/reduce.py --selftest  # synthetic watch with a planted wrong pick
```

Needs numpy. No picture is used or stored: `picks.json` holds, per picture, the
homography onto the straight-on render of the same face, the picked pixel
coordinates and the hand-read outlines; the picture addresses are in it under
`reference.pictures`. All values are estimates unless the class says `official`.

## Method

- **Frames.** x right seen from that face, y up, origin the dial centre, mm; z
  out of the time face from the mid-plane of the two knurled rings.
- **Reference views.** Patek's 1920 x 2691 straight-on renders of the 6300GR-001
  (both faces). Printed circles fit ellipses with axis ratios within 0.4 % of 1
  there, so a picture pixel maps to millimetres by scale and origin alone. The
  bezel is concentric with the dial on the time face; on the calendar face the
  outline is offset about 0.4 mm from the print (a slight tilt of the render),
  so that face takes its origin from the dial opening and subdial rings.
- **Other views** (renders of the 6300G-010 and 6300G-001, photographs of the
  6300A-010, two press macros) are registered on the reference by feature
  matching of the dial print: a similarity for straight-on renders, a homography
  for photographs. Each point is then found by matching a gradient-image patch,
  each ring by a robust circle fit in the registered picture, and both are stored
  back in the original picture's pixels.
- **Movement renders** (Patek, 37 mm movement) give the arbors: a third, separate
  source for every axis, with its own scale and origin.
- **Combination.** Pictures of one render set count as one shot. Shots are
  weighted by pick and registration error (0.04 mm floor per pick, 0.05 mm on a
  result); a shot far from the others is down-weighted, not dropped, and listed
  under `outliers`; `chi2` above 4 is shown. The error grows with a picture's
  coarseness and registration residual.
- **Scale.** 31.3 px/mm: the case circle (745.9 px = 47.7 / 2) gives 31.27, the
  date axis against the 37 mm movement render gives 31.46, the strike-mode
  lettering 31.34. One relative sigma of 0.7 % applies to every length together
  and is not included in the per-item sigmas. All axes are on this one scale.

## What agrees, and what is conditional

- Axes from the dial rings and from the movement arbors agree within 0.25 mm,
  mostly 0.1 mm. The two date axes differ (8.6 and 9.45 to 9.6 mm) in both.
- The pictures of other versions are registered **on** the GR print, so they test
  the position of one feature relative to the rest, not the common scale.
- Renders are maker's pictures, not independent photographs; the 6300A
  photographs are, but their raised parts (figures, hubs, windows) show parallax.
- SGP and crown-position pivots are seen only as jewels in one movement render
  (1 shot); the hands' directions in the dial render point through them and to a
  letter each, as a check.
- Hands, windows, lettering boxes, moon aperture, reserve arcs, the case profile
  and the controls are hand readings of one render set (1 shot); their sigmas are
  judgements (0.1 to 0.4 mm), not fits.
- Lug tip to tip and the flank controls' clock positions are the weakest values.
