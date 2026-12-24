"""All paint, in code: colour, relief, and occlusion/roughness, straight on to each patch's (S,T).
A garment is a grid with a Paint: its dye, its weave and a `deco` that puts seams, wear and dirt where they would be."""
import numpy as np, math
from scipy.interpolate import LinearNDInterpolator, NearestNDInterpolator
from scipy.ndimage import gaussian_filter, distance_transform_edt
import head, body
from body import RECT, PARTS, v3, norm, pdiff
from person import me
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


# ---------------------------------------------------------------- colours of the 1670s: two tones of each
DYE=dict(linen=(C(213,204,182),C(200,190,166)), white=(C(222,214,194),C(212,203,182)), unbleached=(C(197,184,154),C(184,170,140)),
 tow=(C(180,166,136),C(167,152,122)), fleece=(C(166,152,126),C(150,137,113)), grey=(C(118,114,106),C(104,101,95)),
 moorit=(C(114,104,80),C(100,92,72)), walnut=(C(92,70,50),C(108,84,60)), brown=(C(98,68,46),C(114,82,56)), russet=(C(128,70,46),C(140,82,52)),
 madder=(C(150,82,66),C(164,100,80)), brick=(C(132,62,50),C(146,78,62)), ochre=(C(158,122,66),C(172,140,88)), weld=(C(172,150,84),C(184,164,104)),
 woad=(C(82,103,122),C(98,115,128)), slate=(C(76,86,94),C(90,99,104)), indigo=(C(50,62,84),C(62,75,96)), green=(C(82,92,62),C(97,105,74)),
 moss=(C(102,98,64),C(116,110,78)), plum=(C(88,52,58),C(102,66,68)), black=(C(46,43,42),C(58,54,51)), buff=(C(170,136,90),C(156,122,78)),
 leather=(C(104,68,42),C(122,84,54)), hide=(C(76,50,34),C(92,62,42)), felt=(C(84,70,56),C(98,83,66)), darkfelt=(C(56,49,43),C(68,60,52)),
 straw=(C(196,166,102),C(178,146,84)), flour=(C(238,232,218),C(226,214,196)), earth=(C(104,84,62),C(88,68,50)), soot=(C(52,46,42),C(40,36,34)))
def dye(d): return DYE[d] if isinstance(d,str) else (np.array(d,float)/255,np.array(d,float)/255*1.1)
# hair: strand, light strand, deep shade, grey
HAIR=dict(brown=(C(70,46,32),C(118,84,56),C(46,30,22),C(168,154,140)), dark=(C(44,32,26),C(78,58,44),C(26,19,16),C(150,142,134)),
 black=(C(30,26,25),C(58,50,46),C(17,15,15),C(142,136,130)), fair=(C(136,104,66),C(182,150,102),C(92,66,42),C(196,184,160)),
 red=(C(122,64,34),C(166,98,54),C(74,38,22),C(184,160,136)), grey=(C(118,110,100),C(162,154,142),C(80,73,66),C(190,183,172)),
 white=(C(168,162,150),C(206,200,188),C(122,116,106),C(222,217,206)))
TONES=dict(fair=(C(190,142,115),C(175,122,100),C(203,160,128)), ruddy=(C(190,132,106),C(172,108,88),C(204,154,124)),
 pale=(C(206,164,140),C(190,142,120),C(218,182,156)), sallow=(C(186,146,110),C(168,124,90),C(200,164,126)),
 weathered=(C(174,122,92),C(152,98,72),C(190,144,110)), young=(C(204,152,126),C(196,136,114),C(216,172,144)))
IRIS=dict(green=(C(98,116,96),C(132,140,112),C(140,116,72)), blue=(C(92,112,130),C(140,156,164),C(128,132,120)), grey=(C(104,112,114),C(146,152,150),C(128,120,100)),
 brown=(C(88,58,36),C(126,86,52),C(108,68,38)), hazel=(C(106,92,56),C(138,120,76),C(120,80,44)))
def smudge():
    s=me.skin['smudge']
    return (dye(s[0])[1],s[1]) if s else (C(226,214,196),0.0)
def beard_zone(x,z,th,front):
    """where a man's beard grows: 1 inside"""
    a=np.abs(np.degrees(th)); top=np.interp(a,[0,9,16,24,34,48,62,76,84],[-55,-55,-57,-62,-63,-56,-42,-22,-10])
    lowr=np.interp(a,[0,40,75,95],[-128,-126,-112,-86])
    return smoothstep(3.5,-3.5,z-top)*smoothstep(-6,5,z-lowr)*smoothstep(92,80,a)

# ---------------------------------------------------------------- canvas
class Canvas:
    def __init__(s):
        s.alb=np.zeros((SIZE,SIZE,3)); s.nrm=np.zeros((SIZE,SIZE,3)); s.nrm[...,2]=1
        s.rough=np.full((SIZE,SIZE),0.85); s.ao=np.ones((SIZE,SIZE)); s.done=np.zeros((SIZE,SIZE),bool)
    def put(s,rect,alb,nrm=None,rough=None,ao=None):
        x,y,w,h=RECT[rect]
        sl=(slice(y,y+h),slice(x,x+w))
        s.alb[sl]=alb; s.done[sl]=True
        if nrm is not None: s.nrm[sl]=nrm
        if rough is not None: s.rough[sl]=rough
        if ao is not None: s.ao[sl]=ao

