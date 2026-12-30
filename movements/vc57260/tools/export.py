"""all 619 parts as raw arrays: raw/geo.bin + raw/geo.json (one entry per part and material), chains, colours.  positions are part-local (static parts: watch coordinates)"""
import bpy, sys, json, math, time
import numpy as np, os
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC=ROOT+'/blender'; OUT=ROOT+'/build/raw'; sys.path.insert(0, SRC); import film_story as F
t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); mats,O=F.build(); print('BUILD',round(time.time()-t0,1),flush=True)
f=open(OUT+'/geo.bin','wb'); parts=[]; off=0; used={}
for (k,i),(o,p) in O.items():
    me=o.data; me.calc_loop_triangles(); n=len(me.loops); co=np.zeros(len(me.vertices)*3,'f4'); me.vertices.foreach_get('co',co); co=co.reshape(-1,3); vi=np.zeros(n,'i4'); me.loops.foreach_get('vertex_index',vi)
    no=np.zeros(n*3,'f4'); me.corner_normals.foreach_get('vector',no); no=no.reshape(-1,3); lt=np.zeros(len(me.loop_triangles)*3,'i4'); me.loop_triangles.foreach_get('loops',lt); lt=lt.reshape(-1,3); mi=np.zeros(len(me.loop_triangles),'i4'); me.loop_triangles.foreach_get('material_index',mi); pr=[]
    for m in range(len(me.materials)):
        L=lt[mi==m]
        if not len(L): continue
        c=np.unique(L); rows=np.concatenate([co[vi[c]],no[c]],1); key=np.round(rows*np.array([1e4]*3+[2e2]*3)).astype('i8'); _,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); r=rows[first].astype('f4'); r[:,3:]/=np.maximum(np.linalg.norm(r[:,3:],axis=1),1e-9)[:,None]
        ix=np.zeros(n,'u4'); ix[c]=inv.ravel(); ix=ix[L].ravel(); name=me.materials[m].name.split('.')[0]; used[name]=used.get(name,0)+len(L); a=r.tobytes(); b=ix.tobytes(); f.write(a); f.write(b); pr.append(dict(mat=name,v=len(r),t=len(L),off=off)); off+=len(a)+len(b)
    ch=[[list(map(float,j[0])),j[1],float(j[2]),float(j[3])] for j in (getattr(p,'chain',None) or [])]
    parts.append(dict(mod=k,id=i,axis=list(p.axis) if p.axis else None,rate=float(p.rate or 0),chain=ch,prims=pr))
M={}
for n in used:
    b=mats[n].node_tree.nodes['Principled BSDF']; M[n]=dict(color=list(b.inputs['Base Color'].default_value)[:3],rough=b.inputs['Roughness'].default_value,metal=b.inputs['Metallic'].default_value,tris=used[n])
M['sunray']['rough']=.3 if 'sunray' in M else 0
if 'brushed' in M: M['brushed']['rough']=.22
import look
for n,c in look.COL.items():
    if n in M: M[n]['rough']=c[1]
sys.path.insert(0,ROOT+'/tools'); import stamp
json.dump(dict(made_from=stamp.stamp(),parts=parts,mats=M),open(OUT+'/geo.json','w')); print('DONE',len(parts),off/1e6,'MB',M,round(time.time()-t0,1))
