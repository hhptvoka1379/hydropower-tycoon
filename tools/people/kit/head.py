"""Any head. Local units mm: +x their left, -y front, z up, origin at eye level.
The mesh is always laid out on the same plan (angle round the skull, height), so paint and shape keys land in the
same places on everyone; a face becomes its own by what `me.face` adds to the surface and by `warp` at the end."""
import numpy as np, math
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt
from scipy.interpolate import PchipInterpolator, CubicSpline
from lib import gauss, smoothstep
from person import me
FA=me.face; NO=FA["nose"]; EY=FA["eyes"]; MO=FA["mouth"]

import bones
from bones import skull, zwarp
def radius(th,z):
    """from the middle of the head to the skin, level, at a height of the plan"""
    return bones.level(th,zwarp(np.asarray(z,float)))

# ---- mouth curves
MX=np.array([-25,-20,-14,-7,-3,0,3,7,14,20,25.],float)
def zmouth(x):   # line between the lips; her left corner (+x) sits higher
    m=np.interp(x,[-32,-25,-18,-9,-4,0,4,9,18,25,32],[-70.7,-71.2,-71.8,-71.6,-71.8,-72.5,-71.8,-71.6,-71.7,-70.9,-70.3])
    return m+np.where(np.asarray(x)>0,MO['corners'][0],MO['corners'][1])*np.clip(np.abs(x)/25,0,1.2)**2
def hup(x): return (0.45+0.55*MO['up'])*np.interp(x,[-26,-25,-20,-14,-6,0,6,14,20,25,26],[0,0.15,2.0,4.2,6.4,5.2,6.3,4.2,2.0,0.15,0])
def hlo(x): return (0.45+0.55*MO['low'])*np.interp(x,[-26,-25,-20,-14,-7,0,7,14,20,25,26],[0,0.2,3.0,6.4,8.8,9.3,8.9,6.5,3.1,0.2,0])

# ---- eyes
EYE_C={1:np.array([30.3,-65.3,0.0]),-1:np.array([-30.1,-65.3,-0.15])}
EYE_R=12.3
AX=np.array([-13.9,-10.4,-5.7,0,5.5,10.2,13.9])
ZUP=np.array([-1.3,1.7,3.9,4.5,3.9,2.4,0.1])
ZLO=np.array([-1.3,-3.0,-4.2,-4.6,-4.0,-2.5,0.1])
def lid_z(side,dxo,upper):
    base=ZUP if upper else ZLO
    v=CubicSpline(AX,base,bc_type='natural')(np.clip(dxo,-13.9,13.9))
    if upper and side==1: v=v-0.15*np.clip(1-(dxo/13.9)**2,0,1)
    flat=np.interp(np.clip(dxo,-13.9,13.9),[-13.9,13.9],[-1.3,0.1])
    v=flat+(v-flat)*(EY['open'][0 if side==1 else 1] if upper else EY['under'])
    return v-EY['droop']*np.clip((np.clip(dxo,-13.9,13.9)+4)/17.9,0,1)**2

