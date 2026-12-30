"""Replays both films' own transform code (read from their source, no render). FAIL: a hammer moving before its trip/upstream or before it is seated, motion beyond swing,
a jumper swinging more than .1 deg on a still star, the strike close-up's time input out of step with the centre arbor, declared meshes drifting."""
import ast, json, math, sys
from types import SimpleNamespace
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from common import *
import bpy
from mathutils import Vector, Matrix
import preview as V
import film

# Solver uses .05 deg trip increments, .002 deg contact search and .001 deg
# JSON quantisation. A tenth of a degree clears rounding and is below one
# pixel at a 5 mm arm in the tightest strike shot (44*36/70/854 mm/px).
ANG = .1


def compile_nodes(seq, path):
    return compile(ast.Module(body=seq,type_ignores=[]),str(path),'exec')


def replay(P, kin, close):
    path = MOD/('film_strike.py' if close else 'film.py')
    nodes = ast.parse(path.read_text()).body
    if not close:
        nodes = next(s.body for s in nodes if isinstance(s,ast.If) and '__name__' in ast.unparse(s.test))
    # Run the source's helpers, gear ratios and transform branch verbatim.
    # Retain L before camera/root and landing transforms introduce rounding.
    if close:
        P = {k:p for k,p in P.items() if k[0] in 'ATB'}
    env = dict(math=math, V=V, Matrix=Matrix, Vector=Vector, ss=film.ss,
               RUN=film.RUN, slot=film.slot, KIN=kin,
               O={tuple(k.split(':')):(SimpleNamespace(),p) for k,p in P.items()})
    for node in nodes:
        if isinstance(node,ast.For) and ast.unparse(node.target)=='f':
            frame = node
            break
        if isinstance(node,(ast.FunctionDef,ast.Assign)):
            if isinstance(node,ast.Assign) and ast.unparse(node.targets[0]) not in (
                    '(A, FPS)','ss','turn','parts','gear','G_','SL','HM'):
                continue
        elif not (isinstance(node,ast.For) and ast.unparse(node.target) in ('_i','(a, za, b, zb)')):
            continue
        exec(compile_nodes([node],path),env)
    loop = next(s for s in frame.body if isinstance(s,ast.For) and 'O.items' in ast.unparse(s.iter))
    # Replace only the final object assignment with observation in watch space.
    assert ast.unparse(loop.body[-1]).startswith('o.matrix_world =')
    loop.body[-1:] = ast.parse('record(key+":"+i, L, p)').body
    code = compile_nodes([loop],path)
    fps,n = (kin['fps'],kin['frames']) if close else (film.FPS,round(film.FPS*film.DUR))
    curves = {k:[] for k,p in P.items() if p.axis}
    def record(name,L,p):
        if p.axis:
            a = math.degrees(math.atan2(L[1][0],L[0][0]))
            v = curves[name]
            v.append(a if not v else v[-1]+math.remainder(a-v[-1],360))
    for j in range(n):
        t = j/fps
        env.update(t=t, tr=max(0,t-film.RUN), k0=j, record=record)
        exec(code,env)
    return curves


def span(a):
    return max(a)-min(a)


def check_hammer(name, angles, trip, limits):
    lo,hi = limits
    bad = []
    if min(angles) < lo-ANG or max(angles) > hi+ANG:
        bad.append(f'{name} range={min(angles):.3f}..{max(angles):.3f} deg allowed={lo:.3f}..{hi:.3f} +/-{ANG}')
    if span(angles)>ANG and span(trip)<=ANG:
        bad.append(f'{name} stroke={span(angles):.3f} deg trip excursion={span(trip):.3f} required>{ANG}')
    return bad


