"""Frozen boundaries between the modules of the 57260 build. ONLY the integrator edits this file.
mm; +z = front (time) side, +y = 12 o'clock, x to the right seen from the FRONT. Rates: degrees per second of watch time, + = CCW seen from the front."""
import math
import json as _j, os as _o
_P = _j.load(open(_o.path.join(_o.path.dirname(_o.path.abspath(__file__)), '..', 'params.json')))
BACK_DIAL = _P['back_dial']; (_sx, _sy), (_dx, _dy) = BACK_DIAL['star'], BACK_DIAL['side']          # viewer coords of the back face; the model mirrors x
K = 36/27.7; F = lambda x, y: (K*x, K*y); B = lambda x, y: (-K*x, K*y)          # photo grid units (front / back photo) -> mm
TB = tuple(BACK_DIAL['tourbillon'])                                            # tourbillon axis, concentric with the dial opening (params.json)
AX = dict(centre=(0.0, 0.0), hour=(0.0, 21.4), left=(-19.0, 0.0), right=(19.0, 0.0), six=(0.0, -20.1),             # front dial axes
          back_star=(0.0-_sx, _sy), back_left=(-_dx, _dy), back_right=(_dx, _dy),                                    # back dial axes (x as seen from the front; params.json)
          drive=(-15.3013,-14.4772))    # drive: 16.2 from TB (the cage gear) and still 9.1592 from A's fourth wheel, so no module changes
# tourbillon drive: T's cage gear is 68 teeth, module .30 (pitch r 10.2) in z DRIVE_Z; A supplies the 40-tooth driver on AX['drive']
DRIVE_Z, CAGE_TEETH, DRIVE_TEETH, DRIVE_M = (-3.3, -2.6), 68, 40, .30
CAGE_RATE = -6.0; DRIVE_RATE = -CAGE_RATE*CAGE_TEETH/DRIVE_TEETH; CENTRE_RATE = -.1        # cage 1 rev/min (inferred), minute arbor 1 rev/h
PAD_ANGLES = [round(math.degrees(math.atan2(y, x)), 1) for x, y in ((-22,22),(-30,-2),(-29,-12),(-4,-31.4),(12.3,-30),(27,-14.8),(31,-2),(28,13.3),(21,22.8),(-7,30.8))]
HAMMERS = [(*B(x, y), w*K+.6, h*K+.6, -a) for x, y, w, h, a in ((24.2,1.6,4.6,4.6,.35),(25.2,-5.3,5.2,4.6,-.05),(23.4,-11.4,4.8,4.6,-.4),(15.4,-21.4,5.2,2.8,.45),(-8.2,-23.6,6.6,3.2,-.35),(-24,-6.4,4.6,5.6,.05))]
INF = 99.
HANDS = _P['hands']                                           # what the hands show and where they are drawn
FRONT_DIAL = _P['front_dial']                                 # viewer (= model) coords of the front face: the windows the page writes into
CHRONO_SCALE = _P['chrono_scale']                             # the two retrograde scales of the chronograph hands
# allowed volumes: (r0, r1, z0, z1[, centre, (angle0, angle1)]); a solid must lie inside the union
ALLOW = dict(
 A=[(0, 36.0, -14.6, 0.0), ('box', -4.0, 4.0, 25.5, 36.3, 0.0, 3.2), (0, .55, 0, 18.5)],
 E=[(36.9, 50.6, -18.6, 18.6), (0, 49.5, 17.0, 25.4), (0, 49.5, -25.4, -17.2), ('pads', 33.4, 45.0, 0.0, 1.0), ('box', -18.0, 18.0, 36.3, 80.0, -7.0, 9.0)],
 T=[(0, 11.45, -17.7, 1.45, TB), ('box', -13.6, 14.6, TB[1]-12.9, TB[1]+11.4, -13.9, -9.6)])
# volumes that belong to somebody else
KEEP = dict(
 A=[('cyl', TB, 11.55, -INF, INF, 'tourbillon')]+[('rect', h, -13.7, -9.7, 'hammer') for h in HAMMERS]+[('pads', 33.4, 45.0, 0.0, 1.0, 'case brackets')],
 E=[('ring', 37.2, 41.5, -9.5, -4.7, 'gongs'), ('sector', 36.9, 45.0, 2.4, 8.2, (55, 83), 'alarm work'), ('cyl', TB, 11.9, -17.7, 1.6, 'tourbillon')],
 T=[('cyl', AX['drive'], 6.4, *DRIVE_Z, 'driver wheel')]+[('rect', h, -13.7, -9.7, 'hammer') for h in HAMMERS])