def texel_st(rect,sub=(0,1,0,1)):
    x,y,w,h=RECT[rect]; m=1.5 if w>40 else 4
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

def surface(part,S,T,closed,bake=1.0):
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
def vertex_ao(parts,rays=48,dist=0.09,skip=()):
    """how much sky each vertex sees. What comes off (`skip`) throws no painted shade on what is under it."""
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    V=[];F=[];off=0
    for p in parts:
        if p.kind in('lace','lash','dark') or p.layer in skip: continue
        V+= [tuple(v) for v in p.V]; F+=[[i+off for i in f] for f in p.F]; off+=len(p.V)
    g=len(V); V+=[(-2,-2,0),(2,-2,0),(2,2,0),(-2,2,0)]; F.append([g,g+1,g+2,g+3])
    bvh=BVHTree.FromPolygons(V,F)
    k=np.arange(rays)+0.5; phi=k*2.399963; ct=np.sqrt(1-k/rays); st=np.sqrt(k/rays)
    dirs=np.stack([st*np.cos(phi),st*np.sin(phi),ct],1)
    for p in parts:
        if p.layer in skip: continue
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
    import headwear
    K=me.skin; age=K['lines']; hatted=bool({'hat','cap'}&set(me.wear)); rng0=me.seed
    rect='head'; S,T=texel_st(rect)
    th,z=head_uv_inv(S,T)
    x=head.skull(th,z)[...,0]
    front=smoothstep(0.15,0.55,np.cos(th))
    P3=head.surf(th,z)*0.001
    n1=fbm(P3,90,1); n2=fbm(P3,320,2); n3=noise(P3,900,3); n4=fbm(P3,40,4)
    base,dark,light=TONES[K['tone']]
    col=np.ones(x.shape+(3,))*base
    col=mix(col,dark,smoothstep(0.45,0.75,n1)*0.55)
    col=mix(col,light,smoothstep(0.5,0.8,n4)*0.45)
    col*=(0.95+0.10*n2)[...,None]
    ax=np.abs(x)
    def blob(cx,cz,sx,sz): return np.exp(-(((x-cx)/sx)**2+((z-cz)/sz)**2))*front
    # sun and wind, with the brow kept pale by a hat; the back and sides of the neck darkest
    tan=K['sun']*(1-(0.85*smoothstep(30,46,z+4*(n4-0.5)) if hatted else 0.2*smoothstep(40,60,z)))
    neck=smoothstep(-100,-120,z)
    col=mix(col,np.array(C(160,110,82)),tan*(0.50+0.16*neck*smoothstep(0.9,2.0,np.abs(th))+0.2*(n1-0.5)))
    # wind-reddened cheeks, nose, chin
    red=C(192,108,88)
    cheeks=blob(39,-31,20,15)+blob(-38,-32,20,15)
    red_=K['red']; cheeks=cheeks*red_
    col=mix(col,red,cheeks*(0.42+0.25*(n2-0.3)))
    col=mix(col,C(172,94,78),(0.3+0.7*red_)*(blob(-0.8,-39,10,9)*0.55+blob(0,-20,6,16)*0.22+blob(11,-45,5,5)*0.4+blob(-12,-46,5,5)*0.4))
    col=mix(col,C(175,108,90),blob(0,-96,13,8)*0.28)
    # paler where the cap shades the skin, and under the chin
    col=mix(col,C(208,172,146),smoothstep(34,66,z)*0.75*(1-0.6*K['sun']*(not hatted)))
    col=mix(col,C(196,156,132),smoothstep(-108,-122,z)*0.6*(1-K['sun']))
    col=mix(col,C(165,112,92),smoothstep(1.2,2.2,np.abs(th))*smoothstep(-40,-90,z)*0.35)
    # sockets and lids
    for s in (1,-1):
        cx,cz=head.EYE_C[s][0],head.EYE_C[s][2]
        dxo=(x-cx)*s; lz=z-cz
        zu=head.lid_z(s,dxo,True); zl=head.lid_z(s,dxo,False)
        inx=smoothstep(17.5,12.5,np.abs(dxo))*front
        col=mix(col,C(152,104,94),blob(cx-s*5,cz+7,14,7)*0.45)          # upper socket
        col=mix(col,C(150,108,108),blob(cx-s*3,cz-10.5,12,4.5)*(0.12+0.30*min(age,1.4)))    # tired under-eye
        col=mix(col,C(170,112,100),np.exp(-((lz-zu-1.6)/2.2)**2)*inx*0.55)  # lid skin
        col=mix(col,C(118,72,62),np.exp(-((lz-zu-4.4-0.6*np.sin(dxo/6))/0.85)**2)*smoothstep(15,9,np.abs(dxo-1))*front*0.55) # crease
        col=mix(col,C(190,120,108),np.exp(-((lz-zl+1.2)/1.2)**2)*inx*0.7)   # lower waterline
        col=mix(col,C(58,35,26),np.exp(-((lz-zu-0.35)/0.95)**2)*smoothstep(14.8,12,np.abs(dxo))*front*(0.92 if me.sex=='woman' else 0.62)) # lash line
        col=mix(col,C(105,68,55),np.exp(-((lz-zl+0.5)/0.7)**2)*smoothstep(14,6,np.abs(dxo-3))*front*0.6)
        col=mix(col,C(182,100,92),np.exp(-(((dxo+13.2)/2.2)**2+((lz+1.3)/1.5)**2))*front)   # tear duct
        col=mix(col,C(60,30,24),((lz<zu+0.2)&(lz>zl-0.2)&(np.abs(dxo)<13.9))*front*0.9)
    # brows: short strokes along an arch, uneven; where they sit is what the face is thinking
    rng=np.random.default_rng(11+rng0%97); bt=K['brow_thick']
    brow=np.zeros(x.shape); grey=np.zeros(x.shape); bc,bg=HAIR[K['brows']][0]*0.8+HAIR[K['brows']][1]*0.2,HAIR[K['brows']][3]
    greyness=0.13+0.17*(K['brows'] in('grey','white'))
    for s in (1,-1):
        lift=1.1 if s>0 else 0.0; upb=me.face['brow_up'][0 if s>0 else 1]; fr_=me.face['frown']
        arch_x=[11,18,27,35,43,49]; arch_z=np.array([14.2,16.6,19.2,20.4,18.6,14.6])+lift*0.3
        arch_z=arch_z+upb*np.array([0.45,0.8,1.05,1.1,0.9,0.7])-fr_*np.array([1.0,0.75,0.35,0.1,0,0])
        d,fr=line_dist(x*s,z,list(zip(arch_x,arch_z)))
        brow=np.maximum(brow,np.exp(-(d/(2.6*bt))**2)*(0.40-0.2*fr)*smoothstep(-0.02,0.22,fr)*front*(x*s>0))
        for k in range(int(130*bt)):
            f=rng.random()**0.9
            bx=np.interp(f,np.linspace(0,1,6),arch_x); bz=np.interp(f,np.linspace(0,1,6),arch_z)+rng.normal(0,1.25*bt*(1-0.55*f))
            ang=math.radians(np.interp(f,[0,0.2,0.6,1],[75,35,8,-28])+rng.normal(0,9*bt))
            L=rng.uniform(3.2,5.6)*(0.6+0.4*bt)
            bx0=bx*s; dx=math.cos(ang)*L*s; dz=math.sin(ang)*L
            m=(np.abs(x-bx0)<9)&(np.abs(z-bz)<9)
            if not m.any(): continue
            q=np.zeros(x.shape); q[m]=stroke(x[m],z[m],[(bx0,bz),(bx0+dx,bz+dz)],0.42)
            q*=front*rng.uniform(0.45,0.85)*(1-0.35*f)*min(1,0.45+f*3.5)
            if rng.random()<greyness: grey=np.maximum(grey,q)
            else: brow=np.maximum(brow,q)
    col=mix(col,bc,np.clip(brow*1.25,0,1)); col=mix(col,bg,grey*0.8)
    # lips
    zm=head.zmouth(x); hu=head.hup(x); hl=head.hlo(x)
    zu_=zm+hu; zl_=zm-hl
    wx=smoothstep(26.3,23.0,ax)*front
    up=smoothstep(-0.8,0.6,z-zm)*smoothstep(0.9,-0.9,z-zu_)*wx
    lo=smoothstep(-0.8,0.6,zm-z)*smoothstep(1.3,-1.5,zl_-z)*wx
    col=mix(col,C(158,82,74),up*(0.30+0.58*K['lips']))
    lc=mix(np.ones_like(col)*C(176,95,86),C(190,115,103),np.exp(-((x-1)/11)**2-((z-zm+4.6)/2.4)**2))
    lw=np.clip(lo*(0.30+0.56*K['lips']),0,1); col=col*(1-lw)[...,None]+lc*lw[...,None]
    col=mix(col,C(214,170,148),np.exp(-((z-zu_-0.9)/0.8)**2)*smoothstep(20,8,ax)*front*0.35)  # pale edge of the bow
    col*=(1-0.14*(up+lo)*(np.abs(np.sin(x*2.3+2*n2*6))**6))[...,None]
    col=mix(col,C(112,56,50),np.exp(-((z-zm)/0.62)**2)*smoothstep(26.5,21,ax)*front*0.8)
    for s in (1,-1):
        col=mix(col,C(118,68,58),blob(s*25.6,float(head.zmouth(s*25.0)),1.8,1.4)*0.45)
    # nostrils
    for s in (1,-1):
        nw=me.face['nose']['wide']; u=(x-s*6.6*nw)*s; v=z+47.9; q=np.hypot((u*0.90+v*0.435)/(3.0*nw),(-u*0.435+v*0.90)/1.7)
        col=mix(col,C(84,42,34),np.exp(-q**2.6)*front*0.88)
        col=mix(col,C(152,92,74),stroke(x*s,z,[(13.5*nw,-37.5),(16.9*nw,-41),(17.3*nw,-46),(14.5*nw,-50),(11*nw,-50.5)],0.9)*(x*s>0)*front*0.34)
    # lines: crow's feet, forehead, frown, smile lines; `lines` 1 is Joan at 50, above that they deepen and more come
    line=np.zeros(x.shape); a1=min(age,1.25); old=smoothstep(0.9,1.4,age); un=lambda: rng.uniform(0.85,1.1)
    for s in (1,-1):
        half=(x*s>0); cx=abs(head.EYE_C[s][0])+15.5; ez=head.EYE_C[s][2]
        for k,(dz,len_,a) in enumerate(((2.5,10,0.42),(-1.0,12,-0.02),(-4.5,9,-0.5))):
            len_=len_*(1+0.35*old)
            line=np.maximum(line,stroke(x*s,z,[(cx+1,dz),(cx+1+len_*0.55,dz+len_*0.5*a+0.3),(cx+1+len_,dz+len_*a*1.1)],0.55)*half*(0.85 if s>0 else 0.7)*a1)
        fx=[(17,-46.5),(22.5,-53),(28,-62),(31,-71),(30.5,-77)]
        line=np.maximum(line,stroke(x*s,z,fx,1.0+0.3*old)*half*(0.70 if s>0 else 0.62)*max(a1,0.15)*min(1.3,me.face['folds']))
        line=np.maximum(line,stroke(x*s,z,[(27,-76),(29,-83),(28,-89)],0.8)*half*0.45*a1)
        line=np.maximum(line,stroke(x*s,z,[(19,ez-10.5),(29,ez-14),(40,ez-11)],1.1)*half*0.22*a1)
        if old>0:
            line=np.maximum(line,stroke(x*s,z,[(20,ez-13),(30,ez-17),(41,ez-13)],0.7)*half*0.5*old)
            line=np.maximum(line,stroke(x*s,z,[(47,-34),(45.5,-48),(42,-62),(38,-76),(35,-86)],1.3)*half*(0.75 if s<0 else 0.6)*old)   # the long crease down the cheek
            line=np.maximum(line,stroke(x*s,z,[(55,-52),(53,-64),(49,-75)],0.9)*half*0.4*old)
            line=np.maximum(line,stroke(x*s,z,[(4,-59),(4.6,-63)],0.5)*half*0.25*old)
    ups=[me.face['brow_up'][1],me.face['brow_up'][0]]      # a raised brow folds the forehead over it
    for zz,a,w in ((36,0.42,0.8),(44.5,0.34,0.8),(52,0.22,0.7)):
        l=np.array([ups[0],ups[0]*0.9,sum(ups)/2,ups[1]*0.9,ups[1]])*0.55
        hgt=1+0.12*max(ups)*smoothstep(-1.0,1.0,(x/26)*np.sign(ups[1]-ups[0]+1e-9))
        line=np.maximum(line,stroke(x,z,[(-36,zz-3+l[0]),(-18,zz+0.8+l[1]),(0,zz-0.5+l[2]),(17,zz+1.2+l[3]),(36,zz-2+l[4])],w*(1+0.3*old))*a*a1*(1+0.6*old)*hgt)
    line=np.maximum(line,stroke(x,z,[(-4.5,12),(-3.6,19),(-4.2,26)],0.7)*0.4*a1*me.face['frown'])
    line=np.maximum(line,stroke(x,z,[(4.8,14),(4.2,21)],0.6)*0.25*a1*me.face['frown'])
    line=np.clip(line*front,0,1.3)
    # rings and slack of an older neck, and the dirt that keeps in them
    if age>0.7:
        an=np.abs(np.degrees(th))
        for k,zz in enumerate((-128,-143,-157)):
            line=np.maximum(line,np.exp(-((z-zz-3*np.sin(th*2.1+k)-6*(an/60)**2)/0.9)**2)*smoothstep(75,40,an)*0.42*smoothstep(0.95,1.35,age))
        crs=np.abs(noise(P3,150,71)-0.5); line=np.maximum(line,smoothstep(0.03,0.0,crs)*smoothstep(70,110,an)*neck*0.5*old)
    col=mix(col,mix(C(134,80,64),C(112,62,46),K['sun']*0.7),line*(0.52+0.10*min(age,1)+0.08*old))
    # freckles and sun spots, a mole
    fr=smoothstep(0.70,0.80,noise(P3,520,9))*(cheeks*1.2+blob(0,-22,12,20)+0.25*smoothstep(-20,30,z)*front)
    col=mix(col,C(142,92,66),fr*0.55*K['freckles'])
    if K['mole']: col=mix(col,C(122,80,60),blob(K['mole'][0],K['mole'][1],1.5,1.5)*0.85)
    # broken veins
    v=np.abs(noise(P3,420,21)-0.5); col=mix(col,C(160,75,70),smoothstep(0.05,0.0,v)*np.clip(cheeks+blob(0,-38,12,10)*red_,0,1)*0.45*K['veins'])
    col=col*(1+0.07*(n3-0.5))[...,None]
    # what the work leaves on the left cheek
    sc_,sa=smudge()
    sm=blob(44,-48,11,8)*smoothstep(0.30,0.80,fbm(P3,230,31))*0.55+stroke(x,z,[(34,-43),(46,-50),(54,-57)],3.2)*front*0.75*smoothstep(0.30,0.75,fbm(P3,500,33))
    sm=sm*sa; col=mix(col,sc_,sm*0.42)
    # stubble: a shadow under the skin, and cut ends catching the light
    zone=beard_zone(x,z,th,front)*(1-np.clip(up+lo,0,1)); stub=np.zeros(x.shape)
    if K['stubble']>0:
        h1,h2=HAIR[K['stubble_colour']][0],HAIR[K['stubble_colour']][3]
        patchy=0.65+0.5*fbm(P3,70,44); n5=noise(P3,1150,45); n6=noise(P3*np.array([1,1,0.45]),1500,46)
        col=mix(col,C(126,108,100),zone*K['stubble']*0.34*patchy)
        stub=smoothstep(0.52,0.78,n6)*zone*patchy*K['stubble']; dk=smoothstep(0.58,0.8,n5)*zone*patchy*K['stubble']
        col=mix(col,h1,dk*0.38); col=mix(col,h2,stub*0.46)
    # hair at the edge of a cap, or roots where the hair begins
    col,under=headwear.paint_roots(col,x,z,th,P3)
    # ---- relief
    h=(-0.00034*(1+0.8*old)*line+0.00016*stub + 0.00007*(n3-0.5) + 0.00012*(n2-0.5) + 0.0001*fr*0 )
    h+=-0.00012*(up+lo)*(np.abs(np.sin(x*2.3+2*n2*6))**6) - 0.0004*np.exp(-((z-zm)/0.7)**2)*smoothstep(27,23,ax)*front
    h+=0.0003*brow*front
    mx=np.gradient(P3,axis=1); my=np.gradient(P3,axis=0)
    dx,dy=metres_per_texel(P3)
    e=0.0035; U=lambda a,b: head.warp(head.surf(*head_uv_inv(np.clip(a,0,1),np.clip(b,0,1)))); Ps=U(S+e,T)-U(S-e,T); Pt=U(S,T+e)-U(S,T-e); hi=norm(np.cross(Ps,Pt))
    hi=np.where((hi[...,1]*np.cos(th)>0)[...,None]&(np.abs(np.cos(th))>0.2)[...,None],-hi,hi)
    lo_=norm(LinearNDInterpolator(part.p2,part.Nl)(th*head.UR,z)); bad=np.isnan(lo_[...,0]); hi[bad]=[0,0,1]; lo_[bad]=[0,0,1]
    Tg=norm(Ps-lo_*np.sum(Ps*lo_,-1,keepdims=True)); B=np.cross(lo_,Tg); B=np.where((np.sum(B*Pt,-1)<0)[...,None],-B,B)
    nb=np.stack([np.sum(hi*Tg,-1),np.sum(hi*B,-1),np.maximum(np.sum(hi*lo_,-1),0.35)],-1); nb[bad]=[0,0,1]
    lidz=sum(np.exp(-(((x-head.EYE_C[s_][0])/22)**4+((z-head.EYE_C[s_][2])/14.0)**4)) for s_ in (1,-1)); k=(front*(1-np.clip(lidz,0,1))*(np.abs(th)<1.9))[...,None]*0.92      # the lids are the mesh's own
    nrm=add_detail(norm(nb*k+np.array([0,0,1.0])*(1-k)),height_normal(h,dx,dy))
    rough=np.full(x.shape,0.56)+0.1*(n2-0.5)
    rough=np.where((up+lo)>0.5,0.40,rough)
    rough-=0.08*blob(-1,-38,10,10)
    rough=rough+0.3*sm+0.3*under+0.12*zone*K['stubble']
    aof=LinearNDInterpolator(part.p2,part.ao)(th*head.UR,z); aof=np.where(np.isnan(aof),1,aof)
    cv.put(rect,np.clip(col,0,1),nrm,rough,np.clip(aof*1.15,0,1))

