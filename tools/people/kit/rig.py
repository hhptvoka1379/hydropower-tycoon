"""Skeleton, the three animations, and the file the game loads."""
import os, math, json, struct, numpy as np, bpy
from mathutils import Matrix, Vector, Quaternion
from person import me, OUT, MODELS
import lib, build, body, head
from body import J, v3, norm, rad, head_world, HAND_AXIS, FOOT_DIR, Rx, Ry, Rz, SIDE, SG, bend
K=me.scale; MV=me.moves; BONES=build.BONES
PARENT=dict(hips='root',spine='hips',chest='spine',neck='chest',head='neck',eye_L='head',eye_R='head',
 clav_L='chest',clav_R='chest',upperarm_L='clav_L',upperarm_R='clav_R',forearm_L='upperarm_L',forearm_R='upperarm_R',
 hand_L='forearm_L',hand_R='forearm_R',fingers_L='hand_L',fingers_R='hand_R',thigh_L='hips',thigh_R='hips',
 shin_L='thigh_L',shin_R='thigh_R',foot_L='shin_L',foot_R='shin_R')

def joints():
    P={b:p*K for b,p in J.items()}
    for s,sd in ((1,'L'),(-1,'R')):
        P['eye_'+sd]=head_world(head.warp_eye(s,head.EYE_C[s][None]),np.ones(1))[0]*K
        P['fingers_'+sd]=P['hand_'+sd]+HAND_AXIS[sd][0]*0.09*body.BO['hands']*K
    return P
def tails(P):
    child=dict(hips='spine',spine='chest',chest='neck',neck='head',clav_L='upperarm_L',clav_R='upperarm_R',upperarm_L='forearm_L',upperarm_R='forearm_R',
        forearm_L='hand_L',forearm_R='hand_R',hand_L='fingers_L',hand_R='fingers_R',thigh_L='shin_L',thigh_R='shin_R',shin_L='foot_L',shin_R='foot_R')
    T={}
    for b in BONES:
        if b in child: T[b]=P[child[b]]
        elif b=='root': T[b]=v3(0,0,0.15)
        elif b=='head': T[b]=P[b]+v3(0,0,0.16)
        elif b.startswith('eye'): T[b]=P[b]+v3(0,-0.03,0)
        elif b.startswith('fingers'): T[b]=P[b]+HAND_AXIS[b[-1]][0]*0.07
        else: T[b]=P[b]+FOOT_DIR[b[-1]]*0.12+v3(0,0,-0.05)
    return T
def make_armature():
    P=joints(); T=tails(P); arm=bpy.data.armatures.new(me.Title+'Rig'); ob=bpy.data.objects.new(me.Title+'Rig',arm)
    bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob; bpy.ops.object.mode_set(mode='EDIT')
    for b in BONES:
        e=arm.edit_bones.new(b); e.head=tuple(P[b]); e.tail=tuple(T[b])
        if b in PARENT: e.parent=arm.edit_bones[PARENT[b]]
    bpy.ops.object.mode_set(mode='OBJECT'); rest={b:np.array(arm.bones[b].matrix_local.to_3x3()) for b in BONES}
    for pb in ob.pose.bones: pb.rotation_mode='QUATERNION'
    return ob,rest,P

# ---------------------------------------------------------------- posing. D[bone] is how far a bone has turned from the stance, in the world
def turn(axis,deg): return np.array(Matrix.Rotation(rad(deg),3,Vector(tuple(axis))))
def frame(d,ref): d=norm(d); r=norm(ref-d*np.dot(ref,d)); return np.stack([d,r,np.cross(d,r)],1)
def aim(d0,ref0,d1,ref1): return frame(d1,ref1)@frame(d0,ref0).T
def blend_rot(R,w): return np.array(Quaternion().slerp(Matrix(R.tolist()).to_quaternion(),w).to_matrix())
def mix_rot(A,B,w): return A@blend_rot(A.T@B,w)
def leg_pose(P,D,sd,hip_w,ankle,footdir,pitch):
    l1=np.linalg.norm(P['shin_'+sd]-P['thigh_'+sd]); l2=np.linalg.norm(P['foot_'+sd]-P['shin_'+sd]); f0=FOOT_DIR[sd]
    knee,ankle=bend(hip_w,ankle,l1,l2,norm(footdir+v3(0.1*SIDE[sd],0,0)))
    D['thigh_'+sd]=aim(P['shin_'+sd]-P['thigh_'+sd],f0,knee-hip_w,footdir); D['shin_'+sd]=aim(P['foot_'+sd]-P['shin_'+sd],f0,ankle-knee,footdir)
    yaw=math.degrees(math.atan2(footdir[0],-footdir[1])-math.atan2(f0[0],-f0[1])); D['foot_'+sd]=turn(np.cross(footdir,v3(0,0,1)),pitch)@Rz(rad(yaw))
