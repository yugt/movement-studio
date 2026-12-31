"""docs/EVIDENCE.md and docs/evidence.csv: what each part and each number rests on.  python -B tools/evidence.py [--check]"""
import collections, csv, io, json, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent)); import stamp
R = stamp.R; ZH = dict(A='movement, back half', B='striking work', C='chronograph', D='calendars', E='case, dials, hands', T='tourbillon')
SRC = {'S1': 'press photograph of calibre 3750, front, 1200 px (published by timetransformed / quillandpad, 2015)', 'S2': 'press photograph of calibre 3750, back, same origin', 'S3': 'photographs of loose and half-assembled parts, 860 px (ablogtowatch, 2015: images 57260-17, -18, -19)',
 'S4': 'photograph of the tourbillon, 860 px (ablogtowatch, 2015: tourbillon-11)', 'S5': 'press photographs of both dials, set to 10 July 2015', 'P1': 'patent EP 3112956 B1, retrograde split-seconds chronograph (figures; whether the watch follows it exactly is not confirmed)', 'S6': 'film of the watch by The Watches TV, 2015 (youtube ubHre0yMH_c), for looking only', 'S7': 'straight-on views, annotated function diagrams, eight-view case sheet and band macro of the finished watch (timeandwatches.com listing, 2015)'}
BY = {('A', 'photo'): 'S2', ('B', 'photo'): 'S2 S1', ('C', 'photo'): 'S1', ('C', 'patent'): 'P1 S3', ('D', 'photo'): 'S3', ('E', 'photo'): 'S5', ('T', 'photo'): 'S4 S6'}
CAVEAT = {('D', 'photo'): 'shape from the photo, place in the watch inferred', ('A', 'photo'): 'outline from the photo, height and thickness inferred', ('B', 'photo'): 'outline from the photo, height and thickness inferred', ('C', 'photo'): 'outline from the photo, height and thickness inferred',
 ('C', 'patent'): 'outline from the figures, scale and thickness inferred', ('T', 'photo'): 'outline from the photo, axis layout inferred', ('E', 'photo'): 'outline from the photo, section inferred'}
VALUES = [('case diameter 98 mm, 2826 components', 'published by the maker', ''), ('balance 2.5 Hz (18 000 half-swings an hour)', 'published by the maker', ''), ('three-axis tourbillon with a spherical hairspring', 'published by the maker; seen in S4', ''),
 ('scale of the movement: engraved ring = case middle, 0.089 mm per pixel', 'inferred', 'fits the plate edge, the dial axles and the size of the clamp wheel'), ('all heights and thicknesses', 'inferred', 'no side view of the open movement is public'),
 ('tooth numbers', 'counted where a photo shows the whole wheel, otherwise inferred from the speed and the distance of the axles', 'they are consistent with each other (checks/audit.py), not known to be the maker’s'),
 ('tourbillon cage speeds and order of axes', 'inferred', ''), ('escapement: 15 club teeth, lock 1.9°, lift 26° each side, amplitude 210°', 'inferred', 'ordinary values for a Swiss lever; solved by contact'),
 ('layout of the calendar plates', 'inferred', 'no published picture shows them in place'), ('materials and densities', 'inferred', ''), ('sound', 'synthetic', 'no recording of the watch was used')]
LISTING = 'https://www.timeandwatches.com/2015/09/vacheron-constantin-reference-57260.html'
DIAL = 'https://www.thejewelleryeditor.com/images/vacheron-constantin-pocket-watch-second-dial'
VALUES += [('back dial: axes of the star chart (16.1 mm above centre) and the two subdials (22.5 mm aside, 1.6 up), ring radii, window centres', 'estimated', f'rings fitted to a [press photograph]({DIAL}) rectified to the dial plane, scaled on the 39.45 mm calendar ring: about ±0.2 mm, up to 3 % more if scaled on the case; recorded in checks/landmarks.json and compared with the model by checks/landmarks.py'),
 ('idler wheels of the back trains: 51 and 44 teeth (star chart to subdials), 32 and 32 (second time zone)', 'inferred', 'sized to reach the axes above; an idler changes no ratio'),
 ('places of the back arbors, cocks, star wheels and jumpers', 'inferred', 'no published picture shows them; arranged so that nothing touches')]
VALUES += [('back dial: the two fans beside the tourbillon, pivots 11.15 mm aside and 10 down; 41 and 23 marks over 94.3° to 159.5°, six to the hour; day 9–15 h, night 9–15 h, sunrise 4–7, sunset 16–19', 'estimated', f'pivots and angles from the lines the printed marks of the [press photograph]({DIAL}) aim at; the page reads the same table (params.json)'),
 ('back dial: equation of time, -15 to +16 minutes, 3.04° a minute, about a pivot concentric with the dial', 'estimated', f'fitted to the marks of the same photograph; common marks 5.53 to 6.70 mm from the centre, every fifth to 7.2'),
 ('tourbillon opening: centre 19.8 mm below the dial centre, radius of its polished edge 12.43 mm', 'estimated', 'mean of two press pictures (calibration/results.json); the cage axis is put at the same place as a design choice: the one straight view of the cage jewel (y -19.34, depth unknown) does not fix it')]