# ---------------------------------------------------------------- eyes, small bits
def paint_eye(cv,key):
    S,T=texel_st(key)
    dx=(S-0.5)*24; dy=(T-0.5)*24; r=np.hypot(dx,dy); a=np.arctan2(dy,dx); i1,i2,i3=IRIS[me.face['eyes']['iris']]; old=me.skin['lines']
    col=np.ones(S.shape+(3,))*mix(C(206,198,188),C(194,181,168),min(old,1.2)/1.2)
    col=mix(col,C(170,128,118),smoothstep(7.5,12,r)*0.8)
    ir=5.95
    iris=mix(np.ones_like(col)*i1,i2,np.clip(noise(np.stack([a*7,r*0.5,0*r],-1),1.0,3)-0.3,0,1))
    iris=mix(iris,i3,smoothstep(3.6,2.0,r)*0.55)
    iris=mix(iris,i2*1.12,smoothstep(0.55,0.8,noise(np.stack([a*16,r*0.8,0*r],-1),1.0,8))*0.5*smoothstep(2,3,r))
    iris=mix(iris,i1*0.45,smoothstep(4.6,5.8,r)*0.85)
    iris=iris*(1-0.25*smoothstep(-1,5,dy))[...,None]
    iris=mix(iris,i2*1.25,np.exp(-(((dx-1)/3)**2+((dy+3.5)/1.6)**2))*0.35)
    k=smoothstep(ir+0.4,ir-0.3,r)[...,None]; col=col*(1-k)+iris*k
    col=mix(col,C(14,10,10),smoothstep(2.35,1.8,r))
    col*=(1-0.45*smoothstep(0.2,4.6,dy))[...,None]       # shadow of the upper lid
    col=mix(col,C(245,248,250),smoothstep(1.35,0.7,np.hypot(dx+1.9,dy-1.6)))
    col=mix(col,C(200,215,225),smoothstep(0.8,0.3,np.hypot(dx-2.1,dy+1.9))*0.7)
    cv.put(key,np.clip(col,0,1),None,np.full(S.shape,0.08),np.ones(S.shape))
