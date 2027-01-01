"""Turn stored pick coordinates into millimetres: exterior.json.

    python -B measurements/reduce.py             # print the summary
    python -B measurements/reduce.py --write     # also rewrite exterior.json
    python -B measurements/reduce.py --selftest  # synthetic watch, with a planted fault

Needs numpy only. picks.json holds, for every picture, its homography onto the
straight-on maker render of the same face and the picked pixel coordinates; no
picture is read. x is to the right seen from that face, y is up, origin the dial
centre. Values are estimates; see README.md.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
PICK_MM = 0.04          # edge and feature definition, any picture
SCALE_REL = 0.007       # common scale: case circle against movement circle
FLOOR_MM = 0.05

AXES = {
    # name: (face, feature names whose position is that axis)
    "centre": ("F", ["hands_arbor"]),
    "alarm24": ("F", ["h24_hub", "h24_rim", "h24_hash_outer", "h24_hash_inner"]),
    "dateTime": ("F", ["date_hub", "date_rim", "date_inner"]),
    "reserveMouvement": ("F", ["prMouvement_hub"]),
    "reserveSonnerie": ("F", ["prSonnerie_hub"]),
    "strikeMode": ("F", ["pivot_SGP"]),
    "crownPosition": ("F", ["pivot_RAH"]),
    "hour24": ("B", ["top_hub", "top_rim", "top_track_inner", "top_numband_inner"]),
    "day": ("B", ["day_hub", "day_rim", "day_inner"]),
    "month": ("B", ["month_hub", "month_rim", "month_inner"]),
    "dateCalendar": ("B", ["date_hub_cal", "date_rim_cal", "date_inner_cal"]),
    "yearWheelLeft": ("B", ["arbor_yearL"]),
    "yearWheelRight": ("B", ["arbor_yearR"]),
}
RINGS = {
    "case_outer": "F", "bezel_step": "F", "crystal_opening": "F", "minute_outer": "F", "minute_inner": "F",
    "h24_rim": "F", "h24_hash_outer": "F", "h24_hash_inner": "F", "date_rim": "F", "date_inner": "F",
    "case_outer_cal": "B", "dial_opening_cal": "B", "top_rim": "B", "top_track_inner": "B",
    "top_numband_inner": "B", "day_rim": "B", "day_inner": "B", "month_rim": "B", "month_inner": "B",
    "date_rim_cal": "B", "date_inner_cal": "B",
}


def fit_circle(points):
    p = np.asarray(points, float)
    a = np.c_[2 * p, np.ones(len(p))]
    (cx, cy, c), *_ = np.linalg.lstsq(a, (p**2).sum(1), rcond=None)
    return cx, cy, math.sqrt(c + cx * cx + cy * cy)


def apply_h(h, px):
    q = np.asarray(h, float) @ np.array([px[0], px[1], 1.0])
    return q[:2] / q[2]


class Data:
    def __init__(self, picks):
        self.p = picks
        self.ref = picks["reference"]

    def view(self, name):
        return self.p["views"].get(name) or self.p["movement"][name]

    def mm(self, view, px):
        """Picture pixel -> millimetres on the face of that view."""
        v = self.view(view)
        if "H" in v:
            x, y = apply_h(v["H"], px)
            cx, cy = self.ref["front_centre_px" if v["side"] == "F" else "back_centre_px"]
            s = self.ref["ppmm"]
        else:
            x, y = px
            (cx, cy), s = v["centre"], v["ppmm"]
        return np.array([(x - cx) / s, (cy - y) / s])

    def sigma(self, view):
        v = self.view(view)
        if "H" not in v:
            return math.hypot(PICK_MM, 0.5 / v["ppmm"])
        pick = 0.7 / v["picture_ppmm"]
        reg = 0.7 * v["reg_rms_px"] / self.ref["ppmm"]
        return math.sqrt(PICK_MM**2 + pick**2 + reg**2)

    def observations(self, names):
        """[(shot, view, feature, value, sigma)] with value = (x, y) or (x, y, r)."""
        out = []
        for o in self.p["observations"]:
            if o["f"] not in names:
                continue
            v = self.view(o["view"])
            if o["kind"] == "point":
                val = self.mm(o["view"], o["px"])
            else:
                cx, cy, r = fit_circle([self.mm(o["view"], q) for q in o["pts"]])
                val = np.array([cx, cy, r])
            out.append((v["shot"], o["view"], o["f"], val, self.sigma(o["view"])))
        return out


def combine(obs, index):
    """Combine one coordinate: average inside a shot, then weight the shots.

    Returns value, sigma, reduced chi2 between shots, views, and the views more
    than 3 of their own sigmas (and 0.15 mm) from the result. Outlying shots are
    down-weighted (Huber), never dropped, and always listed."""
    shots = {}
    for shot, view, _f, val, sig in obs:
        shots.setdefault(shot, []).append((val[index], sig, view))
    values, sigmas = [], []
    for items in shots.values():
        w = np.array([1 / s**2 for _v, s, _n in items])
        values.append(float(np.average([v for v, _s, _n in items], weights=w)))
        # pictures of one shot are not independent: no gain beyond the best one
        sigmas.append(min(s for _v, s, _n in items))
    values, sigmas = np.array(values), np.array(sigmas)
    mean = float(np.median(values))
    for _ in range(30):
        u = np.abs(values - mean) / sigmas
        w = np.minimum(1.0, 2.0 / np.maximum(u, 1e-9)) / sigmas**2
        mean = float(np.average(values, weights=w))
    fit = math.sqrt(1 / w.sum())
    n = len(values)
    chi = float((((values - mean) / sigmas) ** 2).sum() / (n - 1)) if n > 1 else 0.0
    sig = max(FLOOR_MM, fit * math.sqrt(max(1.0, min(chi, 25.0))))
    views = sorted({view for _s, view, *_ in obs})
    out = sorted(
        {
            f"{view}:{f}={val[index]:.2f}"
            for _s, view, f, val, s in obs
            if abs(val[index] - mean) > max(0.15, 3 * s)
        }
    )
    return mean, sig, chi, views, out


def entry(obs, keys, cls="photo"):
    res = {}
    chi_max, views, outliers = 0.0, [], []
    for i, k in enumerate(keys):
        mean, sig, chi, views, out = combine(obs, i)
        res[k] = round(mean, 3)
        res["sigma_" + k] = round(sig, 3)
        chi_max = max(chi_max, chi)
        outliers += [f"{k} {o}" for o in out]
    res["shots"] = len({o[0] for o in obs})
    res["views"] = views
    res["class"] = cls
    if chi_max > 4:
        res["chi2"] = round(chi_max, 1)
    if outliers:
        res["outliers"] = outliers
    return res


def length(a, b, s):
    return float(np.hypot(a[0] - b[0], a[1] - b[1]) / s)


def rel(px, face, ref):
    cx, cy = ref["front_centre_px" if face == "F" else "back_centre_px"]
    return [round((px[0] - cx) / ref["ppmm"], 2), round((cy - px[1]) / ref["ppmm"], 2)]


def manual_features(picks):
    ref, m = picks["reference"], picks["manual"]
    s = ref["ppmm"]
    out = {"hands": {}, "arcs": {}, "boxes": {}, "moon": {}}
    for name, h in m["hands"].items():
        dx, dy = h["tip"][0] - h["hub"][0], h["hub"][1] - h["tip"][1]
        out["hands"][name] = {
            "face": h["face"],
            "length": round(math.hypot(dx, dy) / s, 2),
            "sigma_length": 0.15,
            "shape": h["shape"],
            "profile_r_width": [[round(r / s, 2), round(w / s, 2)] for r, w in h["profile"]],
            "angle_in_picture_deg_clockwise_from_12": round(math.degrees(math.atan2(dx, dy)) % 360, 1),
            "views": ["grF" if h["face"] == "F" else "grB"],
            "class": "photo",
        }
    for name, a in m["arcs"].items():
        c = a["pivot"]
        res = {"face": a["face"], "class": "photo", "sigma": 0.15}
        for key in ("outer", "inner"):
            res[key + "_radius"] = round(float(np.mean([length(p, c, s) for p in a[key]])), 2)
        res.update(from_bearing_deg=7.5, to_bearing_deg=171.5, segments=10)
        out["arcs"][name] = res
    mouv = out["arcs"]["reserveMouvement"]
    out["arcs"]["reserveSonnerie"] = dict(mouv, from_bearing_deg=352.5, to_bearing_deg=188.5, note="mirror image, read by eye")
    for name, (face, x0, y0, x1, y1) in m["boxes"].items():
        x, y = rel([(x0 + x1) / 2, (y0 + y1) / 2], face, ref)
        out["boxes"][name] = {"face": face, "x": x, "y": y, "width": round((x1 - x0) / s, 2),
                              "height": round((y1 - y0) / s, 2), "sigma": 0.1, "class": "photo"}
    for name, t in m["rect_tilted"].items():
        x, y = rel(t["centre"], t["face"], ref)
        out["boxes"][name] = {"face": t["face"], "x": x, "y": y, "length": round(t["length"] / s, 2),
                              "width": round(t["width"] / s, 2),
                              "axis_deg_clockwise_from_horizontal": t["axis_deg_clockwise_from_horizontal"],
                              "sigma": 0.15, "class": "photo"}
    moon = m["moon"]
    top = rel(moon["aperture_top"], "F", ref)
    ends = [rel(p, "F", ref) for p in moon["aperture_ends"]]
    out["moon"] = {
        "aperture_top": top,
        "aperture_ends": ends,
        "hump_centres": [rel(p, "F", ref) for p in moon["hump_centres"]],
        "hump_radius": round(moon["hump_radius"] / s, 2),
        "moon_centre_in_picture": rel(moon["moon_centre"], "F", ref),
        "moon_radius": round(moon["moon_radius"] / s, 2),
        "disc_radius_movement_render": round(189.6 / (ref["movement_circle_px"] * 2 / ref["movement_mm"]), 2),
        "sigma": 0.1,
        "class": "photo",
    }
    cross = {}
    for name, (face, a, b) in m["radii_points"].items():
        cross[name] = round(length(a, b, s) / 2, 2)
    out["leap_cross_half_length"] = cross
    return out


def side_profile(picks):
    """Case of revolution from the two side elevations: radius against z."""
    side, s = picks["manual"]["side"], picks["reference"]["side_ppmm"]
    prof = {}
    for name in ("view3h", "view9h"):
        v = side[name]
        sign = 1 if v["time_is"] == "right" else -1
        prof[name] = sorted(
            [round(sign * (x - v["knurl_mid_x"]) / s, 2), round((y1 - y0) / 2 / s, 2)] for x, y0, y1 in v["columns"]
        )
    z_of = lambda view, x: (1 if side[view]["time_is"] == "right" else -1) * (x - side[view]["knurl_mid_x"]) / s
    controls = {}
    for name, (view, (x, y), (w, h)) in side["controls"].items():
        dy = (side[view]["axis_y"] - y) / s
        controls[name] = {
            "flank": "3 o'clock" if view == "view3h" else "9 o'clock",
            "y": round(dy, 2),
            "z": round(z_of(view, x), 2),
            "size_z": round(w / s, 2),
            "size_y": round(h / s, 2),
            "sigma": 0.4,
            "class": "photo",
        }
    knurl = []
    for view, bands in side["knurl_x"].items():
        for a, b in bands:
            z = sorted([z_of(view, a), z_of(view, b)])
            knurl.append({"view": view, "z_from": round(z[0], 2), "z_to": round(z[1], 2)})
    ends = {"time": [], "calendar": [], "calendar_without_dome": []}
    for view in ("view3h", "view9h"):
        xs = [x for x, _a, _b in side[view]["columns"]]
        zs = [z_of(view, x) for x in xs]
        left_right = (694, 1219) if view == "view3h" else (701, 1225)
        a, b = sorted(z_of(view, x) for x in left_right)
        ends["time"].append(b)
        ends["calendar"].append(a)
        ends["calendar_without_dome"].append(z_of(view, side["dome_start"][view]))
        assert zs
    end = {k: round(float(np.mean(v)), 2) for k, v in ends.items()}
    thickness = {
        "official": 16.07,
        "measured_to_dome_apex": round(end["time"] - end["calendar"], 2),
        "measured_without_calendar_dome": round(end["time"] - end["calendar_without_dome"], 2),
        "sigma": 0.25,
        "class": "official, photo",
    }
    return {"z_ends": end, "thickness": thickness, "knurled_rings": knurl, "profile_z_radius": prof,
            "controls": controls, "sigma_profile": 0.25, "lug_outline_3h_z_y": lug_outline(picks)}


def lug_outline(picks):
    """Upper and lower lug pod seen from 3 o'clock: closed polygons of (z, y)."""
    side, s = picks["manual"]["side"], picks["reference"]["side_ppmm"]
    v = side["view3h"]
    sign = 1 if v["time_is"] == "right" else -1
    return {
        "pods": [[[round(sign * (x - v["knurl_mid_x"]) / s, 2), round((v["axis_y"] - y) / s, 2)] for x, y in pod]
                 for pod in picks["manual"]["lug_side_outline_3h"]],
        "sigma": 0.5,
        "views": ["view3h"],
        "class": "photo",
    }


