"""Story landing audit. blender -b -t 2 --python-exit-code 3 -P landing.py -- [--selftest | --order order.json]
Default stdout: SHOT summaries and one JSON PAIR record per detected pair.
SHOT fields: id, frames, lands, active frames, part-frames, broad-phase
tests (shared when paths coincide), original candidate pairs, elapsed seconds.
Use --detail for individual samples [frame,volume,area,maxZ,both,dx,dy,dz].
Distances in mm, volumes in mm^3. Requires g++ and a writable working directory.
The raw log retains contacts for inspection. Compare against findings.json for
editorial priority, exclusions and fixes. No rendering or source writes.
"""
import argparse
import ctypes as ct
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
from collections import defaultdict

sys.dont_write_bytecode = True
import bpy
import numpy as np

# Rasterise the actual triangles along watch Z. Each grid point stores an
# ordered list of signed crossings. Nonzero winding gives the union even
# where a part has several overlapping solids. Skip unclosed rays.
KERNEL = r"""
#include <algorithm>
#include <cmath>
#include <vector>
using namespace std;
struct Point {double x,y,z;};
struct Node {float z; int next,sign;};
struct Grid {
    int x0,y0,w,h;
    vector<int> head;
    vector<Node> nodes;
    Grid(int x,int y,int W,int H):x0(x),y0(y),w(W),h(H),head(W*H,-1) {}
    int get(int x,int y) const {
        if(x<x0 || y<y0 || x>=x0+w || y>=y0+h) return -1;
        return head[(y-y0)*w+x-x0];
    }
    void insert(int x,int y,double z,int sign) {
        int *link=&head[(y-y0)*w+x-x0];
        while(*link>=0 && nodes[*link].z<z) link=&nodes[*link].next;
        int prev=*link;
        *link=nodes.size();
        nodes.push_back({float(z),prev,sign});
    }
    void triangle(Point a,Point b,Point c) {
        double det=(b.x-a.x)*(c.y-a.y)-(c.x-a.x)*(b.y-a.y);
        if(abs(det)<1e-14) return;
        if(a.y>b.y) swap(a,b);
        if(b.y>c.y) swap(b,c);
        if(a.y>b.y) swap(a,b);
        for(int y=ceil(a.y);y<c.y;y++){
            auto cut=[y](Point p,Point q) {
                double u=(y-p.y)/(q.y-p.y);
                return Point{p.x+u*(q.x-p.x),double(y),p.z+u*(q.z-p.z)};
            };
            Point l=cut(a,c), r=y<b.y?cut(a,b):cut(b,c);
            if(l.x>r.x) swap(l,r);
            for(int x=ceil(l.x); x<r.x; x++)
                insert(x,y,l.z+(r.z-l.z)*((x-l.x)/(r.x-l.x)),det>0?1:-1);
        }
    }
    // Reduce each list to pairs of endpoints.
    void finish() {
        for(int &first:head){
            int winding=0, *tail=&first;
            for(int i=first;i>=0;i=nodes[i].next){
                int old=winding;
                winding+=nodes[i].sign;
                if(!old || !winding){ *tail=i; tail=&nodes[i].next; }
            }
            *tail=-1;
            if(winding) first=-1;
        }
    }
    double next(int &i)const {double z=nodes[i].z; i=nodes[i].next; return z;}
};
extern "C" Grid *raster(int n,const float *v,int m,const int *tri,const double *a,double pitch) {
    vector<Point> p(n);
    double xmin=1e9,xmax=-1e9,ymin=xmin,ymax=xmax;
    for(auto &q:p){
        auto row=[&](int j){return a[j]*v[0]+a[j+1]*v[1]+a[j+2]*v[2]+a[j+3];};
        q={row(0)/pitch-.47139,row(4)/pitch-.53713,row(8)};
        xmin=min(xmin,q.x); xmax=max(xmax,q.x); ymin=min(ymin,q.y); ymax=max(ymax,q.y);
        v+=3;
    }
    int x=floor(xmin)-1,y=floor(ymin)-1;
    Grid *g=new Grid(x,y,ceil(xmax)-x+2,ceil(ymax)-y+2);
    g->nodes.reserve(g->head.size());
    for(int i=0;i<m;i++,tri+=3) g->triangle(p[tri[0]],p[tri[1]],p[tri[2]]);
    g->finish();
    return g;
}
extern "C" void release(Grid *g){delete g;}
// (A intersect B) minus seated A, in the translating frame of B.
// Return total excess length, occupied columns and max contiguous depth.
extern "C" void measure(const Grid *a,const Grid *b,const Grid *base,double *out){
    double total=0,area=0,depth=0;
    for(int y=max(a->y0,b->y0);y<min(a->y0+a->h,b->y0+b->h);y++)
    for(int x=max(a->x0,b->x0);x<min(a->x0+a->w,b->x0+b->w);x++){
        int i=a->get(x,y),j=b->get(x,y);
        if(i<0 || j<0) continue;
        double col=0;
        auto add=[&](double length){
            if(length>1e-5){col+=length;depth=max(depth,length);}
        };
        while(i>=0 && j>=0){
            int u=i,v=j;
            double lo=max(a->next(u),b->next(v));
            double r=a->next(u),s=b->next(v),hi=min(r,s);
            if(hi>lo){
                for(int k=base?base->get(x,y):-1;k>=0 && lo<hi;){
                    double p=base->next(k),q=base->next(k);
                    add(min(hi,p)-lo);
                    lo=max(lo,q);
                }
                add(hi-lo);
            }
            if(r<=s) i=u;
            if(s<=r) j=v;
        }
        if(col>0){total+=col;area++;}
    }
    out[0]=total;out[1]=area;out[2]=depth;
}
"""


