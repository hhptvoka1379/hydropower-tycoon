"""All textures, painted in code: albedo, tangent normal, occlusion/roughness/metal."""
import numpy as np, math
from scipy.interpolate import RegularGridInterpolator, LinearNDInterpolator, NearestNDInterpolator
from scipy.ndimage import gaussian_filter, distance_transform_edt
import head, body, build
from body import R, PARTS, v3, norm
from lib import smoothstep, gauss

SIZE=1024
# ---------------------------------------------------------------- noise
_rng=np.random.default_rng(7); _LAT=_rng.random((64,64,64)).astype(np.float32)
def noise(p,freq,seed=0):
    q=np.asarray(p)*freq+seed*17.31
    i=np.floor(q).astype(int); f=q-i; f=f*f*(3-2*f); i&=63; j=(i+1)&63
    def L(a,b,c): return _LAT[a,b,c]
    x0,y0,z0=i[...,0],i[...,1],i[...,2]; x1,y1,z1=j[...,0],j[...,1],j[...,2]
    fx,fy,fz=f[...,0],f[...,1],f[...,2]
    c00=L(x0,y0,z0)*(1-fx)+L(x1,y0,z0)*fx; c10=L(x0,y1,z0)*(1-fx)+L(x1,y1,z0)*fx
    c01=L(x0,y0,z1)*(1-fx)+L(x1,y0,z1)*fx; c11=L(x0,y1,z1)*(1-fx)+L(x1,y1,z1)*fx
    return (c00*(1-fy)+c10*fy)*(1-fz)+(c01*(1-fy)+c11*fy)*fz
def fbm(p,freq,seed=0,oct=3):
    s=0; a=1; t=0
    for k in range(oct):
        s=s+a*noise(p,freq*2**k,seed+k*5); t+=a; a*=0.55
    return s/t
def C(r,g,b): return np.array([r,g,b],float)/255.0
def mix(a,b,m):
    m=np.clip(np.asarray(m,float),0,1)[...,None]
    return a*(1-m)+np.asarray(b)*m
def line_dist(x,z,pts):
    """distance to a polyline and the fraction along it"""
    d=np.full(x.shape,1e9); fr=np.zeros(x.shape)
    pts=np.array(pts,float); n=len(pts)-1
    for k in range(n):
        a=pts[k]; b=pts[k+1]; ab=b-a
        t=np.clip(((x-a[0])*ab[0]+(z-a[1])*ab[1])/(ab@ab),0,1)
        dd=np.hypot(x-a[0]-t*ab[0], z-a[1]-t*ab[1])
        m=dd<d; d=np.where(m,dd,d); fr=np.where(m,(k+t)/n,fr)
    return d,fr
def stroke(x,z,pts,w,taper=True):
    d,fr=line_dist(x,z,pts)
    t=np.clip(np.sin(math.pi*np.clip(fr*0.86+0.07,0,1))**0.5,0,1) if taper else 1
    return np.exp(-(d/np.maximum(w*t,0.05))**2)*(t if taper else 1)

# ---------------------------------------------------------------- canvas
class Canvas:
    def __init__(s):
        s.alb=np.zeros((SIZE,SIZE,3)); s.nrm=np.zeros((SIZE,SIZE,3)); s.nrm[...,2]=1
        s.rough=np.full((SIZE,SIZE),0.85); s.ao=np.ones((SIZE,SIZE)); s.done=np.zeros((SIZE,SIZE),bool)
    def put(s,rect,alb,nrm=None,rough=None,ao=None):
        x,y,w,h=rect
        sl=(slice(y,y+h),slice(x,x+w))
        s.alb[sl]=alb; s.done[sl]=True
        if nrm is not None: s.nrm[sl]=nrm
        if rough is not None: s.rough[sl]=rough
        if ao is not None: s.ao[sl]=ao

def texel_st(rect,sub=(0,1,0,1)):
    x,y,w,h=rect; m=1.5 if w>40 else 4
    u=np.clip((np.arange(w)+0.5-m)/(w-2*m),0,1); v=np.clip((np.arange(h)+0.5-m)/(h-2*m),0,1)
    return np.meshgrid(u,v)

def height_normal(h,dx,dy):
    """normal map from a height field (metres); dx,dy = metres per texel"""
    gy,gx=np.gradient(h)
    n=np.stack([-gx/np.maximum(dx,2e-4), -gy/np.maximum(dy,2e-4), np.ones_like(h)],-1)
    return norm(n)
def metres_per_texel(P):
    gy,gx=np.gradient(P,axis=(0,1))
    dx=np.linalg.norm(gx,axis=-1); dy=np.linalg.norm(gy,axis=-1)
    return gaussian_filter(dx,1.5)+1e-6, gaussian_filter(dy,1.5)+1e-6

def vert_field(part,vals,S,T):
    """spread per-vertex values over a patch's (s,t)"""
    st=part.st
    lin=LinearNDInterpolator(st,vals); out=lin(S,T)
    bad=np.isnan(out[...,0] if out.ndim==3 else out)
    if bad.any(): out[bad]=NearestNDInterpolator(st,vals)(S[bad],T[bad])
    return out

def seam_vals(part,vals):
    """closed patches weld s=0 and s=1: repeat the first column at s=1"""
    st=part.st
    m=st[:,0]<1e-9
    return np.vstack([st,st[m]+[1,0]]), np.concatenate([vals,vals[m]])
def patch_field(part,vals,S,T,closed):
    st,v=(seam_vals(part,vals) if closed else (part.st,vals))
    out=LinearNDInterpolator(st,v)(S,T)
    bad=np.isnan(out[...,0] if out.ndim==3 else out)
    if bad.any(): out[bad]=NearestNDInterpolator(st,v)(S[bad],T[bad])
    return out

