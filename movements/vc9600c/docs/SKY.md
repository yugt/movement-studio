# The arithmetic of the sky and the calendar

Code: `src/Sky.elm` (site, time, sidereal time) and `src/Sky/` (`Calendar`, `Sun`, `Moon`, `Map`, `World`).
No geometry of the watch. Time is `civil`: days since 2000-01-01 00:00 in Geneva winter time, UTC+1, all year.
Site: Geneva 46.204° N, 6.143° E. Angles are degrees, times of day civil hours.
UT and terrestrial time are not told apart (about 70 s, which moves the sun 3″).

## Accuracy

`tests/SkyTest.elm` compares with `tests/SkyReference.elm`, written by `tests/reference.py` from PyEphem and
Python's calendar: 40 random instants from 1990 to 2100. Limits that the tests hold:

| Value | Method | Limit |
|---|---|---|
| calendar, ISO week | civil-day arithmetic | exact, 1900–2400 |
| ecliptic longitude, declination | Meeus ch. 25 | 0.015°, 0.01° |
| equation of time (sun minus mean) | the same | 6 s |
| sunrise, sunset | upper limb, -0.833° | 30 s |
| culmination | meridian transit | 12 s |
| sun height, azimuth now | geometric, no refraction | 0.02°, 0.03° |
| equinoxes, solstices | solved from the longitude | 15 min |
| moon age | true new moon, Meeus ch. 49 | 0.005 d |
| sidereal time | mean | 0.01° |
| constellation of the sun | IAU boundaries | same name at all 40 instants |
| star to meridian, star rising | J2000 place, no precession | 6 min to 2100 |

Not covered: before 1990 and after 2100 the astronomy is unchecked. Real horizons (mountains) are ignored.

## Displays

- **Calendar.** Gregorian, so 2100, 2200 and 2300 have no 29 February. Whether the real cam does that without
  correction is not published. The week scale ends at 52 (photo); a 53rd week is the caller's business.
- **Culmination** is 12:19 to 12:50 over a year; **noon height** 20.4° to 67.2° (the dial says 20 to 68).
- **Zodiac.** Thirteen constellations, each from the J2000 longitude where the ecliptic enters its boundary.
  `Sun.entries year` gives the dates. The maker's cam may space them otherwise.
- **Moon.** `Moon.age` is days since the true new moon, 0 to 29.27–29.84. `Moon.mechanicalAge` is what a
  122-year train shows: a uniform month of 29.53125 d (945/32; it gains one day in 122 years, the published
  figure; the tooth numbers are not known). It is set to the mean new moon of August 2025, and differs from the
  true age by up to 0.6 d now, plus the train's own day per 122 years.
- **Tide** (inferred). The aperture reads NT, ST and HIGH. `Moon.springness` is `(1 + cos 2D) / 2`, D the moon's
  phase angle: 1 spring tide, 0 neap. It is not a tide table: the sea's lag (a day or two), distances and the
  port are ignored.
- **World time.** GEO, AZOR, LOND, GENEVA, ATHI are read in the pictures (photo); the other 19 names are
  inferred. Winter offsets.

## The sky disc

All from `watc_Les-Cabinotiers-Solaria-back.jpg` (press picture, not kept here). Units: the red ring's radius,
304.3 px; its centre agrees with the hand axis within 1 px.

**Projection (photo).** 79 star dots were matched to the catalogue, fitting scale, rotation and centre.
Polar **equidistant**, north pole at the centre, right ascension clockwise as seen from the back:
39 stars from declination -27° to 63° fit with a median error of 2 px and a centre within 1.6 px of the axis.
Stereographic fits of the same kind keep 13 to 23 stars. Scale: equator at radius 0.735, so
`radius = 0.735 (90 - dec) / 90`, and the red ring is declination -32°. Stars south of that are off the disc.

A point on the disc at `disc = Map.discAngle civil`, x right and y up seen from the back:

    angle = disc - RA,   x = radius cos angle,   y = radius sin angle

The back is `(-x, y)` in model coordinates (`docs/DESIGN.md`). The print layer draws `src/prints/stars.json`
(`stars`: RA, declination, magnitude; `lines`: strings of RA, declination) with `disc = 0` on the disc part.

**The two circles (photo).** The yellow circle is **not** eccentric: it is concentric, radius 0.696
(declination +5° on this scale; possibly meant as the equator). The eccentric one is the thin **grey** circle:
radius 0.681, centre 0.142 toward right ascension 18 h, which is the direction of the ecliptic's offset, so it
is the ecliptic. It is drawn smaller than the true one: it spans radius 0.54 to 0.82, the projected ecliptic
0.54 to 0.93. `Map.eclipticCircle` is the printed circle; for a true ecliptic project its points with
`Map.starPoint`.

**Orientation (inferred).** The short green bar is the chronograph's marker, at 237° (about 7 o'clock seen from
the back), under the S of the ring of cardinal points. Taken as the south meridian, the disc stands at
`237 + local sidereal time`. For the date of the pictures at 10:10 that gives 358°; the stars in the picture sit
at 8°, 40 minutes of sidereal time later. A render need not be set to the second, but this is not proof.

**Horizon.** `Map.horizonPoint azimuth` is Geneva's horizon in the same projection, fixed to the case. No horizon
line was identified in the picture.

**Rate.** One turn in a sidereal day: 1.0027379 turns a civil day (3 min 56.6 s gained each day).

## The star tracker

The descriptions say: choose a star, start the chronograph, stop one hand at the green marker, stop the other at
the star; the green triangle then shows the hours until the star appears. Both hands turn about the disc's axis,
so the second reading is the angle from marker to star. Clockwise from the marker that angle is `RA - sidereal
time`: the sidereal hours until the star crosses the marker's meridian. `Map.untilMeridian` gives it in civil
hours (inferred; it follows from the geometry above, and the triangle's scale is 24 hours).

"Appear in the field of vision" could instead mean rising. `Map.untilRise` gives that (0 if the star is up,
`Nothing` if it never rises in Geneva); a fixed marker and one angle cannot measure it for all declinations,
so the model should not claim the watch does.

## The press picture, 29 August 2025, 10:10

| Value | Picture | Computed |
|---|---|---|
| date, ISO week, weekday, month, year | 29, 35, 5 FRI, AUG, 2025 | the same |
| sunrise | about 5:55 | 5:52 |
| sunset | about 19:20 | 19:19 |
| day length | about 13:20 | 13:27 |
| season, constellation | summer, Leo | the same |
| moon | crescent, pointer near NT | age 6.1 d, springness under 0.15 |
