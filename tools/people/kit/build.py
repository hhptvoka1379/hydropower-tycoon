"""Puts a person together: the head, then what they wear, level by level, into one mesh and one for what comes off."""
import math, numpy as np, bpy
from scipy.spatial import cKDTree
from person import me
import head, body, paint, headwear, clothes
from body import Part, PARTS, RECT, head_world, HEAD_R, v3, norm, sheet, grid, bone, lin, rad
from lib import smoothstep

def head_uv(P2):
    a=np.abs(P2[:,0]/head.UR)/math.pi; g=np.interp(a,[0,0.17,0.36,0.6,1],[0,0.36,0.62,0.80,1])
    return np.stack([0.5+0.5*np.sign(P2[:,0])*g,(P2[:,1]+176)/290],1)
def head_uv_inv(U,V):
    a=np.interp(np.abs(U-0.5)*2,[0,0.36,0.62,0.80,1],[0,0.17,0.36,0.6,1]); return np.sign(U-0.5)*a*math.pi, V*290-176
paint.head_uv_inv=head_uv_inv

def vnormals(V,F):
    N=np.zeros((len(V),3))
    for f in F:
        p=V[f]; fn=np.zeros(3)
        for i in range(len(f)): fn+=np.cross(p[i],p[(i+1)%len(f)])
        l=np.linalg.norm(fn)
        if l<1e-12: continue
        for i in f: N[i]+=fn/l*math.sqrt(l)
    for i,j in cKDTree(V).query_pairs(2e-5):
        a,b=N[i],N[j]
        if np.dot(a,b)>0: s=a+b; N[i]=s; N[j]=s
    return norm(N)
def head_weights(V):
    z=V[:,2]-(body.BO['neck_long']*0.5); chest=1-smoothstep(1.325,1.36,z); neck=(1-smoothstep(1.375,1.415,z))*(1-chest)
    return dict(head=np.clip(1-neck-chest,0,1),neck=neck,chest=chest)
def part(name,kind,V,F,UV,key,px,weights,N=None,st=None,paint=None):
    p=Part(name,kind,np.asarray(V,float),F,UV,sheet(key,px),weights,st=st,N=N,paint=paint); PARTS.append(p); return p

