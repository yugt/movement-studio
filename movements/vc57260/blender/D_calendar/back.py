# ================================================================ back plate (exec'd by module.py). Outer face looks to -z.
Q1, Q2, CK = (-16.0, -15.58), (-16.55, -16.12), (-16.9, -16.62)
bp = M.part('plate_back', '背面天文历法夹板', 'inferred'); poly(bp, S['bplate'], -15.2, -14.7, 'plate', .12)
bp.ring((0, -18.6), 11.72, 12.5, -15.34, -15.15, 'gold', .08)                       # chamfer ring round the tourbillon
for i, (a0, a1) in enumerate(((10, 60), (66, 116), (122, 172), (188, 232), (308, 352))):
    bp.sector((0, 0), 34.55, 35.65, a0, a1, -15.38, -15.15, 'silver', .06)
    for j in range(1, 10): bp.prism(capsule(pol((0, 0), 34.75, a0+(a1-a0)*j/10), pol((0, 0), 35.45, a0+(a1-a0)*j/10), .09), -15.44, -15.36, (), 'ink', .01)
for i, (q, za) in enumerate(L.BPOSTS):
    f = M.part(f'pillar_back_{i+1}', '背面夹板立柱', 'inferred'); f.lathe([(0, -14.75), (1.0, -14.75), (1.0, -14.55), (.72, -14.4), (.72, za-.2), (1.0, za-.05), (1.0, za), (0, za)], q, 'polish', 32)
    M.fits(f.id, 'plate_back'); s = stud(f'pillar_back_screw_{i+1}', '立柱螺钉', q, -14.3, -15.2, .75, ('plate_back', f.id), up=-1)
def arbor_part(id, zh, q, r=.35, bottom=CK[0], top=-15.0, src='inferred'):
    p = M.part(id, zh, src, q); p.arbor(bottom, top, r); M.fits(id, 'plate_back'); return p
bi = M.part('back_input', '背面输入轴', 'inferred', L.BI, CENTRE_RATE); bi.arbor(-16.05, -12.30, .3); TEETH['bi'] = None
bi.disc(L.BI, .8, -12.45, -12.30, 0, 'polish', .02).ring(L.BI, .56, .8, -12.32, -12.26, 'polish', .01)   # coaxial socket round the lower end of A's centre arbor (r .5, ends at -12.32); stays under A's centre jewel (-12.27)
M.fits('back_input', 'A:centre_arbor')
pinion(bi, 'bi', L.BI, 10, .25, *Q1)
wa = arbor_part('back_wheel_a', '背面一轮', L.WA)
wheel(wa, 'wa', L.WA, 40, .25, *Q1, drv='bi', spokes=5)
pinion(wa, 'wap', L.WA, 10, .30, *Q2)
ds = arbor_part('drive_back_star', '背面星盘驱动轴', L.BSTAR, .5, -17.17, -14.75); sw = loose('back_date_wheel', '星盘程序轮（松套）', 'drive_back_star', L.BSTAR)
wheel(sw, 'bs', L.BSTAR, 60, .30, *Q2, drv='wap', mat='gold', spokes=6)
pinion(sw, 'bsp', L.BSTAR, 10, .30, *Q1); sw.ring(L.BSTAR, .53, .85, *sorted((Q1[1], Q2[0]))[:2], 'polish', .01) if Q1[0]-Q2[1] > .05 else None; bored(sw)
cl = arbor_part('back_idler_left', '背面左过轮', L.CL, bottom=-16.05); cl.disc(L.CL, .9, -16.07, -15.98, 0, 'steel', .02)
wheel(cl, 'cl', L.CL, 40, .30, *Q1, drv='bsp', mat='steel', spokes=5)
lf = arbor_part('drive_back_left', '背面左盘驱动轴', L.BL, .5, -17.17, -14.75); ww = loose('week_dial_wheel', '周数程序轮（松套）', 'drive_back_left', L.BL)
wheel(ww, 'bl', L.BL, 70, .30, *Q1, drv='cl', spokes=6, hub=.18, rim=.86); bored(ww)
cr = arbor_part('back_idler_right', '背面右过轮', L.CR, bottom=-16.05); cr.disc(L.CR, .9, -16.07, -15.98, 0, 'steel', .02)
wheel(cr, 'cr', L.CR, 36, .30, *Q1, drv='bsp', mat='steel', spokes=4)
m1 = arbor_part('back_reduction_wheel', '月相减速轮', L.M1)
wheel(m1, 'm1', L.M1, 59, .30, *Q1, drv='cr', spokes=5, rim=.84)
pinion(m1, 'm1p', L.M1, 12, .30, *Q2)
rt = arbor_part('drive_back_right', '背面右盘驱动轴', L.BR_, .5, -17.17, -13.55); mw = loose('moon_dial_wheel', '29.5 日轮（松套）', 'drive_back_right', L.BR_)
wheel(mw, 'br', L.BR_, 60, .30, *Q2, drv='m1p', spokes=6); bored(mw)
# the minute hand of the second time zone: 28 - 28 - 28 - 28 from the centre arbor, behind the back plate; the idlers stand where the plate is solid
QZ = (-14.2, -13.75); ZA, ZB = (6.8367, -(49-6.8367**2)**.5), (13.675, -(49-6.325**2)**.5)
drill(bp, [ZA, ZB], .33); wheel(bi, 'z0', L.BI, 28, .25, *QZ, spokes=4); M.fits('back_input', 'plate_back')
for id_, zh_, q_, k_, d_ in (('zone_idler_1', '第二时区过轮一', ZA, 'z1', 'z0'), ('zone_idler_2', '第二时区过轮二', ZB, 'z2', 'z1')):
    zi = M.part(id_, zh_, 'inferred', q_); zi.arbor(-14.95, -13.6, .3); wheel(zi, k_, q_, 28, .25, *QZ, drv=d_, mat='steel', spokes=4); M.fits(id_, 'plate_back')