def surface(part,S,T,closed,bake=True):
    """positions, and the normal of the true surface expressed in the low-poly tangent frame"""
    P=part.fn(S,T)
    Ns=np.zeros(P.shape); Ns[...,2]=1
    if not bake: return P,Ns
    e=0.004
    Ps=part.fn(np.clip(S+e,0,1),T)-part.fn(np.clip(S-e,0,1),T)
    Pt=part.fn(S,np.clip(T+e,0,1))-part.fn(S,np.clip(T-e,0,1))
    hi=norm(np.cross(Ps,Pt))
    lo=norm(patch_field(part,part.N,S,T,closed))
    hi=np.where((np.sum(hi*lo,-1)<0)[...,None],-hi,hi)
    Tg=norm(Ps-lo*np.sum(Ps*lo,-1,keepdims=True))
    B=np.cross(lo,Tg)
    B=np.where((np.sum(B*Pt,-1)<0)[...,None],-B,B)
    n=np.stack([np.sum(hi*Tg,-1),np.sum(hi*B,-1),np.sum(hi*lo,-1)],-1)
    n[...,2]=np.maximum(n[...,2],0.45)
    w=(smoothstep(0.0,0.03,T)*smoothstep(1.0,0.97,T))[...,None]*0.9*float(bake)
    return P,norm(n*w+np.array([0,0,1.0])*(1-w))
def add_detail(nb,nd):
    return norm(np.stack([nb[...,0]+nd[...,0],nb[...,1]+nd[...,1],nb[...,2]*nd[...,2]],-1))

# ---------------------------------------------------------------- AO
def vertex_ao(parts,rays=48,dist=0.09):
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    V=[];F=[];off=0
    for p in parts:
        if p.kind in('lace','lash','dark'): off+=0; continue
        V+= [tuple(v) for v in p.V]; F+=[[i+off for i in f] for f in p.F]; off+=len(p.V)
    g=len(V); V+=[(-2,-2,0),(2,-2,0),(2,2,0),(-2,2,0)]; F.append([g,g+1,g+2,g+3])
    bvh=BVHTree.FromPolygons(V,F)
    k=np.arange(rays)+0.5; phi=k*2.399963; ct=np.sqrt(1-k/rays); st=np.sqrt(k/rays)
    dirs=np.stack([st*np.cos(phi),st*np.sin(phi),ct],1)
    for p in parts:
        ao=np.ones(len(p.V))
        for i,(v,n) in enumerate(zip(p.V,p.N)):
            if not np.linalg.norm(n)>0.5: n=np.array([0,0,1.0])
            a=np.array([1.0,0,0]) if abs(n[0])<0.8 else np.array([0,1.0,0])
            t=np.cross(n,a); t/=np.linalg.norm(t); b=np.cross(n,t)
            o=v+n*0.0035; occ=0.0
            for d in dirs:
                w=t*d[0]+b*d[1]+n*d[2]
                hit=bvh.ray_cast(Vector(o),Vector(w),dist)
                if hit[0] is not None: occ+=1-0.6*hit[3]/dist
            ao[i]=1-occ/rays
        p.ao=ao

