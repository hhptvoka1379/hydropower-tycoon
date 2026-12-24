"""python3 tools/people/kit/skull.py <name> [bone|flesh|face]   the head in plain clay, from five sides, and its measurements beside the living"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import person
if len(sys.argv)<2: raise SystemExit(__doc__)
stage=sys.argv[2] if len(sys.argv)>2 else 'flesh'; os.environ['CAST_STAGE']=stage; me=person.load(sys.argv[1])
import bones, lib, bpy, numpy as np, math
s=1 if me.sex=='man' else 0
for k,v in bones.measure().items():
    if v is None: continue
    m,sd=bones.LIVING[k][s]; off=(v-m)/sd; print(f'{"ok  " if abs(off)<2 else "FAIL"} {k:18s} {v:7.2f}   living {m} +- {sd}   ({off:+.1f} sd)')
lib.reset(); th=np.radians(np.arange(-180,180,2.0)); v=np.r_[np.arange(-176,107,2.0),107.9]; T,V=np.meshgrid(th,v)
if stage=='face':
    import head; X=head.warp(head.surf(T,V))
else: X=bones.skull(T,V)
X=X*0.001*np.array([1.05,1,1]); n=len(th); F=[[j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i] for j in range(len(v)-1) for i in range(n)]
ob=lib.make_obj('skull',X.reshape(-1,3),F,lib.clay('c',(0.50,0.43,0.36),0.62)); lib.setup_render(420,500,16); bpy.context.scene.render.threads_mode='FIXED'; bpy.context.scene.render.threads=2; ps=[]
for i,(yaw,h) in enumerate(((0,0),(-45,0),(-90,0),(180,0),(0,3.0),(-30,-1.3))):
    lib.lights('sun'); lib.camera((0,0.005,-0.022 if h<2 else 0.0),1.5,yaw,lens=185,height_off=h*1.0); p=f'{person.OUT}/_sk{os.getpid()}{i}.png'
    if h: bpy.context.scene.camera.data.lens=185*math.hypot(1.5,h)/1.5
    lib.render(p); ps.append(p)
f=f'{person.OUT}/{me.name}_skull_{stage}.png'; lib.sheet(ps,f,3); [os.remove(p) for p in ps]; print(f)
