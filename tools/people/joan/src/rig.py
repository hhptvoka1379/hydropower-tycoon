"""Skeleton, animations, levels of detail and glTF export."""
import sys, os, math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy
from mathutils import Matrix, Vector, Quaternion
import lib, build, body, head
from body import J, v3, norm, head_world, HAND_AXIS, FOOT_DIR

PARENT=dict(hips='root',spine='hips',chest='spine',neck='chest',head='neck',eye_L='head',eye_R='head',
 clav_L='chest',clav_R='chest',upperarm_L='clav_L',upperarm_R='clav_R',forearm_L='upperarm_L',forearm_R='upperarm_R',
 hand_L='forearm_L',hand_R='forearm_R',fingers_L='hand_L',fingers_R='hand_R',thigh_L='hips',thigh_R='hips',
 shin_L='thigh_L',shin_R='thigh_R',foot_L='shin_L',foot_R='shin_R')
ORDER=build.BONES

def joints():
    P=dict(J)
    for s,sd in ((1,'L'),(-1,'R')):
        P['eye_'+sd]=head_world(head.EYE_C[s],1.0)
        P['fingers_'+sd]=J['hand_'+sd]+HAND_AXIS[sd][0]*0.09
    return P
def tails(P):
    child=dict(hips='spine',spine='chest',chest='neck',neck='head',clav_L='upperarm_L',clav_R='upperarm_R',
        upperarm_L='forearm_L',upperarm_R='forearm_R',forearm_L='hand_L',forearm_R='hand_R',hand_L='fingers_L',hand_R='fingers_R',
        thigh_L='shin_L',thigh_R='shin_R',shin_L='foot_L',shin_R='foot_R')
    T={}
    for b in ORDER:
        if b in child: T[b]=P[child[b]]
        elif b=='root': T[b]=v3(0,0,0.15)
        elif b=='head': T[b]=P[b]+v3(0,0,0.16)
        elif b.startswith('eye'): T[b]=P[b]+v3(0,-0.03,0)
        elif b.startswith('fingers'): T[b]=P[b]+HAND_AXIS[b[-1]][0]*0.07
        else: T[b]=P[b]+FOOT_DIR[b[-1]]*0.12+v3(0,0,-0.05)
    return T

def make_armature():
    P=joints(); T=tails(P)
    arm=bpy.data.armatures.new('JoanRig'); ob=bpy.data.objects.new('JoanRig',arm)
    bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob
    bpy.ops.object.mode_set(mode='EDIT')
    for b in ORDER:
        e=arm.edit_bones.new(b); e.head=tuple(P[b]); e.tail=tuple(T[b])
        if b in PARENT: e.parent=arm.edit_bones[PARENT[b]]
    bpy.ops.object.mode_set(mode='OBJECT')
    rest={b:np.array(arm.bones[b].matrix_local.to_3x3()) for b in ORDER}
    for pb in ob.pose.bones: pb.rotation_mode='QUATERNION'
    return ob,rest,P

# ---------------------------------------------------------------- posing helpers
def Rz(a): return body.Rz(a)
def Rx(a): return body.Rx(a)
def Ry(a): return body.Ry(a)
def frame(d,ref):
    d=norm(d); r=ref-d*np.dot(ref,d); r=norm(r)
    return np.stack([d,r,np.cross(d,r)],1)
def aim(d0,ref0,d1,ref1): return frame(d1,ref1)@frame(d0,ref0).T
def blend_rot(R,w):
    q=Matrix(R.tolist()).to_quaternion()
    return np.array(Quaternion().slerp(q,w).to_matrix())

def solve_leg(P,sd,hip,ankle):
    l1=np.linalg.norm(P['shin_'+sd]-P['thigh_'+sd]); l2=np.linalg.norm(P['foot_'+sd]-P['shin_'+sd])
    d=ankle-hip; L=np.linalg.norm(d); L=min(L,(l1+l2)*0.9995); u=norm(d)
    a=(l1*l1-l2*l2+L*L)/(2*L); h=math.sqrt(max(l1*l1-a*a,0))
    pole=v3(0.1 if sd=='L' else -0.1,-1,0); pole=norm(pole-u*np.dot(pole,u))
    return hip+u*a+pole*h

def leg_pose(P,D,sd,hip_w,ankle,footdir,pitch):
    knee=solve_leg(P,sd,hip_w,ankle)
    ref=v3(0,-1,0)
    D['thigh_'+sd]=aim(P['shin_'+sd]-P['thigh_'+sd],ref,knee-hip_w,ref)
    D['shin_'+sd]=aim(P['foot_'+sd]-P['shin_'+sd],ref,ankle-knee,ref)
    f0=FOOT_DIR[sd]; yaw=math.atan2(footdir[0],-footdir[1])-math.atan2(f0[0],-f0[1])
    D['foot_'+sd]=Rz(yaw)@ np.array(Matrix.Rotation(pitch,3,Vector(tuple(np.cross(f0,v3(0,0,1))))))

