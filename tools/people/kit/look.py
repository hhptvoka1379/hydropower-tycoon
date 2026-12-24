"""python3 tools/people/kit/look.py <name> <what> [sun|shade|dim] [big]
Quick pictures, into tools/people/out/<name>_<what>.png. Make the paint first (make.py <name> paint).
what: whole face form (straight on, three-quarter, side) turn bust arms walk talk poses lod bare (the coat off), or several with commas; clay_<what> leaves out the paint."""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import person
if len(sys.argv)<3: raise SystemExit(__doc__)
me=person.load(sys.argv[1]); OUT=person.OUT
import bpy, numpy as np, rig, body, lib
from lib import setup_render, lights, camera, render, sheet, make_obj, clay
mode=[a for a in sys.argv[3:] if a in('sun','shade','dim')]; mode=mode[0] if mode else 'sun'; big='big' in sys.argv; k=me.scale; fz=(body.HEAD_C[2]-0.03)*k
whats=sys.argv[2].split(','); arm,rest,P,obs=rig.assemble((0,1,2) if any('lod' in w for w in whats) else (0,),'png')
make_obj('g',[(-9,-9,0),(9,-9,0),(9,9,0),(-9,9,0)],[[0,1,2,3]],clay('gr',(0.18,0.17,0.12),0.9))
def show(lv,coat=True):
    for o in obs: o.hide_render=not o.name.endswith(f'LOD{lv}') or ('_coat' in o.name and not coat)
def shots(tag,res,dist,tz,lens,views,samples=14,cols=4,coat=True):
    r=1.0 if not big else 1.8; setup_render(int(res[0]*r),int(res[1]*r),samples if not big else 40); bpy.context.scene.render.threads_mode='FIXED'; bpy.context.scene.render.threads=2; lights(mode); ps=[]
    for i,v in enumerate(views):
        pose,t,yaw=v[:3]; show(v[4] if len(v)>4 else 0,coat); rig.pose_frame(arm,rest,P,pose,t,obs,v[3] if len(v)>3 else None); camera((0.0,0,tz),dist,yaw,lens=lens); p=f'{OUT}/_{me.name}{os.getpid()}_{i}.png'; render(p); ps.append(p)
    f=f'{OUT}/{me.name}_{tag}{"" if mode=="sun" else "_"+mode}.png'; sheet(ps,f,min(cols,len(ps))); [os.remove(p) for p in ps]; print(f)
T=rig.WALK_T
up=lambda sd: {'upperarm_'+sd: rig.aim(rig.norm(P['forearm_'+sd]-P['upperarm_'+sd]),rig.v3(0,-1,0),rig.v3(1.0 if sd=='L' else -1.0,-0.25,0.0),rig.v3(0,-1,0.3))}
knee=lambda sd: {'thigh_'+sd: rig.turn(np.cross(body.FOOT_DIR[sd],rig.v3(0,0,1)),45),'shin_'+sd: rig.turn(np.cross(body.FOOT_DIR[sd],rig.v3(0,0,1)),-80)}
for w in whats:
    if w.startswith('clay_'):
        m=clay('c',(0.42,0.36,0.30),0.7); 
        if 'normal' in sys.argv:
            nt=m.node_tree; x=nt.nodes.new('ShaderNodeTexImage'); x.image=bpy.data.images[f'{me.name}_normal']; n=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(x.outputs[0],n.inputs[1]); nt.links.new(n.outputs[0],nt.nodes['Principled BSDF'].inputs['Normal'])
        bpy.context.view_layer.material_override=m; a=w[5:]
    else: bpy.context.view_layer.material_override=None; a=w
    I=lambda *y:[('idle',0,q) for q in y]
    if a in('whole','bare'): shots(w,(330,660),5.0*k,0.82*k,92,I(0,-45,90,180),coat=a=='whole')
    elif a=='face': shots(w,(480,560),1.5*k,fz,175,I(12,-32,40),18,3)
    elif a=='form': shots(w,(420,500),1.5*k,fz,165,I(*[me.stance['head'][0]*-1+q for q in (0,-45,-90)]),18,3)
    elif a=='close': shots(w,(620,720),1.5*k,fz-0.02*k,215,I(me.stance['head'][0]*-1+8,me.stance['head'][0]*-1-38),30,2)
    elif a=='turn': shots(w,(400,460),1.5*k,fz,150,I(0,45,90,180,-90,-45,20,-15))
    elif a=='bust': shots(w,(480,560),2.0*k,1.30*k,118,I(0,-40,150),18,3)
    elif a=='arms': shots(w,(420,420),2.0*k,1.05*k,120,I(0,60,-60,180),16)
    elif a=='legs': shots(w,(360,480),2.6*k,0.33*k,120,I(0,-45,90,180),16)
    elif a=='walk': shots(w,(330,660),5.0*k,0.82*k,92,[('walk',T*f,90) for f in (0,0.12,0.25,0.37)]+[('walk',T*f,q) for f,q in ((0,0),(0.25,30),(0.5,-40),(0.75,180))])
    elif a=='talk': shots(w,(400,560),3.0*k,1.12*k,92,[('talk',1.16,0),('talk',1.16,45),('idle',2.7,0),('talk',2.45,-30)])
    elif a=='poses': shots(w,(360,660),5.2*k,0.86*k,88,[('idle',0,0,up('L')),('idle',0,180,up('R')),('idle',0,60,knee('L')),('idle',0,-60,knee('R')),('idle',0,0,{'head':body.Rz(body.rad(50))}),('idle',0,30,{'head':body.Rz(body.rad(-50))})],cols=6)
    elif a=='lod': shots(w,(330,660),5.0*k,0.82*k,92,[('idle',0,q,None,l) for l in (0,1,2) for q in (22,)]+[('idle',0,180,None,1)])
    else: raise SystemExit(__doc__)
