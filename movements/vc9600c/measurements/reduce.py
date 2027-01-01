"""Turn stored pixel picks (picks.json) into millimetres (exterior.json). No picture is read.

    python3 -B measurements/reduce.py            # rewrite exterior.json
    python3 -B measurements/reduce.py --check    # fail if exterior.json is not what picks.json gives
    python3 -B measurements/reduce.py --selftest # synthetic picks with a planted wrong one

Standard library only. Each face is given in its own view: x right, y up, origin the
central axis, angles in degrees clockwise from 12. The back is as seen from the back.
"""

import json
import math
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
SCALE_SIGMA = 0.015  # relative; common to every length of a face, not in the per-item sigmas
FLOOR_MM = 0.05


def solve(a, b):
    """Gaussian elimination with partial pivoting."""
    n = len(b)
    m = [row[:] + [v] for row, v in zip(a, b)]
    for i in range(n):
        p = max(range(i, n), key=lambda r: abs(m[r][i]))
        m[i], m[p] = m[p], m[i]
        for r in range(i + 1, n):
            f = m[r][i] / m[i][i]
            m[r] = [u - f * v for u, v in zip(m[r], m[i])]
    x = [0.0] * n
    for i in reversed(range(n)):
        x[i] = (m[i][n] - sum(m[i][j] * x[j] for j in range(i + 1, n))) / m[i][i]
    return x


def least_squares(rows, values):
    n = len(rows[0])
    a = [[sum(r[i] * r[j] for r in rows) for j in range(n)] for i in range(n)]
    return solve(a, [sum(r[i] * v for r, v in zip(rows, values)) for i in range(n)])


def fit_circle(points):
    """-> centre x, centre y, radius, rms residual"""
    mx = sum(p[0] for p in points) / len(points)
    my = sum(p[1] for p in points) / len(points)
    q = [(x - mx, y - my) for x, y in points]
    cx, cy, c = least_squares([[2 * x, 2 * y, 1] for x, y in q], [x * x + y * y for x, y in q])
    r = math.sqrt(c + cx * cx + cy * cy)
    rms = math.sqrt(sum((math.hypot(x - cx, y - cy) - r) ** 2 for x, y in q) / len(q))
    return cx + mx, cy + my, r, rms


def fit_ellipse(points):
    """General conic through the points -> centre, semi axes, major axis angle (radians), rms."""
    mx = sum(p[0] for p in points) / len(points)
    my = sum(p[1] for p in points) / len(points)
    k = max(max(abs(x - mx), abs(y - my)) for x, y in points)
    q = [((x - mx) / k, (y - my) / k) for x, y in points]
    # A x2 + B xy + C y2 + D x + E y = 1 (the centre of the points is inside the curve)
    a, b, c, d, e = least_squares([[x * x, x * y, y * y, x, y] for x, y in q], [1] * len(q))
    det = 4 * a * c - b * b
    cx, cy = (b * e - 2 * c * d) / det, (b * d - 2 * a * e) / det
    g = 1 + a * cx * cx + b * cx * cy + c * cy * cy
    half = math.hypot(a - c, b) / 2
    low, high = (a + c) / 2 - half, (a + c) / 2 + half
    major, minor = math.sqrt(g / low), math.sqrt(g / high)
    theta = math.atan2(b, a - c) / 2 + math.pi / 2  # direction of the smaller eigenvalue
    ct, st = math.cos(theta), math.sin(theta)
    res = []
    for x, y in q:
        u, v = (x - cx) * ct + (y - cy) * st, -(x - cx) * st + (y - cy) * ct
        res.append(math.hypot(u, v) * (1 - 1 / math.hypot(u / major, v / minor)))
    rms = math.sqrt(sum(r * r for r in res) / len(res))
    return cx * k + mx, cy * k + my, major * k, minor * k, theta, rms * k


def clock(x, y):
    return math.degrees(math.atan2(x, y)) % 360


def unwrap(angles):
    out = [angles[0]]
    for a in angles[1:]:
        out.append(out[-1] + (a - out[-1] + 180) % 360 - 180)
    return out


def line(xs, ys):
    slope, zero = least_squares([[x, 1] for x in xs], ys)
    rms = math.sqrt(sum((slope * x + zero - y) ** 2 for x, y in zip(xs, ys)) / len(xs))
    return slope, zero, rms


def r3(v):
    if isinstance(v, float):
        return round(v, 3)
    if isinstance(v, dict):
        return {k: r3(x) for k, x in v.items()}
    if isinstance(v, list):
        return [r3(x) for x in v]
    return v