def _smax(a,b,k=1.4): m=np.maximum(a,b); return m+k*np.log(np.exp((a-m)/k)+np.exp((b-m)/k))-k*math.log(2)*np.exp(-np.abs(a-b)/k)
mesh=False      # while the mesh is laid out the nostrils stay shallow: their depth is in the relief and the paint
def nose_height(x,z):
    """how far the nose stands off the face: bridge, ball of the tip, two wings, the strip between the nostrils, the nostrils"""
    nw=NO['wide']; cx=NO['crook']*np.interp(z,[-52,-39,-24,-12,2,16],[0,-0.35,0.3,0.8,0.2,0]); x=(x-cx)
    b=np.interp(z,[-41,-36,-30,-22,-14,-6,1,8,15],[13.5,15.8,15.2,12.8,10.0,7.4,5.0,2.4,0])*NO['out']/0.83+NO['hump']*gauss((z+14)/8.5)
    w=np.interp(z,[-45,-34,-22,-10,2,12],[9.0,8.8,8.4,7.6,7.8,9.0])*(0.35+0.65*nw)
    h=b*np.exp(-np.abs(x/w)**2.1)*smoothstep(-49,-38,z)
    tip=(17.6*NO['out']/0.83+NO['tip'])*np.exp(-np.abs(np.hypot(x/(8.9*nw),(z+39.2)/np.where(z>-39.2,10.5,8.0)))**2.3); h=_smax(h,tip,1.8)
    col=np.interp(z,[-55,-53,-50,-46,-42,-36,-30],[0,0.8,5.2,10.5,13.0,8.0,0])*NO['out']/0.83*np.exp(-np.abs(x/3.6)**2.4); h=_smax(h,col,1.2)
    for s in (1,-1):
        wing=9.4*np.exp(-np.abs(np.hypot((x-s*10.6*nw)/(6.6*nw),(z+44.6-0.10*(np.abs(x)-11))/np.where(z>-44.6,8.4,5.2)))**2.3); h=_smax(h,wing,2.2)
    for s in (1,-1):
        u=(x-s*6.6*nw)*s; v=z+47.7; a=0.45; h=h-(1.6 if mesh else 4.6)*np.exp(-np.abs(np.hypot((u*math.cos(a)+v*math.sin(a))/(3.2*nw),(-u*math.sin(a)+v*math.cos(a))/1.9))**2.4)
        h=h-0.55*np.exp(-((x-s*17.6*nw)/2.4)**2-((z+44)/6.5)**2)                                                 # the crease round the wing
    return h
def base_dy(x,z):
    """everything that is not skull, along +y (back); negative = forward"""
    x=np.asarray(x,float); z=np.asarray(z,float); ax=np.abs(x); d=np.zeros_like(x)
    for s in (1,-1):
        d-=1.6*np.exp(-(((x-s*33)/17)**2+((z+12)/6.5)**2))          # the pad of the lower lid
    for s in (1,-1):      # round the eyes; the sockets themselves are in the skull
        c=EYE_C[s][0]; dx=(x-c)*s
        d-=EY['hood']*np.exp(-((dx-4)/12)**2-((z-9.5)/4.0)**2)          # skin that hangs over the lid
        d-=EY['bags']*np.exp(-((dx-1)/11)**2-((z+12)/3.4)**2)
        d+=0.6*EY['bags']*np.exp(-((dx-1)/12)**2-((z+17.5)/2.6)**2)
    bz=16.5+4.5*np.sin(np.clip((ax-6)/46,0,1)*math.pi)+np.where(x>0,0.3+FA['brow_up'][0],FA['brow_up'][1])
    d-=(0.4+0.3*FA['brow'])*gauss((z-bz)/7.0)*smoothstep(3,16,ax)*(1-smoothstep(42,60,ax))
    d-=nose_height(x,z)
    band=smoothstep(-68.5,-64,z)*(1-smoothstep(-57,-53,z)); d+=band*(0.9*gauss(x/2.9)-0.6*(gauss((x-5.4)/2.4)+gauss((x+5.4)/2.4)))      # the groove over the lip
    zm=zmouth(x); hu=hup(x); hl=hlo(x); win=np.sqrt(np.clip(1-(x/26.5)**2,0,1))
    up=np.interp((z-zm)/np.maximum(hu,1.5),[0,0.10,0.35,0.7,1.0,1.4,2.0],[1.5,-0.7,-3.0,-2.6,-1.5,-0.5,0]); up=np.where(up<0,up*MO['up'],up)
    lo=np.interp((zm-z)/np.maximum(hl,1.5),[0,0.10,0.42,0.75,1.0,1.35,2.0],[1.5,-1.3,-4.4,-3.6,-0.9,0.8,0]); lo=np.where(lo<0,lo*MO['low'],lo)
    d+=np.where(z>=zm,up,lo)*win
    for s in (1,-1):
        zc=zmouth(np.array(s*25.0)); d+=1.7*np.exp(-(((x-s*26)/3.8)**2+((z-zc)/3.4)**2)); d-=0.9*np.exp(-(((x-s*31)/6.0)**2+((z-zc+2)/8)**2))      # corners tucked, a pad beside them
        d-=2.4*np.exp(-(((x-s*35)/15)**2+((z+31)/13)**2))                                                                            # apple of the cheek
        u=s*x-np.interp(np.clip(z,-80,-46),[-80,-72,-62,-52,-46],[31,31.5,27,21,18]); fw=smoothstep(-84,-70,z)*(1-smoothstep(-49,-43,z)); d+=FA['folds']*fw*(0.85*gauss((u-0.5)/2.4)-0.7*gauss((u-5.5)/4.4))
        d-=FA['jowl']*np.exp(-(((x-s*42)/9)**2+((z+90)/9)**2)); d-=FA['chin_wide']*np.exp(-(((x-s*13)/8)**2+((z+97)/9)**2))
    d-=1.6*np.exp(-(x/(15+FA['chin_wide']))**2-((z+97)/9)**2); d+=(1.0+0.3*FA['chin'])*np.exp(-(x/20)**2-((z+84.5)/4)**2)
    return d