def fk(P,D,hips_off):
    """world positions of joints given world orientation deltas"""
    pos={}
    for b in ORDER:
        p=PARENT.get(b)
        if p is None: pos[b]=P[b]; D.setdefault(b,np.eye(3)); continue
        D.setdefault(b,D[p])
        pos[b]=pos[p]+D[p]@(P[b]-P[p])
        if b=='hips': pos[b]=pos[b]+hips_off
    return pos

def key_pose(ob,rest,P,frame_no,D,hips_off,scales=None):
    fk(P,D,hips_off)
    for b in ORDER:
        if b=='root': continue
        p=PARENT[b]
        rel=D[p].T@D[b]
        q=Matrix((rest[b].T@rel@rest[b]).tolist()).to_quaternion()
        pb=ob.pose.bones[b]
        prev=pb.get('_q')
        if prev is not None and q.dot(Quaternion(prev))<0: q.negate()
        pb['_q']=list(q)
        pb.rotation_quaternion=q; pb.keyframe_insert('rotation_quaternion',frame=frame_no)
    pb=ob.pose.bones['hips']; pb.location=tuple(rest['hips'].T@hips_off); pb.keyframe_insert('location',frame=frame_no)
    for b,s in (scales or {}).items():
        pb=ob.pose.bones[b]; pb.scale=tuple(np.diag(rest[b].T@np.diag(s)@rest[b])); pb.keyframe_insert('scale',frame=frame_no)

def smooth_keys(t,keys):
    ts=[k[0] for k in keys]; vs=[k[1] for k in keys]
    i=max(0,min(len(ts)-2,int(np.searchsorted(ts,t,side='right'))-1))
    f=np.clip((t-ts[i])/(ts[i+1]-ts[i]),0,1); f=f*f*(3-2*f)
    return vs[i]*(1-f)+vs[i+1]*f
def blink_at(t,times):
    v=0.0
    for t0 in times:
        v=max(v,float(np.interp(t-t0,[-0.001,0.07,0.11,0.22],[0,1,1,0])) if 0<=t-t0<=0.22 else 0)
    return v

# ---------------------------------------------------------------- animations
FPS=30
def pose_idle(P,t,T=8.0):
    D={}; w=math.sin(2*math.pi*t/T)          # weight shifting
    breath=math.sin(2*math.pi*t/4.0)
    hips_off=v3(0.011*w,0.002*math.sin(4*math.pi*t/T),-0.003*w*w)
    D['hips']=Ry(math.radians(0.9*w))
    D['spine']=Ry(math.radians(0.25*w)); D['chest']=Rx(math.radians(-0.5*breath))@Ry(math.radians(-0.4*w))
    yaw=smooth_keys(t,[(0,0),(1.6,0),(2.7,-19),(3.9,-16),(4.9,0),(5.7,3),(6.5,13),(7.3,11),(8.0,0)])
    eyaw=smooth_keys(t,[(0,0),(1.5,0),(1.85,-10),(2.9,0),(3.9,0),(4.2,9),(5.1,0),(6.0,0),(6.3,7),(7.4,0),(8,0)])
    D['neck']=Rz(math.radians(yaw*0.35))@D['chest']
    D['head']=Rz(math.radians(yaw))@Rx(math.radians(0.7*math.sin(2*math.pi*t/T*2)))@D['chest']
    for sd in 'LR': D['eye_'+sd]=Rz(math.radians(eyaw))@D['head']
    for sd,sg in (('L',1),('R',-1)):
        D['clav_'+sd]=Ry(math.radians(-sg*0.8*breath))@D['chest']
        D['upperarm_'+sd]=D['chest']; D['forearm_'+sd]=D['chest']
    pos=fk(P,dict(D),hips_off)
    for sd in 'LR':   # feet stay where they are
        hip=pos['hips']+D['hips']@(P['thigh_'+sd]-P['hips'])
        leg_pose(P,D,sd,hip,P['foot_'+sd],FOOT_DIR[sd],0.0)
        D['foot_'+sd]=np.eye(3)
    s=1+0.016*max(breath,-0.4)
    sc={'chest':(s,s*1.004,1.0),'neck':(1/s,1/(s*1.004),1.0),'clav_L':(1/s,1/s,1),'clav_R':(1/s,1/s,1)}
    keys=dict(blink=blink_at(t,[1.55,4.05,4.38,7.15]), mouth_open=0.0, smile=float(smooth_keys(t,[(0,0),(4.6,0),(5.6,0.45),(6.8,0.3),(8,0)])))
    return D,hips_off,sc,keys