def arm_pose(P,sd,ud,fd,fingers,back):
    """upper arm, forearm and hand for given directions. The elbow bends as a hinge, and the twist to the hand is shared along the forearm."""
    ub=P['forearm_'+sd]-P['upperarm_'+sd]; fb=P['hand_'+sd]-P['forearm_'+sd]; n0=np.cross(ub,fb); n1=np.cross(ud,fd)
    U=aim(ub,n0,ud,n1); F=aim(fb,n0,fd,n1); ha,hb,_=HAND_AXIS[sd]; H=aim(ha,hb,fingers,back); f=norm(fd)
    a,b=F@hb,H@hb; a=norm(a-f*(a@f)); b=norm(b-f*(b@f)); F=turn(f,0.55*math.degrees(math.atan2(np.dot(np.cross(a,b),f),np.dot(a,b))))@F; return U,F,H
def fk(P,D,off):
    pos={}
    for b in BONES:
        p=PARENT.get(b)
        if p is None: pos[b]=P[b]; D.setdefault(b,np.eye(3)); continue
        D.setdefault(b,D[p]); pos[b]=pos[p]+D[p]@(P[b]-P[p])+(off if b=='hips' else 0)
    return pos
def smooth_keys(t,keys):
    ts=[k[0] for k in keys]; vs=[k[1] for k in keys]; i=max(0,min(len(ts)-2,int(np.searchsorted(ts,t,side='right'))-1)); f=np.clip((t-ts[i])/(ts[i+1]-ts[i]),0,1); f=f*f*(3-2*f); return vs[i]*(1-f)+vs[i+1]*f
def blink_at(t,times): return max([float(np.interp(t-t0,[0,0.07,0.11,0.22],[0,1,1,0])) for t0 in times if 0<=t-t0<=0.22] or [0.0])

FPS=30
def pose_idle(P,t,T=8.0):
    D={}; w=math.sin(2*math.pi*t/T)*MV['sway']; br=math.sin(2*math.pi*t/4.0); off=v3(0.011*w,0.002*math.sin(4*math.pi*t/T),-0.003*w*w)*K; g=MV['look']
    D['hips']=Ry(rad(0.9*w)); D['spine']=Ry(rad(0.25*w)); D['chest']=Rx(rad(-0.5*br))@Ry(rad(-0.4*w)); m=-SG       # they look first to the side they do not stand on
    yaw=m*g*smooth_keys(t,[(0,0),(1.6,0),(2.7,19),(3.9,16),(4.9,0),(5.7,-3),(6.5,-13),(7.3,-11),(8.0,0)]); ey=m*g*smooth_keys(t,[(0,0),(1.5,0),(1.85,10),(2.9,0),(3.9,0),(4.2,-9),(5.1,0),(6.0,0),(6.3,-7),(7.4,0),(8,0)])
    D['neck']=Rz(rad(yaw*0.35))@D['chest']; D['head']=Rz(rad(yaw))@Rx(rad(0.7*math.sin(4*math.pi*t/T)))@D['chest']
    for sd,sg in SIDE.items(): D['eye_'+sd]=Rz(rad(ey))@D['head']; D['clav_'+sd]=Ry(rad(-sg*0.8*br))@D['chest']; D['upperarm_'+sd]=D['forearm_'+sd]=D['chest']
    pos=fk(P,dict(D),off)
    for sd in SIDE: leg_pose(P,D,sd,pos['hips']+D['hips']@(P['thigh_'+sd]-P['hips']),P['foot_'+sd],FOOT_DIR[sd],0.0); D['foot_'+sd]=np.eye(3)
    s=1+0.016*max(br,-0.4); q=(1/s,1/s,1.0); sc={'chest':(s,s*1.004,1.0),'neck':(1/s,1/(s*1.004),1.0),'clav_L':q,'clav_R':q}
    return D,off,sc,dict(blink=blink_at(t,[1.55,4.05,4.38,7.15]),mouth_open=0.0,smile=float(smooth_keys(t,[(0,0),(4.6,0),(5.6,0.45),(6.8,0.3),(8,0)]))*MV['talk']['smile']/0.6)