# ---------------------------------------------------------------- the face
def paint_head(cv,part):
    rect=R['head']; S,T=texel_st(rect)
    th,z=build.head_uv_inv(S,T)
    r=head.radius(th,z); x=r*np.sin(th)
    front=smoothstep(0.15,0.55,np.cos(th))
    P3=head.surf(th,z)*0.001
    n1=fbm(P3,90,1); n2=fbm(P3,320,2); n3=noise(P3,900,3); n4=fbm(P3,40,4)
    base=C(190,142,115)
    col=np.ones(x.shape+(3,))*base
    col=mix(col,C(175,122,100),smoothstep(0.45,0.75,n1)*0.55)
    col=mix(col,C(203,160,128),smoothstep(0.5,0.8,n4)*0.45)
    col*=(0.95+0.10*n2)[...,None]
    ax=np.abs(x)
    def blob(cx,cz,sx,sz): return np.exp(-(((x-cx)/sx)**2+((z-cz)/sz)**2))*front
    # wind-reddened cheeks, nose, chin
    red=C(176,92,76)
    cheeks=blob(38,-33,19,15)+blob(-37,-34,19,15)
    col=mix(col,red,cheeks*(0.50+0.45*(n2-0.3)))
    col=mix(col,C(172,94,78),blob(-0.8,-39,10,9)*0.55+blob(0,-20,6,16)*0.22+blob(11,-45,5,5)*0.4+blob(-12,-46,5,5)*0.4)
    col=mix(col,C(175,108,90),blob(0,-96,13,8)*0.28)
    # paler where the cap shades the skin, and under the chin
    col=mix(col,C(208,172,146),smoothstep(34,66,z)*0.75)
    col=mix(col,C(196,156,132),smoothstep(-108,-122,z)*0.6)
    col=mix(col,C(165,112,92),smoothstep(1.2,2.2,np.abs(th))*smoothstep(-40,-90,z)*0.35)
    # sockets and lids
    for s in (1,-1):
        cx,cz=head.EYE_C[s][0],head.EYE_C[s][2]
        dxo=(x-cx)*s; lz=z-cz
        zu=head.lid_z(s,dxo,True); zl=head.lid_z(s,dxo,False)
        inx=smoothstep(17.5,12.5,np.abs(dxo))*front
        col=mix(col,C(152,104,94),blob(cx-s*5,cz+7,14,7)*0.45)          # upper socket
        col=mix(col,C(150,108,108),blob(cx-s*3,cz-10.5,12,4.5)*0.42)    # tired under-eye
        col=mix(col,C(170,112,100),np.exp(-((lz-zu-1.6)/2.2)**2)*inx*0.55)  # lid skin
        col=mix(col,C(118,72,62),np.exp(-((lz-zu-4.4-0.6*np.sin(dxo/6))/0.85)**2)*smoothstep(15,9,np.abs(dxo-1))*front*0.55) # crease
        col=mix(col,C(190,120,108),np.exp(-((lz-zl+1.2)/1.2)**2)*inx*0.7)   # lower waterline
        col=mix(col,C(58,35,26),np.exp(-((lz-zu-0.35)/0.95)**2)*smoothstep(14.8,12,np.abs(dxo))*front*0.92) # lash line
        col=mix(col,C(105,68,55),np.exp(-((lz-zl+0.5)/0.7)**2)*smoothstep(14,6,np.abs(dxo-3))*front*0.6)
        col=mix(col,C(182,100,92),np.exp(-(((dxo+13.2)/2.2)**2+((lz+1.3)/1.5)**2))*front)   # tear duct
        col=mix(col,C(60,30,24),((lz<zu+0.2)&(lz>zl-0.2)&(np.abs(dxo)<13.9))*front*0.9)
    # brows: short strokes along an arch, uneven
    rng=np.random.default_rng(11)
    brow=np.zeros(x.shape); grey=np.zeros(x.shape)
    for s in (1,-1):
        lift=1.1 if s>0 else 0.0
        arch_x=[11,18,27,35,43,49]; arch_z=[13.2,15.8,18.4,19.4+lift*0.7,17.2+lift*0.4,13.0]
        d,fr=line_dist(x*s,z,list(zip(arch_x,arch_z)))
        brow=np.maximum(brow,np.exp(-(d/2.6)**2)*(0.42-0.2*fr)*front*(x*s>0))
        for k in range(130):
            f=rng.random()**0.9
            bx=np.interp(f,np.linspace(0,1,6),arch_x); bz=np.interp(f,np.linspace(0,1,6),arch_z)+rng.normal(0,1.25*(1-0.55*f))
            ang=math.radians(np.interp(f,[0,0.2,0.6,1],[75,35,8,-28])+rng.normal(0,9))
            L=rng.uniform(3.2,5.6)
            bx0=bx*s; dx=math.cos(ang)*L*s; dz=math.sin(ang)*L
            m=(np.abs(x-bx0)<8)&(np.abs(z-bz)<8)
            if not m.any(): continue
            q=np.zeros(x.shape); q[m]=stroke(x[m],z[m],[(bx0,bz),(bx0+dx,bz+dz)],0.42)
            q*=front*rng.uniform(0.45,0.85)*(1-0.35*f)
            if rng.random()<0.13: grey=np.maximum(grey,q)
            else: brow=np.maximum(brow,q)
    col=mix(col,C(80,52,36),np.clip(brow*1.25,0,1)); col=mix(col,C(150,135,122),grey*0.8)
    # lips
    zm=head.zmouth(x); hu=head.hup(x); hl=head.hlo(x)
    zu_=zm+hu; zl_=zm-hl
    wx=smoothstep(26.3,23.0,ax)*front
    up=smoothstep(-0.8,0.6,z-zm)*smoothstep(0.9,-0.9,z-zu_)*wx
    lo=smoothstep(-0.8,0.6,zm-z)*smoothstep(1.3,-1.5,zl_-z)*wx
    col=mix(col,C(158,82,74),up*0.88)
    lc=mix(np.ones_like(col)*C(176,95,86),C(190,115,103),np.exp(-((x-1)/11)**2-((z-zm+4.6)/2.4)**2))
    col=col*(1-np.clip(lo*0.86,0,1))[...,None]+lc*np.clip(lo*0.86,0,1)[...,None]
    col=mix(col,C(214,170,148),np.exp(-((z-zu_-0.9)/0.8)**2)*smoothstep(20,8,ax)*front*0.35)  # pale edge of the bow
    col*=(1-0.14*(up+lo)*(np.abs(np.sin(x*2.3+2*n2*6))**6))[...,None]
    col=mix(col,C(92,42,40),np.exp(-((z-zm)/0.75)**2)*smoothstep(27.5,23,ax)*front*0.9)
    for s in (1,-1):
        col=mix(col,C(118,68,58),blob(s*26.0,float(head.zmouth(s*25.0)),2.2,1.8)*0.8)
    # nostrils
    for s in (1,-1):
        col=mix(col,C(88,46,38),blob(s*5.9-0.8,-50.8,3.1,1.5)*0.92)
        col=mix(col,C(148,90,72),stroke(x,z,[(s*13.5-1,-40),(s*17.6-1,-45),(s*16-1,-50),(s*11-1,-52)],0.9)*front*0.5)
    # lines: crow's feet, forehead, frown, smile lines
    line=np.zeros(x.shape)
    for s in (1,-1):
        cx=abs(head.EYE_C[s][0])+15.5
        for k,(dz,len_,a) in enumerate(((2.5,10,0.42),(-1.0,12,-0.02),(-4.5,9,-0.5))):
            line=np.maximum(line,stroke(x*s,z,[(cx+1,dz),(cx+1+len_*0.55,dz+len_*0.5*a+0.3),(cx+1+len_,dz+len_*a*1.1)],0.55)*(x*s>0)*(0.85 if s>0 else 0.7))
        fx=[(17,-46.5),(22.5,-53),(28,-62),(31,-71),(30.5,-77)]
        line=np.maximum(line,stroke(x*s,z,fx,1.0)*(x*s>0)*(0.75 if s>0 else 0.62))
        line=np.maximum(line,stroke(x*s,z,[(27,-76),(29,-83),(28,-89)],0.8)*(x*s>0)*0.45)
        ez=head.EYE_C[s][2]
        line=np.maximum(line,stroke(x*s,z,[(18,ez-8),(28,ez-12),(39,ez-9)],0.8)*(x*s>0)*0.5)
    for zz,a,w in ((36,0.42,0.8),(44.5,0.34,0.8),(52,0.22,0.7)):
        line=np.maximum(line,stroke(x,z,[(-33,zz-3),(-18,zz+0.8),(0,zz-0.5),(17,zz+1.2),(34,zz-2)],w)*a)
    line=np.maximum(line,stroke(x,z,[(-4.5,12),(-3.6,19),(-4.2,26)],0.7)*0.4)
    line=np.maximum(line,stroke(x,z,[(4.8,14),(4.2,21)],0.6)*0.25)
    line*=front
    col=mix(col,C(134,80,64),line*0.76)
    # freckles and sun spots, a mole
    fr=smoothstep(0.70,0.80,noise(P3,520,9))*(cheeks*1.2+blob(0,-22,12,20)+0.25*smoothstep(-20,30,z)*front)
    col=mix(col,C(142,92,66),fr*0.55)
    col=mix(col,C(122,80,60),blob(-30,-64,1.5,1.5)*0.85)
    # broken veins
    v=np.abs(noise(P3,420,21)-0.5); col=mix(col,C(160,75,70),smoothstep(0.05,0.0,v)*cheeks*0.3)
    col=col*(1+0.07*(n3-0.5))[...,None]
    # flour smudge on the left cheek
    sm=blob(44,-48,11,8)*smoothstep(0.30,0.80,fbm(P3,230,31))*0.55+stroke(x,z,[(34,-43),(46,-50),(54,-57)],3.2)*front*0.75*smoothstep(0.30,0.75,fbm(P3,500,33))
    col=mix(col,C(226,214,196),sm*0.42)
    # hair roots at the edge of the cap (soft hairline)
    edge=body.coif_edge(th)
    under=smoothstep(-13,-2,z-edge+3*(noise(P3,300,41)-0.5)+np.interp(np.abs(np.degrees(th)),[0,40,60,90],[0,0,3,3]))
    strand=0.6+0.4*noise(np.stack([th*55,z*0.12,th*0],-1),1.0,5)
    col=mix(col,C(104,78,60),under*strand*smoothstep(-70,-30,z))
    # hair swept up from the nape into the cap, greying
    ad=np.abs(np.degrees(th))
    nape=smoothstep(92,128,ad)*smoothstep(-84,-52,z+10*(noise(P3,260,61)-0.5)+14*smoothstep(150,110,ad))
    sw=noise(np.stack([th*48+z*0.05,z*0.06,th*0],-1),1.0,62)
    hc=mix(np.ones_like(col)*C(68,46,32),C(122,94,68),smoothstep(0.35,0.75,sw))
    hc=mix(hc,C(160,148,134),smoothstep(0.68,0.85,noise(np.stack([th*110,z*0.1,th*0],-1),1.0,63))*0.7)
    col=mix(col,hc,nape*(0.75+0.25*smoothstep(0.3,0.6,sw)))
    # ---- relief
    h=(-0.00034*line + 0.00007*(n3-0.5) + 0.00012*(n2-0.5) + 0.0001*fr*0 )
    h+=-0.00012*(up+lo)*(np.abs(np.sin(x*2.3+2*n2*6))**6) - 0.0004*np.exp(-((z-zm)/0.7)**2)*smoothstep(27,23,ax)*front
    h+=0.0003*brow*front
    mx=np.gradient(P3,axis=1); my=np.gradient(P3,axis=0)
    dx,dy=metres_per_texel(P3)
    nrm=height_normal(h,dx,dy)
    rough=np.full(x.shape,0.56)+0.1*(n2-0.5)
    rough=np.where((up+lo)>0.5,0.40,rough)
    rough-=0.08*blob(-1,-38,10,10)
    rough=rough+0.3*sm+0.3*under
    aof=LinearNDInterpolator(part.p2,part.ao)(th*head.UR,z); aof=np.where(np.isnan(aof),1,aof)
    cv.put(rect,col,nrm,rough,np.clip(aof*1.15,0,1))

