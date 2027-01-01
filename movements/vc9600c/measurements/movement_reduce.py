#!/usr/bin/env python3
"""Turn movement_picks.json into movement.json.

Usage: movement_reduce.py [--overlay PICTURE_DIR OUT_DIR]

Base movement: two perspective cameras (ablo_14, ablo_11) and the straight-on view through the
sky disc are solved together from shared jewels and screws. Module: one camera, solved from the
12, 3 and 9 o'clock arbors and the plate edge. Each pick is then cast onto its assumed height.
--overlay redraws the items on the pictures so the result can be checked by eye; do not commit
the output, the pictures belong to their owners.
"""
import json
import sys
from pathlib import Path

import numpy as np
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation

HERE = Path(__file__).parent
PICKS = json.loads((HERE / "movement_picks.json").read_text())
S = PICKS["back_scale_px_per_mm"]
BACK_CENTRE = np.array(PICKS["back_centre_px"], float)
MODULE_RADIUS = 18.0
CENTRE = {"a14": (1000, 667), "e11": (1000, 667), "module": (1050, 700)}


def project(cam, points, view):
    rot, t, f = cam[:3], cam[3:6], np.exp(cam[6])
    q = Rotation.from_rotvec(rot).apply(np.atleast_2d(points)) + t
    return f * q[:, :2] / q[:, 2:] + CENTRE[view]


def cast(cam, uv, z, view):
    """Points on the plane Z = z seen at pixels uv."""
    uv = np.atleast_2d(np.asarray(uv, float))
    r = Rotation.from_rotvec(cam[:3]).as_matrix()
    d = np.c_[(uv - CENTRE[view]) / np.exp(cam[6]), np.ones(len(uv))] @ r
    o = -r.T @ cam[3:6]
    return (o + d * ((z - o[2]) / d[:, 2:]))[:, :2]


def back_to_mm(px):
    return (np.asarray(px, float) - BACK_CENTRE) / S * (1, -1)


def solve(residual, start, scale):
    return least_squares(residual, start, loss="soft_l1", x_scale=scale, max_nfev=400)


def start_camera(view, points, pixels, tilts, turns, focal=6000):
    fits = []
    for tilt in tilts:
        for turn in turns:
            rot = Rotation.from_euler("x", tilt, degrees=True) * Rotation.from_euler("z", turn, degrees=True)
            start = np.r_[rot.as_rotvec(), 0, 0, 260, np.log(focal)]
            fits.append(solve(lambda p: np.r_[(project(p, points, view) - pixels).ravel() / 10,
                                              (p[6] - np.log(focal)) * 3],
                              start, [1, 1, 1, 10, 10, 100, 0.3]))
    return min(fits, key=lambda f: f.cost).x


def solve_base():
    matches = PICKS["correspondences"]
    names = list(matches)
    starts = {}
    for view in ("a14", "e11"):
        known = [m for m in matches.values() if m["back"] and m[view]]
        points = np.c_[back_to_mm([m["back"] for m in known]), np.zeros(len(known))]
        starts[view] = start_camera(view, points, np.array([m[view] for m in known]), [140], range(0, 360, 30))
    xyz = np.array([[*(back_to_mm(m["back"]) if m["back"] else cast(starts["a14"], m["a14"], 0, "a14")[0]), 0]
                    for m in matches.values()])
    stem = PICKS["stem_a14"]

    def residual(q, detail=False):
        cams = {"a14": q[:7], "e11": q[7:14]}
        pts = q[14:-3].reshape(-1, 3)
        out, errors = [], []
        for i, name in enumerate(names):
            m = matches[name]
            if m["back"]:
                out += list((pts[i, :2] - back_to_mm(m["back"])) * S / 6)
            for view, sigma in (("a14", 3), ("e11", 5)):
                if m[view]:
                    d = project(cams[view], pts[i], view)[0] - m[view]
                    out += list(d / sigma)
                    errors.append(np.hypot(*d))
            out.append(pts[i, 2] / 1.5)  # heights are weakly held near the bridge faces
        out += [(q[6] - np.log(6000)) / 0.3, (q[13] - np.log(6000)) / 0.5]
        # The stem lies on the 3 o'clock line through the centre arbor.
        for x, px in zip(q[-3:-1], stem):
            out += list((project(q[:7], (x, 0, q[-1]), "a14")[0] - px) / 4)
        out.append(q[-1] / 2)
        return np.array(errors) if detail else np.array(out)

    start = np.r_[starts["a14"], starts["e11"], xyz.ravel(), -22, -19, 0]
    q = solve(residual, start, "jac").x
    errors = residual(q, detail=True)
    points = dict(zip(names, q[14:-3].reshape(-1, 3)))
    return {"a14": q[:7], "e11": q[7:14]}, points, float(np.sqrt(np.mean(errors**2)))


def solve_module():
    axes = {"12": (0, 10.3, 0), "3": (8.85, 0, 0), "9": (-8.85, 0, 0)}
    points = np.array(list(axes.values()), float)
    pixels = np.array([PICKS["module_axes"][k] for k in axes], float)
    rim = np.array(PICKS["module_rim"], float)
    first = start_camera("module", points, pixels, [140, 180, 220], range(-60, 61, 30))

    def residual(q):
        scaled = points * (q[7], q[7], 1)
        return np.r_[(project(q[:7], scaled, "module") - pixels).ravel() / 8,
                     (np.hypot(*cast(q[:7], rim, 0, "module").T) - MODULE_RADIUS) / 0.25,
                     (q[7] - 1) / 0.06, (q[6] - np.log(6000)) / 0.4]

    q = solve(residual, np.r_[first, 1], [1, 1, 1, 10, 10, 100, 0.3, 0.1]).x
    edge = np.hypot(*cast(q[:7], rim, 0, "module").T) - MODULE_RADIUS
    return q[:7], float(np.sqrt(np.mean(edge**2)))