class Flat:
    """one colour with a little life in it, for the smallest things"""
    def __init__(s,color,rough=0.8,var=0.08): s.c,s.r,s.v=color,rough,var
    def __call__(s,cv,part):
        S,T=texel_st(part.rect); P=np.stack([S*0.1,T*0.1,S*0],-1)
        cv.put(part.rect,np.ones(S.shape+(3,))*s.c*(1-s.v+2*s.v*fbm(P,60,13))[...,None],None,np.full(S.shape,s.r),None)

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

class Paint:
    """dye: a name in DYE or (r,g,b). weave: height of the threads in metres, and their spacing in pixels.
    deco(part,S,T,P,col,h,rough) -> the same three back, with everything this garment has on it (h is height in metres).
    bake: how much of the patch's true shape, finer than its polygons, goes into the relief."""
    def __init__(s,dye_,deco=None,weave=0.00024,period=3,rough=0.9,wool=True,bake=1.0,ao_min=0.0,seed=0):
        s.dye,s.deco,s.weave,s.period,s.rough,s.wool,s.bake,s.ao_min,s.seed=dye_,deco,weave,period,rough,wool,bake,ao_min,seed
    def __call__(s,cv,part):
        c1,c2=dye(s.dye); S,T=texel_st(part.rect); seed=s.seed+me.seed%31
        P,nb=surface(part,S,T,part.closed,s.bake)
        col=cloth_base(P,S,T,c1,c2,s.wool,seed)
        wv=weave(S.shape,s.period,s.period,seed); h=wv*s.weave; col*=(1+0.05*wv)[...,None]; rg=np.full(S.shape,s.rough)
        if s.deco: col,h,rg=s.deco(part,S,T,P,col,h,rg)
        dx,dy=metres_per_texel(P)
        ao=np.maximum(patch_field(part,part.ao,S,T,part.closed),s.ao_min)
        cv.put(part.rect,np.clip(col,0,1),add_detail(nb,height_normal(h,dx,dy)),rg,ao)
