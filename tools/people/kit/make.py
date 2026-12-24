"""python3 tools/people/kit/make.py <name> [paint|file]   builds godot/models/<name>.glb from tools/people/<name>.py"""
import sys, os, json, shutil; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import person
if len(sys.argv)<2: raise SystemExit(__doc__)
person.load(sys.argv[1]); only=sys.argv[2] if len(sys.argv)>2 else ''
import rig
if only!='file': rig.paint_textures()
if only!='paint':
    f=rig.export()
    if not os.environ.get('CAST_OUT'):
        shutil.copy(f,person.MODELS); t=person.MODELS+'/figures.json'; d=json.load(open(t)) if os.path.exists(t) else {}
        d.setdefault(sys.argv[1],{})['walk']=person.me.moves['walk']; json.dump(d,open(t,'w'),indent=1,sort_keys=True); open(t,'a').write('\n')
