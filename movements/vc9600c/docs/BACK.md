# The star face

Code: `src/Exterior/Back.elm`, `src/Exterior/Back/Shape.elm`, `src/prints/back.js`. Radii are the measured ones
of `EXTERIOR.md`; every depth and thickness is inferred.

From the viewer inward: chronograph pin and hand, triangle disc, hour-figure disc, split-seconds hand (z -0.62 to
-0.16); power-reserve channel ring; white ring, seconds ring, month ring, sky-hours ring and sky chart; horizon
shade; reserve disc; 60-minute counter disc, seen through the sapphires and a round window in the month ring.

## Choices

- **Two sapphire discs** are published (press). Which part of the pair does what is inferred: the upper one carries
  the chart and turns once a sidereal day; the lower one is fixed and darkens the inside of Geneva's horizon
  (`Sky.Map.horizonPoint`). That oval follows the dark region of the press render roughly. The green marker is on it.
- **Sky-hours ring and marker** are fixed, as in the render. In the one photograph of the real watch both stand
  about 25 to 30 degrees further clockwise (rough, the view is oblique), so they may turn or be set. Not modelled.
- **Month ring**: fixed; no wheel drives it. It stands alike in the render and the photograph. A press
  description calls it a month display "to adjust celestial vault" to the Earth's place on its orbit, which reads
  as a scale for setting by hand. How it is read is not known: at a fixed hour the chart moves 30 degrees a month
  counter-clockwise, while the months run clockwise, so no single mark on the chart can point to the month.
- **Date and hour** of the sky are not read from this face. The chart's angle is `237 + local sidereal time`, which
  fixes what is up; date and time are read on the front. The 24-hour ring counts the hours of the star counter.
- **Reserve**: one disc, half green and half red, behind the channel; the boundary stands at `Show.reserve`.
- **Counter**: the disc turns counter-clockwise, 6 degrees a minute, so that the figure at the red triangle rises.

## Not modelled

The drive of the chart and of the reserve disc, the arbors under the two hand tubes and the counter disc (bores 0.38
for the split tube with the 0.3 pin inside it, 0.5 at the counter), the domed glare of the crystal, and the maker's
own selection of stars. The lettering uses Jost narrowed, not the maker's condensed face.
