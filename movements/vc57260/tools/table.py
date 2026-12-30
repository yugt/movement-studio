import json,re,glob,ast,os,numpy as np
H=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/build/'; D={'H':{},'Q':{},'M':{}}
for f in glob.glob(H+'strike/d_*.txt'):
    for l in open(f):
        T,b=l.split(' ',1); d=ast.literal_eval(re.search(r'\{.*\}',b).group(0).replace('np.float64','')); h,m=T.split(':'); m=float(m)
        for k,n in (('H',int(h)),('Q',int(m//15)),('M',int(m%15))): D[k].setdefault(n,[]).append(d[k])
for k in D: print(k,{n:(round(min(v),2),round(max(v),2)) for n,v in sorted(D[k].items())})
drop={k:[round(float(np.mean(D[k].get(n,[0]))),2) for n in range({'H':13,'Q':4,'M':15}[k])] for k in D}
def load(T):
    K=json.load(open(H+f'strike/k_{T}.json')); A={k:np.array(v) for k,v in K['angles'].items()}; i0=int(K['t_run']*30)+2; th=A['rack_hour']; return K,A,i0,th
K,A,i0,th=load('12:59.5'); V=4.8; Trun,D12=K['t_run'],th[i0-3:i0+2].min()
def at(K,t): a=np.array(K['angles']['rack_hour']); return np.interp(t,np.arange(len(a))/30,a)
bl={i:[round(float(at(K,t)),3) for t in K['strikes'][str(i)]] for i in range(5)}; print('blows by rack angle',bl)
g=np.arange(-108,1)*.5 if False else np.arange(int(th.min()/.15)-1,1)*.15; end=np.argmax(th>=-1e-6) if (th[i0:]>=-1e-6).any() else 0; e=i0+np.argmax(th[i0:]>=-1e-6)
t=lambda n:[round(float(x),2) for x in np.interp(g,th[i0:e+1],A[n][i0:e+1])]
out=dict(step=.15,first=round(float(g[0]),2),drop=drop,blows=bl,trip=[t(f'trip_{i}') for i in range(5)],pawl=[t(f'pawl_{i}') for i in range(5)],hook=t('rack_hook'),lift=[max(-x for x in A['release_lever']) ,max(A['release_lever'])],fallHook=float(A['rack_hook'].min()))
json.dump(out,open(H+'strike/table.json','w'),separators=(',',':'))
# the longest strike must contain the shorter ones
for T in ('3:58.5','7:20.5'):
    k,a,j,x=load(T); h,m=T.split(':'); m=float(m); q,mm=int(m//15),int(m%15); ex={0:q,1:mm,2:q,3:q}
    for i in range(5):
        s=[float(at(k,z)) for z in k['strikes'][str(i)]]; lim={0:drop['Q'][q],1:drop['M'][mm],2:drop['Q'][q],3:drop['Q'][q],4:None}[i]
        b=[z for n,z in enumerate(bl[i]) if (z>lim if lim is not None else (z>drop['H'][int(h)] if n<12 else z>drop['Q'][q]))]
        print(T,'hammer',i,len(s),len(b),'largest gap deg',round(max([abs(p-r) for p,r in zip(s,b)] or [0]),2) if len(s)==len(b) else (s,b))
print('bytes',len(json.dumps(out)), 'release',out['lift'],out['fallHook'])
