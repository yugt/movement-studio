#!/usr/bin/env python3
"""The proposed (inferred) trains of MOVEMENT.md: place arbors, then check teeth, rates and reach.

Reads movement.json for the measured arbors; exits non-zero if a check fails.
"""
import json
import math
from fractions import Fraction
from pathlib import Path

MOVEMENT_RADIUS = 18.0
found = json.loads((Path(__file__).parent / "movement.json").read_text())
item = {i["id"]: i for i in found["items"]}


def measured(name):
    return (item[name]["x"], item[name]["y"])


def between(a, da, b, db, side):
    """The point at da from a and db from b; side 1 is left of a -> b."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    d = math.hypot(dx, dy)
    along = (da**2 - db**2 + d**2) / (2 * d)
    across = math.sqrt(da**2 - along**2) * side
    return (a[0] + (along * dx - across * dy) / d, a[1] + (along * dy + across * dx) / d)


def apart(module, z1, z2):
    return module * (z1 + z2) / 2


# Measured arbors (front frame), symmetrised where the reading is within its error.
arbors = {
    "centre": (0.0, 0.0),
    "barrel": (11.3, 0.0),
    "tourbillon": (0.0, round(measured("fixed_fourth")[1], 2)),
    "minute_counter": (0.0, 12.1),
    "strike_barrel": (-11.84, 0.0),
    "strike_1": measured("jewel18"),
    "strike_2": measured("jewel20"),
    "governor": measured("jewel21"),
    "crown_idler": measured("pinion_vc"),
}
arbors["intermediate"] = between(arbors["barrel"], apart(0.13, 96, 12), arbors["centre"], apart(0.15, 48, 32), 1)
arbors["third"] = between(arbors["centre"], apart(0.11, 90, 12), arbors["tourbillon"], apart(0.13, 96, 12), 1)
# Two coupling wheels, point-symmetric about the middle of tourbillon -> centre.
MODULE = 0.078
middle = (0.0, arbors["tourbillon"][1] / 2)
reach, half = apart(MODULE, 100, 38), apart(MODULE, 38, 38) / 2
up = (reach**2 - half**2 - middle[1] ** 2) / (2 * middle[1])
side = math.sqrt(half**2 - up**2)
arbors["coupling_1"] = (side, middle[1] - up)
arbors["coupling_2"] = (-side, middle[1] + up)

# (arbor, teeth, arbor, teeth, module); None lets the measured distance set the module.
trains = {
    "going": [("barrel", 96, "intermediate", 12, 0.13), ("intermediate", 48, "centre", 32, 0.15),
              ("centre", 90, "third", 12, 0.11), ("third", 96, "tourbillon", 12, 0.13)],
    "chronograph": [("tourbillon", 100, "coupling_1", 38, MODULE), ("coupling_1", 38, "coupling_2", 38, MODULE),
                    ("coupling_2", 38, "centre", 100, MODULE)],
    "strike": [("strike_barrel", 84, "strike_1", 8, None), ("strike_1", 48, "strike_2", 7, None),
               ("strike_2", 42, "governor", 6, None)],
    "winding": [("barrel", 84, "crown_idler", 22, None)],
}


def check():
    rows = []
    for train, meshes in trains.items():
        for a, za, b, zb, module in meshes:
            distance = math.dist(arbors[a], arbors[b])
            if module is None:
                module = 2 * distance / (za + zb)
                assert 0.07 <= module <= 0.14, (a, b, module)
            assert abs(apart(module, za, zb) - distance) < 0.005, (a, b, apart(module, za, zb), distance)
            for arbor, teeth in ((a, za), (b, zb)):
                assert math.hypot(*arbors[arbor]) + module * teeth / 2 <= MOVEMENT_RADIUS, (arbor, teeth)
            rows.append((train, a, za, b, zb, module, distance))

    # Rates in turns per hour, sign + is clockwise seen from the front.
    centre = Fraction(1)
    third = -centre * Fraction(90, 12)
    cage = -third * Fraction(96, 12)
    assert cage == 60, "one-minute tourbillon"
    chrono = -cage * Fraction(100, 100)  # three meshes
    assert chrono == -60, "one turn a minute, clockwise from the back"
    intermediate = -centre * Fraction(32, 48)
    barrel = -intermediate * Fraction(12, 96)
    assert Fraction(6) / abs(barrel) == 72, "72 h from six barrel turns"

    fixed, escape_pinion, escape_teeth = 72, 6, 15
    escape_per_minute = Fraction(fixed, escape_pinion)  # relative to the cage
    assert escape_per_minute * escape_teeth * 2 == 21600 / 60, "21 600 beats an hour"

    assert 12 * Fraction(12, 36) * Fraction(10, 40) == 1, "hour hand: 12:1"
    assert abs(apart(0.15, 12, 36) - apart(0.144, 10, 40)) < 0.005
    return rows, apart(0.079, fixed, escape_pinion)


if __name__ == "__main__":
    rows, escape_reach = check()
    for name, (x, y) in arbors.items():
        print(f"{name:15} {x:7.2f} {y:7.2f}")
    for train, a, za, b, zb, module, distance in rows:
        print(f"{train:11} {a:13} {za:3} - {b:12} {zb:3}  m {module:.3f}  d {distance:5.2f}")
    print(f"escape axis {escape_reach:.2f} from the cage axis")
