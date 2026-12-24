"""Reads tools/people/<name>.py and fills in what it leaves out. Every setting there is, is listed here with
what it does. Lengths of the body are metres on a body 1.6 m tall (it is scaled to `height` at the end); lengths
of the face are millimetres. +x is the person's own LEFT, -y is forward, z is up. Pairs are (left, right)."""
import os, copy, difflib
from types import SimpleNamespace

PEOPLE=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT=os.environ.get('CAST_OUT') or PEOPLE+'/out'
MODELS=os.path.normpath(PEOPLE+'/../../godot/models')

FACE=dict(
 long=1.0,          # face from eyes to chin, longer or shorter
 nose_long=1.0,     # the nose alone
 forehead=1.0,      # height above the brows
 wide=1.0,          # the whole head across
 jaw=1.0,           # the corners of the jaw, across
 jaw_low=0.0,       # and lower, mm
 head_wide=1.0, head_long=1.0,   # the brain-case
 slope=0.0,         # the forehead leans back, mm
 fat=0.0,           # flesh over the bones, mm
 cheek=0.0,         # cheekbones out, mm
 hollow=0.35,       # how far the cheeks fall in under them
 chin=0.0,          # chin forward, mm
 chin_wide=0.0,     # squares the chin, mm
 jowl=0.0,          # loose flesh along the jaw, mm
 brow=1.2,          # ridge over the eyes, mm
 deep=5.5,          # how deep the sockets are, mm
 nose=dict(out=0.80, wide=0.97, hump=0.0, tip=0.0, drop=0.0, crook=0.5),   # hump, tip, drop in mm
 eyes=dict(size=1.0, apart=0.0, open=(1.0,1.0), under=1.0, droop=0.0, hood=0.0, bags=0.0, iris='green'),
 mouth=dict(wide=1.0, up=1.0, low=1.0, corners=(0.0,0.0), smile=0.0),
 brow_up=(0.0,0.0), # raises each brow, mm: this is the expression
 frown=0.0,         # inner ends of the brows down, mm
 folds=0.6,         # nose-to-mouth folds
 ears=dict(size=1.0, out=1.0),
 apple=0.0,         # Adam's apple, mm
 cords=0.0)         # the two cords of the neck, mm
SKIN=dict(tone='fair', red=0.55, sun=0.3, freckles=0.5, lines=None, veins=0.3,   # lines: None = from age
 stubble=0.0, stubble_colour='grey', mole=(-30,-64), lips=1.0,
 smudge=None,       # (dye, amount): a smear on the cheek and dust on hands and forearms
 dirt=0.0,          # earth in the skin of the hands
 brows='brown', brow_thick=0.85)
HAIR=dict(style='short', colour='brown', grey=0.0, length=-45, volume=7, curl=0.0, line=62, part=0.0, locks=22, wisps=())
BODY=dict(head=1.0, neck=1.0, neck_long=0.0, stoop=0.0, shoulders=1.0, chest=1.0, waist=1.0, belly=0.0, hips=1.0,
 bust=1.0, arms=1.0, legs=1.0, hands=1.0, muscle=0.6)
STANCE=dict(
 weight='L', sway=0.02,        # hips shifted over that leg
 hip_tilt=9.0, shoulder_tilt=6.3, lean=0.0, twist=0.0, head=(-9,2,5),   # degrees: yaw (+ her left), nod, tip
 foot_L=(0.062,0.025,8), foot_R=(-0.130,-0.070,24),                     # across, back, toes turned out (degrees)
 arm_L=dict(hand=(0.20,-0.02,0.80), elbow=(0.5,0.8,0), fingers=(0.05,-0.15,-1), back=(1,0,0), curl=0.5, thumb=0.0, spread=1.0),
 arm_R=dict(hand=(-0.20,-0.04,0.80), elbow=(-0.5,0.8,0), fingers=(-0.05,-0.2,-1), back=(-1,0,0), curl=0.6, thumb=0.0, spread=1.0),
 knees=None, eyes_on=(0.10,-2.1,1.50))
MOVES=dict(
 walk=1.4, step=1.02,          # metres a second, seconds for two steps
 swing=1.0, bounce=1.0, roll=1.0, lean=2.5, arms_out=0.24, elbows=0.3,
 sway=1.0, look=1.0,           # how much they shift and look about when idle
 talk=dict(hand='R', to=(-0.20,-0.30,1.06), palm=(0.4,-0.2,1), fingers=(0.1,-1,0.1), nod=1.0, smile=0.6))

MAN=dict(
 face=dict(jaw=1.0,brow=2.8,slope=6.0,hollow=0.8,chin=2.0,chin_wide=1.5,forehead=1.0,apple=3.0,cords=2.0,
   nose=dict(out=0.92,wide=1.10),mouth=dict(up=0.72,low=0.78)),
 skin=dict(red=0.4,sun=0.6,freckles=0.2,lips=0.45,brow_thick=1.35),
 body=dict(neck=1.17,muscle=0.8,hands=1.08,bust=0.0))
WOMAN=dict(face=dict(fat=1.0),body=dict(neck=0.90),hair=dict(style='tucked'))

def _merge(base,new,path):
    for k,v in new.items():
        if k not in base:
            near=difflib.get_close_matches(k,list(base),1)
            raise SystemExit(f'{path}: there is no setting "{k}"'+(f'; did you mean "{near[0]}"?' if near else '')+f' There are: {", ".join(base)}')
        if isinstance(base[k],dict) and isinstance(v,dict): _merge(base[k],v,path+'.'+k)
        else: base[k]=v
    return base

me=SimpleNamespace()
def load(name):
    path=f'{PEOPLE}/{name}.py'
    if not os.path.exists(path): raise SystemExit(f'no such person: {path}')
    g={}; exec(compile(open(path).read(),path,'exec'),g)
    sex=g.get('sex','man')
    top=dict(name=name,sex=sex,height=1.72 if sex=='man' else 1.6,age=40,seed=sum(map(ord,name)))
    for k in top: top[k]=g.get(k,top[k])
    parts=dict(face=FACE,skin=SKIN,hair=HAIR,body=BODY,stance=STANCE,moves=MOVES)
    for k,d in parts.items():
        d=copy.deepcopy(d); _merge(d,(MAN if sex=='man' else WOMAN).get(k,{}),k)
        top[k]=_merge(d,g.get(k,{}),f'{name}.{k}')
    if top['skin']['lines'] is None: top['skin']['lines']=max(0.0,min(1.6,(top['age']-22)/28.0))
    top['wear']=g.get('wear',{}); top['extra']=g.get('extra'); top['Title']=name.capitalize()
    top['scale']=top['height']/1.6
    odd=[k for k in g if not k.startswith('_') and k not in top and isinstance(g[k],dict)]
    if odd: raise SystemExit(f'{name}: nothing is called {odd}')
    me.__dict__.update(top); os.makedirs(OUT,exist_ok=True)
    return me
