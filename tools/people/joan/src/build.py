"""Assemble Joan into one mesh."""
import sys, os, math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy
from scipy.spatial import cKDTree
import head, body
from body import Part, PARTS, R, head_world, HEAD_R, v3, norm
from lib import smoothstep

LOOK_AT=v3(0.10,-2.1,1.50)     # both eyes converge here (2 m away, at the player)
def head_uv(P2):
    u=P2[:,0]/head.UR; v=P2[:,1]
    a=np.abs(u)/math.pi
    g=np.interp(a,[0,0.17,0.36,0.6,1],[0,0.36,0.62,0.80,1])
    return np.stack([0.5+0.5*np.sign(u)*g, (v+176)/290],1)
def head_uv_inv(U,V):
    g=np.abs(U-0.5)*2
    a=np.interp(g,[0,0.36,0.62,0.80,1],[0,0.17,0.36,0.6,1])
    return np.sign(U-0.5)*a*math.pi, V*290-176

def vnormals(V,F):
    N=np.zeros((len(V),3))
    for f in F:
        p=V[f]
        fn=np.zeros(3)
        for i in range(len(f)): fn+=np.cross(p[i],p[(i+1)%len(f)])
        l=np.linalg.norm(fn)
        if l<1e-12: continue
        for i in f: N[i]+=fn/l*math.sqrt(l)
    t=cKDTree(V)
    for i,j in t.query_pairs(2e-5):
        a=N[i]; b=N[j]
        if np.dot(a,b)>0: s=a+b; N[i]=s; N[j]=s
    return norm(N)

def head_weights(V,z_design):
    n=len(V); z=V[:,2]
    neck=1-smoothstep(1.375,1.415,z)      # neck follows the neck bone
    chest=(1-smoothstep(1.325,1.36,z))
    neck=neck*(1-chest)
    return dict(head=np.clip(1-neck-chest,0,1),neck=neck,chest=chest)

def add_part(name,kind,V,F,UV,rect,weights,N=None,st=None):
    p=Part(name,kind,np.asarray(V,float),F,UV,rect,weights,st=st,N=N); PARTS.append(p); return p

