"""Regression check of gears, hands and calendar: reports only what differs from known.json. Grew out of an audit script the project owner supplied.
  python -B audit.py [--site public] [--src blender] [--accept]
Python 3.10+, Node 22+ (full ICU); only on trusted project snapshots. Exit 0 nothing new, 1 new failure, 2 other change.
--accept records the present state as known: use it only after every reported line has been judged."""
from pathlib import Path
import argparse, csv, json, math, os, runpy, subprocess, sys
from collections import Counter
from fractions import Fraction

out = Path(__file__).resolve().parent; root = out.parent
args = argparse.ArgumentParser(); args.add_argument('--site', default='public'); args.add_argument('--web', default='web'); args.add_argument('--src', default='blender'); args.add_argument('--accept', action='store_true'); args = args.parse_args()
site = root/args.site
src = root/args.src
sys.path.insert(0,str(src))
sys.dont_write_bytecode = True
modules = [runpy.run_path(str(f))['M'] for f in sorted(src.glob('*/module.py'))]
parts = {(m.key,p.id):p for m in modules for p in m.parts.values()}
raw = {tuple(k.split(':')): r for k, r in json.loads((site/'data/watch.json').read_text())['rates'].items()}      # speeds as exported
web = {p['id']:p for p in json.loads((site/'data/watch.json').read_text())['inst']}
def save(name, header, rows):
    (root/'build').mkdir(exist_ok=True)
    with (root/'build'/name).open('w',encoding='utf-8-sig',newline='') as f:
        w=csv.writer(f)
        w.writerow(header.split())
        w.writerows(rows)

def close(a,b):
    return abs(a-b)<=.001*abs(b)+1e-9        # relative, so that slow calendar hands are held to 0.1 % as well

pairs=[(parts[m.key,a],parts[m.key,b],i,j) for m in modules for a,b,i,j in m.meshes]
from contract import DRIVE_Z
def drive_layer(part):
    matches=[i for i,g in enumerate(part.teeth) if (g['z0'],g['z1'])==DRIVE_Z]
    if len(matches)!=1:
        raise ValueError(f'{part.id}: ambiguous tourbillon layer {matches}')
    return matches[0]
driver=parts['A','drive_wheel']
cage=parts['T','cage_outer']
pairs.append((driver,cage,drive_layer(driver),drive_layer(cage)))
inventory=[]
for (module,key),part in parts.items():
    for idx,g in enumerate(part.teeth):
        linked=any((p is part and i%len(part.teeth)==idx) or
                   (q is part and j%len(part.teeth)==idx) for p,q,i,j in pairs)
        inventory.append(['LINK' if linked else 'REVIEW',module,key,idx,part.zh,g['teeth'],g['m'],
                          g['teeth']*g['m']/2,g['z0'],g['z1'],part.rate,raw[module,key]])
save('inventory.csv','引用 模块 零件 层 名称 齿数 模数 分度半径mm z0 z1 生成速率 导出速率',inventory)
gears=[]
for p,q,i,j in pairs:
    a,b=p.teeth[i],q.teeth[j]
    z,t=a['teeth'],b['teeth']
    r,s=z*a['m']/2,t*b['m']/2
    sign=1 if a['internal'] or b['internal'] else -1
    dist=math.dist(a['xy'],b['xy'])
    err=dist-abs(r-sign*s)
    overlap=min(a['z1'],b['z1'])-max(a['z0'],b['z0'])
    target=p.rate*sign*z/t
    issues=[]
    if abs(a['m']-b['m'])>1e-6: issues.append('模数')
    if abs(err)>.04: issues.append('中心距')
    if overlap<.15: issues.append('轴向重合')
    if not close(q.rate,target): issues.append('传动比')
    status='FAIL' if issues else 'STATIC' if not p.rate and not q.rate else 'PASS'
    gears.append([status,p.id,q.id,i,j,z,t,a['m'],b['m'],r,s,r/s,str(Fraction(z,t)).replace('/', '∶'),sign*z/t,
                  q.rate/p.rate if p.rate else '',p.rate,q.rate,target,dist,err,overlap,'、'.join(issues)])