def compile_kernel():
    with tempfile.TemporaryDirectory(dir='.') as tmp:
        path = os.path.abspath(tmp + '/raster.so')
        subprocess.run(['g++', '-std=c++17', '-O3', '-shared', '-fPIC', '-x', 'c++',
                        '-', '-o', path], input=KERNEL.encode(), check=True,
                       env=dict(os.environ, TMPDIR=os.path.abspath(tmp)))
        lib = ct.CDLL(path)
    ptr = ct.c_void_p
    lib.raster.argtypes = [ct.c_int, ptr, ct.c_int, ptr, ptr, ct.c_double]
    lib.raster.restype = ptr
    lib.measure.argtypes = [ptr]*4
    lib.release.argtypes = [ptr]
    lib.measure.restype = lib.release.restype = None
    return lib


class Grid:
    def __init__(self, mesh, matrix, pitch):
        verts, faces = mesh
        transform = np.ascontiguousarray(matrix, dtype='d')
        self.ptr = lib.raster(len(verts), verts.ctypes.data, len(faces), faces.ctypes.data,
                              transform.ctypes.data, pitch)
        self.pitch = pitch

    def __del__(self):
        lib.release(self.ptr)

    def overlap(self, other, seated=None):
        out = (ct.c_double*3)()
        lib.measure(self.ptr, other.ptr, seated.ptr if seated else None, out)
        return out[0]*self.pitch**2, out[1]*self.pitch**2, out[2]


def geometry(me):
    v = np.empty((len(me.vertices), 3), 'f')
    me.vertices.foreach_get('co', v.ravel())
    tri = np.empty((len(me.loop_triangles), 3), 'i')
    me.loop_triangles.foreach_get('vertices', tri.ravel())
    return v, tri


