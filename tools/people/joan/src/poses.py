import os as _os
_ROOT=_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
import sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import rig, bpy, numpy as np, review
from lib import *
arm,rest,P,obs=rig.assemble()
for o in obs[1:]: o.hide_render=True; o.hide_viewport=True
review.ground()
mode=sys.argv[1]; tag=sys.argv[2]
setup_render(440,880,14); lights('sun'); ps=[]
if mode=='walk': shots=[('walk',0.0,90),('walk',0.22,90),('walk',0.5,40),('walk',0.78,0)]
else: shots=[('idle',2.7,0),('idle',5.9,30),('talk',1.16,20),('talk',1.9,0)]
for i,(n,t,yaw) in enumerate(shots):
    rig.pose_frame(arm,rest,P,n,t,obs[:1])
    camera((0,0,0.82),5.0,yaw,lens=92); p=f'/tmp/_{tag}{i}.png'; render(p); ps.append(p)
sheet(ps,f'{_ROOT}/renders/{tag}.png',4)