# ---------------------------------------------------------------- eyes, small bits
def paint_eye(cv):
    rect=R['eye']; S,T=texel_st(rect)
    dx=(S-0.5)*24; dy=(T-0.5)*24; r=np.hypot(dx,dy); a=np.arctan2(dy,dx)
    P=np.stack([dx*0.001,dy*0.001,0*dx],-1)
    col=np.ones(S.shape+(3,))*C(196,184,172)
    col=mix(col,C(170,128,118),smoothstep(7.5,12,r)*0.8)
    ir=5.95
    iris=mix(np.ones_like(col)*C(98,116,96),C(132,140,112),np.clip(noise(np.stack([a*7,r*0.5,0*r],-1),1.0,3)-0.3,0,1))
    iris=mix(iris,C(140,116,72),smoothstep(3.6,2.0,r)*0.55)
    iris=mix(iris,C(150,162,148),smoothstep(0.55,0.8,noise(np.stack([a*16,r*0.8,0*r],-1),1.0,8))*0.5*smoothstep(2,3,r))
    iris=mix(iris,C(46,56,50),smoothstep(4.6,5.8,r)*0.85)
    iris=iris*(1-0.25*smoothstep(-1,5,dy))[...,None]+0.0
    iris=mix(iris,C(175,185,165),np.exp(-(((dx-1)/3)**2+((dy+3.5)/1.6)**2))*0.35)
    col=col*(1-smoothstep(ir+0.4,ir-0.3,r))[...,None]+iris*smoothstep(ir+0.4,ir-0.3,r)[...,None]
    col=mix(col,C(14,10,10),smoothstep(2.35,1.8,r))
    col*=(1-0.45*smoothstep(0.2,4.6,dy))[...,None]       # shadow of the upper lid
    col=mix(col,C(245,248,250),smoothstep(1.35,0.7,np.hypot(dx+1.9,dy-1.6)))
    col=mix(col,C(200,215,225),smoothstep(0.8,0.3,np.hypot(dx-2.1,dy+1.9))*0.7)
    cv.put(rect,col,None,np.full(S.shape,0.08),np.ones(S.shape))

def flat(cv,key,color,rough=0.8,var=0.08):
    rect=R[key]; S,T=texel_st(rect)
    P=np.stack([S*0.1,T*0.1,S*0],-1)
    col=np.ones(S.shape+(3,))*color*(1-var+2*var*fbm(P,60,13))[...,None]
    cv.put(rect,col,None,np.full(S.shape,rough),None)

# ---------------------------------------------------------------- cloth
def cloth_base(P,S,T,color,color2,wool=True,seed=0):
    big=fbm(P,6,seed); mid=fbm(P,28,seed+1); fine=noise(P,420,seed+2)
    col=mix(np.ones(S.shape+(3,))*color,color2,smoothstep(0.35,0.72,big))
    col*=(0.93+0.14*mid)[...,None]*(0.93+0.14*fine)[...,None]
    return col
def weave(shape,px=3,py=3,seed=0,amp=1.0):
    h,w=shape; yy,xx=np.mgrid[0:h,0:w]
    rng=np.random.default_rng(seed)
    wv=(np.sin(xx*2*math.pi/px)*np.sin(yy*2*math.pi/py))*0.5
    slub=gaussian_filter(rng.random(shape),(0.4,3.0))-0.5
    slub2=gaussian_filter(rng.random(shape),(3.0,0.4))-0.5
    return (wv*0.5+slub*1.2+slub2*1.2+ (rng.random(shape)-0.5)*0.5)*amp

def patch(cv,key,parts_name,closed,color,color2,weave_amp=0.00018,weave_p=3,rough=0.9,seed=0,deco=None,bake=True,wool=True):
    part=[p for p in PARTS if p.name==parts_name][0]
    rect=R[key]; S,T=texel_st(rect)
    P,nb=surface(part,S,T,closed,bake)
    col=cloth_base(P,S,T,color,color2,wool,seed)
    wv=weave(S.shape,weave_p,weave_p,seed)
    h=wv*weave_amp
    col*=(1+0.05*wv)[...,None]
    rg=np.full(S.shape,rough)
    if deco: col,h,rg=deco(part,S,T,P,col,h,rg)
    dx,dy=metres_per_texel(P)
    nrm=add_detail(nb,height_normal(h,dx,dy))
    ao=patch_field(part,part.ao,S,T,closed)
    if parts_name=='chest': ao=np.maximum(ao,0.9)
    if parts_name in('flapL','flapR','kback'): ao=np.maximum(ao,0.8)
    cv.put(rect,col,nrm,rg,ao)