SYL=[(0,0),(0.12,0.55),(0.22,0.1),(0.33,0.75),(0.45,0.2),(0.56,0.45),(0.66,0.0),(0.80,0.0),(0.92,0.65),(1.05,0.15),(1.16,0.9),(1.3,0.25),(1.42,0.5),(1.55,0.05),(1.75,0.0),(1.9,0.7),(2.02,0.2),(2.14,0.55),(2.28,0.1),(2.38,0.4),(2.55,0),(3.0,0)]
def pose_talk(P,t,T=3.0):
    D,off,sc,_=pose_idle(P,0.0); tk=MV['talk']; n=tk['nod']; env=math.sin(math.pi*t/T); D['chest']=Rx(rad(-0.6*math.sin(2*math.pi*t/T)))
    D['neck']=Rx(rad(1.2*n*math.sin(t*5.1)*env)); D['head']=Rz(rad(3*n*math.sin(t*2.1)*env))@Ry(rad(2.5*n*env))@Rx(rad(2.8*n*math.sin(t*6.3)*env))
    for sd in SIDE: D['eye_'+sd]=D['head']; D['clav_'+sd]=D['upperarm_'+sd]=D['forearm_'+sd]=D['hand_'+sd]=D['fingers_'+sd]=D['chest']
    g=float(smooth_keys(t,[(0,0),(0.5,0),(1.05,1),(1.5,0.85),(2.0,0.95),(2.75,0),(3,0)])); sd=tk['hand']
    if sd:       # one hand leaves its place to make the point, and goes back
        S=P['upperarm_'+sd]; l1=np.linalg.norm(P['forearm_'+sd]-S); l2=np.linalg.norm(P['hand_'+sd]-P['forearm_'+sd]); to=v3(*tk['to'])*K+v3(0,0,0.012*math.sin(t*7))
        E,W=bend(S,to,l1,l2,v3(SIDE[sd]*0.6,0.7,-0.5)); fi=v3(*tk['fingers']); U,F,H=arm_pose(P,sd,E-S,W-E,fi,-v3(*tk['palm'])); C=D['chest']
        for b,R in (('upperarm_',U),('forearm_',F),('hand_',H)): D[b+sd]=mix_rot(C,C@R,g)
        D['fingers_'+sd]=D['hand_'+sd]@blend_rot(turn(HAND_AXIS[sd][2],0),1)
    return D,off,sc,dict(blink=blink_at(t,[0.72,2.55]),mouth_open=float(np.interp(t,*zip(*SYL))),smile=float(smooth_keys(t,[(0,0),(1.7,0.05),(2.5,1.0),(3,0)]))*tk['smile'])

# ---- walking: the sole rolls over the ground at exactly the speed they walk, heel then flat then toe (a stiff sole tips on its edge), and the hips ride over it
WALK_T=round(MV['step']*FPS)/FPS; V=MV['walk']; DUTY=0.61; FT=(1.10 if body.MAN else 1.0)*K; HEEL,BALL,ANK=0.057*FT,0.170*FT,0.089*K; WIDE=(0.074 if body.MAN else 0.078)*K
def _planted(p):
    """ankle and tilt (toe up +) while the foot is on the ground"""
    y=V*WALK_T*(p-0.295); pitch=float(np.interp(p,[0,0.045,0.10,0.38,0.50,DUTY],[15,8,0,0,-9,-31])); a=rad(pitch)
    if pitch>=0: py,ry=y+HEEL,-HEEL           # about the heel (behind is +y)
    else: py,ry=y-BALL,BALL
    return py+ry*math.cos(a)+ANK*math.sin(a),-ry*math.sin(a)+ANK*math.cos(a),pitch