def selftest():
    # A 2 mm cube, a through hole made of four rails and a small pin.
    faces = np.array([(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5),
                      (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6),
                      (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)], 'i')
    def box(x=0, y=0, z=0, a=1, b=1, c=1):
        return [(x+i*a, y+j*b, z+k*c) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
    def solid(*boxes):
        mesh = np.array(boxes, 'f').reshape(-1, 3), np.vstack([faces+8*i for i in range(len(boxes))])
        return Grid(mesh, np.eye(4), .05)
    cube = solid(box())
    hole = solid(box(-.75,a=.25), box(.75,a=.25), box(y=-.75,b=.25), box(y=.75,b=.25))
    pin = solid(box(a=.4,b=.4,c=2))
    for name, g, h, seat, want in [
            ('sweep', cube, cube, solid(box(4)), 8),
            ('blocked Z', solid(box(z=.5)), cube, solid(box(z=3)), 6),
            ('contained', solid(box(a=.5,b=.5,c=.5)), cube, None, 1),
            ('partial seat', cube, cube, solid(box(1)), 4),
            ('seat only', cube, cube, cube, 0),
            ('touch', solid(box(z=2)), cube, None, 0),
            ('through hole', pin, hole, None, 0)]:
        value = g.overlap(h, seat)[0]
        print(name, 'FAIL' if value else 'PASS', round(value, 5))
        assert abs(value-want) < 1e-5, name
    # Two incoming objects, disjoint at their seats. Translation must be
    # relative to the second object, even when neither is stationary.
    def path(a, b):
        seat = solid(box(x=4))
        return [solid(box(x=4+u-v)).overlap(cube, seat)[0] for u,v in zip(a,b)]
    assert path([-4,-2,0], [4,2,0]) == [0,cube.overlap(cube)[0],0]
    assert path([-4,-2,0], [-4,-2,0]) == [0,0,0]
    print('crossing FAIL, shared motion PASS')
    print('SELFTEST PASS')


def replan(F, ctx, path):
    """Expand the proposed edit in memory. Same part set, shot clocks and cameras."""
    rows = json.loads(Path(path).read_text())
    used = set()
    seq = []
    for s in ctx['story']['shots']:
        s['land'] = []
        for row in rows:
            if row['shot'] != s['id']:
                continue
            seq.append(row['step'])
            keys = {k for k in ctx['O'] if F.match(k, row['parts'])} - used
            assert keys, row
            used.update(keys)
            off = {'front': 70, 'back': -70, 'side': 'r120', 'preassembled': 0}[row['from']]
            t, dur = row['start'], row['duration']
            assert t+dur <= s['dur'] and dur > 0
            s['land'].append([row['parts'], t, dur, row.get('offset', off), 'none', 0])
    assert seq == list(range(1, len(rows)+1)) and used == set(ctx['O']), set(ctx['O'])-used
    F.plan(ctx)
    for s in ctx['story']['shots']:
        print('LAND',s['id'],json.dumps(s['land'],separators=(',',':')))


def audit(F, ctx, args):
    story = ctx['story']
    fps = story['fps']
    keys = list(ctx['O'])
    idx = {k:i for i,k in enumerate(keys)}
    names = [':'.join(k) for k in keys]
    parts = [ctx['O'][k][1] for k in keys]
    meshes = [geometry(ctx['O'][k][0].data) for k in keys]
    print('GEOMETRY', len(keys), 'parts', sum(len(tri) for v,tri in meshes), 'triangles', flush=True)
    lo = np.array([v.min(0) for v,_ in meshes])
    hi = np.array([v.max(0) for v,_ in meshes])
    center, extent = (hi+lo)/2, (hi-lo)/2
    hair = idx['T','hairspring']
    rest = meshes[hair][0].astype(float)
    spring = F.spring
    twist = np.clip((np.arccos(np.clip(-rest[:,2]/spring.H,-1,1))-spring.A0) /
                    (np.pi-2*spring.A0), 0, 1)
    radius = np.hypot(*rest[:,:2].T).max()
    center[hair,:2], extent[hair,:2] = 0, radius
    # film-only halves (film_story ctx['split']): while such a part lands the film shows two bodies, measure both; once seated, the whole part
    halves = {}
    for k, sp in ctx.get('split', {}).items():
        for sg, me in enumerate(sp['meshes']):
            me.calc_loop_triangles()
            halves.setdefault(idx[k], []).append(len(keys))
            keys.append(k); names.append(':'.join(k)+'#'+'+-'[sg]); parts.append(ctx['O'][k][1]); meshes.append(geometry(me))
            v = meshes[-1][0]; lo = np.vstack([lo, v.min(0)]); hi = np.vstack([hi, v.max(0)])
    center, extent = (hi+lo)/2, (hi-lo)/2
    spring_c = center[idx['T','hairspring']]
    spring_c[:2], extent[idx['T','hairspring'],:2] = 0, radius
    n = len(keys)
    mat = np.zeros((n,3,4))
    total = 0
    for s in story['shots']:
        shot = s['id']
        if args.shots and shot not in args.shots:
            continue
        on = sorted(idx[k] for k in s['_on'])
        land = {idx[k]:v for k,v in s['_land'].items()}
        twins = {}                                                        # landing index -> the body it stands in for when seated
        for i in list(land):
            if i in halves and keys[i] in s['_half']:
                a,b = land[i][:2]
                for h,path in zip(halves[i], (land[i][2:5], s['_half'][keys[i]])):
                    land[h] = (a,b,*path,None); twins[h] = i
        records = defaultdict(lambda: [[], []])
        frames = samples = candidates = 0
        for df in range(s['frames']):
            f, t = s['f0']+df, df/fps
            moving = [i for i,(a,b,off,side,x1,slide) in land.items()
                      if a-1e-6 <= t < a+b-1e-9 and (off.length or side.length or slide) and not (i in halves and halves[i][0] in land)]
            if not moving:
                continue
            frames += 1
            samples += len(moving)
            active = [i for i in on if i not in land or land[i][0]-1e-6 <= t]
            for i in halves:                                              # split parts still in the air are their halves
                h = halves[i][0]
                if h in land and t < land[h][0]+land[h][1]-1e-9:
                    active = [j for j in active if j != i]
                    if land[h][0]-1e-6 <= t: active += halves[i]
            # Exactly apply's clocks, including winding, strike, gimbals and spring.
            ctx['_wind'] = F.wind_angle(s,t) if 'wind' in s else (story['wound'] if shot>'08' else 0.)
            root = F.view(s,t)[0]
            inv = root.inverted()
            delta = np.zeros((2,n,3))
            for i in active:
                k = keys[i]
                L = F.local(ctx,s,t,*k,parts[i])
                mat[i] = tuple(L)[:3]
                if i in moving:
                    a,b,off,side,x1,slide = land[i]
                    # world_matrix = root @ Translation(off * ease + side * ease(x/x1)) @ L
                    total_, straight_ = F.land_delta(off,side,x1,(t-a)/b,slide)
                    delta[0,i], delta[1,i] = np.array(total_), np.array(straight_)
                    world, hidden = F.world_matrix(ctx,s,t,*k,parts[i],root, i in twins and i == halves[twins[i]][1])
                    actual = (inv @ world).translation
                    assert not hidden and np.max(abs(np.array(actual)-mat[i,:,3]-delta[0,i])) < .0002, (f,k)
            rot = mat[:,:,:3]
            mid = np.einsum('nij,nj->ni',rot,center)+mat[:,:,3]
            rad = np.einsum('nij,nj->ni',abs(rot),extent)
            cache = {}
            def grid(i, shift=(0.,0.,0.)):
                key = (i, *shift)
                if key not in cache:
                    if i == hair:
                        a = F.beat(parts[i], s['bc0']+F.turned(s,'beat',t))
                        ang = np.radians(a)*twist
                        x,y = rest[:,:2].T
                        v = meshes[i][0]
                        v[:,0] = x*np.cos(ang)-y*np.sin(ang)
                        v[:,1] = x*np.sin(ang)+y*np.cos(ang)
                    m = mat[i].copy()
                    m[:,3] += shift
                    cache[key] = Grid(meshes[i],m,args.pitch)
                return cache[key]

            same = np.array_equal(delta[0],delta[1])
            for mode in range(1 if same else 2):
                pos = mid+delta[mode]
                near = (np.abs(pos[moving,None]-pos[active]) < rad[moving,None]+rad[active]).all(2)
                for ii,jj in zip(*np.nonzero(near)):
                    i,j = moving[ii], active[jj]
                    # In a simultaneous pair take the earlier seat as reference.
                    if i == j or (j in moving and (sum(land[i][:2]),i)<(sum(land[j][:2]),j)):
                        continue
                    d = delta[mode,i]-delta[mode,j]
                    if np.max(abs(d)) < 1e-5:
                        continue
                    candidates += 1
                    seat = grid(i) if (abs(mid[i]-mid[j]) < rad[i]+rad[j]).all() else None
                    vol,area,depth = grid(i,d).overlap(grid(j),seat)
                    if vol > 1e-5:
                        sample = (f,vol,area,depth,int(j in moving),*d)
                        records[i,j][mode].append(sample)
                        if same:
                            records[i,j][1].append(sample)
        count = 0
        for (i,j),(real,straight) in sorted(records.items()):
            def stats(seq):
                if not seq:
                    return None
                f,v,a,h,b,*d = max(seq,key=lambda r:r[1])
                return dict(frames=[r[0] for r in seq],peak=f,mm3=round(v,6),mm2=round(a,5),
                            z_mm=round(h,5),both=[r[0] for r in seq if r[4]],
                            delta=[round(x,4) for x in d])
            # Counterfactual preserves the radial stem/control path too.
            kind = ('control_only' if not real else 'outside_only' if not straight
                    else 'blocked_without_outside')
            result = dict(shot=shot,moving=names[i],fixed=names[j],actual=stats(real),
                          straight=stats(straight),test=kind)
            if args.detail:
                result.update(raw=real,control=straight)
            print('PAIR',json.dumps(result,separators=(',',':')))
            count += bool(real)
        print('SHOT', shot, s['frames'], len(land), frames, samples, candidates, count,
              round(time.monotonic()-start,2), flush=True)
        total += count
    print('RESULT',total,'candidate pairs, including small contacts',args.pitch,'mm XY',
          round(time.monotonic()-start,2),'seconds')


if __name__ == '__main__':
    start = time.monotonic()
    parser = argparse.ArgumentParser()
    parser.add_argument('--selftest',action='store_true')
    parser.add_argument('--pitch',type=float,default=.08)
    parser.add_argument('--detail',action='store_true')
    parser.add_argument('--shots',nargs='+')
    parser.add_argument('--order')
    args = parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    lib = compile_kernel()
    if args.selftest:
        selftest()
    else:
        here = Path(__file__).resolve().parent
        default = here.parent if here.name=='checks' else here/'modules'
        sys.path.insert(0,os.getenv('MOD') or str(default))
        import film_story as F
        context = F.setup(bpy.context.scene)
        missing = set(context['O'])-context['story']['shots'][-1]['_on']
        if missing:
            print('UNSCHEDULED',sorted(missing))
        if args.shots:
            unknown = set(args.shots)-{s['id'] for s in context['story']['shots']}
            if unknown:
                parser.error('unknown shot(s): '+str(unknown))
        if args.order:
            replan(F,context,args.order)
        audit(F,context,args)