def surf(th,z):
    """the whole face on the plan: skull and flesh, then the features"""
    th=np.asarray(th,float); z=np.asarray(z,float); P=skull(th,z); front=smoothstep(0.25,0.55,np.cos(th))
    P[...,1]+=base_dy(P[...,0],np.broadcast_to(z,P.shape[:-1]))*front; return P

def _wz(z):
    """lengths of forehead, nose and lower face"""
    a,b=FA['nose_long']*FA['long'],FA['long']
    k=[-200,-176,-125,-104,-49,-6,16,60,112,200]
    v=[0]*len(k); v[5],v[6]=-6,16
    v[4]=v[5]-43*a; v[3]=v[4]-55*b; low=v[3]+104
    v[2]=-125+low*0.8; v[1]=-176+low*0.2; v[0]=-200
    v[7]=16+44*FA['forehead']; v[8]=v[7]+52; v[9]=v[8]+88
    return PchipInterpolator(k,v)(z)
def warp(X):
    """length, width, eyes and mouth to this person's measure. Round each eye it only shifts and scales, so the
    lids still fit the ball."""
    X=np.asarray(X,float); x,y,z=X[...,0],X[...,1],X[...,2]
    front=smoothstep(10,-25,y)
    mw=(MO['wide']-1)*np.exp(-(x/36)**4-((z+68)/17)**4)*front
    W=np.stack([x*FA['wide']*(1+mw),y,_wz(z)],-1)
    W[...,2]-=NO['drop']*np.exp(-(x/11)**4-((z+37)/9)**2)*front
    for s in (1,-1):
        c=EYE_C[s]; to=np.array([c[0]*FA['wide']+s*EY['apart'],c[1],c[2]])
        w=np.exp(-(((x-c[0])/21)**4+((z-c[2])/15)**4))*(y<-20)
        W=W*(1-w)[...,None]+(to+(X-c)*EY['size'])*w[...,None]
    return W
def theta_of(x,z):
    lo,hi=-math.pi/2*0.98, math.pi/2*0.98
    for _ in range(22):
        m=0.5*(lo+hi)
        if skull(m,z)[...,0]<x: lo=m
        else: hi=m
    return 0.5*(lo+hi)
UR=80.0
def P2(x,z): return (theta_of(x,z)*UR, z)
def Sxz(x,z): return surf(theta_of(x,z),z)

