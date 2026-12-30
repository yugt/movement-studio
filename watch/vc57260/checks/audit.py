"""Regression check of gears, hands and calendar: reports only what differs from known.json.
  python -B audit.py [--site build/site] [--src blender] [--accept]
Python 3.10+, Node 22+ (full ICU); only on trusted project snapshots. Exit 0 nothing new, 1 new failure, 2 other change.
--accept records the present state as known: use it only after every reported line has been judged."""
from pathlib import Path
import argparse, csv, json, math, os, runpy, subprocess, sys
from collections import Counter
from fractions import Fraction

out = Path(__file__).resolve().parent; root = out.parent
args = argparse.ArgumentParser(); args.add_argument('--site', default='build/site'); args.add_argument('--src', default='blender'); args.add_argument('--accept', action='store_true'); args = args.parse_args()
site = root/args.site
src = root/args.src
sys.path.insert(0,str(src))
sys.dont_write_bytecode = True
modules = [runpy.run_path(str(f))['M'] for f in sorted(src.glob('*/module.py'))]
parts = {(m.key,p.id):p for m in modules for p in m.parts.values()}
raw = {(p['mod'],p['id']):p for p in json.loads((root/'build/raw/geo.json').read_text())['parts']}
web = {p['id']:p for p in json.loads((site/'data/watch.json').read_text())['inst']}
def save(name, header, rows):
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
                          g['teeth']*g['m']/2,g['z0'],g['z1'],part.rate,raw[module,key]['rate']])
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
const code=fs.readFileSync(process.env.SITE+'/motion.js','utf8');
const {clock,pose}=await import('data:text/javascript;base64,'+Buffer.from(code).toString('base64'));
const inst=JSON.parse(fs.readFileSync(process.env.SITE+'/data/watch.json')).inst;
const times=[0,1,60,86400,604800,31*86400,365*86400];
console.log(JSON.stringify(times.map(dt=>{
 const now=clock(Date.UTC(2025,0,1,12,0,10)+dt*1000);
 const angles={};
 for(const p of inst.filter(p=>p.id.startsWith('hand_')||p.id==='sky_disc')){
   const a=pose(p,now); angles[p.id]=Math.atan2(a[1],a[0])*180/Math.PI;
 }
 return angles;
})));
"""
samples=json.loads(subprocess.check_output(['node','--input-type=module','-e',js],cwd=root,env={**os.environ,'TZ':'UTC','SITE':str(site)}))
# Dial scale, nominal dial-facing deg/s (or mean for indexed indications), Blender axle.
spec={
'hour':('12小时',1/120,'drive_hour'),'minute':('60分',.1,'centre_arbor'),
'seconds':('60秒',6,'drive_six'),'chrono':('右侧刻度逆跳136°/60秒',-136/60,'chrono_tube'),
'split':('左侧刻度逆跳136°/60秒',136/60,'split_tube'),
'left_short':('计时每分钟跳6°',.1,None),'right_third':('计时12小时',1/120,None),
'left_long':('C模式待核，网页固定319°',None,'drive_left'),
'right_long':('M模式待核，网页固定137°',None,'drive_right'),
'hour_zone':('闹铃时间针，网页固定281°',None,None),
'moon':('平均朔望月29.530589日',360/29.530589/86400,None),
'date':('希伯来日12°/日，月末复位',12/86400,None),
'left_third':('平闰年12/13月切换',None,None),
'right_short':('19年周期，每年18°后复位',None,None),
'six_short':('赎罪日日期，网页按年13°跳转',None,None),
'back_star':('公历日期逆跳173°/30格',173/30/86400,'drive_back_star'),
'back_right_long':('第二时区分',.1,'drive_back_right'),
'back_right_short':('第二时区时',1/120,None),
'back_day':('星期7格',360/604800,None),
'back_left_long':('周数52格，第53周封顶',360/52/604800,'drive_back_left'),
'back_left_short':('24个月份刻度，15°/月',None,None),
'back_sun':('年周期，代码固定365日',360/365/86400,None),
'sky_disc':('星盘逆转，按恒星日',-360/86164.0905,None),
'back_gauge':('均时差3.2°/分钟',None,None)}
for n,label in zip(('l1','l2','r1','r2'),('昼长','日出','夜长','日落')):
    spec['back_fan_'+n]=(label+'，逐日非线性',None,None)
axes={p.id:p for p in parts.values()}
ids={k for k in axes if k.startswith('hand_')}|set(samples[0])
hands=[]
for k in sorted(ids):
    name=k.removeprefix('hand_')
    label,speed,shaft=spec.get(name,('模式扇区，未独立驱动',None,None))
    front=not (name.startswith('back_') or name=='sky_disc')
    direction=-1 if front else 1
    model=raw.get(('E',k),{}).get('rate')
    axle=axes[shaft].rate if shaft else None
    delta=[direction*math.remainder(s[k]-samples[0][k],360) for s in samples[1:]] if k in samples[0] else []
    status='REVIEW'
    reason='缺少明确传动或需验证事件规律'
    if shaft and speed is not None:
        ok=delta and close(axle,direction*speed) and close(model,axle) and close(axes[k].rate,model)
        if ok and close(delta[0],speed):
            status,reason='PASS','轴与针标称速度一致'
        else:
            status,reason='FAIL','轴速或运动形式与网页不符'
    if shaft and speed is None and axle and delta and not any(delta):
        status,reason='FAIL','网页固定，Blender轴持续旋转'
    if name=='back_day' and model is None: reason='网页新增星期针'
    hands.append([status,k,label,shaft,axle,model,speed,speed/.1 if speed is not None else None,
                  -direction*speed/.1 if speed is not None else None,reason,str(Fraction(abs(10*speed)).limit_denominator(10000000)).replace('/', '∶') if speed is not None else '',*(delta or ['']*6)])
save('hands.csv','结论 指针 刻度或网页行为 对应轴 轴速正面CCW Blender针速正面CCW 目标盘面顺时针度每秒 盘面速度/分针 同坐标轴速/分针 说明 等效主动齿数∶从动齿数 网页1秒Δ° 网页1分Δ° 网页1天Δ° 网页7天Δ° 网页31天Δ° 网页365天Δ°',hands)
def workbook():
    from openpyxl import Workbook
    from openpyxl.styles import Font, PatternFill
    from openpyxl.utils import get_column_letter
    book=Workbook()
    guide=book.active
    guide.title='口径'
    notes=[
        '57260 | R8 src_v × R12 site_r | 机械一致性审计',
        '依据 m14 正面、m1 背面、fan 扇区、sheet 索引及 motion.js。照片用于辨认刻度，无法确认原厂内部齿数。',
        'FAIL 表示按现有轴直接驱动时不一致。逆跳需额外机构。REVIEW 表示缺少驱动证据或需事件验证。',
        '速度单位 °/秒。Blender 正面逆时针为正。盘面从各自一侧看顺时针为正。背面换向后再与中心分针比较。',
        '等效齿比取相对于中心分针的速率绝对值。间歇针按平均或扫程计算，实际复合轮方案不唯一。',
        '网页采样自 2025-01-01 12:00:10 UTC，Δ 是相对起点的最短角差，整圈为零。未测试所有历法边界。',
        '分度半径=mZ/2。外啮合反转、内啮合同向。中心距误差≤0.04mm，轴向重叠≥0.15mm，转速容差沿用原 check.py。',
        'STATIC 为零速对，未验证运动。LINK 表示参与显式啮合。层索引从0开始，-1表示最后一层。',
        '只核对生成器声明与导出数据，未从网格反数齿、模拟动力或检查齿形干涉。模式指针的固定值仅代表当前状态。']
    for line in notes:
        guide.append([line])
    guide.column_dimensions['A'].width=138
    for title,file in [('指针','hands'),('啮合','gears'),('齿层','inventory')]:
        ws=book.create_sheet(title)
        with (root/'build'/(file+'.csv')).open(encoding='utf-8-sig') as f:
            for row in csv.reader(f):
                for i,value in enumerate(row):
                    try: row[i]=float(value)
                    except ValueError: pass
                ws.append(row)
        ws.freeze_panes='C2'
        ws.auto_filter.ref=ws.dimensions
        for col in ws.columns:
            ws.column_dimensions[get_column_letter(col[0].column)].width=max(16,max(len(str(c.value).encode()) for c in col)+2)
        for row in list(ws.rows)[1:]:
            color={'FAIL':'FFD6CF','PASS':'C6F0DC','REVIEW':'FFF0BF'}.get(row[0].value,'DDEAF5')
            row[0].fill=PatternFill('solid',fgColor=color)
    for ws in book:
        for cell in ws[1]:
            cell.fill=PatternFill('solid',fgColor='173956')
            cell.font=Font(color='FFFFFF',bold=True)
    book.save(root/'build/audit.xlsx')

# ---- every day of 2025-2044 through the clock of the page
days = json.loads(subprocess.check_output(['node', str(out/'days.mjs'), str(site/'motion.js')], text=True, env={**os.environ, 'TZ': 'America/Los_Angeles'}))

# ---- compare with what was judged before. Values are kept, not only names: a known exception that changes is reported again
num = lambda x: None if x in ('', None) else round(float(x), 12)
now = dict(
    hands={r[1]: [r[0], num(r[4]), num(r[5]), num(r[6]), *[num(x) for x in r[11:]]] for r in hands},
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
why = {r[1]: r[9] for r in hands} | {f'{r[1]}[{r[3]}] > {r[2]}[{r[4]}]': r[21] for r in gears}
for group in ('hands', 'gears', 'teeth', 'days'):
    a, b = known[group], now[group]
    for k in sorted(a.keys() | b.keys()):
        if k not in b: tell(2, f'{group}: {k} is gone, was {a[k]}')
        elif k not in a: tell(1 if group == 'days' or b[k][0] == 'FAIL' else 2, f'{group}: {k} is new: {b[k]} {why.get(k, "")}')
        elif not same(a[k], b[k]): tell(1 if group == 'days' or b[k][0] == 'FAIL' else 2, f'{group}: {k} {why.get(k, "")}\n            was {a[k]}\n            now {b[k]}')
if known['parts'] != now['parts']: tell(2, f"parts: was {known['parts']}, now {now['parts']}")
count = lambda rows: ', '.join(f'{v} {k}' for k, v in sorted(Counter(r[0] for r in rows).items()))
try: workbook()
except ImportError: pass
print(f'{"OK, nothing new" if not worst else "SEE ABOVE"} | {args.site} | hands: {count(hands)} (known) | gears: {count(gears)} | days checked: 2025-2044')
sys.exit(worst)
