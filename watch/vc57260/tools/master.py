# the longest strike (12:59) solved with the film's own contact solver; written here, the film's file is untouched
import os,sys; S=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/blender/B_strike'; os.environ['STRIKE_TIME']=sys.argv[1]; sys.path[:0]=[S,os.path.dirname(S)]; OUT=sys.argv[2]
src=open(S+'/strike_kin.py').read(); a="if 'STRIKE_TIME' not in os.environ: json.dump("; assert src.count(a)==1 and src.count("open(H+'/strike_kin.json', 'w')")==1
src=src.replace(a,"json.dump(").replace("open(H+'/strike_kin.json', 'w')","open(%r, 'w')"%OUT); g={'__name__':'__main__','__file__':S+'/strike_kin.py'}; exec(compile(src,'strike_kin.py','exec'),g)