def build(spacing=1.0):
    global mesh
    mesh=True; P=[]; X=[]; E=[]; tags=[]
    def add(p2,p3,tag=0):
        P.append((float(p2[0]),float(p2[1]))); X.append(np.array(p3,float)); tags.append(tag); return len(P)-1
    def chain(ids,closed=False):
        for a,b in zip(ids,ids[1:]): E.append((a,b))
        if closed: E.append((ids[-1],ids[0]))
    holes=[]; eyerings={}
    # ---- eyes
    for s in (1,-1):
        c=EYE_C[s]
        dx_o=[-13.9,-10.4,-5.7,0,5.5,10.2,13.9]
        loop=[(d,True) for d in dx_o]+[(d,False) for d in dx_o[-2:0:-1]]
        rings=[]
        for k in range(5):
            ids=[]
            for d,up in loop:
                z0=float(lid_z(s,d,up)); sg=1 if up else -1
                corner=abs(d)>13.8
                xs=[1.0,1.0,1.04,1.13,1.32][k]
                if up: dz=[0,0.5,3.0,5.4,10.0][k]
                else: dz=[0,-0.5,-3.0,-5.6,-10.5][k]
                if corner: dz=0
                dd=d*xs
                if corner: dd=d*([1.0,1.05,1.14,1.22,1.36][k] if d<0 else [1.0,1.06,1.2,1.34,1.6][k])
                zz=z0+dz+c[2]; xx=c[0]+s*dd
                sp=Sxz(xx,zz)
                rr=[12.45,14.0,14.5,13.6,0][k] if up else [12.45,13.8,14.1,13.6,0][k]
                lx=xx-c[0]; lz=zz-c[2]
                ys=c[1]-math.sqrt(max(rr*rr-lx*lx-lz*lz,4.0)) if k<4 else sp[1]
                yc=sp[1]
                if k<4:
                    w=smoothstep(8.0,13.8,abs(d))
                    y=ys*(1-w)+(yc-[0.3,1.3,1.0,0.3][k])*w
                    if k>=2:      # the lid runs out into the face: whichever stands further forward, rounded over
                        b=ys if rr*rr-lx*lx-lz*lz>12 else yc+3.0; m_=min(b,yc); y=m_-1.0*math.exp(-abs(b-yc)/1.6)*(k==2); y=y*[0,0,0.70,0.18][k]+(yc-0.25)*[0,0,0.30,0.82][k]
                    # never sink into the eyeball
                    r2=12.45**2-lx*lx-lz*lz
                    if r2>0: y=min(y,c[1]-math.sqrt(r2))
                else: y=yc
                p3=surf(theta_of(xx,zz),zz)
                if corner and 0<k<4:
                    x4=c[0]+s*d*([1.36,1.6][d>0]); p4=Sxz(x4,c[2]+z0)
                    y0=X[rings[0][len(ids)]][1]
                    y=y0+(p4[1]-y0)*[0,0.12,0.42,0.72][k]
                ids.append(add(P2(xx,zz),(xx,y,float(zwarp(zz))),10+k))
            chain(ids,True); rings.append(ids)
        holes.append([P[i] for i in rings[0]]); eyerings[s]=rings
    # ---- mouth
    xs=list(MX)
    def mpt(x,z,tag,p2z=None):
        p=Sxz(x,z); return add(P2(x,z if p2z is None else p2z),p,tag)
    upper=[mpt(x,zmouth(x)+0.05,20,zmouth(x)+0.55) for x in xs[1:-1]]
    lower=[mpt(x,zmouth(x)-0.05,21,zmouth(x)-0.55) for x in xs[1:-1]]
    cl=mpt(-25,zmouth(-25),22); cr=mpt(25,zmouth(25),22)
    chain([cl]+upper+[cr]); chain([cl]+lower+[cr])
    holes.append([P[i] for i in [cl]+upper+[cr]+lower[::-1]])
    cu=[mpt(x,zmouth(x)+0.45*hup(x),23) for x in xs[1:-1]]
    cd=[mpt(x,zmouth(x)-0.48*hlo(x),24) for x in xs[1:-1]]
    bu=[mpt(x,zmouth(x)+hup(x),25) for x in xs[1:-1]]
    bd=[mpt(x,zmouth(x)-hlo(x),26) for x in xs[1:-1]]
    chain([cl]+cu+[cr]); chain([cl]+cd+[cr]); chain([cl]+bu+[cr]); chain([cl]+bd+[cr])
    ox=[-30,-23,-15.5,-8.5,-4,0,4,8.5,15.5,23,30]
    ou=[mpt(x,zmouth(x)+hup(x)+4.8-(abs(x)>26)*2,27) for x in ox]
    od=[mpt(x,zmouth(x)-hlo(x)-5.5+(abs(x)>26)*2,27) for x in ox]
    chain(ou); chain(od); E.append((ou[0],od[0])); E.append((ou[-1],od[-1]))
    # ---- nose flow lines
    nzs=[9,0,-9,-18,-27,-34,-39.5,-44,-47.5,-51,-55]
    cols={}
    for cx in (-18,-13.5,-10,-6.5,-3,0,3,6.5,10,13.5,18):
        zz=nzs if cx==0 else [z for z in nzs if (abs(cx)==6.5 and z<9) or z<=(-34 if abs(cx)>3 else -39)]
        ids=[]
        for z in zz:
            x=cx*np.interp(z,[-55,-45,-34,-12,9],[1,1,0.95,1.0,1.1]) if cx else 0.0
            ids.append(add(P2(x,z),Sxz(x,z),30))
        chain(ids)
    # ---- brow and jaw guides
    for s in (1,-1):
        ids=[]
        for x,z in ((7,16),(17,21.5),(30,23.5),(42,22),(52,15)):
            z2=z+(0.9 if s>0 else 0); ids.append(add(P2(s*x,z2),Sxz(s*x,z2),31))
        chain(ids)
        ids=[]
        for th,z in ((88,-52),(80,-70),(66,-83),(50,-95),(33,-103),(16,-107),(0,-108)):
            t=math.radians(th)*s
            if th==0 and s<0: continue
            ids.append(add((t*UR,z),surf(t,z),32))
        chain(ids)
    for s in (1,-1):   # second line under the jaw so the underside strips cleanly
        ids=[]
        for th,z in ((88,-70),(76,-86),(64,-99),(50,-109),(33,-115),(16,-119),(0,-120)):
            t=math.radians(th)*s
            if th==0 and s<0: continue
            ids.append(add((t*UR,z),surf(t,z),32))
        chain(ids)
    # ---- fill
    fixed=np.array(P)
    from scipy.spatial import cKDTree
    def sp_at(u,v):
        th=abs(u/UR)
        if th>math.radians(105): s=19.0
        elif th>math.radians(62): s=18.0
        else: s=11.0
        if v>45: s=max(s,19)
        if v<-112: s=13.0
        if -112<=v<=-95 and th<1.2: s=8.5
        if th<0.62 and -92<v<22: s=9.0
        return s*spacing
    acc=list(P); U=math.pi*UR
    def near(q,d):
        a=np.array(acc); return np.min(np.hypot(a[:,0]-q[0],a[:,1]-q[1]))<d
    def inpoly(q,poly):
        x,y=q; c=False; n=len(poly)
        for i in range(n):
            x1,y1=poly[i]; x2,y2=poly[(i+1)%n]
            if (y1>y)!=(y2>y) and x<(x2-x1)*(y-y1)/(y2-y1)+x1: c=not c
        return c
    # eye and mouth zones are owned by their loops
    zones=[[P[i] for i in range(len(P)) if tags[i]==14 and (P[i][0]>0)==(s>0)] for s in (1,-1)]
    zones.append([P[i] for i in ou+od[::-1]])
    seamz=[-176,-160,-142,-126,-112,-96,-78,-58,-40,-20,0,20,42,64,82,95,103,108]
    for sgn in (1,-1):
        ids=[add((sgn*U,z),surf(sgn*math.pi,z),40) for z in seamz]; chain(ids); acc+= [P[i] for i in ids]
    for z in (-176,108):
        ids=[add((t*UR,z),surf(t,z),41) for t in np.linspace(-math.pi,math.pi,15)[1:-1]]; acc+=[P[i] for i in ids]
        chain([ i for i in range(len(P)) if abs(P[i][1]-z)<1e-6 and tags[i]==40 and P[i][0]<0]+ids+[i for i in range(len(P)) if abs(P[i][1]-z)<1e-6 and tags[i]==40 and P[i][0]>0])
    v=-168.0; row=0
    while v<106:
        s0=sp_at(0,v)
        u=0.0; us=[]
        while u<U-4:
            us.append(u); u+=sp_at(u,v)
        us=sorted(set([-q for q in us]+us)) if row%2==0 else sorted(set([-q-sp_at(q,v)/2 for q in us]+[q+sp_at(q,v)/2 for q in us]))
        for u in us:
            if abs(u)>U-5: continue
            q=(u,v); s=sp_at(u,v)
            if any(inpoly(q,zn) for zn in zones): continue
            if near(q,s*0.68): continue
            add(q,surf(u/UR,v),0); acc.append(q)
        v+=7.8*spacing if (-92<v<22) else 11*spacing
        row+=1
    res=delaunay_2d_cdt([Vector(p) for p in P],E,[],0,1e-5)
    verts2,_,faces,orig,_,_=res
    remap=[o[0] if o else -1 for o in orig]
    F=[]
    for f in faces:
        ids=[remap[i] for i in f]
        if -1 in ids: continue
        c=np.mean([P[i] for i in ids],0)
        if any(inpoly(c,h) for h in holes): continue
        a,b,cc=[np.array(P[i]) for i in ids]
        ar=(b-a)[0]*(cc-a)[1]-(b-a)[1]*(cc-a)[0]
        if abs(ar)<1e-4: continue
        if ar<0: ids=ids[::-1]
        F.append(ids)
    mesh=False; X=np.array(X); P=np.array(P)      # still on the plan: the caller warps
    mouth=dict(upper=[cl]+upper+[cr], lower=[cl]+lower+[cr], eyes=eyerings, cu=cu, cd=cd, bu=bu, bd=bd)
    return X,P,F,tags,mouth