def fit_circle(points):
    centre = points.mean(0)
    start = [*centre, np.hypot(*(points - centre).T).mean()]
    return least_squares(lambda p: np.hypot(*(points - p[:2]).T) - p[2], start).x


def model_z(item):
    """Height in the model frame: 0 at the movement's back face, 10.96 at the module's front."""
    if item["view"] == "module":
        return {"wheel": 9.6, "lever": 10.2, "pin": 10.9, "outline": 8.5, "post": 10.9}.get(item["kind"], 10.6)
    return min(max(0.7 - item["z"], 0), 8.16)


def reduce():
    cams, points, rms = solve_base()
    cams["module"], edge_rms = solve_module()
    items = []
    for item in PICKS["items"]:
        view = item["view"]
        module = view == "module"
        if view == "back":
            xy = back_to_mm(item["px"])
        else:
            xy = cast(cams[view], item["px"], 0 if module else item["z"], view)
        if not module:
            xy = xy * (-1, 1)  # back view to the front frame
        out = dict(id=item["id"], side="module" if module else "back", kind=item["kind"])
        if item["kind"] in ("wheel", "disc", "arc") and len(xy) > 2:
            *centre, radius = fit_circle(xy)
            out.update(x=centre[0], y=centre[1], r=radius)
        elif item["kind"] in ("jewel", "screw", "post", "pin", "column_wheel"):
            out.update(x=xy[0, 0], y=xy[0, 1], r=item["r"])
        else:
            out.update(x=xy[:, 0].mean(), y=xy[:, 1].mean(), outline=[[round(float(v), 2) for v in p] for p in xy])
            if "r" in item:
                out["r"] = item["r"]
        rho = np.hypot(out["x"], out["y"])
        if module:
            u = np.hypot(0.5, 0.04 * rho)
        elif view == "back":
            u = 0.3
        else:
            u = np.sqrt(0.15**2 + (0.68 * item["uz"]) ** 2 + (0.02 * rho) ** 2)
        out.update(z=model_z(item), u=u, function=item["function"], confidence=item["confidence"])
        for key in ("cap", "teeth", "teeth_u", "arms"):
            if item.get(key) is not None:
                out[key] = item[key]
        items.append({k: round(float(v), 2) if isinstance(v, (float, np.floating)) else v for k, v in out.items()})
    shared = {n: [round(float(-p[0]), 2), round(float(p[1]), 2), round(float(0.7 - p[2]), 2)] for n, p in points.items()}
    tourbillon = next(i for i in items if i["id"] == "fixed_fourth")
    return cams, dict(
        frame="mm; x right and y up seen from the front dial; z 0 at the back face of the movement",
        fit=dict(base_reprojection_rms_px=round(rms, 2), module_edge_rms_mm=round(edge_rms, 2),
                 points=len(shared), module_radius_assumed=MODULE_RADIUS),
        tourbillon=dict(
            x=tourbillon["x"], y=tourbillon["y"], u=tourbillon["u"],
            cage_diameter=[10.0, 1.0], cage_arms=4, cage_wheel_teeth=[100, 2], bridge_wheel_teeth=[96, 2],
            balance_diameter=[7.0, 1.0], evidence="photo; diameters scaled from pictures of the removed parts"),
        shared_points=shared,
        items=items)


def overlay(cams, result, pictures, out_dir):
    from PIL import Image, ImageDraw

    out_dir.mkdir(parents=True, exist_ok=True)
    picks = {i["id"]: i for i in PICKS["items"]}
    for view, name in PICKS["pictures"].items():
        if view == "back":
            continue
        image = Image.open(pictures / name).convert("RGB")
        draw = ImageDraw.Draw(image)
        for item in result["items"]:
            module = item["side"] == "module"
            if module != (view == "module"):
                continue
            if picks[item["id"]]["view"] == "back":
                continue
            z = 0 if module else picks[item["id"]]["z"]
            sign = 1 if module else -1

            def pixels(xy):
                return [tuple(p) for p in project(cams[view], [(sign * x, y, z) for x, y in xy], view)]

            if "outline" in item:
                line = pixels(item["outline"])
                draw.line(line + line[:1] if item["kind"] in ("bridge", "hammer", "outline") else line,
                          fill=(0, 255, 0), width=2)
            else:
                t = np.linspace(0, 2 * np.pi, 60)
                draw.line(pixels(np.c_[item["x"] + item["r"] * np.cos(t), item["y"] + item["r"] * np.sin(t)]),
                          fill=(0, 255, 255) if item["kind"] == "wheel" else (255, 255, 0), width=2)
        image.save(out_dir / f"overlay_{view}.png")


def main():
    cams, result = reduce()
    lines = [f' "{k}": {json.dumps(v)}' for k, v in result.items() if k != "items"]
    items = ",\n".join("  " + json.dumps(i) for i in result["items"])
    (HERE / "movement.json").write_text("{\n" + ",\n".join(lines) + ',\n "items": [\n' + items + "\n ]\n}\n")
    print(json.dumps(result["fit"]))
    if "--overlay" in sys.argv:
        i = sys.argv.index("--overlay")
        overlay(cams, result, Path(sys.argv[i + 1]), Path(sys.argv[i + 2]))


if __name__ == "__main__":
    main()