save('gears.csv','结论 主动 从动 主动层索引 从动层索引 Z1 Z2 m1 m2 r1_mm r2_mm r1/r2 Z1:Z2 ω2/ω1理论 ω2/ω1实设 ω1 ω2 ω2理论 中心距mm 偏差mm 重合mm 问题',gears)

# Read the same clock and pose functions used by the web build. Compare local z rotations.
js="""
import fs from 'node:fs';
const {clock,pose}=await import(process.env.WEB+'/motion.js'); const {SHAFT}=await import(process.env.WEB+'/params.js');
const inst=JSON.parse(fs.readFileSync(process.env.SITE+'/data/watch.json')).inst;
const times=[0,1,60,86400,604800,31*86400,365*86400];
console.log(JSON.stringify(times.map(dt=>{
 const now=clock(Date.UTC(2025,0,1,12,0,10)+dt*1000);
 const angles={};
 for(const p of inst.filter(p=>p.id.startsWith('hand_')||p.id==='sky_disc'||p.id in SHAFT)){
   const a=pose(p,now); angles[p.id]=Math.atan2(a[1],a[0])*180/Math.PI;
 }
 return angles;
})));
"""
times=[0,1,60,86400,604800,31*86400,365*86400]
samples=json.loads(subprocess.check_output(['node','--input-type=module','-e',js],cwd=root,env={**os.environ,'TZ':'UTC','SITE':str(site),'WEB':str((root/args.web).resolve())}))
table=json.loads((root/'params.json').read_text())['hands']; axes={p.id:p for p in parts.values()}
meshed={p.id for p,q,_,_ in pairs}|{q.id for p,q,_,_ in pairs}
turn=lambda k,n: math.remainder(samples[n][k]-samples[0][k],360)
hands=[]
for k in sorted({k for k in axes if k.startswith('hand_')}|set(table)):
    h=table.get(k); issues=[]
    if h is None: hands.append(['FIXED',k,'mode sector, not driven','set','','','','']+['']*6); continue
    if k not in axes or k not in samples[0]: hands.append(['FAIL',k,h['shows'],h['law'],'','','','missing in the model or the page']+['']*6); continue
    s=1 if h['back'] else -1; model=axes[k].rate; page=s*turn(k,1)                      # + = clockwise as seen from the hand's own side
    if h['speed'] and h['law'] in ('gear','steady') and not close(page,h['speed']) and abs(page-h['speed'])>1e-6: issues.append('page speed')
    if h['law']=='gear':
        if not close(s*model,h['speed']): issues.append('model speed')
        if not any(a in meshed or a=='centre_arbor' for a in h['shaft']): issues.append('no gear drives it')
    elif model: issues.append('model turns evenly under a hand that does not')
    if h['law']=='set' and any(turn(k,n) for n in range(1,len(times))): issues.append('moves by itself')
    for a in h['shaft']:
        if not close(axes[a].rate,model): issues.append(f'{a} and hand differ in the model')
        if a not in samples[0]: issues.append(f'{a} stands still in the page')
        elif any(abs(math.remainder(turn(a,n)-turn(k,n),360))>1e-6 for n in range(1,len(times))): issues.append(f'{a} and hand differ in the page')
        if h['law']!='gear' and a in meshed: issues.append(f'{a} is geared although the hand is not')
    hands.append(['FAIL' if issues else 'PASS' if h['law']=='gear' else 'LAW',k,h['shows'],h['law'],model,h['speed'],page,'; '.join(issues)]+[s*turn(k,n) for n in range(1,len(times))])
save('hands.csv','result hand shows law model_deg_s_ccw wanted_deg_s page_deg_s problem d1s d1min d1day d7day d31day d365day',hands)