def build_head():
    X0,P2,F,tags,mouth=head.build(); X=head.warp(X0); uv=head_uv(P2); Xw=head_world(X)
    N=head.custom_normals(X,P2,F,tags); w=smoothstep(1.335,1.415,X[:,2]*0.001*body.BO['head']+body.HEAD_C[2])
    Nw=norm(N*(1-w[:,None])+(N@HEAD_R.T)*w[:,None])
    # weld the seam and the poles, each corner keeping its own UV
    remap=np.arange(len(Xw))
    for i,j in sorted(cKDTree(Xw).query_pairs(3e-4)):
        if tags[i]>=40 and tags[j]>=40: remap[j]=remap[i]
    keep=sorted(set(int(remap[i]) for f in F for i in f)); idx={o:k for k,o in enumerate(keep)}; F2=[]; UV2=[]
    hid=headwear.hidden(P2[:,0]/head.UR,P2[:,1])
    for f in F:
        g=[idx[int(remap[i])] for i in f]
        if len(set(g))<3 or all(hid[i] for i in f): continue
        F2.append(g); UV2.append([tuple(uv[i]) for i in f])
    used=sorted(set(i for f in F2 for i in f)); ix={o:k for k,o in enumerate(used)}
    F2=[[ix[i] for i in f] for f in F2]; keep=[keep[o] for o in used]
    hp=part('head','skin',Xw[keep],F2,UV2,'head',(512,512),head_weights(Xw[keep]),N=Nw[keep],st=uv[keep],paint=paint.paint_head); hp.p2=P2[keep]; hp.Nl=N[keep]
    # ---- shape keys, worked out on the plan and carried through the warp
    bl=np.zeros((len(X),3)); sm=np.zeros((len(X),3))
    for s,rings in mouth['eyes'].items():
        c=head.EYE_C[s]
        for kr,w_ in ((0,1.0),(1,1.0),(2,0.55),(3,0.15)):
            for j in range(1,6):        # the upper lid comes down
                i=rings[kr][j]; dz=(X0[rings[0][(12-j)%12]][2]-X0[rings[0][j]][2]-0.3)*w_
                rr=[12.75,14.3,14.7,14.0][kr]; lx=X0[i][0]-c[0]; lz=X0[i][2]+dz-c[2]
                bl[i]=(0,min(c[1]-math.sqrt(max(rr*rr-lx*lx-lz*lz,4))-X0[i][1],0),dz)
    mo=head.mouth_open_delta(X0,mouth['lower'][1:-1])
    for i in mouth['upper'][1:-1]: mo[i]=(0,-0.3,0.8)
    xx,yy,zz=X0.T; front=smoothstep(10,-45,yy)
    for s in (1,-1):
        cx=s*25.0; cz=float(head.zwarp(head.zmouth(cx)))
        sm+=(np.exp(-(((xx-cx)/13)**2+((zz-cz)/12)**2))*front)[:,None]*np.array([s*2.4,1.2,2.6])
        sm+=(np.exp(-(((xx-s*40)/16)**2+((zz+30)/14)**2))*front)[:,None]*np.array([0,-1.3,1.6])
    k=0.001*body.BO['head']; turn=lambda d: ((head.warp(X0+d)-X)*k)@HEAD_R.T
    dbl,dmo,dsm=turn(bl),turn(mo),turn(sm); hp.blink,hp.mopen,hp.smile=dbl[keep],dmo[keep],dsm[keep]
    rest=head.MO['smile']; hp.V=hp.V+hp.smile*rest
    # the dark of the mouth
    cv,cf=head.cavity(X0,mouth); allv=head_world(head.warp(np.vstack([X0,cv]))); allv[:len(X)]+=dsm*rest
    use=sorted(set(i for f in cf for i in f)); ix={o:k for k,o in enumerate(use)}
    cp=part('cavity','dark',allv[use],[[ix[i] for i in f] for f in cf],[[((k%2),(k//2)%2) for k in range(len(f))] for f in cf],'dark',(32,32),{'head':np.ones(len(use))},paint=paint.Flat(paint.C(48,18,18),0.6,0.1))
    cp.mopen=np.array([dmo[o] if o<len(X) else (np.array([0,0,-0.006])@HEAD_R.T if cv[o-len(X)][2]<-70 else np.zeros(3)) for o in use])
    # lashes
    LV=[];LF=[];LU=[];LB=[]; lw=1.0 if me.sex=='woman' else 0.6
    for s,rings in mouth['eyes'].items():
        base=len(LV)
        for j in range(7):
            i=rings[1][j]; t=math.sin(math.pi*(j+0.6)/7.2); d=head.warp(X0[i:i+1]+bl[i])[0]-X[i]
            LV+=[X[i]+np.array([0,-0.25,0.15]),X[i]+np.array([s*(j-2.4)*0.28*t,(-2.3*t-0.2)*lw,-0.3*t-0.55*lw])]; LB+=[d,d+np.array([0,-0.3,-1.0*t])]
        for j in range(6): LF.append([base+2*j,base+2*j+2,base+2*j+3,base+2*j+1]); LU.append([(j/6,0),((j+1)/6,0),((j+1)/6,1),(j/6,1)])
    lp=part('lash','lash',head_world(np.array(LV)),LF,LU,'lash',(32,32),{'head':np.ones(len(LV))},paint=paint.Flat(paint.C(52,34,26),0.7,0.15)); lp.blink=np.array(LB)*k@HEAD_R.T
    # eyes, both looking at one point about where you would stand
    piv=body.NECK_PIV; look=((HEAD_R.T@(v3(*me.stance['eyes_on'])-piv)+piv-body.HEAD_C)*1000/body.BO['head'])/np.array([1.05,1,1])
    for s,sd in ((1,'L'),(-1,'R')):
        V,Fe,UVe=head.eyeball(s,look,nseg=10)
        ep=part('eye'+sd,'eye',head_world(V,np.ones(len(V))),Fe,[[UVe[i] for i in f] for f in Fe],'eye',(64,64),{'eye_'+sd:np.ones(len(V))},paint=lambda cv,p: paint.paint_eye(cv,'eye'))
    for s,sd in ((1,'L'),(-1,'R')):
        r0=mouth['eyes'][s][0]; c=head.EYE_C[s]; O=X0[r0]+np.array([0,0.5,0]); d=(X0[r0]-c)*np.array([0.62,0,0.80]); In=c+d; In[:,1]=c[1]-np.sqrt(np.maximum(head.EYE_R**2-d[:,0]**2-d[:,2]**2,9))+0.9
        W=head.warp_eye(s,np.vstack([O,In])); W[:12]=head.warp(O); n=12; F_=[[j,(j+1)%n,n+(j+1)%n,n+j] for j in range(n)]; q=np.vstack([O,In])-c; ang=np.arctan2(q[:,2],q[:,0]*s); far=np.r_[np.full(12,0.40),np.full(12,0.33)]; uvw=np.stack([0.5+far*np.cos(ang),0.5+far*np.sin(ang)*0.95],1)
        V=head_world(W,np.ones(24)); f0=F_[0]; a=np.cross(V[f0[1]]-V[f0[0]],V[f0[3]]-V[f0[0]])@HEAD_R[:,1]; F_=F_ if a<0 else [f[::-1] for f in F_]
        cp=part('rim'+sd,'eye',V,F_,[[tuple(uvw[i]) for i in f] for f in F_],'eye',(64,64),{'head':np.ones(24)}); cp.blink=np.vstack([dbl[r0],0*dbl[r0]])
    if 'coif' not in me.wear and me.hair['style'] not in('long','curled'): ears((16,[0,0.16,0.34,0.62,0.77,1.0]))
def ears(res):
    for s,sd in ((1,'L'),(-1,'R')):
        fn=head.ear_fn(s); g=lambda S,T,fn=fn: head_world(fn(S,T),np.ones(np.shape(S)))
        def deco(cv,p):
            S,T=paint.texel_st('ear'); t=paint.TONES[me.skin['tone']]; C,mix=paint.C,paint.mix; P,nb=paint.surface(p,S,T,True,0.9)
            col=np.ones(S.shape+(3,))*t[0]*0.97; col=mix(col,C(150,94,66),0.45*me.skin['sun']); col=mix(col,C(112,60,48),np.exp(-(T/0.20)**2)*0.75)
            col=mix(col,C(190,104,86),np.exp(-((T-0.76)/0.10)**2)*(0.25+0.3*me.skin['red'])); col=mix(col,C(120,70,56),np.exp(-((T-0.48)/0.06)**2)*0.45)
            cv.put('ear',col*(0.94+0.1*paint.fbm(P,200,151))[...,None],nb,np.full(S.shape,0.55),paint.patch_field(p,p.ao,S,T,True))
        grid('ear'+sd,'ear',g,lin(res[0]+1),res[1],bone('head'),px=(128,128),key='ear',closed=True,lod=((6,4),None),paint=deco)

def build_head_lod(level):
    if level==1: th=[-180,-125,-85,-58,-38,-22,-9,0,9,22,38,58,85,125,180]; z=[-176,-137,-108,-95,-80,-70,-60,-48,-37,-24,-8,4,18,40,66,90,106]
    else: th=[-180,-90,-44,-14,0,14,44,90,180]; z=[-176,-137,-104,-72,-40,0,30,75,106]
    th=np.radians(th); z=np.array(z,float); Th,Z=np.meshgrid(th,z); X=head.warp(head.surf(Th,Z)).reshape(-1,3)
    uv=head_uv(np.stack([Th.ravel()*head.UR,Z.ravel()],1)); n=len(th)-1; F=[]; UV=[]
    for j in range(len(z)-1):
        for i in range(n):
            tc,zc=(th[i]+th[i+1])/2,(z[j]+z[j+1])/2
            if bool(headwear.hidden(np.array(tc),np.array(zc-4.0*level))): continue
            ids=[j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i]
            F.append([(k//(n+1))*(n+1)+((k%(n+1))%n) for k in ids]); UV.append([tuple(uv[k]) for k in ids])
    used=sorted(set(i for f in F for i in f)); ix={o:k for k,o in enumerate(used)}; V=head_world(X[used])
    part('head','skin',V,[[ix[i] for i in f] for f in F],UV,'head',(512,512),head_weights(V))
    if 'coif' not in me.wear and level==1 and me.hair['style'] not in('long','curled'): ears((9,[0,0.16,0.32,0.62,0.76,0.88,1.0]))

def build_all(level=0):
    PARTS.clear(); body.LOD=level; body.LAYER=''
    build_head_lod(level) if level else build_head()
    clothes.build(); headwear.build()
    if me.extra: me.extra(level)
    body.LOD=0; body.LAYER=''
    for p in PARTS:
        if p.N is None: p.N=vnormals(p.V,p.F)
    if level==0: build_all.full=body.pack()
    return PARTS

def atlas_uv(p,uv):
    x,y,w,h=RECT[p.rect]; m=1.5 if w>40 else 4
    return ((x+m+min(max(uv[0],0),1)*(w-2*m))/1024.0,(y+m+min(max(uv[1],0),1)*(h-2*m))/1024.0)
BONES=['root','hips','spine','chest','neck','head','eye_L','eye_R','clav_L','clav_R','upperarm_L','upperarm_R',
 'forearm_L','forearm_R','hand_L','hand_R','fingers_L','fingers_R','thigh_L','thigh_R','shin_L','shin_R','foot_L','foot_R']
def make_mesh(name,mat,parts,keys=True):
    V=[];F=[];UV=[];N=[];off=0; W={b:{} for b in BONES}; k=me.scale; keyd=dict(blink=[],mouth_open=[],smile=[])
    for p in parts:
        V.extend(p.V*k); N.extend(p.N)
        for f,fu in zip(p.F,p.UV): F.append([i+off for i in f]); UV.append([atlas_uv(p,u) for u in fu])
        names=list(p.weights); M=np.array([np.broadcast_to(p.weights[b],len(p.V)) for b in names]).T.copy()
        if M.shape[1]>4:    # the game keeps four bones to a point
            cut=np.sort(M,1)[:,-4][:,None]; M[M<cut]=0
        M/=np.maximum(M.sum(1,keepdims=True),1e-9)
        for c,b in enumerate(names):
            for i in np.nonzero(M[:,c]>0.01)[0]: W[b][int(i)+off]=float(M[i,c])
        z=np.zeros((len(p.V),3))
        for kn,at in (('blink','blink'),('mouth_open','mopen'),('smile','smile')): keyd[kn].extend(getattr(p,at,z)*k)
        off+=len(p.V)
    V=np.array(V); mesh=bpy.data.meshes.new(name); mesh.from_pydata([tuple(map(float,v)) for v in V],[],F); mesh.update()
    for poly in mesh.polygons: poly.use_smooth=True
    lay=mesh.uv_layers.new(name='UVMap')
    for poly,fu in zip(mesh.polygons,UV):
        for j,li in enumerate(poly.loop_indices): lay.data[li].uv=fu[j]
    ob=bpy.data.objects.new(name,mesh); bpy.context.scene.collection.objects.link(ob)
    mesh.normals_split_custom_set_from_vertices([tuple(map(float,n)) for n in N]); mesh.materials.append(mat)
    for b in BONES:
        if W[b]:
            g=ob.vertex_groups.new(name=b)
            for i,a in W[b].items(): g.add([i],a,'REPLACE')
    if keys:
        ob.shape_key_add(name='Basis',from_mix=False)
        for kn,d in keyd.items():
            sk=ob.shape_key_add(name=kn,from_mix=False); sk.value=0.0; D=np.array(d)
            for i in np.nonzero(np.abs(D).sum(1)>1e-7)[0]: sk.data[int(i)].co=tuple(V[i]+D[i])
    return ob
def tri_count(ob): return sum(len(p.vertices)-2 for p in ob.data.polygons)