def reduce(picks):
    ref = picks["reference"]
    official = ref["official"]
    pixel = {n: fit_circle(c["pts"]) for n, c in picks["circles"].items()}
    faces = {}
    for f, spec in ref["faces"].items():
        scale = pixel[spec["case_circle"]][2] / (official["case_diameter"] / 2)
        o = spec["origin"]
        origin = picks["points"][o]["px"] if o in picks["points"] else pixel[o][:2]
        faces[f] = (origin[0], origin[1], scale)

    def mm(face, px):
        ox, oy, s = faces[face]
        return ((px[0] - ox) / s, (oy - px[1]) / s)

    def polar(x, y):
        return {"x": x, "y": y, "r": math.hypot(x, y), "angle": clock(x, y)}

    circles = {}
    for name, c in picks["circles"].items():
        f, s = c["face"], faces[c["face"]][2]
        cx, cy, r, rms = pixel[name]
        x, y = mm(f, (cx, cy))
        sigma = max(FLOOR_MM, math.hypot(0.5, rms / math.sqrt(len(c["pts"]))) / s)
        circles[name] = {"face": f, "x": x, "y": y, "radius": r / s, "sigma": sigma, "rms": rms / s, "points": len(c["pts"]), "what": c["what"]}

    ellipses = {}
    for name, e in picks["ellipses"].items():
        f, s = e["face"], faces[e["face"]][2]
        pts = [mm(f, p) for p in e["pts"]]
        cx, cy, major, minor, theta, rms = fit_ellipse(pts)
        ellipses[name] = {"face": f, "x": cx, "y": cy, "semi_major": major, "semi_minor": minor,
                          "major_axis_angle": (90 - math.degrees(theta)) % 180, "rms": rms, "points": len(pts), "what": e["what"]}

    points = {n: {"face": p["face"], **polar(*mm(p["face"], p["px"])), "sigma": max(FLOOR_MM, p["sig_px"] / faces[p["face"]][2]), "what": p["what"]}
              for n, p in picks["points"].items()}
    polygons = {n: {"face": p["face"], "what": p["what"], "vertices": [list(mm(p["face"], q)) for q in p["px"]]} for n, p in picks["polys"].items()}

    def centre(face, name):
        """Centre of a named circle or point, in pixels."""
        return picks["points"][name]["px"] if name in picks["points"] else pixel[name][:2]

    def around(face, about, px):
        c = mm(face, about)
        p = mm(face, px)
        return clock(p[0] - c[0], p[1] - c[1]), math.dist(c, p)

    scales = {}
    for name, sc in picks["scales"].items():
        f = sc["face"]
        about = centre(f, sc["centre"])
        marks = sorted(sc["marks"])
        found = [around(f, about, p) for _, p in marks]
        values = [v for v, _ in marks]
        angles = unwrap([a for a, _ in found])
        slope, zero, rms = line(values, angles)
        x, y = mm(f, about)
        entry = {"face": f, "centre": [x, y], "mark_radius": sum(r for _, r in found) / len(found), "unit": sc["unit"],
                 "deg_per_unit": slope, "angle_of_zero": zero % 360, "rms_deg": rms,
                 "marks": {str(v): a % 360 for v, a in zip(values, angles)}}
        if sc["ends"]:
            entry["ends"] = {str(v): (zero + slope * v) % 360 for v in sc["ends"]}
        scales[name] = entry

    def reading(scale, angle):
        sc = scales[scale]
        period = 360 / abs(sc["deg_per_unit"])
        v = (angle - sc["angle_of_zero"]) / sc["deg_per_unit"]
        lows = [float(k) for k in sc["marks"]]
        mid = (min(lows) + max(lows)) / 2
        return mid + (v - mid + period / 2) % period - period / 2

    hands = {}
    for name, h in picks["hands"].items():
        f = h["face"]
        angle, length = around(f, centre(f, h["centre"]), h["tip"])
        x, y = mm(f, centre(f, h["centre"]))
        entry = {"face": f, "centre": [x, y], "length": length, "width": h["width_px"] / faces[f][2], "angle": angle,
                 "shape": h["shape"], "colour": h["colour"]}
        if h["scale"]:
            entry["scale"] = h["scale"]
            entry["reads"] = reading(h["scale"], angle)
        hands[name] = entry

    markers = {}
    for hour in sorted(int(n.split("_")[1]) for n in picks["points"] if n.startswith("marker_") and n.endswith("_outer")):
        a, b = points[f"marker_{hour}_outer"], points[f"marker_{hour}_inner"]
        length = math.dist((a["x"], a["y"]), (b["x"], b["y"]))
        kind = "marker_long" if length > 1.8 else "marker_short"
        markers[str(hour)] = {**polar((a["x"] + b["x"]) / 2, (a["y"] + b["y"]) / 2), "length": length,
                              "width": picks["widths"][kind]["width_px"] / faces["F"][2], "outer_r": a["r"], "inner_r": b["r"], "kind": kind[7:]}

    def pt(n):
        return points[n]

    def span(a, b):
        return math.dist((pt(a)["x"], pt(a)["y"]), (pt(b)["x"], pt(b)["y"]))

    def middle(a, b):
        return polar((pt(a)["x"] + pt(b)["x"]) / 2, (pt(a)["y"] + pt(b)["y"]) / 2)

    case_r = circles["case_outer"]["radius"]
    controls = {
        "crown": {"angle": 90.0, "diameter": span("crown_top", "crown_bottom"), "outer_r": pt("crown_outer")["x"], "length_beyond_case": pt("crown_outer")["x"] - case_r},
    }
    for which in ("upper", "lower"):
        a, b = f"pusher_{which}_end_a", f"pusher_{which}_end_b"
        m = middle(a, b)
        controls[f"pusher_{which}"] = {"angle": m["angle"], "diameter": span(a, b), "end_r": m["r"], "length_beyond_case": m["r"] - case_r}
    for name in ("flank_piece_left", "flank_lever_right", "slide_LO"):
        a, b = name + "_a", name + "_b"
        m = middle(a, b)
        # the two-lobed slide is picked in the back view; mirror it to the front
        angle = (-m["angle"]) % 360 if pt(a)["face"] == "B" else m["angle"]
        controls[name] = {"angle_front_view": angle, "length": span(a, b), "r": m["r"], "what": pt(a)["what"]}
    screws = [points[n] for n in sorted(points) if n.startswith("screw_")]
    controls["back_screws"] = {"face": "B", "count": len(screws), "circle_radius": sum(s["r"] for s in screws) / len(screws),
                               "angles": sorted(s["angle"] for s in screws)}

    lug = polygons["lug_upper_left"]["vertices"]
    back_between = pt("back_lug_inner_right")["x"] - pt("back_lug_inner_left")["x"]
    front_between = pt("lug_inner_right")["x"] - lug[0][0]
    lugs = {"between_front": front_between, "between_back": back_between, "between": (front_between + back_between) / 2,
            "tip_to_tip": pt("lug_tip_top")["y"] - pt("lug_tip_bottom")["y"],
            "outer_half_width": max(-x for x, _ in lug), "outline_upper_left": lug,
            "note": "the other three lugs are taken as mirror images"}

    moon = circles["moon_disc"]
    ms = circles["moon_scale"]
    equator = (pt("earth_equator_left"), pt("earth_equator_right"))
    readings = {
        "hour_hand_hours": hands["hour"]["angle"] / 30,
        "minute_hand_minutes": hands["minute"]["angle"] / 6,
        "date": hands["date"]["reads"],
        "week": hands["week"]["reads"],
        "zone_24h": hands["zone_hour"]["reads"],
        "zone_minutes": hands["zone_minute"]["reads"],
        "moon_age_days": reading("minute_moon_age", clock(moon["x"] - ms["x"], moon["y"] - ms["y"])),
        "equation_minutes": hands["equation"]["reads"],
        "culmination_minutes_past_12h": hands["culmination"]["reads"],
        "height_deg": hands["height"]["reads"],
        "declination_deg": hands["declination"]["reads"],
        "earth_equator_tilt_deg": math.degrees(math.atan2(equator[0]["y"] - equator[1]["y"], equator[1]["x"] - equator[0]["x"])),
        "sunrise_hours": reading("sunrise", pt("sunrise_marker")["angle"]),
        "sunset_hours": reading("sunset", pt("sunset_marker")["angle"]),
        "day_length_hours": reading("day_length", pt("day_length_marker")["angle"]),
        "sun_disc_angle": pt("sun_position_disc")["angle"],
        "chrono_left_seconds": hands["chrono_left"]["reads"],
        "chrono_right_seconds": hands["chrono_right"]["reads"],
        "green_triangle_hours": hands["green_triangle"]["reads"],
    }
    # the counter disc turns under the fixed red index at 12 of the back view
    cd = circles["counter_disc"]
    index = pt("red_triangle_back")
    readings["counter_minutes"] = reading("back_counter", clock(index["x"] - cd["x"], index["y"] - cd["y"]))

    arcs = {}
    for name, a, b in (("day_length_red_line", "day_length_line_start", "day_length_line_end"), ("sunrise_yellow", "sunrise_arc_start", "sunrise_arc_end"),
                       ("sunset_yellow", "sunset_arc_start", "sunset_arc_end")):
        arcs[name] = {"face": "F", "from_angle": pt(a)["angle"], "to_angle": pt(b)["angle"], "radius": (pt(a)["r"] + pt(b)["r"]) / 2}
    for name, a, b in (("reserve_red", "reserve_red_start", "reserve_red_green"), ("reserve_green", "reserve_red_green", "reserve_green_end")):
        arcs[name] = {"face": "B", "from_angle": pt(a)["angle"], "to_angle": pt(b)["angle"], "radius": (pt(a)["r"] + pt(b)["r"]) / 2}

    profile = side_profile(picks["profile"], circles["back_case_outer"]["radius"], controls["back_screws"]["circle_radius"], official)
    colours = {n: {"face": c["face"], "hex": "#%02x%02x%02x" % tuple(c["rgb"])} for n, c in picks["colours"].items()}

    return r3({
        "frame": "mm; x right, y up, origin the central axis of the face shown; angles clockwise from 12; face B is the back seen from the back",
        "official": official,
        "scale": {f: {"px_per_mm": faces[f][2], "relative_sigma": SCALE_SIGMA, "picture": ref["faces"][f]["picture"]} for f in faces},
        "circles": circles,
        "ellipses": ellipses,
        "points": points,
        "polygons": polygons,
        "scales": scales,
        "arcs": arcs,
        "hands": hands,
        "markers": markers,
        "controls": controls,
        "lugs": lugs,
        "profile": profile,
        "colours": colours,
        "readings": readings,
        "texts": picks["texts"],
        "fonts": picks["fonts"],
        "notes": picks["notes"],
    })


