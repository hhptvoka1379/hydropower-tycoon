"""does anything poke through? legs outside the skirt, hands inside skirt/apron/bodice, over every animation frame"""
import sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import rig, bpy, numpy as np, body, build
from mathutils.bvhtree import BVHTree
from mathutils import Vector
arm,rest,P,obs=rig.assemble()
ob=obs[0]
# vertex ranges per part
build.build_all(0); ranges={}; off=0
for p in body.PARTS: ranges[p.name]=(off,off+len(p.V), p.F); off+=len(p.V)
def verts():
    dg=bpy.context.evaluated_depsgraph_get(); e=ob.evaluated_get(dg); m=e.to_mesh()
    V=np.empty(len(m.vertices)*3); m.vertices.foreach_get('co',V); e.to_mesh_clear(); return V.reshape(-1,3)
def bvh(V,names):
    F=[]
    for n in names:
        a,b,f=ranges[n]; F+=[[i+a for i in q] for q in f]
    return BVHTree.FromPolygons([Vector(v) for v in V],F)
LEGS=['stockL','stockR','shoeL','shoeR']
HANDS=['palmL','palmR','thL','thR','farmL','farmR']+[f'f{i}{s}' for i in range(4) for s in 'LR']
def check(V):
    cloth=bvh(V,['skirt','petti','apron','band','bodice'])
    hz=V[ranges['skirt'][0]:ranges['skirt'][1]]
    poke_leg=0; poke_hand=0; worst=0
    cx,cy=np.mean(hz[:,0]),np.mean(hz[:,1])
    for n in LEGS:
        a,b,_=ranges[n]
        for v in V[a:b]:
            if v[2]<0.14: continue          # below the hem it is meant to be seen
            d=Vector((v[0]-cx,v[1]-cy,0)).normalized()
            if cloth.ray_cast(Vector(v),d)[0] is None:
                # leg has nothing outside it: fine only if under the hem line
                up=cloth.ray_cast(Vector(v),Vector((0,0,1)),0.08)[0]
                if up is None: poke_leg+=1
    for n in HANDS:
        a,b,_=ranges[n]
        for v in V[a:b]:
            if v[2]>1.02: continue
            ax=Vector((cx,0.0,v[2])); d=Vector(v)-ax; L=d.length
            h=cloth.ray_cast(ax,d.normalized(),3.0)
            # outermost cloth surface along this ray
            far=0; o=ax
            while h[0] is not None:
                far=(h[0]-ax).length; h=cloth.ray_cast(h[0]+d.normalized()*0.002,d.normalized(),3.0)
            if far-L>0.006: poke_hand+=1; worst=max(worst,far-L)
    return poke_leg,poke_hand,worst
res={}
for name,(fn,dur) in rig.ANIMS.items():
    mx=[0,0,0]; n=int(dur*30)
    for f in range(0,n,2 if name=='walk' else 8):
        rig.pose_frame(arm,rest,P,name,f/30,[ob])
        r=check(verts()); mx=[max(a,b) for a,b in zip(mx,r)]
    res[name]=mx; print('CHECK',name,'leg verts outside cloth',mx[0],'hand verts sunk',mx[1],'deepest mm',round(mx[2]*1000,1))