# ================================================================ second round: B strike, C chronograph + clamp, D calendars
CHRONO_RATE = -6.0; HOUR_RATE = -1/120; SECONDS_RATE = -6.0
polar = lambda r, a: (round(r*math.cos(math.radians(a)), 3), round(r*math.sin(math.radians(a)), 3))
C_FEET = [(-25.7, 15.1), (26.8, 11.7), (24.0, -18.0), (-27.0, -7.5)]            # pillars of C, main plate z 0 -> C layer
D_FEET = [polar(34.6, a) for a in (75, 10, -50, -125, 155)]                       # pillars of D front, main plate z 0 -> D layer
FOOT_R = 1.2                                                                      # pillar radius limit
B_Z, C_Z, D_Z, DB_Z = (0.0, 4.35), (4.45, 9.80), (9.90, 16.92), (-17.10, -14.65)  # height layers: strike / chrono / front calendars / back calendars
# concentric at the centre, inside out: A centre_arbor (r .55, minute hand, to z 20.05) | C split_tube (r .62-.78, to 19.45) | C chrono_tube (r .86-1.02, to 19.0)
# arbors that must END exactly under the dial stubs: C 'drive_hour' on AX hour (r .5, HOUR_RATE) and 'drive_six' on AX six (r .5, SECONDS_RATE), top z 16.97;
# D 'drive_left', 'drive_right' (r .5, top z 16.97); D 'drive_back_star', 'drive_back_left', 'drive_back_right' (r .5, bottom z -17.17)
# The wheels under hands that jump, fly back or are set by hand ('*_dial_wheel', C 'chrono_wheel', 'split_wheel') ride loosely on these arbors; the arbors turn with the hands.
# D takes its motion from: 'day_input', a wheel riding on C's drive_hour (bore .52, HOUR_RATE) and 'back_input' (r .3, coaxial with the centre arbor, z down from -12.30, CENTRE_RATE)
ALLOW['A'] = [(0, 36.0, -14.6, 0.0), ('box', -4.0, 4.0, 25.5, 36.3, 0.0, 3.2), (0, .55, 0, 20.05)]
ALLOW['B'] = [(0, 36.5, *B_Z), (37.2, 41.5, -9.5, -4.7), ('sector', 36.6, 44.98, -9.9, -2.0, (-60, -44)), ('sector', 36.9, 44.98, 2.4, 8.2, (55, 83))]+[('rect', h, -13.7, -9.7) for h in HAMMERS]
ALLOW['C'] = [(0, 36.3, *C_Z)]+[(0, FOOT_R, 0, 4.5, q) for q in C_FEET]+[(0, 1.03, 4.4, 19.5), (0, .5, 4.4, 16.97, AX['hour']), (0, .5, 4.4, 16.97, AX['six'])]
ALLOW['D'] = [(0, 36.5, *D_Z)]+[(0, FOOT_R, 0, 9.95, q) for q in D_FEET]+[(0, .5, 9.9, 16.97, AX[k]) for k in ('left','right')]+[(0, 36.5, *DB_Z), (0, 36.0, -14.7, -12.2)]+[(0, .5, -17.17, -14.6, AX[k]) for k in ('back_star','back_left','back_right')]
_feet = lambda F, z0, z1, who: [('cyl', q, FOOT_R+.2, z0, z1, who) for q in F]
KEEP['B'] = [('cyl', (0,0), .51, 0, 4.4, 'centre arbor')]+_feet(C_FEET, 0, 4.4, 'C pillar')+_feet(D_FEET, 0, 4.4, 'D pillar')
KEEP['C'] = _feet(D_FEET, 0, 9.9, 'D pillar')
KEEP['D'] = [('cyl', (0,0), 1.2, 0, 17, 'centre tubes'), ('cyl', AX['hour'], .51, 0, 17, 'hour arbor'), ('cyl', AX['six'], .6, 0, 17, 'seconds arbor'), ('cyl', TB, 11.55, -INF, 0, 'tourbillon')]
FOLDER = dict(A='A_movement', T='T_tourbillon', E='E_case', B='B_strike', C='C_chrono', D='D_calendar')

HAMMER_FEET = [((-30.1, -.83), -2.0), ((-34.24, -7.68), -2.0), ((-29.02, -11.63), -2.0), ((-21.99, -25.51), -2.0), ((7.7, -33.33), -8.8), ((33.59, -8.13), -2.0)]   # hammer arbors, z -9.75 up to this z (A's plate, or its lower bridge)
ALLOW['B'] += [(0, 1.0, -13.8, z, q) for q, z in HAMMER_FEET]
_grow = lambda h, d: (h[0], h[1], h[2]+2*d, h[3]+2*d, h[4])                       # room for the hammers' swing
ALLOW['B'] += [('rect', _grow(h, 1.2), -13.7, -9.7) for h in HAMMERS]+[(35.9, 37.4, -9.9, -4.7)]     # last: striking pins that reach the gongs
KEEP['D'] += [('rect', _grow(h, 1.2), -13.75, -9.6, 'hammer') for h in HAMMERS]
SPLIT_RATE = 0.0                                                                  # film state: chronograph running, split-seconds hand held by the closed clamp
# strike linkage: the hammer arbors 0-4 run through the main plate to the front layer (4 also through A's lower bridge); cocked hammers need this room
ALLOW['B'] += [(0, .65, -13.8, 4.35, q) for q, z in HAMMER_FEET[:5]]+[('rect', _grow(h, 3.2), -13.7, -9.7) for h in HAMMERS]
ALLOW['B'] += [(34.0, 37.4, -9.9, -4.7)]
# repeater trigger: the pin and elbow of E:repeater_finger come 0.9 mm inside the rim of the movement, over bracket 5, to B:release_lever
ALLOW['E'] += [('sector', 35.4, 36.9, 1.2, 2.3, (-70, -59))]
