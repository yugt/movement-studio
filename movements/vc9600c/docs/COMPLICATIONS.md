# The 41 complications

The list and its grouping are Monochrome's report of the maker's list (`CREDITS.md`); the wording is ours. Status:
**worked** means a mechanism of the model moves it, **shown** that a part displays it from the computed value without a
full mechanism, **partial** and **missing** are gaps. Every mechanism is a reconstruction (`DESIGN.md`).

| # | Complication | Module | Status | Gap or note |
|---|---|---|---|---|
| 1 | Day and night of the reference city | Exterior.Front, Astro.Sun | partial | the sun ring and sunrise and sunset markers show it; no separate day and night indicator is identified |
| 2 | Second time zone, hours and minutes on 24 hours | Astro.Civil | worked | |
| 3 | World time for 24 cities | Astro.Civil | worked | city ring |
| 4 | Second time zone day and night | Exterior.Front | shown | two-tone 24-hour ring under the zone hour hand |
| 5 | Tourbillon with silicon balance | Base.Tourbillon | worked | kinematic; no forces or amplitude are simulated |
| 6 | Civil time module coupled to the base movement | Astro.Civil, Astro.Plates | worked | plates and coupling are inferred |
| 7 | Gregorian perpetual calendar | Astro.Calendar | worked | programme cam and grand lever are inferred |
| 8 | Days of the week | Astro.Calendar | worked | |
| 9 | Date | Astro.Calendar | worked | |
| 10 | Months | Astro.Calendar | worked | |
| 11 | Year | Astro.Calendar | worked | four digits |
| 12 | Leap year | Astro.Calendar | worked | |
| 13 | ISO 8601 week number | Astro.Calendar | worked | 52 marks; a 53rd week has no mark of its own |
| 14 | ISO 8601 day number | Astro.Calendar | worked | |
| 15 | Moon phases and age | Astro.Calendar | worked | one day wrong in 122 years by the train, as claimed |
| 16 | Tide level | Astro.Calendar | partial | read from the moon's ring; no daily high and low water |
| 17 | Spring and neap tides | Astro.Calendar | shown | same ring as 16 |
| 18 | Seasons, equinoxes and solstices | Astro.Sun | worked | |
| 19 | Position of the Sun | Astro.Sun | worked | sapphire rings on lugs through the flange; radii inferred |
| 20 | Sunrise time | Astro.Sun | worked | sapphire rings on lugs through the flange; radii inferred |
| 21 | Sunset time | Astro.Sun | worked | sapphire rings on lugs through the flange; radii inferred |
| 22 | Length of the day | Astro.Sun | worked | sapphire rings on lugs through the flange; radii inferred |
| 23 | Equation of time on a tropical gear | Astro.Sun | worked | |
| 24 | Culmination time of the Sun | Astro.Sun | worked | |
| 25 | Height of the Sun | Astro.Sun | worked | |
| 26 | Declination of the Sun, with a three-dimensional Earth | Astro.Sun | worked | |
| 27 | Sidereal hours | Base.Stars | partial | the sky chart turns once a sidereal day against the fixed hour ring |
| 28 | Sidereal minutes | Base.Stars | missing | no separate sidereal minute reading is identified |
| 29 | Astronomical zodiac signs | Astro.Sun | worked | zodiac disc |
| 30 | Sky chart for the reference city | Base.Stars, Exterior.Back | worked | 412 real stars; the maker's selection differs |
| 31 | Tracking of a celestial object | Base.Chrono, Exterior.Back | worked | split hands and triangle disc; the method of use is inferred (`SKY.md`) |
| 32 | Minute repeater | Base.Strike | worked | |
| 33 | Westminster chime, four hammers and gongs | Base.Strike | worked | synthesized sound |
| 34 | Choice of hours only or full strike | Base.Strike | worked | |
| 35 | Crown lock while striking | Base.Going | shown | the lever moves and the page blocks winding; no contact is simulated |
| 36 | Double-stop hammers | Base.Strike | shown | two stops per hammer; rebound is not simulated |
| 37 | Chronograph with one column wheel | Base.Chrono | worked | |
| 38 | 60-minute counter | Base.Chrono | worked | |
| 39 | Split seconds with its own column wheel | Base.Chrono | worked | |
| 40 | Isolator for the split seconds | Base.Chrono | worked | after CH720106 |
| 41 | Power reserve, outer disc over 190 degrees | Base.Stars | partial | the model sweeps 180 degrees, as measured on the press picture |
