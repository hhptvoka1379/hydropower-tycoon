"""the delivery pictures, rendered from the same textures the game uses"""
import os as _os
_ROOT=_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import rig,bpy,review
from lib import *
arm,rest,P,obs=rig.assemble()
for o in obs[1:]: o.hide_render=True; o.hide_viewport=True
review.ground(); os.makedirs(_ROOT+'/final',exist_ok=True)
def shot(name,pose,t,yaw,res,dist,tz,lens,samples=40):
    setup_render(*res,samples); lights('sun')
    rig.pose_frame(arm,rest,P,pose,t,obs[:1])
    camera((0,0,tz),dist,yaw,lens=lens); render(f'{_ROOT}/final/{name}.png')
shot('1_face','idle',0.0,12,(900,1000),1.5,1.455,165,56)
shot('2_front','idle',0.0,0,(700,1300),5.0,0.82,92)
shot('3_side','idle',0.0,90,(700,1300),5.0,0.82,92)
shot('4_back','idle',0.0,180,(700,1300),5.0,0.82,92)
shot('5_midstride','walk',0.0,55,(700,1300),5.0,0.82,92)