EVEN_DOTS = "dot at each even day"
SCALES = {
    # read clockwise from the top; orientation "radial" = tops outward above, toward the axis below
    "hourNumerals": {"face": "F", "items": [str(i) for i in (12, *range(1, 12))], "orientation": "upright"},
    "minuteTrack": {"face": "F", "items": "60 blocks", "orientation": "radial"},
    "alarm24": {"face": "F", "items": ["24", *map(str, range(2, 24, 2))], "fine": "96 quarter-hour boxes",
                "orientation": "radial"},
    "dateRing": {"face": "F and B", "items": [str(i) for i in range(1, 32, 2)], "between": EVEN_DOTS,
                 "places": 31, "top": "between 31 and 1", "orientation": "radial"},
    "strikeMode": {"face": "F", "items": ["S", "G", "P"]},
    "crownPosition": {"face": "F", "items": ["R", "A", "H"]},
    "hour24": {"face": "B", "items": ["24", *map(str, range(2, 24, 2))], "top": "12, 24 at the bottom",
               "between": "dots", "fine": "60 minute strokes, long every 5", "orientation": "radial"},
    "day": {"face": "B", "items": ["LUN", "MAR", "MER", "JEU", "VEN", "SAM", "DIM"], "between": "dots",
            "orientation": "radial"},
    "month": {"face": "B", "items": ["JAN", "dot", "MAR", "dot", "MAI", "dot", "JUI", "dot", "SEP", "dot", "NOV", "dot"],
              "orientation": "radial"},
    "leapYear": {"face": "B", "items": ["1 upper right", "2 lower right", "3 lower left", "4 upper left"],
                 "orientation": "upright"},
    "year": {"face": "B", "items": "four digits in one window", "orientation": "upright"},
    "reserves": {"face": "F", "items": "10 blocks each; MOUVEMENT, SONNERIE", "top": "full"},
}