# ---- the chronograph hands on the marks of their own scales: 0 (at .25 s, when the fly-back is over), 30 and 59.99 s of a minute
js = """const {clock}=await import(process.env.WEB+'/motion.js'); console.log(JSON.stringify([.25,30,59.99].map(s=>[s,clock(Date.UTC(2025,0,1,12,0,0)+s*1000).hands])));"""
shown = json.loads(subprocess.check_output(['node','--input-type=module','-e',js],cwd=root,env={**os.environ,'TZ':'UTC','WEB':str((root/args.web).resolve())}))
printed = []                                                      # clockwise angle of every stroke of the two scales, read off the dial itself
for q in parts['E','dial_front'].prims:
    if q['k']=='prism' and q['mat']=='ink' and len(q['ext'])==4:
        x, y = [(q['ext'][2][i]+q['ext'][3][i])/2 for i in (0, 1)]
        if abs(math.hypot(x, y)-json.loads((root/'params.json').read_text())['chrono_scale']['radii']['end']) < .01: printed.append(math.degrees(math.atan2(x, y)) % 360)
missed = []
for hand, scale in (('hand_chrono', sorted((a for a in printed if a < 180), reverse=True)), ('hand_split', sorted(a for a in printed if a > 180))):
    if len(scale) != 301: missed.append(f'{hand}: its scale has {len(scale)} marks, not 301'); continue
    for s, h in shown:
        i = min(int(s*5), 299); want = scale[i]+(scale[i+1]-scale[i])*(s*5-i)
        if abs(math.remainder(h[hand]-want, 360)) > .05: missed.append(f'{hand} at {s} s points to {h[hand] % 360:.3f}, its scale has {s} s at {want:.3f}')

# ---- the second time zone is GMT-5 wherever the visitor is: zones off the whole hour, both sides of daylight saving
js = """const {clock}=await import(process.env.WEB+'/motion.js'); console.log(JSON.stringify(JSON.parse(process.env.AT).map(t=>clock(t).hands)));"""
at = [(2025, 1, 15, 3, 20, 40), (2025, 7, 15, 3, 20, 40), (2025, 3, 9, 7, 30, 0), (2025, 10, 5, 2, 10, 0)]
ms = [int(__import__('calendar').timegm(t)*1000) for t in at]
for tz in ('UTC', 'Asia/Kolkata', 'Asia/Kathmandu', 'Australia/Adelaide', 'America/New_York'):
    for t, h in zip(at, json.loads(subprocess.check_output(['node','--input-type=module','-e',js],cwd=root,env={**os.environ,'TZ':tz,'AT':json.dumps(ms),'WEB':str((root/args.web).resolve())}))):
        sec = ((t[3]-5)%24)*3600+t[4]*60+t[5]
        for hand, want in (('hand_back_right_long', sec/10), ('hand_back_right_short', sec/120)):
            if abs(math.remainder(h[hand]-want, 360)) > .01: missed.append(f'{hand} in {tz} at {t}: {h[hand] % 360:.2f}, GMT-5 is at {want % 360:.2f}')

# ---- the fan and equation hands read right on the marks printed on the back dial (the clock of the page against the dial itself)
js = """const m=await import(process.env.WEB+'/motion.js'); console.log(JSON.stringify([15,105,196,288].map(n=>{const t=Date.UTC(2025,0,n,17); return [m.clock(t).hands, m.sun(n)];})));"""
back_prims = parts['E','dial_back'].prims; P = json.loads((root/'params.json').read_text())['back_dial']
def strokes(c, r1s):
    """clockwise angles, as the back is seen, of the radial strokes that end r1 from c"""
    out = []
    for q in back_prims:
        if q['k']=='prism' and q['mat']=='ink' and len(q['ext'])==4:
            e = [(-x-c[0], y-c[1]) for x, y in q['ext']]; a, b = [((e[i][0]+e[i+1][0])/2, (e[i][1]+e[i+1][1])/2) for i in (0, 2)]
            if any(abs(math.hypot(*b)-r) < .01 for r in r1s) and abs(a[0]*b[1]-a[1]*b[0]) < .01: out.append(math.degrees(math.atan2(*b)) % 360)
    return sorted(out)