def pose_talk(P,t,T=3.0):
    D,off,sc,_=pose_idle(P,0.0)
    br=math.sin(2*math.pi*t/T)
    env=math.sin(math.pi*t/T)
    D['chest']=Rx(math.radians(-0.6*br))
    D['neck']=Rx(math.radians(1.2*math.sin(t*5.1)*env))
    D['head']=Rz(math.radians(3*math.sin(t*2.1)*env))@Ry(math.radians(2.5*env))@Rx(math.radians(2.8*math.sin(t*6.3)*env))
    for sd in 'LR': D['eye_'+sd]=D['head']
    # a small turn of the right hand off the apron to make the point
    g=float(smooth_keys(t,[(0,0),(0.6,0),(1.1,1),(2.0,0.8),(2.7,0),(3,0)]))
    D['forearm_R']=blend_rot(body.Rz(math.radians(-22))@body.Rx(math.radians(10)),g)
    D['hand_R']=blend_rot(body.Rz(math.radians(-34))@body.Rx(math.radians(12))@body.Ry(math.radians(-18)),g)
    syl=[(0,0),(0.12,0.55),(0.22,0.1),(0.33,0.75),(0.45,0.2),(0.56,0.45),(0.66,0.0),(0.80,0.0),(0.92,0.65),(1.05,0.15),(1.16,0.9),(1.3,0.25),
         (1.42,0.5),(1.55,0.05),(1.75,0.0),(1.9,0.7),(2.02,0.2),(2.14,0.55),(2.28,0.1),(2.38,0.4),(2.55,0),(3.0,0)]
    mo=float(np.interp(t,[a for a,b in syl],[b for a,b in syl]))
    keys=dict(blink=blink_at(t,[0.72,2.55]), mouth_open=mo, smile=float(smooth_keys(t,[(0,0),(1.7,0.05),(2.5,0.6),(3,0)])))
    return D,off,sc,keys

WALK_T=1.0
STRIDE=0.215
def foot_cycle(p,sd):
    sg=1 if sd=='L' else -1
    if p<0.6:
        u=p/0.6; y=-STRIDE+2*STRIDE*u; z=0.0
        pitch=np.interp(u,[0,0.15,0.75,1],[14,0,0,-24])
    else:
        u=(p-0.6)/0.4; e=u*u*(3-2*u); y=STRIDE-2*STRIDE*e; z=0.065*math.sin(math.pi*u)**1.2
        pitch=np.interp(u,[0,0.35,0.8,1],[-24,-14,12,14])
    # heel or toe stays on the floor as the shoe rolls
    lift=max(0,-pitch)/24*0.045+max(0,pitch)/14*0.012
    return v3(sg*0.082,y+0.02,0.089+z+lift),math.radians(float(pitch))

def pose_walk(P,t,T=WALK_T):
    p=(t/T)%1.0; D={}; c=math.cos(2*math.pi*p); s=math.sin(2*math.pi*p)
    st=math.sin(2*math.pi*(p-0.05))
    hz=-0.046+0.026*abs(math.sin(2*math.pi*(p-0.05)))
    target=v3(0.018*st,0.008,P['hips'][2]+hz)
    off=target-P['hips']
    D['hips']=Ry(math.radians(2.2*st))@Rz(math.radians(5*c))@Ry(math.radians(-1.8))
    D['spine']=Rx(math.radians(2.5))@Rz(math.radians(0*c))
    D['chest']=Rx(math.radians(3.5))@Rz(math.radians(-4*c))@Ry(math.radians(1.2))
    fwd=body.HEAD_R.T
    D['neck']=Rx(math.radians(2.0))@blend_rot(fwd,0.35)
    D['head']=Rx(math.radians(1.5+0.8*math.cos(4*math.pi*p)))@blend_rot(fwd,0.92)
    for sd in 'LR': D['eye_'+sd]=D['head']
    for sd,sg in (('L',1),('R',-1)):
        D['clav_'+sd]=D['chest']
        swing=sg*math.cos(2*math.pi*p)*0.30          # arm goes opposite its leg
        ud=norm(v3(sg*0.46,swing*0.9+0.03,-0.90)); fd=norm(v3(sg*0.20,swing*1.2-0.18,-0.95))
        ub=P['forearm_'+sd]-P['upperarm_'+sd]; fb=P['hand_'+sd]-P['forearm_'+sd]
        ha,hb=HAND_AXIS[sd][0],HAND_AXIS[sd][1]
        swung=np.array(Vector(tuple(ub)).rotation_difference(Vector(tuple(ud))).to_matrix())
        D['upperarm_'+sd]=D['chest']@swung
        D['forearm_'+sd]=D['chest']@aim(fb,hb,fd,v3(sg,0,0))
        D['hand_'+sd]=D['chest']@aim(ha,hb,norm(fd+v3(0,0,-0.15)),v3(sg,0,0))
        D['fingers_'+sd]=D['hand_'+sd]
    pos=fk(P,dict(D),off)
    for sd,ph in (('L',0.0),('R',0.5)):
        ank,pitch=foot_cycle((p+ph)%1.0,sd)
        hip=pos['hips']+D['hips']@(P['thigh_'+sd]-P['hips'])
        fd=v3(0.08 if sd=='L' else -0.08,-1,0)
        leg_pose(P,D,sd,hip,ank,norm(fd),pitch)
    keys=dict(blink=blink_at(t,[0.55]),mouth_open=0.0,smile=0.0)
    return D,off,{'chest':(1,1,1),'neck':(1,1,1),'clav_L':(1,1,1),'clav_R':(1,1,1)},keys