def foot_cycle(p):
    if p<=DUTY: return _planted(p)
    u=(p-DUTY)/(1-DUTY); y0,z0,_=_planted(DUTY); y1,z1,_=_planted(0.0); d=(1-DUTY)*V*WALK_T*0.8
    h=lambda a,b,m0,m1:(2*u**3-3*u*u+1)*a+(u**3-2*u*u+u)*m0+(-2*u**3+3*u*u)*b+(u**3-u*u)*m1
    lift=0.016*K*math.sin(math.pi*u)+0.016*K*min(1,u/0.10)*min(1,(1-u)/0.14)+0.030*K*math.exp(-((u-0.30)/0.22)**2)*math.sin(math.pi*u); return h(y0,y1,d,d),h(z0,z1,0.05*K,-0.04*K)+lift,float(np.interp(u,[0,0.16,0.45,0.70,1],[-31,-38,-12,9,15]))
def pelvis(p): c=math.cos(2*math.pi*p); st=math.sin(2*math.pi*(p-0.05)); return Rz(rad(-6*c*MV['roll']))@Ry(rad(-2.6*st*MV['roll'])),c,st
_ride=None
def ride(P):
    """hip height through the step: as high as the leg on the ground allows, smoothed"""
    global _ride
    if _ride is None:
        n=72; h=[]; l={sd:np.linalg.norm(P['shin_'+sd]-P['thigh_'+sd])+np.linalg.norm(P['foot_'+sd]-P['shin_'+sd]) for sd in SIDE}
        for i in range(n):
            p=i/n; R,c,st=pelvis(p); best=P['hips'][2]
            for sd,ph in (('L',0.0),('R',0.5)):
                q=(p+ph)%1.0
                if q>DUTY: continue
                y,z,_=foot_cycle(q); o=R@(P['thigh_'+sd]-P['hips']); dx=SIDE[sd]*WIDE-(0.016*K*st+o[0]); dy=y-(0.008*K+o[1]); best=min(best,z+math.sqrt(max((l[sd]*0.988)**2-dx*dx-dy*dy,0))-o[2])
            h.append(best)
        h=np.array(h); m=h.copy()
        for k in range(1,6): m=np.minimum(m,np.minimum(np.roll(h,k)+0.0012*k*K,np.roll(h,-k)+0.0012*k*K))
        e=np.exp(-(np.minimum(np.arange(n),n-np.arange(n))/3.2)**2); _ride=np.real(np.fft.ifft(np.fft.fft(m)*np.fft.fft(e/e.sum()))); lo=_ride.min(); b=0.050*K*MV['bounce']; _ride=lo+b*np.tanh((_ride-lo)/b)-0.002*K      # a walker's knees take up the rest
    return _ride
def pose_walk(P,t,T=WALK_T):
    p=(t/T)%1.0; D={}; R,c,st=pelvis(p); H=ride(P); z=np.interp(p*len(H),np.arange(len(H)+1),np.r_[H,H[0]]); off=v3(0.016*K*st,0.008*K,z)-P['hips']; ln=MV['lean']; un=SG*me.stance['shoulder_tilt']*0.45; tw=-me.stance['twist']*0.6
    D['hips']=R; D['spine']=Rx(rad(ln*0.7))@Rz(rad(-1*c+tw*0.4)); D['chest']=Rx(rad(ln+0.35*me.stance['lean']*600))@Rz(rad(4.5*c*MV['swing']+tw))@Ry(rad(-un)); fwd=body.HEAD_R.T
    D['neck']=Rx(rad(ln*0.6))@blend_rot(fwd,0.35); D['head']=Rx(rad(1.5+0.8*math.cos(4*math.pi*p)))@blend_rot(fwd,0.92)
    for sd,sg in SIDE.items():
        D['eye_'+sd]=D['head']; D['clav_'+sd]=D['chest']; sw=sg*math.cos(2*math.pi*(p-0.03))*0.40*MV['swing']; o=MV['arms_out']; e=MV['elbows']+0.28*max(-sw,0)
        U,F,Hd=arm_pose(P,sd,norm(v3(sg*o,sw+0.03,-0.92)),norm(v3(sg*o*0.45,sw*0.95-e,-0.92)),norm(v3(sg*o*0.25,sw*0.85-e*1.15,-0.95)),v3(sg,-0.30,0.0))
        C=blend_rot(D['chest'],0.35); D['upperarm_'+sd],D['forearm_'+sd],D['hand_'+sd]=C@U,C@F,C@Hd; D['fingers_'+sd]=D['hand_'+sd]
    pos=fk(P,dict(D),off)
    for sd,ph in (('L',0.0),('R',0.5)):
        y,zf,pitch=foot_cycle((p+ph)%1.0); leg_pose(P,D,sd,pos['hips']+D['hips']@(P['thigh_'+sd]-P['hips']),v3(SIDE[sd]*WIDE,y,zf),norm(v3(0.09*SIDE[sd],-1,0)),pitch)
    return D,off,{b:(1,1,1) for b in('chest','neck','clav_L','clav_R')},dict(blink=blink_at(t,[0.55]),mouth_open=0.0,smile=0.0)