def decos(*fs):
    """several decos one after the other"""
    def f(part,S,T,P,col,h,rg):
        for g in fs:
            if g: col,h,rg=g(part,S,T,P,col,h,rg)
        return col,h,rg
    return f

def stitch(dist_m,along_m,w=0.0011,dash=0.006):
    return np.exp(-(dist_m/w)**2)*(0.55+0.45*np.sin(along_m*2*math.pi/dash))

# ---------------------------------------------------------------- wear, dirt and mending, for any garment
def mud(top=0.30,amount=0.6,colour='earth'):
    """splashed from the ground up to `top` metres"""
    def f(part,S,T,P,col,h,rg):
        z=P[...,2]; k=smoothstep(top,top*0.3,z+0.10*(fbm(P,22,51)-0.5))*smoothstep(0.35,0.75,fbm(P,60,52))
        dots=smoothstep(0.74,0.84,noise(P,170,58))*smoothstep(top*1.4,top*0.5,z)
        return mix(mix(col,dye(colour)[0],k*amount),dye(colour)[1],dots*amount*0.7),h,rg+0.05*k
    return f
def faded(amount=0.4,where=None):
    """bleached by sun and rain on what faces the sky, patchy everywhere"""
    def f(part,S,T,P,col,h,rg):
        up=patch_field(part,part.N,S,T,part.closed)[...,2]
        k=smoothstep(0.05,0.8,up)*0.8+0.45*smoothstep(0.5,0.8,fbm(P,9,53)); grey=col.mean(-1,keepdims=True)
        return mix(col,np.clip((0.45*col+0.55*grey)*1.28+0.05,0,1),np.clip(k,0,1)*amount),h,rg
    return f