ANIMS=dict(idle=(pose_idle,8.0),walk=(pose_walk,WALK_T),talk=(pose_talk,3.0))

def animate(arm,rest,P,mesh_obs):
    for name,(fn,dur) in ANIMS.items():
        n=int(round(dur*FPS))
        arm.animation_data_create(); act=bpy.data.actions.new(name); arm.animation_data.action=act
        for pb in arm.pose.bones:
            if '_q' in pb: del pb['_q']
        acts=[]
        for ob in mesh_obs:
            sk=ob.data.shape_keys
            if sk:
                sk.animation_data_create(); a=bpy.data.actions.new(name+'_face'); sk.animation_data.action=a; acts.append((sk,a))
        step=1
        for f in range(n+1):
            D,off,sc,keys=fn(P,(f%n)/FPS if name!='talk' else f/FPS)
            key_pose(arm,rest,P,f+1,D,off,sc)
            for sk,a in acts:
                for k,v in keys.items():
                    sk.key_blocks[k].value=float(v); sk.key_blocks[k].keyframe_insert('value',frame=f+1)
        for idb,a in [(arm,act)]+acts:
            ad=idb.animation_data; slot=ad.action_slot; ad.action=None
            tr=ad.nla_tracks.new(); tr.name=name; strip=tr.strips.new(name,1,a)
            try: strip.action_slot=slot
            except Exception: pass
            tr.mute=True
    for pb in arm.pose.bones:
        pb.rotation_quaternion=(1,0,0,0); pb.location=(0,0,0); pb.scale=(1,1,1)
        if '_q' in pb: del pb['_q']
    for ob in mesh_obs:
        if ob.data.shape_keys:
            for k in ob.data.shape_keys.key_blocks: k.value=0

def pose_frame(arm,rest,P,name,t,mesh_obs):
    """set a pose directly (no animation data), for checking and stills"""
    D,off,sc,keys=ANIMS[name][0](P,t)
    fk(P,D,off)
    for b in ORDER:
        if b=='root': continue
        rel=D[PARENT[b]].T@D[b]
        arm.pose.bones[b].rotation_quaternion=Matrix((rest[b].T@rel@rest[b]).tolist()).to_quaternion()
    arm.pose.bones['hips'].location=tuple(rest['hips'].T@off)
    for b,s in sc.items(): arm.pose.bones[b].scale=tuple(np.diag(rest[b].T@np.diag(s)@rest[b]))
    for ob in mesh_obs:
        if ob.data.shape_keys:
            for k,v in keys.items(): ob.data.shape_keys.key_blocks[k].value=v
    bpy.context.view_layer.update()

def material():
    import review
    m=review.tex_material(); m.name='joan'
    # glTF: occlusion through the exporter's settings group
    g=bpy.data.node_groups.new('glTF Material Output','ShaderNodeTree')
    g.interface.new_socket(name='Occlusion',in_out='INPUT',socket_type='NodeSocketFloat')
    g.nodes.new('NodeGroupInput')
    nt=m.node_tree; gn=nt.nodes.new('ShaderNodeGroup'); gn.node_tree=g
    sep=[n for n in nt.nodes if n.type=='SEPARATE_COLOR'][0]
    nt.links.new(sep.outputs[0],gn.inputs[0])
    return m

def assemble():
    lib.reset()
    mat=material()
    arm,rest,P=make_armature()
    obs=[]
    for level,name in ((0,'Joan_LOD0'),(1,'Joan_LOD1'),(2,'Joan_LOD2')):
        parts=list(build.build_all(level))
        ob=build.make_mesh(name,mat,parts,keys=(level==0))
        ob.parent=arm; md=ob.modifiers.new('rig','ARMATURE'); md.object=arm
        print(name,'tris',build.tri_count(ob),'verts',len(ob.data.vertices))
        obs.append(ob)
    return arm,rest,P,obs