def reduce(picks):
    d = Data(picks)
    axes, rings, points = {}, {}, {}
    for name, (face, feats) in AXES.items():
        obs = d.observations(feats)
        if obs:
            axes[name] = dict(face=face, **entry(obs, ["x", "y"]))
    for name, face in RINGS.items():
        obs = [o for o in d.observations([name]) if len(o[3]) == 3]
        if obs:
            rings[name] = dict(face=face, **entry(obs, ["x", "y", "r"]))
    used = {f for _face, feats in AXES.values() for f in feats} | set(RINGS)
    for name in sorted({o["f"] for o in picks["observations"]} - used):
        obs = d.observations([name])
        x = entry(obs, ["x", "y"])
        face = d.view(obs[0][1])["side"]
        # radius and bearing about the axis the print belongs to
        owner = {"num": "centre", "h24": "alarm24", "date_print": "dateTime", "date_cal_print": "dateCalendar", "top_": "hour24",
                 "day_": "day", "month": "month", "leap": "dateCalendar"}
        axis = next((a for k, a in owner.items() if name.startswith(k)), None)
        if axis:
            dx, dy = x["x"] - axes[axis]["x"], x["y"] - axes[axis]["y"]
            x["about"] = axis
            x["radius"] = round(math.hypot(dx, dy), 2)
            x["bearing_deg"] = round(math.degrees(math.atan2(dx, dy)) % 360, 1)
        points[name] = dict(face=face, **x)
    hour_ring = [points[f"num{i}"]["radius"] for i in (1, 2, 3, 4, 5, 7, 8, 9, 10, 11) if f"num{i}" in points]
    return {
        "unit": "mm",
        "coordinates": "x right seen from that face, y up, origin the dial centre; z out of the time face from the "
                       "mid-plane of the two knurled rings",
        "scale": {"picture_px_per_mm": picks["reference"]["ppmm"], "relative_sigma": SCALE_REL,
                  "note": "common to every in-plane length and not included in the sigmas below"},
        "axes": axes,
        "rings": rings,
        "points": points,
        "hour_numeral_radius": {"r": round(float(np.mean(hour_ring)), 2), "sigma": 0.15, "class": "photo"},
        "scales": {k: dict(v, **{"class": "photo"}) for k, v in SCALES.items()},
        **manual_features(picks),
        "case": dict(side_profile(picks), front_outline_px=picks["manual"]["front_outline"],
                     **front_case(picks)),
    }