def side_profile(p, back_radius, screw_radius, official):
    """Heights along the case side, from a view turned about a near-vertical axis.

    The back screws lie on a circle; its ellipse in the picture gives the turn and the
    scale, and a step in depth then shows as a sideways shift."""
    _, _, major, minor, _, rms = fit_ellipse(p["screws"])
    yaw = math.acos(minor / major)
    px_per_mm = major / screw_radius
    step = px_per_mm * math.sin(yaw)
    shifts = [[(row["x"][i + 1] - row["x"][i]) / step for row in p["rows"]] for i in range(len(p["edges"]) - 1)]
    heights = [sum(s) / len(s) for s in shifts]
    side = sum(heights)
    return {"picture": p["picture"], "yaw_deg": math.degrees(yaw), "ellipse_rms_px": rms,
            "segments": [{"from": p["edges"][i], "to": p["edges"][i + 1], "height": h} for i, h in enumerate(heights)],
            "side_height": side, "crystals_and_back_protrusion": official["case_height"] - side, "sigma": 0.8}


def dumps(data, depth=0):
    if isinstance(data, dict) and depth < 2:
        pad = " " * (depth + 1)
        return "{\n" + ",\n".join(pad + json.dumps(k) + ": " + dumps(v, depth + 1) for k, v in data.items()) + "\n" + " " * depth + "}"
    return json.dumps(data, ensure_ascii=False)


