import sys,os,math; H=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[H,os.path.dirname(H)]
import check
M=check.load('A_movement')
S={}
for p in M.parts.values():
    if p.axis and p.rate:
        for q in p.prims:
            for g,a,b in check.slabs(q): S.setdefault(p.id,[]).append(check.sweep(g,p.axis))
from shapely.geometry import Point
from shapely.ops import unary_union
U=unary_union([g for v in S.values() for g in v]+[Point(check.C.TB).buffer(11.55)])
import shapely
def near(p,r=1.0,gap=.15):
    out=[]
    for i in range(-30,31):
        for j in range(-30,31):
            q=(p[0]+i*.2,p[1]+j*.2)
            if U.distance(Point(q))>r+gap and math.hypot(*q)<36-1.6: out.append((math.dist(p,q),round(q[0],1),round(q[1],1)))
    return min(out) if out else None
for n,p in dict(F1=(-9.6,-6.4),F5=(22,-3),F5b=(25,-1)).items(): print(n,p,near(p))
for n,p in M.parts.items():
    for q in p.prims:
        for g,a,b in check.slabs(q):
            if p.axis and p.rate: g=check.sweep(g,p.axis)
            if min(b,-9.6)-max(a,-13.9)>.015:
                from shapely.geometry import box
                A=g.intersection(box(10.5,-23.5,14.6,-13.5)).area; B_=g.intersection(box(-13.6,-31.5,14.6,-7.2)).area
                if A>.02: print("BLOCKBOX",n,round(A,2))
                elif B_>.02: print("Tbox",n,round(B_,2))