def stitch(dist_m,along_m,w=0.0011,dash=0.006):
    return np.exp(-(dist_m/w)**2)*(0.55+0.45*np.sin(along_m*2*math.pi/dash))

def paint_all(cv=None):
    cv=Canvas()
    by={p.name:p for p in PARTS}
    paint_head(cv,by['head'])
    paint_eye(cv)
    # ---- skirt: blue-grey wool, mud at the hem, faded folds
    def skirt_deco(part,S,T,P,col,h,rg):
        z=P[...,2]; phi=body.fold_warp(z,-math.pi+S*2*math.pi)
        f=body.folds(z,phi)
        col*=(1+np.clip(f*8.5,-0.34,0.17)*smoothstep(1.0,0.6,z))[...,None]          # painted shadow in the folds
        # tube folds falling from the gathered waist: unequal, widening towards the hem
        a=phi*13+1.7*np.sin(phi*3.1+0.8)+0.8*np.sin(phi*7.3)+(fbm(P,7,56)-0.5)*1.6
        w=np.sin(a); deep=smoothstep(1.0,0.45,z)*(1-0.55*np.exp(-(body.pdiff(phi,0.05)/0.7)**4))
        col*=(1+deep*(0.15*w-0.20*np.clip(-w,0,1)**3))[...,None]
        h+=0.006*w*deep
        g=np.sin(phi*47+2*np.sin(phi*5))*smoothstep(0.86,0.99,z)   # gathers at the band
        col*=(1+0.10*g)[...,None]; h+=0.0012*g
        mud=smoothstep(0.30,0.10,z+0.10*(fbm(P,22,51)-0.5))
        hemz=(z-body.skirt_hem(phi))
        col=mix(col,C(104,88,70),mud*0.55*smoothstep(0.35,0.8,fbm(P,60,52))+smoothstep(0.035,0.004,hemz)*0.45*(z<0.3))
        col=mix(col,C(140,152,162),smoothstep(0.55,0.8,fbm(P,9,53))*0.22)
        col=mix(col,C(52,62,76),stitch(hemz-0.022,phi*0.25)*0.8)
        col=mix(col,C(214,205,188),smoothstep(0.68,0.82,fbm(P,38,54))*np.exp(-((z-0.9)/0.12)**2)*np.exp(-(body.pdiff(phi,0.6)/0.5)**2)*0.5)
        h+=-0.0008*stitch(hemz-0.022,phi*0.25)+0.0012*(fbm(P,45,55)-0.5)*smoothstep(0.3,0.9,z)
        h+=0.0007*np.sin(phi*55+z*9)*np.exp(-((z-0.975)/0.04)**2)
        return col,h,rg
    patch(cv,'skirt','skirt',True,C(82,103,122),C(98,115,128),weave_amp=0.00030,weave_p=4,seed=2,deco=skirt_deco)
    def petti_deco(part,S,T,P,col,h,rg):
        z=P[...,2]
        col=mix(col,C(112,92,74),smoothstep(0.24,0.10,z)*0.6*fbm(P,40,61))
        stripe=(np.abs(np.sin((z-0.1)*90))<0.3)*smoothstep(0.22,0.14,z)*smoothstep(0.125,0.14,z)
        col=mix(col,C(92,44,38),stripe*0.7)
        return col,h,rg
    patch(cv,'petti','petti',False,C(150,82,66),C(164,100,80),weave_amp=0.00028,weave_p=4,seed=3,deco=petti_deco,bake=False)
    # ---- apron: worn linen, flour, a mended patch
    def apron_deco(part,S,T,P,col,h,rg):
        z=P[...,2]; x=P[...,0]
        col=mix(col,C(142,122,94),smoothstep(0.55,0.85,fbm(P,14,71))*0.45)
        col=mix(col,C(128,104,76),smoothstep(0.52,0.36,z)*0.35*fbm(P,30,72))
        # wiped-hand flour on the upper front, dusting everywhere
        fl=np.exp(-(((x+0.07)/0.085)**2+((z-0.82)/0.10)**2))*1.3+np.exp(-(((x-0.08)/0.06)**2+((z-0.70)/0.14)**2))*0.8
        for k,(a,b,c,d) in enumerate(((-0.02,0.76,0.02,0.68),(0.01,0.77,0.045,0.70),(0.035,0.775,0.075,0.715),(-0.05,0.75,-0.02,0.665))):
            fl=fl+stroke(x,z,[(a,b),(c,d)],0.008)*0.9
        fl=np.clip(fl*(0.25+0.75*smoothstep(0.30,0.80,fbm(P,45,73)))*(0.55+0.7*noise(P,330,76)),0,1)*0.8+0.45*smoothstep(0.70,0.88,noise(P,300,74))*smoothstep(0.5,0.9,z)
        col=mix(col,C(238,232,218),fl*0.85)
        rg=rg+0.08*np.clip(fl,0,1)
        # mended patch
        u=(x-0.075)*math.cos(0.12)+(z-0.55)*math.sin(0.12); w=-(x-0.075)*math.sin(0.12)+(z-0.55)*math.cos(0.12)
        front=P[...,1]<0
        inside=(np.abs(u)<0.036)&(np.abs(w)<0.043)&front
        col=np.where(inside[...,None],col*np.array([0.88,0.86,0.84]),col)
        d=np.maximum(np.abs(u)-0.031,np.abs(w)-0.038)
        stp=np.exp(-(d/0.0016)**2)*(np.sin((u+w)*900)>-0.2)*front
        col=mix(col,C(96,74,52),stp*0.75); h+=inside*0.0009-stp*0.0005
        # hems
        dm=np.minimum(np.minimum(S,1-S)*0.34,T*0.66)
        col=mix(col,C(118,100,76),stitch(dm-0.020,(S+T)*0.5)*0.65)
        col=mix(col,C(120,104,80),smoothstep(0.012,0.002,dm)*0.35)
        h+=np.exp(-((dm-0.010)/0.009)**2)*0.0011-stitch(dm-0.020,(S+T)*0.5)*0.0006
        # creases from folding
        u_=(x-0.01)/0.2
        col*=(1+0.11*np.sin(u_*17+1+2.0*(z-0.6))*smoothstep(0.98,0.7,z))[...,None]
        col*=(1-0.18*np.exp(-((z-0.985)/0.022)**2)*(0.6+0.4*np.sin(x*260)))[...,None]
        h+=0.0009*np.exp(-((z-0.62)/0.006)**2)+0.0007*np.exp(-((x-0.01)/0.006)**2)+0.0016*(fbm(P,26,75)-0.5)
        col*=(1-0.07*np.exp(-((z-0.616)/0.005)**2))[...,None]
        return col,h,rg
    patch(cv,'apron','apron',False,C(180,166,136),C(167,152,122),weave_amp=0.00028,weave_p=3,seed=4,deco=apron_deco,wool=False)
    # ---- bodice: russet wool, laced over the shift
    def bodice_deco(part,S,T,P,col,h,rg):
        z=P[...,2]; x=P[...,0]-body.tcx(z); phi=-math.pi+S*2*math.pi; front=np.cos(phi)>0.3
        ax=np.abs(x)
        col=mix(col,C(88,46,32),smoothstep(0.55,0.85,fbm(P,18,81))*0.4)
        col=mix(col,C(166,108,78),(smoothstep(0.55,0.8,fbm(P,30,82))*0.3)+np.exp(-((ax-0.065)/0.03)**2-((z-1.18)/0.04)**2)*front*0.25)
        # boned channels and seams
        arc=phi*0.13
        seam=np.zeros(S.shape)
        for a in (-150,-95,-62,-38,38,62,95,150,180,-180):
            seam=np.maximum(seam,np.exp(-((body.pdiff(phi,math.radians(a))*0.13)/0.0016)**2))
        col=mix(col,C(74,36,24),seam*0.65); h+=-0.0009*seam
        col=mix(col,C(186,130,96),stitch(np.abs(body.pdiff(phi,math.radians(44)))*0.13,z)*0.35)
        # binding at the neckline and waist
        top=body.neckline(phi)
        bind=smoothstep(0.010,0.008,top-z)
        col=mix(col,C(66,34,24),bind*0.8); h+=bind*0.0012
        # opening: shift behind, turned edges, eyelets
        lw=body.lace_half(z)
        op=smoothstep(0.0012,-0.0012,ax-lw)*front
        shiftc=cloth_base(P,S,T,C(214,204,180),C(198,188,164),False,83)*(1-0.3*smoothstep(0,1,ax/lw))[...,None]
        col=col*(1-op)[...,None]+shiftc*op[...,None]
        edge=np.exp(-((ax-lw-0.0045)/0.0042)**2)*front
        col=mix(col,C(68,34,24),edge*0.75); h+=edge*0.0016-op*0.002
        h+=op*0.0006*np.sin(x*900+z*60)
        for zz in (1.005,1.042,1.080,1.116,1.152):
            for s in (1,-1):
                d=np.hypot(x-s*(body.lace_half(zz)*0.95+0.001),z-zz)
                ey=smoothstep(0.0045,0.003,d)*front
                col=mix(col,C(36,20,14),ey*0.9)
        return col,h,rg
    patch(cv,'bodice','bodice',True,C(128,70,46),C(140,82,52),weave_amp=0.00026,weave_p=4,seed=5,deco=bodice_deco)
    # ---- linen: shift, sleeves, kerchief, coif
    def hemline(edges,colour=C(160,148,122)):
        def f(part,S,T,P,col,h,rg):
            for d in edges(S,T):
                col=mix(col,colour,stitch(d,(S+T)*0.2,0.0012,0.007)*0.75)
                h+=-0.0006*stitch(d,(S+T)*0.2,0.0012,0.007)+0.0008*np.exp(-((d+0.006)/0.005)**2)
            col=mix(col,C(178,164,136),smoothstep(0.55,0.85,fbm(P,24,91))*0.3)
            h+=0.0009*(fbm(P,55,92)-0.5)
            return col,h,rg
        return f
    patch(cv,'chest','chest',True,C(208,199,176),C(196,186,162),weave_amp=0.00022,seed=6,deco=hemline(lambda S,T:[]),bake=False)
    for sd in 'LR':
        def sl(part,S,T,P,col,h,rg):
            col=mix(col,C(170,154,126),smoothstep(0.5,0.8,fbm(P,20,93))*0.4+smoothstep(0.75,1.0,T)*0.25)
            h+=0.0022*np.sin(T*38+3*np.sin(S*12.6)+fbm(P,30,94)*5)*np.exp(-((T-0.78)/0.2)**2)+0.0012*(fbm(P,45,95)-0.5)
            col*=(1+0.08*np.sin(T*38+3*np.sin(S*12.6)+fbm(P,30,94)*5)*np.exp(-((T-0.78)/0.2)**2))[...,None]
            return col,h,rg
        patch(cv,'sleeve'+sd,'sleeve'+sd,True,C(213,204,182),C(200,190,166),weave_amp=0.00022,seed=7,deco=sl,wool=False,bake=0.5)
    patch(cv,'kback','kback',False,C(197,184,154),C(184,170,140),weave_amp=0.00026,seed=8,deco=hemline(lambda S,T:[(T-0.17)*0.12]),wool=False,bake=0.2)
    def flap_deco(part,S,T,P,col,h,rg):
        col,h,rg=hemline(lambda S,T:[(S-0.16)*0.09,(S-0.84)*0.09])(part,S,T,P,col,h,rg)
        w=np.sin(S*2*math.pi*2.6+2.2*(1-T)+fbm(P,18,88)*3)
        col*=(1+0.11*w-0.10*np.exp(-((S-0.5)/0.06)**2)*smoothstep(0.1,0.5,1-T))[...,None]
        h+=0.0016*w
        return col,h,rg
    for nm in ('flapL','flapR'):
        patch(cv,nm,nm,False,C(197,184,154),C(184,170,140),weave_amp=0.00026,seed=9 if nm=='flapL' else 10,
              deco=flap_deco,wool=False,bake=0.2)
    def coif_deco(part,S,T,P,col,h,rg):
        col=mix(col,C(188,174,146),smoothstep(0.55,0.85,fbm(P,26,96))*0.35)
        band=(T-0.36)*0.16
        col=mix(col,C(150,138,114),stitch(band,S*0.55,0.0014,0.008)*0.8+np.exp(-(((T-0.405)*0.16)/0.002)**2)*0.35)
        col=mix(col,C(162,150,126),stitch((T-0.19)*0.14,S*0.55,0.001,0.006)*0.7)
        col*=(1-0.13*np.exp(-((T-0.40)/0.045)**2)*(0.5+0.5*np.sin(S*2*math.pi*19+1)))[...,None]
        h+=-0.001*np.exp(-(band/0.002)**2)+0.0011*np.sin(S*2*math.pi*38+3*fbm(P,30,97))*np.exp(-((T-0.45)/0.08)**2)
        h+=0.001*(fbm(P,50,98)-0.5)
        return col,h,rg
    patch(cv,'coif','coif',True,C(222,214,194),C(212,203,182),weave_amp=0.00018,seed=11,deco=coif_deco,wool=False,bake=0.45)
    def band_deco(part,S,T,P,col,h,rg):
        d=np.minimum(T,1-T)*0.04
        col=mix(col,C(112,94,70),stitch(d-0.006,S*0.9)*0.7)
        col=mix(col,C(236,229,214),smoothstep(0.6,0.8,fbm(P,50,99))*0.35)
        return col,h,rg
    patch(cv,'band','band',True,C(166,150,118),C(154,138,108),weave_amp=0.0003,seed=12,deco=band_deco,bake=False)
    # ---- stockings, shoes
    def stock_deco(part,S,T,P,col,h,rg):
        rib=np.sin(S*2*math.pi*30); h+=0.0009*rib+0.0004*np.sin(T*330)*np.abs(rib)
        col*=(1+0.09*rib)[...,None]
        return col,h,rg
    patch(cv,'stock','stockL',True,C(114,104,80),C(100,92,72),weave_amp=0.0002,seed=13,deco=stock_deco,bake=False)
    def shoe_deco(part,S,T,P,col,h,rg):
        z=P[...,2]
        sole=smoothstep(0.016,0.010,z)
        col=mix(col,C(40,28,20),sole)
        col=mix(col,C(128,96,68),smoothstep(0.55,0.8,fbm(P,70,101))*0.45*(1-sole))
        col=mix(col,C(132,116,94),smoothstep(0.75,1.0,T)*0.3*fbm(P,120,102)+smoothstep(0.035,0.015,z)*0.35)
        welt=np.exp(-((z-0.017)/0.002)**2); col=mix(col,C(120,90,60),welt*0.5)
        cre=np.exp(-((T-0.62)/0.07)**2)*np.sin(T*230+4*fbm(P,60,103))
        h+=0.0007*cre+0.001*welt+0.0005*(fbm(P,160,104)-0.5); col*=(1+0.08*cre)[...,None]
        rg=rg-0.0
        return col,h,rg
    patch(cv,'shoe','shoeL',True,C(76,50,34),C(92,62,42),weave_amp=0.00006,rough=0.55,seed=14,deco=shoe_deco,bake=False)
    flat(cv,'strap',C(70,45,30),0.55,0.2)
    flat(cv,'lace',C(58,38,26),0.7,0.25)
    flat(cv,'lash',C(52,34,26),0.7,0.15)
    flat(cv,'dark',C(48,18,18),0.6,0.1)
    paint_limbs(cv,by); paint_hair(cv,by); paint_ear(cv)
    return finish(cv)