def front_case(picks):
    ref, o = picks["reference"], picks["manual"]["front_outline"]
    s = ref["ppmm"]
    cx, cy = ref["front_centre_px"]
    top, bot = o["lug_pod_top"], o["lug_pod_bottom"]
    mean = lambda a: round(float(np.mean(a)) / s, 2)
    return {
        "diameter": {"official": 47.7, "class": "official"},
        "lug_width": {"value": mean([t["strap_x"][1] - t["strap_x"][0] for t in (top, bot)]), "sigma": 0.4, "class": "photo"},
        "lug_outer_width": {"value": mean([t["outer_x"][1] - t["outer_x"][0] for t in (top, bot)]), "sigma": 0.3, "class": "photo"},
        "lug_to_lug": {"value": round((bot["tip_y"] - top["tip_y"]) / s, 1), "sigma": 2.0, "class": "photo"},
        "crown": {"diameter": round((o["crown_y"][1] - o["crown_y"][0]) / s, 2),
                  "axis_below_centre": round((sum(o["crown_y"]) / 2 - cy) / s, 2),
                  "knurl_from_to_x": [round((o["crown_x"][i] - cx) / s, 2) for i in (0, 1)],
                  "end_x": round((o["crown_x"][2] - cx) / s, 2), "teeth": {"value": 28, "class": "inferred"},
                  "sigma": 0.2, "class": "photo"},
    }


