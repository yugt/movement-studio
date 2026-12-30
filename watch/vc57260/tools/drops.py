# how far each rack falls: hour 1-12, quarter 0-3, minute 0-14, touching the real snails
import os,sys,json; S=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/blender/B_strike'; sys.path[:0]=[S,os.path.dirname(S)]; k=sys.argv[1]; L=sys.argv[2:]; o=[]
for T in L:
    import subprocess
    r=subprocess.run([sys.executable,'-B','-c',"import os,sys;sys.path[:0]=[%r,%r];g={'__name__':'x','__file__':%r};exec(open(%r).read(),g);print('D',g['D'])"%(S,os.path.dirname(S),S+'/strike_kin.py',S+'/strike_kin.py')],env=dict(os.environ,STRIKE_TIME=T),stdout=subprocess.PIPE,stderr=subprocess.STDOUT,universal_newlines=True); print(T,[l for l in r.stdout.splitlines() if l.startswith('D')] or r.stdout[-600:],flush=True)