def mended(at,size=(0.036,0.043),turn=0.12,shade=0.86,thread=None,away=(0,-1,0)):
    """a patch sewn on at a point of the body (x,y,z), on the side facing `away`"""
    at=np.array(at,float); n=norm(np.array(away,float)); a=norm(np.cross(v3(0,0,1),n)); b=np.cross(n,a)
    def f(part,S,T,P,col,h,rg):
        d=P-at; x=d@a; y=d@b; u=x*math.cos(turn)+y*math.sin(turn); w=-x*math.sin(turn)+y*math.cos(turn)
        near=(np.abs(d@n)<0.09)&(patch_field(part,part.N,S,T,part.closed)@n>0.05)
        u=u+0.0009*np.sin(w*150+1); w=w+0.0009*np.sin(u*130)
        ins=(np.abs(u)<size[0])&(np.abs(w)<size[1])&near
        e=np.maximum(np.abs(u)-size[0],np.abs(w)-size[1]); q=np.maximum(np.abs(u)-size[0]+0.005,np.abs(w)-size[1]+0.005)
        st=np.exp(-(q/0.0013)**2)*(np.sin(np.where(np.abs(u)/size[0]>np.abs(w)/size[1],w,u)*2*math.pi/0.0075)>-0.1)*near
        c=np.asarray(shade) if np.ndim(shade) else col*np.array([shade,shade*0.98,shade*0.95])
        if np.ndim(shade): c=c/255*(0.9+0.2*fbm(P,60,77))[...,None]
        col=np.where(ins[...,None],c,col); col=mix(col,col*0.55,np.exp(-(e/0.0022)**2)*near*0.8)
        col=mix(col,C(96,74,52) if thread is None else dye(thread)[0],st*0.85)
        return col,h+ins*0.0011-st*0.0006,rg
    return f