S = json.loads((R/'params.json').read_text())['chrono_scale']
VALUES += [(f"chronograph scales: {S['divisions']} divisions in 60 s (fifths of a second)", 'seen in photographs', f'the [listing]({LISTING}) they were taken from calls it a retrograde fifths of a second chronograph'),
 (f"chronograph scales: sweep {S['sweep']}°, 0 at {S['zero']}° (right) and {360-S['zero']}° (left)", 'estimated', 'ellipse fitted to the scale in one of those photographs: right 158.4° to 20.0°, left 200.3° to 338.8°; made symmetric here'),
 ('week ring of the back dial: 52 divisions, every fourth heavier', 'seen in photographs', f'[listing]({LISTING})'),
 ('seconds at 6 o’clock: 120 divisions, every fifth heavier', 'seen in photographs', f'counted on two photographs of the front in the [listing]({LISTING})'),
 ('front dial: radii round the 6 o’clock axis, the windows of 4 and 8 o’clock, the upper right sector', 'estimated', f'printed marks of a straight photograph of the front in the [listing]({LISTING}); about ±0.5 mm in place far from the centre; recorded in checks/landmarks.json')]
VALUES += [('case band: angles of the pushers, slides, crown-position window and flush crown', 'estimated', 'degrees and tolerances in checks/landmarks.json, compared with the model by checks/landmarks.py; the flush crown to about 4°, the others to about 2°; which control does what is from the annotated diagrams; sizes are not measured')]
BAND = {'slide_repeater', 'slide_strike', 'slide_night', 'slide_alarm', 'slide_side', 'pusher_chrono', 'pusher_split', 'crown_window', 'knob_setting'}      # seen on the finished watch, not on the dials' photographs
def tables():
    rows = [[f'{m.key}:{p.id}', ZH[m.key], p.zh, p.src, 'S7' if m.key == 'E' and p.id in BAND else 'S2 S1' if m.key == 'E' and p.id.startswith(('post_back_', 'post_front_')) else BY.get((m.key, p.src), ''), CAVEAT.get((m.key, p.src), 'needed for the watch to work or hold together, not seen')] for m in stamp.modules() for p in m.parts.values()]
    s = io.StringIO(); w = csv.writer(s, lineterminator='\n'); w.writerow(['part', 'group', 'name', 'evidence', 'source', 'remark']); w.writerows(rows)
    n = collections.Counter((r[1], r[3]) for r in rows); t = collections.Counter(r[3] for r in rows); H = json.loads((R/'params.json').read_text())['hands']; L = collections.defaultdict(list)
    for k, v in H.items(): L[v['law']].append(v['shows'])
    law = dict(gear='driven by modelled gears', steady='turns evenly; its train is not modelled', flyback='flies back; the mechanism is not modelled', jump='jumps; the mechanism is not modelled', cam='follows a cam that is not modelled', set='set by hand, stands still')
    md = ['# What the model rests on', '', 'Made by `tools/evidence.py`. One line for every part: [evidence.csv](evidence.csv). No photograph is in this repository; they were used for measuring and looking only.', '',
     '**photo**: the part can be seen in a published photograph. **patent**: drawn from a patent figure. **inferred**: not seen; made so that the watch works or holds together.', '',
     '| group | photo | patent | inferred |', '|---|---|---|---|']+[f"| {z} | {n[z, 'photo']} | {n[z, 'patent']} | {n[z, 'inferred']} |" for z in ZH.values()]+[f"| **all {len(rows)}** | {t['photo']} | {t['patent']} | {t['inferred']} |", '', '## Sources', '']+[f'- **{k}** {v}' for k, v in SRC.items()]
    md += ['', '## Numbers', '', '| value | basis | remark |', '|---|---|---|']+[f'| {a} | {b} | {c} |' for a, b, c in VALUES]+['', '## What moves the hands', '', '| | hands |', '|---|---|']+[f"| {law[k]} | {'; '.join(v)} |" for k, v in L.items()]
    md += ['', 'Wheels named `*_dial_wheel`, `back_date_wheel`, `chrono_wheel` and `split_wheel` ride loosely on the arbor of a hand that jumps or flies back. In a real watch a cam and a rack, or a star wheel, would stand between the two; here the gap is left open on purpose.', '']
    return {'EVIDENCE.md': '\n'.join(md), 'evidence.csv': s.getvalue()}, t
T, t = tables(); D = R/'docs'
if '--check' in sys.argv: bad = [k for k, v in T.items() if not (D/k).exists() or (D/k).read_text() != v]; print('RESULT', 'FAIL: old '+', '.join(bad) if bad else 'PASS', dict(t)); sys.exit(bool(bad))
for k, v in T.items(): (D/k).write_text(v)
print(dict(t))
