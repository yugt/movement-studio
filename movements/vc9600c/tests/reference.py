"""Writes tests/SkyReference.elm from independent sources: PyEphem 4 (XEphem) and Python's calendar.

    pip install ephem        # in a scratch virtualenv
    python3 tests/reference.py
    npx elm-format --yes tests/SkyReference.elm

With a directory as argument (the data folder of the npm package d3-celestial 0.7.35) it writes
src/prints/stars.json instead: stars to magnitude 4 and constellation lines north of declination -45.
"""
import datetime as dt
import json
import math
import pathlib
import random
import sys

HERE = pathlib.Path(__file__).resolve().parent


def stars(data):
    def ra(x):
        return round(x % 360, 2)

    found = []
    for f in json.load(open(data / "stars.6.json"))["features"]:
        (x, y), mag = f["geometry"]["coordinates"], f["properties"]["mag"]
        if mag <= 4 and y >= -45:
            found.append([ra(x), round(y, 2), mag])
    lines = []
    for f in json.load(open(data / "constellations.lines.json"))["features"]:
        for segment in f["geometry"]["coordinates"]:
            run = []
            for x, y in segment + [[0, -90]]:
                if y >= -45:
                    run.append([ra(x), round(y, 2)])
                else:
                    if len(run) > 1:
                        lines.append(run)
                    run = []
    out = {"stars": sorted(found, key=lambda s: s[2]), "lines": lines}
    (HERE.parent / "src/prints/stars.json").write_text(json.dumps(out, separators=(",", ":")) + "\n")


def reference():
    import ephem

    epoch = dt.datetime(2000, 1, 1)
    deg = math.degrees

    def utc(civil):
        return ephem.Date(epoch + dt.timedelta(days=civil, hours=-1))

    def civil_of(date):
        return (date.datetime() - epoch).total_seconds() / 86400 + 1 / 24

    def geneva(date):
        o = ephem.Observer()
        o.lat, o.lon, o.elevation, o.pressure, o.date = "46.204", "6.143", 0, 0, date
        return o

    def row(civil):
        d = utc(civil)
        o = geneva(d)
        s = ephem.Sun()
        s.compute(o)
        apparent = ephem.Equatorial(s.g_ra, s.g_dec, epoch=d)
        longitude = deg(ephem.Ecliptic(apparent, epoch=d).lon)
        sidereal = deg(o.sidereal_time())
        # sun time minus mean time, from the hour angle at Greenwich
        mean = (civil - 1 / 24) % 1 * 360
        equation = ((sidereal - 6.143 - deg(s.g_ra)) + 180 - mean + 180) % 360 - 180
        midnight = math.floor(civil)
        o = geneva(utc(midnight))
        o.horizon = "-0:34"
        rise = (civil_of(o.next_rising(ephem.Sun())) - midnight) * 24
        sets = (civil_of(o.next_setting(ephem.Sun())) - midnight) * 24
        noon = (civil_of(o.next_transit(ephem.Sun())) - midnight) * 24
        moon = civil - civil_of(ephem.previous_new_moon(d))
        s.compute(geneva(d))
        # Sirius: hours to its next transit and next rising (0 while it is up)
        sirius = ephem.FixedBody()
        sirius._ra, sirius._dec = math.radians(101.287), math.radians(-16.716)
        o = geneva(d)
        sirius.compute(o)
        up = sirius.alt > 0
        transit = (o.next_transit(sirius) - d) * 24
        rising = 0 if up else (o.next_rising(sirius) - d) * 24
        return [civil, longitude, deg(s.g_dec), equation * 4, sidereal, rise, noon, sets,
                deg(s.alt), deg(s.az), moon, ephem.constellation(s)[1].replace("Ophiucus", "Ophiuchus"),
                transit, rising]

    random.seed(9600)
    first, last = (dt.date(1990, 1, 1) - epoch.date()).days, (dt.date(2100, 12, 31) - epoch.date()).days
    rows = [row(random.randrange(first, last) + random.randrange(1440) / 1440) for _ in range(40)]

    seasons = []
    for year in (1990, 2025, 2061, 2100):
        d = dt.datetime(year, 1, 1)
        for name, step in (("Spring", ephem.next_equinox), ("Summer", ephem.next_solstice),
                           ("Autumn", ephem.next_equinox), ("Winter", ephem.next_solstice)):
            d = step(d)
            seasons.append((year, name, civil_of(d)))
            d = d.datetime()

    days = [dt.date(y, m, d) for y in (1900, 1999, 2000, 2004, 2015, 2020, 2021, 2026, 2100, 2399, 2400)
            for m, d in ((1, 1), (1, 3), (2, 28), (3, 1), (12, 28), (12, 31))]
    calendar = []
    for d in days:
        year, week, weekday = d.isocalendar()
        calendar.append(((d - epoch.date()).days, d.year, d.month, d.day, weekday, year, week,
                         d.timetuple().tm_yday))

    def records(names, table):
        return "\n    [ " + "\n    , ".join(
            "{ " + ", ".join(f"{n} = {json.dumps(round(v, 5) if isinstance(v, float) else v)}"
                             for n, v in zip(names, r)) + " }" for r in table) + "\n    ]\n"

    sun = ["civil", "longitude", "declination", "equation", "sidereal", "rise", "noon", "set", "height",
           "azimuth", "moonAge", "constellation",
           "siriusTransit", "siriusRise"]
    cal = ["n", "year", "month", "day", "weekday", "weekYear", "week", "dayOfYear"]
    text = ("module SkyReference exposing (calendar, seasons, sky)\n\n"
            "{-| Generated by tests/reference.py; do not edit.\n-}\n\n\n"
            "sky =" + records(sun, rows) + "\n\nseasons =" + records(["year", "season", "civil"], seasons)
            + "\n\ncalendar =" + records(cal, calendar))
    (HERE / "SkyReference.elm").write_text(text)


if len(sys.argv) > 1:
    stars(pathlib.Path(sys.argv[1]))
else:
    reference()