def buttons(at,radius=0.0065,colour='hide',holes=None):
    """round buttons painted at points of the body; holes: a direction their worked buttonholes run in"""
    at=[np.array(p,float) for p in at]
    def f(part,S,T,P,col,h,rg):
        c=dye(colour)[0]
        for p in at:
            d=np.linalg.norm(P-p,axis=-1); k=smoothstep(radius*1.05,radius*0.8,d); sh=np.exp(-((d-radius*1.15)/(radius*0.35))**2)
            col=mix(col,col*0.45,sh*0.7); col=mix(col,c*(1.15-0.5*np.clip(d/radius,0,1))[...,None],k); h=h+k*0.0026*np.sqrt(np.clip(1-(d/radius)**2,0,1)); rg=np.where(k>0.5,0.55,rg)
            if holes is not None:
                t=np.clip((P-p)@norm(np.array(holes,float)),0.008,0.032); q=np.linalg.norm(P-p-t[...,None]*norm(np.array(holes,float)),axis=-1)
                w=np.exp(-(q/0.0018)**2); col=mix(col,col*0.5,w*0.8); h=h-0.0005*w
        return col,h,rg
    return f

# ---------------------------------------------------------------- skin of arms and hands
def skin_tone(P,seed=0):
    n1=fbm(P,60,seed); n2=fbm(P,260,seed+1); n3=noise(P,900,seed+2)
    col=mix(np.ones(P.shape[:-1]+(3,))*TONES[me.skin['tone']][0]*0.965,TONES[me.skin['tone']][1]*0.93,smoothstep(0.4,0.75,n1))
    col*=(0.94+0.12*n2)[...,None]*(0.96+0.08*n3)[...,None]
    col=mix(col,C(132,88,62),smoothstep(0.73,0.83,noise(P,430,seed+3))*(0.15+0.45*me.skin['freckles']))
    col=mix(col,C(150,94,66),0.42*me.skin['sun'])
    return col,n2,n3


def paint_arm(sd,frm,end):
    def f(cv,part):
        S,T=texel_st(part.rect); P,nb=surface(part,S,T,True,0.85); q=S*360; u=frm+(end-frm)*T; t=(u-body.UPPER)/body.FORE; K=me.skin; M=body.MUS
        col,n2,n3=skin_tone(P,110); qt=body.THUMB[sd]; w=smoothstep(-0.1,0.85,t)
        inner=body.bumpq(q,-150+(qt-90+150)*w,62)
        col=mix(col,TONES[K['tone']][2],inner*0.5)                                   # pale inside
        col=mix(col,C(160,96,80),smoothstep(0.86,1.02,t)*0.25+np.exp(-(t/0.06)**2)*body.bumpq(q,90,40)*0.45)
        white=smoothstep(-0.10,-0.22,t); col=mix(col,TONES['pale'][0],white*0.6)      # above the sleeve the sun does not come
        r=body.arm_r(sd,q,u); g=gaussian_filter(r,(1,7),mode=('nearest','wrap'))-gaussian_filter(r,(4,20),mode=('nearest','wrap'))
        col*=(1+np.clip(g*95*M,-0.20,0.10))[...,None]                                 # the forms, helped a little
        # veins over the back of the forearm
        h=0.00015*(n2-0.5)+0.00008*(n3-0.5); vq=48+(qt+90-48)*w
        for k,(dq,am) in enumerate(((-26,16),(6,-12),(34,14))):
            c=vq+dq+am*np.sin(t*7+k*2.0)+7*np.sin(t*17+k); v=body.bumpq(q,c,3.6)*smoothstep(0.12,0.3,t)*smoothstep(1.05,0.9,t)*(0.5+0.5*smoothstep(0.35,0.6,fbm(P,45,115)))
            h=h+v*0.0009*K['lines']*M; col=mix(col,C(132,108,104),v*0.26*min(K['lines'],1.2)*M)
        if me.sex=='man':        # hair on the outer side
            hr=noise(np.stack([q*0.42+t*9,t*7,0*q],-1),1.0,117); col=mix(col,HAIR[me.hair['colour']][1],smoothstep(0.66,0.80,hr)*body.bumpq(q,vq,75)*smoothstep(0,0.3,t)*0.33)
        sc,sa=smudge(); fl=np.clip(smoothstep(0.42,0.80,fbm(P,30,111))*smoothstep(0.25,0.8,t)*(0.8+0.3*noise(P,240,112)),0,1)*sa
        col=mix(col,sc,fl*0.5); col=mix(col,dye('earth')[1],K['dirt']*smoothstep(0.40,0.75,fbm(P,34,113))*smoothstep(0.35,1.0,t)*0.5)
        h=h-0.0004*np.exp(-((t-0.955)/0.008)**2)*inner
        dx,dy=metres_per_texel(P)
        cv.put(part.rect,np.clip(col,0,1),add_detail(nb,height_normal(h,dx,dy)),0.55+0.3*fl,np.clip(0.6+0.45*patch_field(part,part.ao,S,T,True),0,1))
    return f