ANIMS=dict(idle=(pose_idle,8.0),walk=(pose_walk,WALK_T),talk=(pose_talk,3.0))

def local(D,rest,b): return Matrix((rest[b].T@D[PARENT[b]].T@D[b]@rest[b]).tolist()).to_quaternion()
def scaled(rest,b,s): return tuple(np.diag(rest[b].T@np.diag(s)@rest[b]))
def animate(arm,rest,P,obs):
    for name,(fn,dur) in ANIMS.items():
        n=int(round(dur*FPS)); arm.animation_data_create(); act=bpy.data.actions.new(name); arm.animation_data.action=act; last={}; acts=[]
        for ob in obs:
            sk=ob.data.shape_keys
            if sk: sk.animation_data_create(); a=bpy.data.actions.new(name+'_face'); sk.animation_data.action=a; acts.append((sk,a))
        for f in range(n+1):
            D,off,sc,keys=fn(P,(f%n)/FPS if name!='talk' else f/FPS); fk(P,D,off)
            for b in BONES[1:]:
                q=local(D,rest,b)
                if b in last and q.dot(last[b])<0: q.negate()
                last[b]=q.copy(); pb=arm.pose.bones[b]; pb.rotation_quaternion=q; pb.keyframe_insert('rotation_quaternion',frame=f+1)
            pb=arm.pose.bones['hips']; pb.location=tuple(rest['hips'].T@off); pb.keyframe_insert('location',frame=f+1)
            for b,s in sc.items(): arm.pose.bones[b].scale=scaled(rest,b,s); arm.pose.bones[b].keyframe_insert('scale',frame=f+1)
            for sk,a in acts:
                for k,v in keys.items(): sk.key_blocks[k].value=float(v); sk.key_blocks[k].keyframe_insert('value',frame=f+1)
        for idb,a in [(arm,act)]+acts:
            ad=idb.animation_data; slot=ad.action_slot; ad.action=None; tr=ad.nla_tracks.new(); tr.name=name; strip=tr.strips.new(name,1,a); strip.action_slot=slot; tr.mute=True
    for pb in arm.pose.bones: pb.rotation_quaternion=(1,0,0,0); pb.location=(0,0,0); pb.scale=(1,1,1)
def pose_frame(arm,rest,P,name,t,obs,more=None):
    """set a pose for a still. more: {bone: rotation} laid over it, for the poses the game makes itself"""
    D,off,sc,keys=ANIMS[name][0](P,t); fk(P,D,off)
    for b in BONES[1:]: arm.pose.bones[b].rotation_quaternion=local(D,rest,b)
    for b,R in (more or {}).items(): arm.pose.bones[b].rotation_quaternion=arm.pose.bones[b].rotation_quaternion@Matrix((rest[b].T@R@rest[b]).tolist()).to_quaternion()
    arm.pose.bones['hips'].location=tuple(rest['hips'].T@off)
    for b,s in sc.items(): arm.pose.bones[b].scale=scaled(rest,b,s)
    for ob in obs:
        if ob.data.shape_keys:
            for k,v in keys.items(): ob.data.shape_keys.key_blocks[k].value=v
    bpy.context.view_layer.update()

# ---------------------------------------------------------------- putting it together
def material(ext='png'):
    n=me.name; m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']
    def img(key):
        x=nt.nodes.new('ShaderNodeTexImage'); x.image=bpy.data.images.load(f'{OUT}/{n}_{key}.{ext}'); x.image.name=f'{n}_{key}'
        if key!='albedo': x.image.colorspace_settings.name='Non-Color'
        return x
    nt.links.new(img('albedo').outputs[0],b.inputs['Base Color']); sep=nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(img('orm').outputs[0],sep.inputs[0]); nt.links.new(sep.outputs[1],b.inputs['Roughness'])
    nn=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(img('normal').outputs[0],nn.inputs[1]); nt.links.new(nn.outputs[0],b.inputs['Normal'])
    b.inputs['Specular IOR Level'].default_value=0.35; m.use_backface_culling=False
    g=bpy.data.node_groups.new('glTF Material Output','ShaderNodeTree'); g.interface.new_socket(name='Occlusion',in_out='INPUT',socket_type='NodeSocketFloat'); g.nodes.new('NodeGroupInput')
    gn=nt.nodes.new('ShaderNodeGroup'); gn.node_tree=g; nt.links.new(sep.outputs[0],gn.inputs[0]); return m