def cavity(X,mouth):
    """dark pocket behind the lips; returns extra verts and faces indexing after X"""
    up=mouth['upper']; lo=mouth['lower']; V=[]; F=[]; n=len(X)
    def add(p): V.append(p); return n+len(V)-1
    bu=[add(X[i]+np.array([0,7.0,2.5])) if 0<k<len(up)-1 else i for k,i in enumerate(up)]
    bl=[add(X[i]+np.array([0,7.0,-4.0])) if 0<k<len(lo)-1 else i for k,i in enumerate(lo)]
    for k in range(len(up)-1):
        for f in ([up[k],bu[k],bu[k+1],up[k+1]],[lo[k],lo[k+1],bl[k+1],bl[k]],[bu[k],bl[k],bl[k+1],bu[k+1]]):
            g=list(dict.fromkeys(f))
            if len(g)>2: F.append(g)
    return np.array(V),F

def warp_eye(s,V):
    c=EYE_C[s]; return np.array([c[0]*FA['wide']+s*EY['apart'],c[1],c[2]])+(V-c)*EY['size']
def eyeball(s,target_local,nseg=16):
    """front cap of an eyeball, turned so the iris looks at target (head-local mm).
    UV is planar in eye space: iris centred at (0.5,0.5), uv span = 24mm"""
    c=EYE_C[s]; f=target_local-c; f=f/np.linalg.norm(f)
    r=np.cross(f,[0,0,1.0]); r/=np.linalg.norm(r); u=np.cross(r,f)
    angs=[0,14,29.5,62]
    V=[c+f*(EYE_R+0.7)]; UV=[(0.5,0.5)]; F=[]
    for k,a in enumerate(angs[1:]):
        a=math.radians(a)
        bulge=[0.55,0.0,0,0,0][k]
        for j in range(nseg):
            b=2*math.pi*j/nseg
            d=f*math.cos(a)+(r*math.cos(b)+u*math.sin(b))*math.sin(a)
            V.append(c+d*(EYE_R+bulge))
            rho=(EYE_R*math.sin(a))/24.0
            UV.append((0.5+rho*math.cos(b),0.5+rho*math.sin(b)))
    for j in range(nseg):
        F.append([0,1+j,1+(j+1)%nseg])
    for k in range(len(angs)-2):
        a0=1+k*nseg; a1=a0+nseg
        for j in range(nseg):
            F.append([a0+j,a1+j,a1+(j+1)%nseg,a0+(j+1)%nseg])
    V=np.array(V); V[:,1]+=4.0*np.maximum(np.abs(V[:,2]-c[2])-5.0,0)      # behind the lids it falls away, or it comes through them
    return warp_eye(s,V),F,UV