def paint_hand(cv,part):
    """both hands share one sheet, painted from the right one"""
    by={p.name:p for p in PARTS}; K=me.skin; sc,sa=smudge(); tone=TONES[K['tone']]; old=min(K['lines'],1.4)
    S,T=texel_st('hand'); col=np.ones(S.shape+(3,))*tone[0]
    nrm=np.zeros(S.shape+(3,)); nrm[...,2]=1; rg=np.full(S.shape,0.55); ao=np.ones(S.shape)
    def region(part,sub,dorsal=0.25,finger=True):
        u0,u1,v0,v1=sub
        m=(S>=u0-0.004)&(S<=u1+0.004)&(T>=v0-0.01)&(T<=v1+0.01)
        s=np.clip((S-u0)/(u1-u0),0,1); t=np.clip((T-v0)/(v1-v0),0,1)
        P=part.fn(s,t)
        c,n2,n3=skin_tone(P,120); c=mix(c,mix(C(206,160,134),C(172,116,86),K['sun']*0.8),0.65*(1-0.5*K['sun']))
        dors=np.clip(np.sin(s*2*math.pi),0,1); palm=np.clip(-np.sin(s*2*math.pi),0,1)
        c=mix(c,C(188,120,104),palm*0.45); hh=0.00012*(n2-0.5); r=np.full(s.shape,0.55)
        fl=(smoothstep(0.55,0.8,fbm(P,75,121))*0.8+smoothstep(0.66,0.85,noise(P,330,122))*0.1)*sa
        grime=np.zeros(s.shape)
        if finger:
            for tk in (0.50,0.80):
                k=np.exp(-((t-tk)/0.045)**2); c=mix(c,C(164,90,74),k*dors*0.55)
                lines=np.exp(-((t-tk-0.012)/0.007)**2)+np.exp(-((t-tk+0.016)/0.006)**2)
                hh+=-0.0005*lines*(dors+palm*0.7); c=mix(c,C(128,78,62),lines*(dors+palm*0.6)*0.5); grime=np.maximum(grime,lines)
            c=mix(c,C(176,98,84),smoothstep(0.82,1.0,t)*0.4)
            ds=np.abs(s-dorsal)/0.14; dt=np.abs(t-0.87)/0.085; e=(ds**4+dt**4)**0.25; nm=smoothstep(1.15,0.85,e)
            nc=mix(np.ones_like(c)*C(188,126,112),C(214,180,162),smoothstep(0.90,0.945,t))
            nc=mix(nc,C(214,166,150),np.exp(-((s-dorsal-0.04)/0.03)**2)*0.6); nc=mix(nc,dye('earth')[1],K['dirt']*smoothstep(0.925,0.95,t))
            c=c*(1-nm)[...,None]+nc*nm[...,None]
            c=mix(c,C(108,70,52),np.exp(-((e-1.12)/0.12)**2)*0.6); grime=np.maximum(grime,np.exp(-((e-1.12)/0.12)**2))
            hh+=nm*0.0004; r=np.where(nm>0.5,0.3,r); fl=fl*(1-nm)
        else:
            al=t; cs=np.cos(s*2*math.pi); knk=np.exp(-((al-0.82)/0.07)**2)*dors; bumps=0.5+0.5*np.cos(cs*13.2)
            c=mix(c,C(170,96,80),knk*bumps*0.5); fan=cs/(0.62+0.38*smoothstep(0.0,0.8,al))
            ten=np.exp(-((np.abs(np.sin(fan*6.6+0.2)))/0.22)**2)*dors*smoothstep(0.05,0.35,al)*smoothstep(0.84,0.7,al)
            hh+=ten*(0.0006+0.0008*old*body.MUS); c=mix(c,C(198,148,122),ten*0.35*(1-0.5*K['sun'])); c*=(1-0.13*old*(1-ten)*dors*smoothstep(0.1,0.4,al)*smoothstep(0.84,0.7,al))[...,None]
            vn=np.exp(-((np.abs(np.sin(cs*4.1+1.0+0.7*np.sin(al*9))))/0.10)**2)*dors*smoothstep(0.1,0.3,al)*smoothstep(0.8,0.6,al)
            hh+=vn*0.0009*old*0.8; c=mix(c,C(126,102,98),vn*0.28*old)
            for a0 in (0.36,0.56,0.72):
                cre=np.exp(-((al-a0-0.06*cs)/0.01)**2)*palm; hh+=-0.0004*cre; c=mix(c,C(130,76,62),cre*0.5); grime=np.maximum(grime,cre)
        c=mix(c,sc,fl*0.55); c=mix(c,dye('earth')[1],K['dirt']*np.clip(grime*0.75+0.5*smoothstep(0.45,0.8,fbm(P,80,125)),0,1))
        dx,dy=metres_per_texel(P); n=height_normal(np.where(m,hh,0),dx,dy)
        col[m]=c[m]; nrm[m]=n[m]; rg[m]=r[m]; ao[m]=patch_field(part,part.ao,s,t,True)[m]
    region(by['palmR'],(0,0.5,0,0.62),finger=False)
    for i in range(4): region(by['f%dR'%i],(0.5+0.125*i,0.5+0.125*(i+1),0,0.62))
    region(by['thR'],(0.0,0.5,0.64,1.0))
    cv.put('hand',np.clip(col,0,1),nrm,rg,np.clip(0.8+ao*0.25,0,1))

def paint_all():
    cv=Canvas(); done=set()
    for p in PARTS:
        if p.rect in done or p.paint is None: continue
        done.add(p.rect); p.paint(cv,p)
    return finish(cv)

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