def assemble(levels=(0,1,2),ext='jpg'):
    """armature and meshes, posed in the stance. Needs the paint already made."""
    lib.reset(); mat=material(ext); arm,rest,P=make_armature(); obs=[]; build.build_all(0)
    if 'tris' in os.environ.get('CAST','') :
        d={}
        for p in build.PARTS: k=p.name.rstrip('LR'); d[k]=d.get(k,0)+sum(len(f)-2 for f in p.F)
        print(sorted(d.items(),key=lambda a:-a[1]))
    for lv in levels:
        parts=list(build.build_all(lv))
        for layer,mid in (('',''),('coat','_coat')):
            ps=[p for p in parts if p.layer==layer]
            if not ps: continue
            ob=build.make_mesh(f'{me.Title}{mid}_LOD{lv}',mat,ps,keys=(lv==0 and not layer)); ob.parent=arm; md=ob.modifiers.new('rig','ARMATURE'); md.object=arm; print(f'{ob.name}: {build.tri_count(ob)} triangles'); obs.append(ob)
    return arm,rest,P,obs
def paint_textures():
    from PIL import Image
    import paint
    lib.reset(); parts=build.build_all(0); paint.vertex_ao([p for p in parts if not p.layer],skip=('coat',))
    if any(p.layer for p in parts):
        keep=[(p,p.ao) for p in parts if not p.layer]; paint.vertex_ao(parts)
        for p,a in keep: p.ao=a
    for (key,q),im in zip((('albedo',88),('normal',90),('orm',80)),paint.paint_all()):
        i=Image.fromarray(im); i.save(f'{OUT}/{me.name}_{key}.png'); i.save(f'{OUT}/{me.name}_{key}.jpg',quality=q,optimize=True,subsampling=0 if key=='normal' else 2)
    print(f'paint sheet {build.build_all.full:.0%} full')
def export():
    arm,rest,P,obs=assemble(); animate(arm,rest,P,obs); path=f'{OUT}/{me.name}.glb'; bpy.context.scene.render.fps=FPS
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',export_image_format='AUTO',export_animation_mode='NLA_TRACKS',export_morph=True,export_morph_normal=False,export_skins=True,
        export_yup=True,export_apply=False,export_tangents=False,export_force_sampling=True,export_optimize_animation_size=False)
    d=open(path,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n]); bn=bytearray(d[28+n:])
    # Blender samples the face keys wrongly (blinks came out as nothing), so the true values go straight into the file
    def span(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; assert a['componentType']==5126 and 'byteStride' not in v; return v.get('byteOffset',0)+a.get('byteOffset',0),a['count']*dict(SCALAR=1,VEC3=3,VEC4=4)[a['type']]
    for an in j['animations']:
        for c in an['channels']:
            if c['target']['path']!='weights': continue
            s=an['samplers'][c['sampler']]; o,k=span(s['input']); t=np.frombuffer(bytes(bn[o:o+4*k]),np.float32); names=j['meshes'][j['nodes'][c['target']['node']]['mesh']]['extras']['targetNames']
            Wt=np.array([[ANIMS[an['name']][0](P,float(x-t[0]))[3][nm] for nm in names] for x in t],np.float32); o,k=span(s['output']); assert k==Wt.size; bn[o:o+4*k]=Wt.tobytes()
    kinds={}
    for p in build.build_all(0): kinds.setdefault(p.rect,[p.kind,p.layer])
    j['asset']['extras']=dict(sheet={k:list(body.RECT[k])+kinds[k] for k in kinds}); js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
    out=b'glTF'+struct.pack('<II',2,12+8+len(js)+8+len(bn))+struct.pack('<I',len(js))+b'JSON'+js+struct.pack('<I',len(bn))+b'BIN\0'+bytes(bn); open(path,'wb').write(out); print(f'{path}: {len(out)/1e6:.2f} MB'); return path