def audit():
    P = parts()
    kin = json.loads((MOD/'B_strike/strike_kin.json').read_text())
    bad = []
    for close in (False, True):
        curves = replay(P,kin,close)
        label = 'detail' if close else 'whole'
        # Match both films to the declared meshes, even when both rates are
        # zero in kit. Compare cumulative phase, remove initial orientation.
        residuals = {}
        for k,folder in C.FOLDER.items():
            if close and k not in 'ATB':
                continue
            m = load(folder)
            for a,b,ia,ib in m.meshes:
                x,y = P[k+':'+a].teeth[ia],P[k+':'+b].teeth[ib]
                ratio = (1 if x['internal'] or y['internal'] else -1)*x['teeth']/y['teeth']
                residuals[k+':'+a+'/'+b] = span([v-ratio*u for u,v in zip(curves[k+':'+a],curves[k+':'+b])])
        # Cross-module mesh also uses preview.pose, not a flat rate.
        driver = next(t for t in P['A:drive_wheel'].teeth if t['teeth']==C.DRIVE_TEETH)
        cage = next(t for t in P['T:cage_outer'].teeth if t['teeth']==C.CAGE_TEETH)
        k = driver['teeth']/cage['teeth']
        print(label,'drive/cage phase drift deg',span([v+k*u for u,v in zip(
              curves['A:drive_wheel'],curves['T:cage_outer'])]))
        residuals['A:drive_wheel/T:cage_outer'] = span([v+k*u for u,v in zip(
              curves['A:drive_wheel'],curves['T:cage_outer'])])
        for name,e in residuals.items():
            if e>ANG:
                bad.append(F(f'motion {label} {name} declared mesh drifts {e:.5g} deg (limit {ANG})'))
        print(label,'frames',len(curves['B:fly']),'meshes',len(residuals),
              'worst drift deg',max(residuals.values()),'rack/fly spans',
              span(curves['B:rack_gear']),span(curves['B:fly']))
        for i in kin['strikes']:
            name = 'B:hammer_'+i
            # Test over the installed interval. A static trip cannot have
            # triggered a cock and release in a film starting at rest.
            arm = 'B:hammer_arm_'+i
            begin = 0 if close else math.ceil(film.FPS*sum(film.slot('B',name[2:],P[name])[1:]))
            h = curves[name][begin:]
            bad += [F('motion '+s) for s in check_hammer(label+' '+name,h,curves['B:trip_'+i][begin:],P[name].swing)]
            if not close:
                land = sum(film.slot('B',arm[2:],P[arm])[1:])
                pre = span(curves[name][begin:math.ceil(film.FPS*land)])
                if pre>ANG:
                    bad.append(F(f'motion {name} moves {pre:.3f} deg before {arm} seats at {land:g}s (limit {ANG})'))
            delta = max(abs(x-y) for x,y in zip(curves[name],curves[arm]))
            if delta>ANG:
                bad.append(R(f'motion {label} {name}/{arm} mismatch {delta:.3f} deg (limit {ANG})'))
        if not close:
            for name,p in P.items():
                if not getattr(p,'swing',None) or name.startswith('B:hammer'):
                    continue
                # C/D rock pulses have no declared actuator. Compare to a
                # stationary counter/jumper target where the names pair up.
                if name.endswith('_jumper') and name[:-7] in curves:
                    target = name[:-7]
                    if span(curves[name])>ANG and span(curves[target])<=ANG:
                        bad.append(F(f'motion {name} swings {span(curves[name]):.3f} deg while its star {target} is still (moves {span(curves[target]):.3f})'))
                print('rock',name,round(span(curves[name]),4),'deg', 'peak frame',
                      max(range(len(curves[name])),key=lambda j:abs(curves[name][j]))+1)
            for name in ('B:hammer_5','B:alarm_regulator'):
                travel = span(curves[name])
                source = span(curves['B:alarm_wheel_2'])
                if travel>ANG and source<=ANG:
                    bad.append(F(f'motion {name} swings {travel:.3f} deg while upstream B:alarm_wheel_2 is still ({source:.3f})'))
        if close:
            rack = curves['B:rack_hour']
            train = curves['B:rack_gear']
            travel = 0.
            drift = []
            for j in range(1,len(rack)):
                travel += max(0.,rack[j]-rack[j-1])
                drift.append(abs(train[j]-train[0]-travel))
            print('return stroke max error deg',max(drift))
            if max(drift)>ANG:
                bad.append(F(f'motion B:rack_hour/B:rack_gear return drift {max(drift):.5f} deg (limit {ANG})'))
        # Time input shafts are rigidly associated in the running state.
        delta = span([a-b for a,b in zip(curves['A:centre_arbor'],curves['B:strike_cannon'])])
        if delta>ANG:
            bad.append(F(f'motion {label} A:centre_arbor (time input) and B:strike_cannon (snail arbor) drift apart {delta:.4g} deg (limit {ANG})'))
    return bad


def selftest():
    assert not check_hammer('ok', [0, 2, 0], [0, -1, 0], (-1, 3))
    assert len(check_hammer('bad', [0, 4, 0], [0, 0, 0], (-1, 3))) == 2
    assert span([1, 3, 2]) == 2

if __name__ == '__main__': main(audit, selftest)