wheel(rt, 'z3', L.BR_, 28, .25, *QZ, drv='z2', spokes=4)
CN = dict(cock_star=[(L.BSTAR, .57, 'drive_back_star')], cock_left=[(L.BL, .57, 'drive_back_left')],
          cock_right=[(L.BR_, .57, 'drive_back_right'), (L.M1, .42, 'back_reduction_wheel')], cock_input=[(L.WA, .42, 'back_wheel_a')])
CZH = dict(cock_star='星盘轮系夹板', cock_left='背面左夹板', cock_right='背面右夹板', cock_input='背面输入夹板')
for k, sh_ in S['cocks'].items():
    c = M.part(k, CZH[k], 'inferred'); poly(c, sh_, *CK, 'cock', .09)
    for i, q in enumerate(S['cfeet'][k]):
        c.lathe([(0, CK[1]-.02), (.95, CK[1]-.02), (.68, -16.4), (.68, -15.35), (.95, -15.18), (0, -15.18)], q, 'polish', 32)
        stud(f'{k}_screw_{i+1}', '夹板螺钉', tuple(q), -15.7, CK[0], .45, (k,), up=-1)
    for q, r, w in CN[k]: jewelring(c, q, CK[0], r+.03, 1.0 if r > .5 else .85, up=-1); M.fits(k, w)
BSZ = dict(back_star_decl=('赤纬星轮', 'gold'), back_star_zodiac=('黄道星轮', 'gold'), back_star_equation=('时差星轮', 'steel'), back_star_tide=('八点星轮', 'gold'))
for k, (c, r, n, a0) in L.BSTARS.items():
    zh, mat = BSZ[k]; s = M.part(k, zh, 'inferred', c, 0.)
    s.gear(int(r*13), 2*r*.90/int(r*13), *Q1, 0, 'steel' if mat == 'gold' else 'gold', bore=.4, xy=c)
    s.disc(c, r*.55, -16.14, -15.98, .4, mat); s.prism(star(c, r, n, a0), Q2[0], Q2[1], [circ(*c, .4, 32)], mat, .1)
    s.disc(c, r*.4, -15.6, -15.18, .4, 'steel', .03)
    stud(k+'_screw', '星轮轴螺钉', c, -14.8, Q2[0]-.02, min(.95, r*.25), (k, 'plate_back'), up=-1)
    d, side, Ln = L.BJUMPERS[k]; phi, Pv, F, w = L.jumper(c, r, n, a0, d, side, Ln)
    out = [w(.68*r+.25, -.1), w(.68*r+.25, .1), w(r+.45, .55), w(r+.5, 1.3), w(r+.45, Ln*.6), w(r+.65, Ln-.5), w(r+.45, Ln+.4), w(r+1.15, Ln+.9), w(r+1.8, Ln+.2), w(r+1.55, Ln-.8), w(r+1.4, Ln*.55), w(r+1.5, 1.2), w(r+1.35, .1), w(r+.6, -.65)]
    j = M.part(k+'_jumper', '定位杆', 'inferred', Pv); j.prism(smooth(out, 5), Q2[0], Q2[1], [circ(*Pv, .38, 32)], 'steel', .1)
    sense = (-(w(.68*r, 0)[1]-Pv[1])*math.cos(math.radians(phi))+(w(.68*r, 0)[0]-Pv[0])*math.sin(math.radians(phi)))
    j.swing = (0, 1.5) if sense > 0 else (-1.5, 0)
    stud(k+'_jumper_screw', '定位杆螺钉', Pv, -14.8, Q2[0]-.02, .65, (j.id, 'plate_back'), up=-1)
    sp = M.part(k+'_spring', '定位簧', 'inferred'); line = smooth([w(r+1.55, 1.0), w(r+2.2, Ln*.35), w(r+2.8, Ln*.65), F], 8, closed=False); sp.tube([(x, y, -16.33) for x, y in line], .15, 'spring')
    sp.disc(F, .85, -16.5, -15.18, 0, 'steel', .08); M.fits(sp.id, j.id); M.fits(sp.id, 'plate_back')
    stud(k+'_spring_screw', '簧片螺钉', F, -15.7, -16.5, .65, (sp.id,), up=-1)
for i, q in enumerate(((-2.0, 33.0), (19.0, 29.0), (-31.5, 4.0), (33.0, -5.0), (-12.0, -4.0), (12.5, -4.5), (-17.0, 30.0), (-31.0, -13.0))): bp.jewel(q, -15.22, .85, up=-1)
for _k in list(BSZ)+['cock_star', 'cock_left', 'cock_right', 'cock_input', 'equation_cam']: M.fits(_k, 'plate_back')      # feet and posts
M.fits('back_input', 'A:centre_bridge')