def selftest():
    ring = [[100 + 50 * math.cos(a / 5), 80 + 50 * math.sin(a / 5)] for a in range(31)]
    cx, cy, r, rms = fit_circle(ring)
    assert abs(cx - 100) < 1e-6 and abs(cy - 80) < 1e-6 and abs(r - 50) < 1e-6 and rms < 1e-6
    oval = [[10 + 40 * math.cos(a / 5) * 0.8 - 30 * math.sin(a / 5) * 0.6, 40 * math.cos(a / 5) * 0.6 + 30 * math.sin(a / 5) * 0.8] for a in range(31)]
    ex, ey, major, minor, theta, erms = fit_ellipse(oval)
    assert abs(ex - 10) < 1e-6 and abs(ey) < 1e-6 and abs(major - 40) < 1e-6 and abs(minor - 30) < 1e-6 and erms < 1e-6
    assert abs(math.degrees(theta) % 180 - math.degrees(math.atan2(0.6, 0.8))) < 1e-6
    wrong = ring[:]
    wrong[3] = [wrong[3][0] + 5, wrong[3][1]]
    assert fit_circle(wrong)[3] > 0.5, "a planted wrong pick must raise the residual"
    picks = load()
    before = reduce(picks)
    picks["hands"]["minute"]["tip"][0] += 20
    assert reduce(picks)["readings"]["minute_hand_minutes"] != before["readings"]["minute_hand_minutes"]
    print("selftest passed")


def load():
    return json.loads((HERE / "picks.json").read_text())


if __name__ == "__main__":
    if "--selftest" in sys.argv:
        selftest()
    else:
        text = dumps(reduce(load())) + "\n"
        target = HERE / "exterior.json"
        if "--check" in sys.argv:
            ok = target.exists() and target.read_text() == text
            print("exterior.json matches picks.json" if ok else "exterior.json differs from picks.json")
            sys.exit(0 if ok else 1)
        target.write_text(text)