def read(marks, i): j = min(int(i), len(marks)-2); return marks[j]+(marks[j+1]-marks[j])*(i-j)
FN = P['fans']; eq = strokes((0, P['gauge']['pivot'][1]), P['gauge']['marks'][1:])
for h, o in json.loads(subprocess.check_output(['node','--input-type=module','-e',js],cwd=root,env={**os.environ,'TZ':'UTC','WEB':str((root/args.web).resolve())})):
    want = {'hand_back_gauge': read(eq, o['ahead']-P['gauge']['minutes'][0]) if len(eq) > 1 else 999}
    for hand, k, ring, r1, value in (('hand_back_fan_l1', 'l', 'outer', 14.57, o['day']), ('hand_back_fan_l2', 'l', 'inner', 8.38, o['rise']), ('hand_back_fan_r1', 'r', 'outer', 14.57, 24-o['day']), ('hand_back_fan_r2', 'r', 'inner', 8.38, o['set'])):
        S = FN[ring]; marks_ = strokes(((-1 if k == 'l' else 1)*FN['pivot'][0], FN['pivot'][1]), (r1,))
        if k == 'l': marks_ = marks_[::-1]                        # the left fan runs the other way round
        want[hand] = read(marks_, S['tick'][k]+FN['per_hour']*(value-S['hour'][k])) if len(marks_) > 1 else 999
    for hand, a in want.items():
        if abs(math.remainder(h[hand]-a, 360)) > .05: missed.append(f'{hand} points to {h[hand] % 360:.2f}, its printed scale says {a % 360:.2f}')

# ---- every day of 2025-2044 through the clock of the page
days = json.loads(subprocess.check_output(['node', str(out/'days.mjs'), str((root/args.web).resolve()/'motion.js')], text=True, env={**os.environ, 'TZ': 'America/Los_Angeles'}))

# ---- compare with what was judged before. Values are kept, not only names: a known exception that changes is reported again
num = lambda x: None if x in ('', None) else round(float(x), 12)
now = dict(
    hands={r[1]: [r[0], r[3], num(r[4]), num(r[5]), num(r[6]), *[num(x) for x in r[8:]]] for r in hands},
    gears={f'{r[1]}[{r[3]}] > {r[2]}[{r[4]}]': [r[0], r[5], r[6], num(r[15]), num(r[16])] for r in gears},
    teeth={f'{r[1]}/{r[2]}[{r[3]}]': [r[0], r[5], num(r[10]), num(r[11])] for r in inventory},
    days=days, parts=[len(parts), len(raw)])
store = out/'known.json'
if args.accept:
    store.write_text(json.dumps(now, ensure_ascii=False, indent=1)); print('recorded as known:', store); sys.exit(0)
known = json.loads(store.read_text())
def same(a, b):
    if isinstance(a, list) and isinstance(b, list): return len(a) == len(b) and all(map(same, a, b))
    if isinstance(a, (int, float)) and isinstance(b, (int, float)): return abs(a-b) <= 1e-6*max(abs(a), abs(b))+1e-9
    return a == b
worst = 0
def tell(level, text):
    global worst
    worst = 1 if 1 in (level, worst) else max(worst, level); print('NEW FAIL ' if level == 1 else 'CHANGED  ', text)
for m in missed: tell(1, 'scale: '+m)
why = {r[1]: r[7] for r in hands} | {f'{r[1]}[{r[3]}] > {r[2]}[{r[4]}]': r[21] for r in gears}
for group in ('hands', 'gears', 'teeth', 'days'):
    a, b = known[group], now[group]
    for k in sorted(a.keys() | b.keys()):
        if k not in b: tell(2, f'{group}: {k} is gone, was {a[k]}')
        elif k not in a: tell(1 if group == 'days' or b[k][0] == 'FAIL' else 2, f'{group}: {k} is new: {b[k]} {why.get(k, "")}')
        elif not same(a[k], b[k]): tell(1 if group == 'days' or b[k][0] == 'FAIL' else 2, f'{group}: {k} {why.get(k, "")}\n            was {a[k]}\n            now {b[k]}')
if known['parts'] != now['parts']: tell(2, f"parts: was {known['parts']}, now {now['parts']}")
count = lambda rows: ', '.join(f'{v} {k}' for k, v in sorted(Counter(r[0] for r in rows).items()))
print(f'{"OK, nothing new" if not worst and not any(r[0] == 'FAIL' for r in hands+gears) else "SEE ABOVE"} | {args.site} | hands: {count(hands)} | gears: {count(gears)} | days checked: 2025-2044')
sys.exit(worst)
