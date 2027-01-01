# Outside measurements

```sh
python3 -B measurements/reduce.py             # rewrite exterior.json from picks.json
python3 -B measurements/reduce.py --check     # exterior.json is what picks.json gives
python3 -B measurements/reduce.py --selftest  # synthetic rings with a planted wrong pick
```

Standard library only. No picture is used or stored.

`picks.json` holds pixel coordinates in the pictures named under `reference`:

- `circles`, `ellipses`: edge points, found by the strongest radial brightness step near a hand-given circle (the grey
  curve was read by hand on enlarged crops);
- `points`, `polys`, `scales` (centres of numerals), `hands` (tips; widths in pixels), `widths`, `colours` (median of
  5 x 5 pixels): read by hand on enlarged crops;
- `profile`: the eight back screws and four edges of the case side in a three-quarter view.

`exterior.json` gives each face in its own view: x right, y up, origin the central axis, angles clockwise from 12, the
back as seen from the back. `sigma` is the local error; `scale.relative_sigma` applies on top to all lengths of a face.
Scales are straight-line fits of angle against value (`rms_deg`); `readings` are derived from hand angles and scales.

All pictures are one set of maker's renders, so they are not independent of one another. The values were checked by
drawing the fitted features back over the pictures.