def ear_fn(s):
    """T: 0 hollow of the ear, over the inner ridge and the rolled rim, 1 behind it on the skull. S goes round from the back."""
    size,out_=FA['ears']['size'],FA['ears']['out']
    cen=np.array([0,14.0,-17.0]); lean=math.radians(12)
    up=np.array([0,math.sin(lean),math.cos(lean)]); back=np.array([0,math.cos(lean),-math.sin(lean)]); out=np.array([s*1.0,0,0])
    def f(S,T):
        t=S*2*math.pi; c,sn=np.cos(t),np.sin(t)
        a=np.where(c>0,15.5+3.0*np.maximum(sn,0),10.0)*np.sign(c)*np.abs(c)**0.92; h=np.where(sn>0,29.0,30.0)*sn
        a=np.where(sn<-0.5,np.sign(a)*np.maximum(np.abs(a),7.5*np.sqrt(np.clip(1-sn**2,0,1))*1.25),a)*(1-0.22*smoothstep(-0.35,-0.95,sn))+3.0*np.maximum(sn,0)+1.0*smoothstep(-0.3,-1.0,sn)
        rear=smoothstep(-0.55,0.35,c+0.35*np.maximum(sn,0)); lobe=smoothstep(-0.55,-0.9,sn)
        sc=np.interp(T,[0,0.16,0.32,0.48,0.62,0.76,0.88,1],[0.05,0.30,0.48,0.64,0.88,1.0,0.95,0.60])
        o_b=np.interp(T,[0,0.16,0.32,0.48,0.62,0.76,0.88,1],[0.5,1.0,7.5,6.0,9.5,10.5,5.0,-7.0])
        o_f=np.interp(T,[0,0.16,0.32,0.48,0.62,0.76,0.88,1],[0.5,1.0,3.0,5.0,4.0,1.0,-3.0,-9.0])
        o_l=np.interp(T,[0,0.16,0.32,0.48,0.62,0.76,0.88,1],[0.5,1.0,3.0,4.0,4.6,3.4,0.5,-6.0])
        o=(o_b*rear+o_f*(1-rear))*(1-lobe)+o_l*lobe
        flare=np.clip((a*sc+12)/29,0,1.2)*8.0*out_*smoothstep(1.0,0.8,T)
        r=radius(np.full(np.shape(T),math.radians(100.0)),np.full(np.shape(T),-15.0))
        P=cen+back*(a*sc*size)[...,None]+up*(h*sc*size)[...,None]+out*(r-1.0+(o-1.0)*size+flare)[...,None]
        return warp(P)
    return f