def selftest():
    """Known mm positions seen by three cameras, one of them wrong."""
    truth = np.array([0.0, 8.6])
    ref = {"front_centre_px": [957, 1277], "back_centre_px": [953, 1271], "ppmm": 31.3}
    ref_px = [957 + truth[0] * 31.3, 1277 - truth[1] * 31.3]

    def run(fault):
        views, obs = {}, []
        for i, (angle, scale) in enumerate([(0.0, 1.0), (0.3, 0.45), (-0.2, 2.0), (1.0, 0.8)]):
            h = np.array([[scale * math.cos(angle), -scale * math.sin(angle), 40.0],
                          [scale * math.sin(angle), scale * math.cos(angle), -15.0], [1e-5, 0, 1.0]])
            px = apply_h(np.linalg.inv(h), ref_px)
            if fault and i == 3:
                px = apply_h(np.linalg.inv(h), [ref_px[0] + 2.0 * 31.3, ref_px[1]])
            views[f"v{i}"] = {"side": "F", "shot": f"s{i}", "H": h.tolist(), "picture_ppmm": 15, "reg_rms_px": 1}
            obs.append({"f": "p", "view": f"v{i}", "kind": "point", "px": px.tolist()})
        d = Data({"views": views, "movement": {}, "observations": obs, "reference": ref})
        return entry(d.observations(["p"]), ["x", "y"])

    good, bad = run(False), run(True)
    assert abs(good["x"] - truth[0]) < 1e-6 and abs(good["y"] - truth[1]) < 1e-6, good
    assert "outliers" not in good, good
    assert any("v3" in o for o in bad.get("outliers", [])), "a 2 mm wrong pick must be reported"
    assert abs(bad["x"] - truth[0]) < 0.25 and bad["sigma_x"] > good["sigma_x"], bad
    circle = [[3 + 2 * math.cos(t), -1 + 2 * math.sin(t)] for t in np.linspace(0, 6, 9)]
    assert np.allclose(fit_circle(circle), (3, -1, 2))
    print("selftest passed")


def main():
    if "--selftest" in sys.argv:
        return selftest()
    picks = json.loads((HERE / "picks.json").read_text())
    out = reduce(picks)
    for group in ("axes", "rings"):
        print(group)
        for k, v in out[group].items():
            r = f" r {v['r']:6.2f}+-{v['sigma_r']:.2f}" if "r" in v else ""
            print(f"  {k:18s} {v['x']:7.2f}+-{v['sigma_x']:.2f} {v['y']:7.2f}+-{v['sigma_y']:.2f}{r}  "
                  f"shots {v['shots']} chi {v.get('chi2', '')} out {len(v.get('outliers', []))}")
    print("points")
    for k, v in out["points"].items():
        print(f"  {k:18s} {v['x']:7.2f} {v['y']:7.2f} +-{max(v['sigma_x'], v['sigma_y']):.2f} r {v.get('radius', '')} "
              f"b {v.get('bearing_deg', '')} shots {v['shots']} out {len(v.get('outliers', []))}")
    print("case", out["case"]["thickness"], out["case"]["z_ends"], out["case"]["crown"], out["case"]["lug_width"])
    if "--write" in sys.argv:
        (HERE / "exterior.json").write_text(json.dumps(out, indent=1) + "\n")


if __name__ == "__main__":
    main()