CLOTHED=True
def build_head():
    X,P2,F,tags,mouth=head.build()
    uv=head_uv(P2)
    Xw=head_world(X)
    N=head.custom_normals(X,P2,F,tags)
    w=smoothstep(1.335,1.415,X[:,2]*0.001+1.493)
    Nw=norm(N*(1-w[:,None])+(N@HEAD_R.T)*w[:,None])
    FUV=[[tuple(uv[i]) for i in f] for f in F]
    # weld duplicated seam/pole verts, keeping per-corner UVs
    t=cKDTree(Xw); remap=np.arange(len(Xw))
    for i,j in sorted(t.query_pairs(3e-4)):
        if tags[i]>=40 and tags[j]>=40: remap[j]=remap[i]
    keep=sorted(set(int(remap[i]) for f in F for i in f)); idx={o:k for k,o in enumerate(keep)}
    F2=[]; UV2=[]
    for f,fu in zip(F,FUV):
        g=[idx[int(remap[i])] for i in f]
        if len(set(g))<3: continue
        F2.append(g); UV2.append(fu)
    V=Xw[keep]
    if CLOTHED:      # drop what the coif hides for good
        q=P2[keep]
        def hidden(i):
            th=q[i,0]/head.UR; z=q[i,1]
            return z>body.coif_edge(th)+11 or (abs(th)>math.radians(112) and z>-22) or z<-137
        sel=[k for k,f in enumerate(F2) if not all(hidden(i) for i in f)]
        F2=[F2[k] for k in sel]; UV2=[UV2[k] for k in sel]
        used=sorted(set(i for f in F2 for i in f)); ix={o:k for k,o in enumerate(used)}
        F2=[[ix[i] for i in f] for f in F2]
        keep=[keep[o] for o in used]; V=Xw[keep]; idx={o:k for k,o in enumerate(keep)}
    hp=add_part('head','skin',V,F2,UV2,R['head'],head_weights(V,None),N=Nw[keep])
    hp.st=uv[keep]; hp.design=X[keep]; hp.p2=P2[keep]
    hp.blink=np.zeros((len(V),3)); hp.mopen=np.zeros((len(V),3)); hp.smile=np.zeros((len(V),3))
    # ---- shape keys (in head-local mm, then turned)
    def delta(k,d): 
        if k in idx: return idx[k]
        return None
    bl=np.zeros((len(X),3)); mo=np.zeros((len(X),3)); sm=np.zeros((len(X),3))
    for s,rings in mouth['eyes'].items():
        c=head.EYE_C[s]
        for kr,w_ in ((0,1.0),(1,1.0),(2,0.55),(3,0.15)):
            for j,i in enumerate(rings[kr]):
                if j>6: continue        # upper lid only: indices 0..6
                jj=j
                lower=rings[kr][(12-jj)%12] if 0<jj<6 else i
                if i==lower: continue
                target=X[rings[0][(12-jj)%12]]     # lower margin
                src=X[rings[0][j]]
                dz=(target[2]-src[2]-0.3)*w_
                z=X[i][2]+dz; x=X[i][0]
                rr=[12.75,14.3,14.7,14.0][kr]
                lx=x-c[0]; lz=z-c[2]
                ys=c[1]-math.sqrt(max(rr*rr-lx*lx-lz*lz,4))
                bl[i]=(0,min(ys-X[i][1],0),dz)
    # jaw drop: everything below the lip line near the front
    xx=X[:,0]; yy=X[:,1]; zz=X[:,2]
    lipz=head.zwarp(head.zmouth(np.clip(xx,-26,26)))
    front=smoothstep(10,-45,yy)
    for i in range(len(X)):
        low = zz[i]<lipz[i]-0.02 or i in mouth['lower'][1:-1]
        if low and zz[i]>-118:
            wz=smoothstep(-116,-96,zz[i])
            wx=smoothstep(48,20,abs(xx[i]))
            a=7.5*wz*wx*front[i]
            mo[i]=(0,a*0.25,-a)
    for i in mouth['upper'][1:-1]: mo[i]=(0,-0.3,0.8)
    for s in (1,-1):
        cx=s*25.0; cz=float(head.zwarp(head.zmouth(cx)))
        g=np.exp(-(((xx-cx)/13)**2+((zz-cz)/12)**2))*front
        sm+=g[:,None]*np.array([s*2.4,1.2,2.6])
        g2=np.exp(-(((xx-s*40)/16)**2+((zz+30)/14)**2))*front
        sm+=g2[:,None]*np.array([0,-1.3,1.6])
    for arr,src in ((hp.blink,bl),(hp.mopen,mo),(hp.smile,sm)):
        d=src[keep]*0.001
        arr[:]=d@HEAD_R.T
    # cavity
    cv,cf=head.cavity(X,mouth)
    allv=np.vstack([X,cv]); used=sorted(set(i for f in cf for i in f)); ix={o:k for k,o in enumerate(used)}
    Vc=head_world(allv[used]); Fc=[[ix[i] for i in f] for f in cf]
    hp.V=hp.V+hp.smile*0.45          # her resting mouth is already on the edge of a smile
    cp=add_part('cavity','dark',Vc,Fc,[[((k%2),(k//2)%2) for k in range(len(f))] for f in Fc],R['dark'],{'head':np.ones(len(Vc))})
    cm=np.zeros((len(used),3))
    for k,o in enumerate(used):
        if o<len(X): cm[k]=mo[o]
        else:
            src=cv[o-len(X)]
            if src[2]<-70: cm[k]=(0,0,-6)
    cp.mopen=cm*0.001@HEAD_R.T
    # lashes
    LV=[];LF=[];LU=[];LB=[]
    for s,rings in mouth['eyes'].items():
        base=len(LV)
        for j in range(7):
            i=rings[1][j]; t=math.sin(math.pi*(j+0.6)/7.2)
            a=X[i]+np.array([0,-0.25,0.15]); b=X[i]+np.array([s*(j-2.4)*0.28*t,-2.3*t-0.2,-0.3*t-0.55])
            LV+= [a,b]; d=bl[i]; LB+=[d,d+np.array([0,-0.3,-1.0*t])]
        for j in range(6):
            q=[base+2*j,base+2*j+2,base+2*j+3,base+2*j+1]
            LF.append(q); LU.append([(j/6,0),((j+1)/6,0),((j+1)/6,1),(j/6,1)])
    lp=add_part('lash','lash',head_world(np.array(LV)),LF,LU,R['lash'],{'head':np.ones(len(LV))})
    lp.blink=np.array(LB)*0.001@HEAD_R.T
    # eyes
    look_local=(HEAD_R.T@(LOOK_AT-body.NECK_PIV)+body.NECK_PIV-body.HEAD_C)*1000
    for s in (1,-1):
        V,F,UV=head.eyeball(s,look_local,nseg=10)
        Vw=head_world(V)
        sd='L' if s>0 else 'R'
        ep=add_part('eye'+sd,'eye',Vw,F,[[UV[i] for i in f] for f in F],R['eye'],{'eye_'+sd:np.ones(len(V))})
        ep.center=head_world(head.EYE_C[s],1.0)
        if CLOTHED: continue
        EV,EF=head.ear(s)
        Ew=head_world(EV)
        # planar uv from the side
        cen=EV.mean(0)
        euv=np.stack([0.5+(EV[:,1]-cen[1])/44.0, 0.5+(EV[:,2]-cen[2])/68.0],1)
        add_part('ear'+sd,'ear',Ew,EF,[[tuple(euv[i]) for i in f] for f in EF],R['ear'],{'head':np.ones(len(EV))})
    return mouth

def build_head_lod(level):
    if level==1:
        th=[-180,-125,-85,-58,-38,-22,-9,0,9,22,38,58,85,125,180]
        z=[-137,-108,-95,-80,-70,-60,-48,-37,-24,-8,4,18,40,66,90]
    else:
        th=[-180,-90,-44,-14,0,14,44,90,180]
        z=[-137,-104,-72,-40,0,30,75]
    th=np.radians(th); z=np.array(z,float)
    Th,Z=np.meshgrid(th,z); X=head.surf(Th,Z).reshape(-1,3)
    P2=np.stack([Th.ravel()*head.UR,Z.ravel()],1)
    n=len(th)-1; F=[]; UV=[]
    for j in range(len(z)-1):
        for i in range(n):
            tc=(th[i]+th[i+1])/2; zc=(z[j]+z[j+1])/2
            if zc>float(body.coif_edge(tc))+(14 if level==1 else 22) or (abs(tc)>math.radians(112) and zc>-18): continue
            ids=[j*(n+1)+i, j*(n+1)+i+1, (j+1)*(n+1)+i+1, (j+1)*(n+1)+i]
            F.append([(k//(n+1))*(n+1)+((k%(n+1))%n) for k in ids]); UV.append(ids)
    uv=head_uv(P2); UV=[[tuple(uv[k]) for k in q] for q in UV]
    used=sorted(set(i for f in F for i in f)); ix={o:k for k,o in enumerate(used)}
    F=[[ix[i] for i in f] for f in F]
    V=head_world(X[used])
    add_part('head','skin',V,F,UV,R['head'],head_weights(V,None))

def build_all(level=0):
    PARTS.clear(); body.LOD=level
    if level: build_head_lod(level)
    else: build_head()
    body.build_clothes()
    body.build_head_cloth()
    body.LOD=0
    for p in PARTS:
        if p.N is None: p.N=vnormals(p.V,p.F)
    return PARTS

def atlas_uv(p,uv):
    x,y,w,h=p.rect
    m=1.5 if w>40 else 4
    return ((x+m+np.clip(uv[0],0,1)*(w-2*m))/1024.0, (y+m+np.clip(uv[1],0,1)*(h-2*m))/1024.0)

BONES=['root','hips','spine','chest','neck','head','eye_L','eye_R','clav_L','clav_R','upperarm_L','upperarm_R',
 'forearm_L','forearm_R','hand_L','hand_R','fingers_L','fingers_R','thigh_L','thigh_R','shin_L','shin_R','foot_L','foot_R']

def make_mesh(name,mat,parts=None,keys=True):
    parts=parts or PARTS
    V=[];F=[];UV=[];N=[];off=0
    W={b:{} for b in BONES}
    keyd={'blink':[], 'mouth_open':[], 'smile':[]}
    for p in parts:
        V.extend(p.V); N.extend(p.N)
        for f,fu in zip(p.F,p.UV):
            F.append([i+off for i in f]); UV.append([atlas_uv(p,u) for u in fu])
        tot=np.zeros(len(p.V))
        for b,a in p.weights.items(): tot+=a
        for b,a in p.weights.items():
            a=a/np.maximum(tot,1e-9)
            for i in np.nonzero(a>0.01)[0]: W[b][int(i)+off]=float(a[i])
        z=np.zeros((len(p.V),3))
        keyd['blink'].extend(getattr(p,'blink',z)); keyd['mouth_open'].extend(getattr(p,'mopen',z)); keyd['smile'].extend(getattr(p,'smile',z))
        off+=len(p.V)
    me=bpy.data.meshes.new(name)
    me.from_pydata([tuple(map(float,v)) for v in V],[],F); me.update()
    for poly in me.polygons: poly.use_smooth=True
    lay=me.uv_layers.new(name='UVMap')
    for poly,fu in zip(me.polygons,UV):
        for k,li in enumerate(poly.loop_indices): lay.data[li].uv=fu[k]
    ob=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(ob)
    me.normals_split_custom_set_from_vertices([tuple(map(float,n)) for n in N])
    me.materials.append(mat)
    for b in BONES:
        if not W[b]: continue
        g=ob.vertex_groups.new(name=b)
        for i,a in W[b].items(): g.add([i],a,'REPLACE')
    if keys:
        ob.shape_key_add(name='Basis',from_mix=False)
        for kn,d in keyd.items():
            sk=ob.shape_key_add(name=kn,from_mix=False); sk.value=0.0
            D=np.array(d)
            for i in np.nonzero(np.abs(D).sum(1)>1e-7)[0]:
                sk.data[int(i)].co=tuple(V[i]+D[i])
    return ob

def tri_count(ob): return sum(len(p.vertices)-2 for p in ob.data.polygons)