def normal(th,z,e=1.6):
    r=radius(th,z); dth=e/np.maximum(r,8)
    a=warp(surf(th+dth,z))-warp(surf(th-dth,z)); b=warp(surf(th,z+e))-warp(surf(th,z-e))
    n=np.cross(a,b); return n/np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-9)

def custom_normals(X,P,F,tags):
    """blend mesh normals with analytic surface normals (hides triangulation)"""
    n=len(X); N=np.zeros((n,3))
    for f in F:
        for i in range(len(f)):
            a,b,c=X[f[i]],X[f[(i+1)%len(f)]],X[f[i-1]]
            fn=np.cross(b-a,c-a); l=np.linalg.norm(fn)
            if l<1e-9: continue
            ang=math.acos(max(-1,min(1,np.dot(b-a,c-a)/(np.linalg.norm(b-a)*np.linalg.norm(c-a)+1e-12))))
            N[f[i]]+=fn/l*ang
    # weld seam / pole duplicates
    from scipy.spatial import cKDTree
    t=cKDTree(X)
    for i,j in t.query_pairs(0.3):
        if tags[i]>=40 and tags[j]>=40:
            s=N[i]+N[j]; N[i]=s; N[j]=s
    N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
    w={0:0.9,30:0.85,31:0.9,32:0.9,40:0.9,41:0.5,14:0.85,13:0.35,12:0.0,27:0.8,23:0.55,24:0.55,25:0.6,26:0.65}
    for i in range(n):
        k=w.get(tags[i],0)
        if k:
            th=P[i,0]/UR; z=P[i,1]
            if z>104: continue
            a=normal(th,z,2.0)
            N[i]=(1-k)*N[i]+k*a
    N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
    return N

def mouth_open_delta(X,lower=()):
    """how far each point drops when the jaw does: everything below the line of the lips, near the front"""
    xx,yy,zz=X[:,0],X[:,1],X[:,2]; lipz=zwarp(zmouth(np.clip(xx,-26,26)))
    a=7.5*smoothstep(-116,-96,zz)*smoothstep(48,20,np.abs(xx))*smoothstep(10,-45,yy)
    low=(zz<lipz-0.02); low[list(lower)]=True
    a=np.where(low&(zz>-118),a,0); return np.stack([0*a,a*0.25,-a],1)