def paint_ear(cv):
    rect=R['ear']; S,T=texel_st(rect)
    col=np.ones(S.shape+(3,))*C(182,128,104)
    col=mix(col,C(150,90,74),np.exp(-(((S-0.55)/0.2)**2+((T-0.5)/0.25)**2)))
    cv.put(rect,col,None,np.full(S.shape,0.55),None)

def skin_tone(P,seed=0):
    n1=fbm(P,60,seed); n2=fbm(P,260,seed+1); n3=noise(P,900,seed+2)
    col=mix(np.ones(P.shape[:-1]+(3,))*C(184,134,106),C(166,112,90),smoothstep(0.4,0.75,n1))
    col*=(0.94+0.12*n2)[...,None]*(0.96+0.08*n3)[...,None]
    col=mix(col,C(132,88,62),smoothstep(0.73,0.83,noise(P,430,seed+3))*0.4)
    return col,n2,n3

def paint_limbs(cv,by):
    # forearms: browned outside, paler inside, floured
    for sd in 'LR':
        part=by['farm'+sd]; rect=R['farm'+sd]; S,T=texel_st(rect)
        P,nb=surface(part,S,T,True,False)
        col,n2,n3=skin_tone(P,110)
        col=mix(col,C(196,152,126),smoothstep(0.5,0.9,-np.sin(S*2*math.pi))*0.5)
        col=mix(col,C(160,96,80),smoothstep(0.82,1.0,T)*0.25+smoothstep(0.14,0.0,T)*0.3)
        fl=smoothstep(0.42,0.80,fbm(P,30,111))*smoothstep(0.25,0.8,T)
        fl=np.clip(fl*(0.8+0.3*noise(P,240,112)),0,1)
        col=mix(col,C(226,214,196),fl*0.5)
        h=0.00015*(n2-0.5)+0.00008*(n3-0.5)-0.0004*np.exp(-((T-0.93)/0.008)**2)
        dx,dy=metres_per_texel(P)
        cv.put(rect,col,height_normal(h,dx,dy),0.55+0.3*fl,np.clip(0.6+0.45*patch_field(part,part.ao,S,T,True),0,1))
    # hands: one sheet for both
    x0,y0,w,h_=R['hand']
    S,T=texel_st(R['hand'])
    col=np.ones(S.shape+(3,))*C(190,140,114)
    nrm=np.zeros(S.shape+(3,)); nrm[...,2]=1
    rg=np.full(S.shape,0.55); ao=np.ones(S.shape)
    def region(part,sub,dorsal=0.25,finger=True,nail=True):
        u0,u1,v0,v1=sub
        m=(S>=u0-0.004)&(S<=u1+0.004)&(T>=v0-0.01)&(T<=v1+0.01)
        s=np.clip((S-u0)/(u1-u0),0,1); t=np.clip((T-v0)/(v1-v0),0,1)
        P=part.fn(s,t)
        c,n2,n3=skin_tone(P,120); c=mix(c,C(206,160,134),0.65)
        dors=np.clip(np.sin(s*2*math.pi),0,1); palm=np.clip(-np.sin(s*2*math.pi),0,1)
        c=mix(c,C(188,120,104),palm*0.45)
        hh=0.00012*(n2-0.5)
        r=np.full(s.shape,0.55)
        fl=smoothstep(0.55,0.8,fbm(P,75,121))*0.8+smoothstep(0.66,0.85,noise(P,330,122))*0.1
        if finger:
            for tk,a in ((0.50,1.0),(0.80,0.8)):
                k=np.exp(-((t-tk)/0.045)**2)
                c=mix(c,C(164,90,74),k*dors*0.55)
                lines=np.exp(-((t-tk-0.012)/0.007)**2)+np.exp(-((t-tk+0.016)/0.006)**2)
                hh+=-0.0005*lines*(dors+palm*0.7); c=mix(c,C(128,78,62),lines*(dors+palm*0.6)*0.5)
            c=mix(c,C(176,98,84),smoothstep(0.82,1.0,t)*0.4)
            if nail:
                ds=np.abs(s-dorsal)/0.14; dt=np.abs(t-0.87)/0.085
                nm=smoothstep(1.15,0.85,(ds**4+dt**4)**0.25)
                nc=mix(np.ones_like(c)*C(188,126,112),C(214,180,162),smoothstep(0.90,0.945,t))
                nc=mix(nc,C(214,166,150),np.exp(-((s-dorsal-0.04)/0.03)**2)*0.6)
                c=c*(1-nm)[...,None]+nc*nm[...,None]
                c=mix(c,C(108,70,52),np.exp(-(((ds**4+dt**4)**0.25-1.12)/0.12)**2)*0.6)
                hh+=nm*0.0004; r=np.where(nm>0.5,0.3,r); fl=fl*(1-nm)
        else:
            al=t
            knk=np.exp(-((al-0.82)/0.07)**2)*dors
            bumps=0.5+0.5*np.cos((np.cos(s*2*math.pi))*13.2)
            c=mix(c,C(170,96,80),knk*bumps*0.5)
            ten=np.exp(-((np.abs(np.sin(np.cos(s*2*math.pi)*6.6+0.2)))/0.22)**2)*dors*smoothstep(0.15,0.45,al)*smoothstep(0.8,0.6,al)
            hh+=ten*0.0006; c=mix(c,C(198,148,122),ten*0.35)
            for a0 in (0.36,0.56,0.72):
                cre=np.exp(-((al-a0-0.06*np.cos(s*2*math.pi))/0.01)**2)*palm; hh+=-0.0004*cre; c=mix(c,C(130,76,62),cre*0.5)
        c=mix(c,C(233,226,210),fl*0.55)
        dx,dy=metres_per_texel(P)
        n=height_normal(np.where(m,hh,0),dx,dy)
        col[m]=c[m]; nrm[m]=n[m]; rg[m]=r[m]
        ao[m]=patch_field(part,part.ao,s,t,True)[m]
    region(by['palmR'],(0,0.5,0,0.62),finger=False)
    for i in range(4): region(by['f%dR'%i],(0.5+0.125*i,0.5+0.125*(i+1),0,0.62))
    region(by['thR'],(0.0,0.5,0.64,1.0))
    cv.put(R['hand'],col,nrm,rg,np.clip(0.8+ao*0.25,0,1))

def paint_hair(cv,by):
    def strands(S,T,along,across,seed):
        rng=np.random.default_rng(seed)
        P=np.stack([across*1.0,along*0.06,across*0],-1)
        a=noise(P,1.0,seed); b=noise(P*np.array([2.7,1.6,1]),1.0,seed+3)
        return a,b
    for key,name,acr,al,closed in (('hairline','hairline',170,30,False),):
        part=by[name]; rect=R[key]; S,T=texel_st(rect)
        # strands sweep from the parting out and down toward the ears
        flow=S*130-np.sign(S-0.5)*T*14
        a=noise(np.stack([flow,T*2.0,0*S],-1),1.0,5); b=noise(np.stack([flow*2.3,T*5.0,0*S],-1),1.0,9)
        col=mix(np.ones(S.shape+(3,))*C(70,46,32),C(118,84,56),smoothstep(0.4,0.75,a))
        col=mix(col,C(168,154,140),smoothstep(0.66,0.82,b)*0.85)
        col=mix(col,C(46,30,22),smoothstep(0.35,0.15,a)*0.7)
        part_line=np.exp(-((S-0.5+0.012*np.sin(T*9))/0.005)**2)
        col=mix(col,C(168,124,100),part_line*0.75*smoothstep(0.1,0.5,T))
        fade=smoothstep(0.34,0.02,T+0.28*(a-0.5)+0.2*(b-0.5))
        col=mix(col,C(176,134,110),fade*0.85)
        h=0.0016*(a-0.5)+0.0008*(b-0.5); h*=(1-fade)
        P=part.fn(S,T); dx,dy=metres_per_texel(P)
        cv.put(rect,col,height_normal(h,dx,dy),np.full(S.shape,0.48),patch_field(part,part.ao,S,T,False))
    rect=R['lock']; S,T=texel_st(rect)
    w=S*9+0.8*np.sin(T*7)
    a=noise(np.stack([w,T*1.5,0*S],-1),1.0,15); b=noise(np.stack([w*2.7,T*3,0*S],-1),1.0,19)
    col=mix(np.ones(S.shape+(3,))*C(92,62,42),C(148,110,76),smoothstep(0.4,0.75,a))
    col=mix(col,C(182,170,156),smoothstep(0.62,0.8,b)*0.8)
    col=mix(col,C(48,31,22),smoothstep(0.38,0.2,a)*0.7)
    cv.put(rect,col,height_normal(0.0012*(a-0.5),0.001,0.004),np.full(S.shape,0.45),None)

def finish(cv):
    alb=cv.alb.copy()
    # ambient occlusion, warm in the shadows
    ao=np.clip(cv.ao,0,1)
    k=(1-ao)
    alb*=1-k[...,None]*np.array([0.36,0.46,0.50])
    # bleed into empty texels so seams never show
    idx=distance_transform_edt(~cv.done,return_distances=False,return_indices=True)
    out=[]
    for im in (alb, cv.nrm*0.5+0.5, np.stack([ao,cv.rough,np.zeros_like(cv.rough)],-1)):
        im=im[idx[0],idx[1]]
        out.append((np.clip(im,0,1)*255+0.5).astype(np.uint8)[::-1])
    return out
