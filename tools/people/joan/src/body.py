"""Joan's body and clothes. World metres: +x her left, -y front, z up.  Every surface is a
parametric patch fn(s,t) so the texture can be painted straight in (s,t)."""
import numpy as np, math
from scipy.interpolate import PchipInterpolator, CubicSpline
import head
from lib import smoothstep, gauss

def v3(*a): return np.array(a,float)
def norm(a): return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-12)
def pc(xs,ys): 
    f=PchipInterpolator(xs,ys,extrapolate=False)
    return lambda x: f(np.clip(x,xs[0],xs[-1]))

# ------------------------------------------------------------------ skeleton (stance = bind pose)
HEAD_C=v3(0.004,-0.004,1.493)          # eye level, on the skull axis
NECK_PIV=v3(0.002,0.022,1.375)
HEAD_YAW=math.radians(-9); HEAD_ROLL=math.radians(5.0); HEAD_PITCH=math.radians(2)
def Rz(a): c,s=math.cos(a),math.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1.]])
def Ry(a): c,s=math.cos(a),math.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def Rx(a): c,s=math.cos(a),math.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
HEAD_R=Rz(HEAD_YAW)@Ry(HEAD_ROLL)@Rx(HEAD_PITCH)
def head_world(Xmm, weight=None):
    """head-local mm -> world, with the head's turn. weight: 0..1 how much of the turn (neck)"""
    X=np.asarray(Xmm,float)*np.array([0.00105,0.001,0.001])+HEAD_C
    if weight is None: weight=smoothstep(1.335,1.415,X[...,2])
    R=(X-NECK_PIV)@HEAD_R.T+NECK_PIV
    w=np.asarray(weight)[...,None]
    return X*(1-w)+R*w

J=dict(
 root=v3(0,0,0), hips=v3(0.020,0.012,0.875), spine=v3(0.012,0.018,1.02), chest=v3(0.002,0.022,1.14),
 neck=v3(0.002,0.022,1.335), head=v3(0.003,0.015,1.425),
 clav_L=v3(0.03,0.015,1.305), clav_R=v3(-0.03,0.015,1.315),
 upperarm_L=v3(0.158,0.018,1.268), forearm_L=v3(0.310,0.055,1.065), hand_L=v3(0.228,0.012,0.945),
 upperarm_R=v3(-0.158,0.018,1.292), forearm_R=v3(-0.262,0.012,1.050), hand_R=v3(-0.128,-0.164,0.955),
 thigh_L=v3(0.095,0.015,0.855), shin_L=v3(0.072,0.000,0.465), foot_L=v3(0.062,0.025,0.090),
 thigh_R=v3(-0.075,0.005,0.825), shin_R=v3(-0.112,-0.075,0.450), foot_R=v3(-0.130,-0.070,0.088))
FOOT_DIR={'L':norm(v3(0.14,-1,0)),'R':norm(v3(-0.45,-1,0))}
HAND_AXIS={}  # filled below: (along fingers, back of hand, thumb side)
def hframe(a,b):
    a=norm(a); b=norm(b-a*np.dot(a,b)); return a,b,np.cross(a,b)
HAND_AXIS['R']=hframe(v3(0.55,-0.10,-0.83), v3(-0.15,-1,0.03))
HAND_AXIS['L']=hframe(v3(-0.22,-0.80,-0.56), v3(1.0,-0.10,0.12))

class Part:
    def __init__(s,name,kind,V,F,UV,rect,weights,st=None,fn=None,N=None,lod=1):
        s.name,s.kind,s.V,s.F,s.UV,s.rect,s.weights,s.st,s.fn,s.N=name,kind,V,F,UV,rect,weights,st,fn,N
PARTS=[]

# samples (around, along) for the two far levels; anything not listed is left out
LOD=0
LODSPEC={1:dict(chest=(7,2),bodice=(11,4),skirt=(19,6),petti=(6,3),apron=(6,6),cuff=(7,3),band=(9,2),kback=(6,3),flapL=(2,5),flapR=(2,5),
   sleeve=(6,4),farm=(5,4),palm=(6,4),f=(4,3),th=(4,3),shoe=(6,5),stock=(5,2),coif=(13,6),hairline=(7,2)),
 2:dict(bodice=(8,3),skirt=(10,4),apron=(4,4),petti=(5,2),cuff=(5,2),stock=(4,2),kback=(4,2),flapL=(2,3),flapR=(2,3),
   sleeve=(4,3),farm=(4,3),palm=(4,3),shoe=(4,3),coif=(8,4),chest=(6,2))}
def _lodkey(name):
    for k in ('sleeve','cuff','farm','palm','shoe','stock','latch','lace','lock','sweep','string','tongue','sbow','tail','knot','kroll'):
        if name.startswith(k): return k
    if len(name)==3 and name[0]=='f' and name[1].isdigit(): return 'f'
    if name in ('thL','thR'): return 'th'
    return name
def _sub(a,n): return np.interp(np.linspace(0,len(a)-1,n),np.arange(len(a)),a)
def grid(name,kind,fn,ss,ts,rect,weights,closed=False,flip=False,wrap_uv=(0,1,0,1),capend=None):
    ss=np.asarray(ss,float); ts=np.asarray(ts,float)
    if LOD:
        spec=LODSPEC[LOD].get(_lodkey(name))
        if spec is None: return None
        ss=_sub(ss,spec[0]); ts=_sub(ts,spec[1])
        if name=='skirt': ss=lin(spec[0])
    S,T=np.meshgrid(ss,ts); V=fn(S,T)
    nt,ns=S.shape
    if closed: V=V[:,:-1]; ncol=ns-1
    else: ncol=ns
    V=V.reshape(-1,3); F=[]; UV=[]
    u0,u1,w0,w1=wrap_uv
    for j in range(nt-1):
        for i in range(ns-1):
            a=j*ncol+i; b=j*ncol+(i+1)%ncol; c=(j+1)*ncol+(i+1)%ncol; d=(j+1)*ncol+i
            f=[a,b,c,d]; uv=[(ss[i],ts[j]),(ss[i+1],ts[j]),(ss[i+1],ts[j+1]),(ss[i],ts[j+1])]
            if flip: f=f[::-1]; uv=uv[::-1]
            F.append(f); UV.append([(u0+(u1-u0)*p[0], w0+(w1-w0)*p[1]) for p in uv])
    st=np.stack([S[:,:ncol].ravel(),T[:,:ncol].ravel()],1)
    W=weights(V,st) if callable(weights) else weights
    if LOD and name=='apron':   # coarse chords cut into the apron: stand it off further
        d=V[:,:2]-np.array([0.01,0.0]); V[:,:2]+=d/np.maximum(np.linalg.norm(d,axis=1),1e-6)[:,None]*(0.012 if LOD==1 else 0.030)
    p=Part(name,kind,V,F,UV,rect,W,st=st,fn=fn); PARTS.append(p); return p

def one(bone): return lambda V,st: {bone:np.ones(len(V))}
def lin(n): return np.linspace(0,1,n)

# ------------------------------------------------------------------ torso
TZ=[0.96,1.01,1.05,1.10,1.15,1.19,1.23,1.27,1.30,1.325,1.345,1.37]
_ta =pc(TZ,[.138,.130,.128,.134,.143,.150,.153,.160,.162,.138,.096,.054])
_tbf=pc(TZ,[.110,.102,.100,.108,.120,.126,.112,.092,.076,.062,.052,.048])
_tbb=pc(TZ,[.098,.090,.090,.098,.108,.114,.115,.110,.102,.090,.074,.058])
def tcx(z): return np.interp(z,[0.9,1.02,1.15,1.30,1.38],[0.018,0.011,0.003,0.000,0.002])
def tcy(z): return np.interp(z,[0.9,1.02,1.15,1.30,1.38],[0.004,0.012,0.016,0.022,0.024])
def bust(x,z):
    cx=tcx(z)
    return 0.026*(np.exp(-(((x-cx-0.064)/0.056)**2+((z-1.178)/0.052)**2))+np.exp(-(((x-cx+0.064)/0.056)**2+((z-1.174)/0.052)**2)))
def shoulder_tilt(x,z): return -0.11*np.clip(x,-0.17,0.17)*smoothstep(1.17,1.30,z)
def torso(z,phi,off=0.0):
    z=np.asarray(z,float); phi=np.asarray(phi,float)
    n=2.5; s=np.sin(phi); c=np.cos(phi)
    x=tcx(z)+(_ta(z)+off)*np.sign(s)*np.abs(s)**(2/n)
    b=np.where(c>=0,_tbf(z),_tbb(z))+off
    y=tcy(z)-b*np.sign(c)*np.abs(c)**(2/n)
    y=y-bust(x,z)*smoothstep(0,0.6,c)
    return np.stack([x,y,z+shoulder_tilt(x-tcx(z),z)],-1)
def torso_front(x,z,off=0.0):
    a=_ta(z)+off; u=np.clip((x-tcx(z))/a,-0.995,0.995)
    y=tcy(z)-(_tbf(z)+off)*(1-np.abs(u)**2.5)**(1/2.5)
    return y-bust(x,z)*np.sqrt(np.clip(1-u*u*u*u,0,1))
def torso_weights(V,st):
    z=V[:,2]
    h=1-smoothstep(0.93,1.04,z); c=smoothstep(1.08,1.18,z)
    sp=np.clip(1-h-c,0,1)
    n=smoothstep(1.33,1.37,z); c=c*(1-n)
    arm={}
    x=V[:,0]
    wl=smoothstep(0.09,0.19,x)*smoothstep(1.19,1.29,z)*0.6; wr=smoothstep(0.09,0.19,-x)*smoothstep(1.19,1.29,z)*0.6
    return dict(hips=h,spine=sp,chest=c*(1-wl-wr),neck=n,clav_L=c*wl,clav_R=c*wr)

# bodice -------------------------------------------------------------
def neckline(phi):
    a=np.abs(np.degrees(phi))
    return np.interp(a,[0,20,45,70,90,110,135,180],[1.190,1.205,1.250,1.285,1.265,1.270,1.270,1.270])
LACE_W=0.020   # half width of the laced opening
def lace_half(z): return np.interp(z,[0.99,1.06,1.20],[0.006,0.012,0.024])
def bodice_fn(S,T):
    phi=-math.pi+S*2*math.pi
    top=neckline(phi); bot=0.985
    tt=np.clip(T/0.93,0,1)
    z=bot+(top-bot)*tt
    off=0.006+0.002*gauss((z-1.03)/0.02)
    off=np.where(T>0.93,0.006-(T-0.93)/0.07*0.009,off)   # turned-in edge
    z=np.where(T>0.93,top-(T-0.93)/0.07*0.004,z)
    P=torso(z,phi,off)
    # seam creases pulled by the lacing
    u=P[...,0]-tcx(z)
    crease=0.0022*np.sin((z-1.0)*150+np.abs(u)*60)*np.exp(-((np.abs(u)-0.06)/0.035)**2)*smoothstep(-0.2,0.6,np.cos(phi))
    P[...,1]-=crease
    return P
def bodice_s():
    deg=[-180,-145,-112,-90,-65,-42,-24,-8,0,8,24,42,65,90,112,145,180]
    return (np.array(deg)+180)/360

# skirt ---------------------------------------------------------------
SZ=[0.085,0.30,0.55,0.75,0.86,0.93,0.98,1.015]
_sa =pc(SZ,[.285,.262,.232,.212,.192,.170,.146,.134])
_sbf=pc(SZ,[.250,.212,.176,.160,.148,.132,.113,.106])
_sbb=pc(SZ,[.268,.240,.215,.190,.168,.140,.108,.097])
def scx(z): return np.interp(z,[0.08,0.45,0.86,1.01],[-0.028,-0.012,0.020,0.011])
def scy(z): return np.interp(z,[0.08,0.45,0.86,1.01],[-0.010,-0.006,0.010,0.012])
def pdiff(a,b): return np.angle(np.exp(1j*(a-b)))
TUCK_PHI=math.radians(-78)
def skirt_hem(phi):
    d=pdiff(phi,math.radians(-60))
    lift=0.36*np.exp(-(np.abs(d)/math.radians(52))**2.2)
    base=0.105+0.012*np.sin(phi*3+1.0)+0.007*np.sin(phi*7+2)
    base+=0.015*gauss(pdiff(phi,math.pi)/1.2)*-1
    return base+lift
def fold_warp(z,q):
    """the folds wander a little: fold coordinate q -> angle round the body"""
    return q - 0.09*np.sin(q*2+1.3) - 0.05*np.sin(q*5+0.4) - 0.22*np.clip(1.0-z,0,1)*np.sin(q*3)
def fold_q(z,phi):
    q=np.asarray(phi,float)+0*z
    for _ in range(12): q=q+0.7*(phi-fold_warp(z,q))
    return q
def folds(z,phi,phase=0.0):
    """radial fold displacement: gathered at the waist, broad and deep toward the hem"""
    q=fold_q(z,phi)
    deep=smoothstep(1.0,0.35,z)
    if LOD==2: return 0*(q+z)
    main=np.sin(q*8+0.6+phase)
    main=np.where(main>0,np.abs(main)**0.8,-np.abs(main))
    main=main*(0.65+0.35*np.sin(q*3+2.0+phase))
    gat=np.sin(q*24+phase)*np.exp(-((z-0.975)/0.055)**2)
    return 0.040*deep*main+0.0050*gat
def skirt_cols():
    """grid columns that sit on every crest, flank and trough"""
    k=np.arange(-40,41)
    q=(k*math.pi/2-0.6)/8
    q=q[(q>-math.pi+0.06)&(q<math.pi-0.06)]
    return (np.r_[-math.pi,q,math.pi]+math.pi)/(2*math.pi)
def skirt_r(z,phi,fold=1.0,off=0.0,phase=0.0):
    z=np.asarray(z,float); phi=np.asarray(phi,float)
    n=2.2; s=np.sin(phi); c=np.cos(phi)
    a=_sa(z)+off; b=np.where(c>=0,_sbf(z),_sbb(z))+off
    x=scx(z)+a*np.sign(s)*np.abs(s)**(2/n); y=scy(z)-b*np.sign(c)*np.abs(c)**(2/n)
    f=folds(z,phi,phase)*fold
    # apron area stays smoother
    f=f*(1-0.62*np.exp(-(pdiff(phi,0.05)/0.75)**4))
    # the free (right) knee pushes the cloth
    knee=0.035*np.exp(-((z-0.46)/0.20)**2)*np.exp(-(pdiff(phi,math.radians(-28))/0.5)**2)
    # swag: cloth hauled up at the right side bunches and hangs out
    hz=skirt_hem(phi)-0.105
    d=pdiff(phi,math.radians(-64))
    swag=0.052*np.exp(-(d/0.75)**2)*np.exp(-((z-0.55-0.12*d)/0.085)**2)
    # diagonal drag folds running down from the tuck point
    tz=0.97
    q=(pdiff(phi,TUCK_PHI))*1.0; dz=np.clip(tz-z,0,None)
    ang=np.arctan2(q*0.19, dz+0.02)
    drag=0.012*np.sin(ang*13+0.7)*np.exp(-(q/1.05)**4)*smoothstep(0.02,0.20,dz)*smoothstep(0.75,0.45,dz)
    tuckb=0.028*np.exp(-(q/0.22)**2-((z-0.945)/0.040)**2)
    tot=f+knee+swag+drag*(off==off)+tuckb
    ux=x-scx(z); uy=y-scy(z); l=np.maximum(np.hypot(ux,uy),1e-6)
    x=x+ux/l*tot; y=y+uy/l*tot
    return np.stack([x,y,z],-1)
def skirt_fn(S,T):
    q=-math.pi+S*2*math.pi
    hem=skirt_hem(q); top=1.012
    body=np.clip((T-0.07)/0.93,0,1)
    z=hem+(top-hem)*body
    phi=fold_warp(z,q)
    P=skirt_r(z,phi,fold=1.3)
    inner=np.clip((0.07-T)/0.07,0,1)   # the hem turns under
    if np.any(inner>0):
        c=np.stack([scx(z),scy(z),z],-1)
        d=norm(P-c)
        P=P-d*(0.012*inner)[...,None]; P[...,2]+=0.016*inner
    return P
def cloth_weights(V,st):
    """skirt-like cloth: hips at the top, following the nearer leg lower down"""
    x=V[:,0]; z=V[:,2]
    h=np.ones(len(V))
    low=smoothstep(0.86,0.50,z)*0.80
    side=smoothstep(-0.09,0.09,x-scx(z))
    knee=smoothstep(0.52,0.36,z)
    tl=low*side*(1-knee*0.7); sl=low*side*knee*0.7
    tr=low*(1-side)*(1-knee*0.7); sr=low*(1-side)*knee*0.7
    sp=smoothstep(0.97,1.03,z)*0.5
    return dict(hips=(1-low)*(1-sp),spine=(1-low)*sp,thigh_L=tl,shin_L=sl,thigh_R=tr,shin_R=sr)
def skirt_s(n=44):
    u=lin(n+1)
    return u+0.0

def petti_fn(S,T):
    phi=-math.pi+S*2*math.pi
    hem=0.108+0.008*np.sin(phi*4+0.5)
    hem=hem+0.015*smoothstep(0.5,1.0,np.sin(-phi))
    top=0.80
    body=np.clip((T-0.08)/0.92,0,1)
    z=hem+(top-hem)*body
    n=2.2; s=np.sin(phi); c=np.cos(phi)
    k=np.interp(z,[0.1,0.45,0.8],[0.86,0.83,0.80])
    a=_sa(z)*k; b=np.where(c>=0,_sbf(z),_sbb(z))*k
    x=scx(z)+a*np.sign(s)*np.abs(s)**(2/n); y=scy(z)-b*np.sign(c)*np.abs(c)**(2/n)
    f=0.012*np.sin(phi*11+1+0.5*np.sin(phi*3))*smoothstep(0.75,0.2,z)
    f+=0.028*np.exp(-((z-0.46)/0.2)**2)*np.exp(-(pdiff(phi,math.radians(-28))/0.5)**2)
    ux=x-scx(z); uy=y-scy(z); l=np.hypot(ux,uy)
    x=x+ux/l*f; y=y+uy/l*f
    inner=np.clip((0.08-T)/0.08,0,1)
    x-=ux/l*0.01*inner; y-=uy/l*0.01*inner
    return np.stack([x,y,z+0.014*inner],-1)

# apron ----------------------------------------------------------------
AP_L,AP_R=math.radians(50),math.radians(-42)
def apron_fn(S,T):
    top=1.005
    body=np.clip((T-0.05)/0.95,0,1)
    u=np.clip((S-0.035)/0.93,0,1)
    widen=np.interp(body,[0,0.55,1],[0.92,0.96,0.80])
    mid=(AP_L+AP_R)/2; half=(AP_L-AP_R)/2*widen
    phi=mid+(u*2-1)*half
    hem=0.36+0.030*(u-0.5)+0.010*np.sin(u*9)+0.10*np.exp(-((u-0.0)/0.28)**2)
    z=hem+(top-hem)*body
    off=0.013+0.006*smoothstep(0.9,0.4,z)
    P=skirt_r(z,phi,fold=0.45,off=off)
    c=np.stack([scx(z),scy(z),z],-1); d=norm(P-c)
    wr=0.0045*np.sin(u*26+2*np.sin(body*3))*smoothstep(0.5,1.0,body)+0.011*np.sin(u*13+1+1.5*body)*smoothstep(0.95,0.2,body)
    edge=np.clip((0.035-S)/0.035,0,1)+np.clip((S-0.965)/0.035,0,1)+np.clip((0.05-T)/0.05,0,1)
    P=P+d*((wr-0.009*np.clip(edge,0,1)))[...,None]
    return P
def apron_s():
    return np.array([0,0.035,0.14,0.25,0.36,0.47,0.55,0.66,0.77,0.88,0.965,1.0])
def band_fn(S,T):   # apron tie round the waist
    phi=-math.pi+S*2*math.pi
    z=0.992+0.034*T
    off=0.017*np.sin(np.pi*np.clip(T,0.08,0.92))**0.5+0.003
    P=skirt_r(np.minimum(z,1.012),phi,fold=0.3,off=off); P[...,2]=z-0.006*np.cos(phi)
    T2=torso(np.clip(z,0.985,1.05),phi,0.011)
    m=smoothstep(1.0,1.02,z)[...,None]
    return P*(1-m)+T2*m

# neck base / shoulders under the kerchief -----------------------------
def chest_fn(S,T):
    phi=-math.pi+S*2*math.pi
    bot=neckline(phi)-0.012
    z=bot+(1.362-bot)*T
    return torso(z,phi,-0.0005)

def kerchief_back_fn(S,T):
    a=math.radians(48)
    phi=a+S*(2*math.pi-2*a)          # from her left front round the back to right front
    d=np.abs(phi-math.pi)
    low=np.interp(np.degrees(d),[0,25,60,80,100,132],[1.165,1.210,1.262,1.272,1.270,1.245])
    top=1.362-0.004*np.cos(phi)
    z=low+(top-low)*np.clip((T-0.07)/0.93,0,1)
    off=0.011+0.0045*np.sin(phi*9+T*4)*(1-T)+0.005*np.sin(np.pi*T)**2
    off=np.where(T<0.07,0.013-(0.07-T)/0.07*0.009,off)
    off=off*(1-0.75*smoothstep(0.62,0.95,T))
    return torso(z,phi,off)
def flap(side,lift):
    """one front end of the kerchief, crossing the breast. side=+1 starts on her left"""
    zs=[0.0,0.25,0.5,0.75,1.0]
    cx=CubicSpline(zs,[side*0.088,side*0.060,side*0.022,-side*0.016,-side*0.046],bc_type='natural')
    cz=CubicSpline(zs,[1.330,1.275,1.222,1.170,1.120],bc_type='natural')
    w=pc(zs,[0.052,0.058,0.050,0.030,0.006])
    def f(S,T):
        t=1-T
        x0=cx(t); z0=cz(t); dx=cx(t,1); dz=cz(t,1)
        l=np.hypot(dx,dz); nx=-dz/l; nz=dx/l
        if side<0: nx,nz=-nx,-nz
        u=np.clip((S-0.07)/0.86,0,1)*2-1
        x=x0+nx*u*w(t)*side*1.0; z=z0+nz*u*w(t)*side
        z=np.minimum(z,1.352)
        fold=0.0058*np.sin(u*7.5+side+t*3)+0.004*(1-u*u)
        edge=np.clip((0.07-S)/0.07,0,1)+np.clip((S-0.93)/0.07,0,1)
        off=0.011+lift+fold*(1-np.clip(edge,0,1))-0.006*np.clip(edge,0,1)
        off=off-(0.0125+lift)*smoothstep(0.62,0.86,t)
        off=np.where(t>0.8,np.minimum(off,-0.004+0.02*(1-t)),off)
        y=torso_front(x,z,0)-off
        return np.stack([x,y,z+shoulder_tilt(x-tcx(z),z)],-1)
    return f

def ribbon(path, width, normal, name, kind, rect, weights, n=8, taper=None, uvw=(0,1,0,1), twist=0.0, cup=0.0):
    """flat or slightly cupped strip along a spline through path points"""
    P=np.array(path); k=len(P); tk=np.linspace(0,1,k)
    sp=CubicSpline(tk,P,bc_type='natural')
    nn=norm(np.array(normal,float))
    def f(S,T):
        c=sp(T); d=norm(sp(T,1))
        side=norm(np.cross(d,np.broadcast_to(nn,d.shape)))
        nrm=norm(np.cross(side,d))
        w=width*(taper(T) if taper else 1.0+0*T)
        u=(S-0.5)*2
        return c+side*(u*w*0.5)[...,None]+nrm*(cup*(1-u*u)*w)[...,None]
    return grid(name,kind,f,lin(3) if cup else lin(2),lin(n),rect,weights,wrap_uv=uvw)

def tube(name,kind,path,rad,rect,weights,ns=8,nt=10,up=(0,0,1),flat=None,capend=False,ts=None,uvw=(0,1,0,1),ripple=None):
    P=np.array(path); tk=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; tk/=tk[-1]
    sp=CubicSpline(tk,P,bc_type='natural') if len(P)>2 else None
    up=np.array(up,float)
    def f(S,T):
        if sp is None: c=P[0]+(P[1]-P[0])*T[...,None]; d=norm(np.broadcast_to(P[1]-P[0],c.shape))
        else: c=sp(T); d=norm(sp(T,1))
        a=norm(np.cross(np.broadcast_to(up,d.shape),d)); b=np.cross(d,a)
        r=rad(T)
        rx,ry=(r if isinstance(r,tuple) else (r,r))
        ang=S*2*math.pi
        if ripple is not None:
            m=1+ripple(ang,T); rx=rx*m; ry=ry*m
        return c+a*(np.cos(ang)*rx)[...,None]+b*(np.sin(ang)*ry)[...,None]
    return grid(name,kind,f,lin(ns+1),lin(nt) if ts is None else ts,rect,weights,closed=True,wrap_uv=uvw)

# ------------------------------------------------------------------ atlas (pixels in 1024, origin bottom-left)
R=dict(head=(0,512,512,512), skirt=(512,640,512,384), bodice=(512,384,256,256), apron=(768,384,256,256),
 hand=(0,256,256,256), farmL=(256,320,128,192), farmR=(384,320,128,192), sleeveL=(256,192,128,128), sleeveR=(384,192,128,128),
 coif=(0,0,256,256), kback=(256,64,256,128), flapL=(256,0,128,64), flapR=(384,0,128,64), petti=(512,256,256,128),
 shoe=(512,128,256,128), stock=(768,256,256,128), hairline=(512,64,256,64), lock=(512,0,128,64), ear=(640,0,64,64),
 eye=(704,0,64,64), lash=(768,0,32,32), dark=(800,0,32,32), lace=(832,0,64,64), band=(768,224,256,32), strap=(896,0,64,64),
 chest=(768,128,256,96), tie=(512,0,128,64))

def build_clothes():
    grid('chest','shift',chest_fn,lin(17),lin(4),R['chest'],torso_weights,closed=True)
    grid('bodice','bodice',bodice_fn,bodice_s(),[0,0.18,0.36,0.56,0.76,0.93,1.0],R['bodice'],torso_weights,closed=True)
    ss=skirt_cols()
    grid('skirt','skirt',skirt_fn,ss,[0,0.07,0.15,0.28,0.41,0.54,0.66,0.78,0.89,0.95,1.0],R['skirt'],cloth_weights,closed=True)
    grid('petti','petti',petti_fn,np.linspace(0.14,0.56,15),[0,0.08,0.3,0.55,0.8,1.0],R['petti'],cloth_weights,closed=True)
    grid('apron','apron',apron_fn,apron_s(),[0,0.05,0.16,0.28,0.40,0.52,0.64,0.76,0.87,0.95,1.0],R['apron'],cloth_weights)
    grid('band','band',band_fn,lin(17),[0,0.2,0.8,1.0],R['band'],torso_weights,closed=True)
    # apron tie: knot and two tails at her left hip
    k=skirt_r(1.002,math.radians(48),fold=0.3,off=0.022)
    kw=dict(hips=np.ones(0))
    hw=lambda V,st:{'hips':np.ones(len(V))}
    for dz,dx,ln in ((-0.0,0.012,0.17),(-0.0,0.035,0.13)):
        pts=[k]
        for i,fr in enumerate((0.33,0.66,1.0)):
            z=1.0-ln*fr
            ph=math.radians(48)+dx*fr*4
            pts.append(skirt_r(z,ph,fold=0.45,off=0.022))
        ribbon(pts,0.020,(k[0],k[1]-0.1,0),'tail','band',R['band'],cloth_weights,n=6,taper=lambda t:1+0.35*t,cup=0.1)
    tube('knot','band',[k+v3(-0.016,0.002,0.001),k+v3(0,-0.004,0.002),k+v3(0.018,0.008,-0.002)],lambda t:0.003+0.011*np.sin(np.pi*np.clip(t,0.02,0.98)),R['band'],hw,ns=6,nt=5)
    # kerchief
    grid('kback','kerchief',kerchief_back_fn,lin(17),[0,0.07,0.4,0.75,1.0],R['kback'],torso_weights,flip=False)
    grid('flapR','kerchief',flap(-1,0.000),[0,0.07,0.22,0.40,0.58,0.76,0.93,1.0],lin(8),R['flapR'],torso_weights,flip=True)
    grid('flapL','kerchief',flap(1,0.0095),[0,0.07,0.22,0.40,0.58,0.76,0.93,1.0],lin(8),R['flapL'],torso_weights,flip=False)
    # lacing over the shift
    zz=[1.005,1.042,1.080,1.116,1.152]
    for i in range(len(zz)-1):
        z0,z1=zz[i],zz[i+1]
        for s in (1,-1):
            pts=[]
            for f in (0,0.5,1):
                z=z0+(z1-z0)*f; x=tcx(z)+s*lace_half(z)*(1-2*f)*0.95
                pts.append(v3(x,torso_front(x,z,0.009)-0.0015*(f==0.5),z))
            ribbon(pts,0.0046,(0,-1,0),'lace','lace',R['lace'],torso_weights,n=3)
    build_arms(); build_feet()

def build_arms():
    for sd,sg in (('L',1),('R',-1)):
        S=J['upperarm_'+sd]; E=J['forearm_'+sd]; W=J['hand_'+sd]
        ua=norm(E-S); fa=norm(W-E)
        def wsl(V,st,sd=sd,S=S,E=E,ua=ua):
            t=((V-S)@ua)/np.linalg.norm(E-S)
            sh=smoothstep(0.35,0.0,t)*0.6
            fo=smoothstep(0.88,1.08,t)*0.5
            return {'upperarm_'+sd:1-sh-fo,'clav_'+sd:sh*0.55,'chest':sh*0.45,'forearm_'+sd:fo}
        inward=norm(v3(-sg,0,0.4))
        start=S+v3(-sg*0.045,0,-0.002)
        pts=[start,S+v3(sg*0.000,0,-0.012),S+(E-S)*0.5,E-ua*0.035]
        tube('sleeve'+sd,'sleeve',pts,lambda t:np.interp(t,[0,0.12,0.3,0.55,0.8,0.92,1],[0.028,0.047,0.055,0.050,0.055,0.050,0.047]),
             R['sleeve'+sd],wsl,ns=8,nt=9,ripple=lambda a,t:0.07*np.sin(a*3+t*17)*smoothstep(0.45,0.8,t)+0.05*np.sin(a*5-t*23)*np.exp(-((t-0.75)/0.2)**2))
        # rolled cuff
        c0=E-ua*0.058; c1=E-ua*0.018; c2=E-ua*0.004
        tube('cuff'+sd,'sleeve',[c0,E-ua*0.047,E-ua*0.030,c1,c2],lambda t:np.interp(t,[0,0.2,0.5,0.8,1],[0.047,0.062,0.059,0.062,0.040]),
             R['sleeve'+sd],wsl,ns=8,nt=5,ripple=lambda a,t:0.06*np.sin(a*4+t*9+sg))
        def wfa(V,st,sd=sd,E=E,W=W,fa=fa):
            t=((V-E)@fa)/np.linalg.norm(W-E)
            up=smoothstep(0.18,-0.12,t)*0.7; h=smoothstep(0.86,1.06,t)*0.7
            return {'forearm_'+sd:1-up-h,'upperarm_'+sd:up,'hand_'+sd:h}
        a,b,c=HAND_AXIS[sd]
        def rfa(t):
            rx=np.interp(t,[0,0.1,0.3,0.55,0.8,0.93,1.0],[0.030,0.040,0.0435,0.035,0.0255,0.0245,0.026])
            ry=np.interp(t,[0,0.1,0.3,0.55,0.8,0.93,1.0],[0.030,0.039,0.040,0.030,0.0205,0.0180,0.018])
            return rx,ry
        L=W-E
        p=[E-ua*0.02, E+L*0.12, E+L*0.45, E+L*0.75, W-a*0.012, W+a*0.014]
        fr=[0,0.14,0.45,0.75,0.95,1]
        # flat side of the wrist follows the back of the hand
        side=np.cross(b,fa); side=norm(side)
        def ff(S_,T,p=p,b=b,side=side,E=E,W=W):
            sp=CubicSpline(np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.array(p),axis=0),axis=1))]/np.sum(np.linalg.norm(np.diff(np.array(p),axis=0),axis=1)),np.array(p),bc_type='natural')
            cen=sp(T); d=norm(sp(T,1))
            aa=norm(side-d*np.sum(d*side,-1,keepdims=True)); bb=np.cross(d,aa)
            rx,ry=rfa(T); ang=S_*2*math.pi
            P=cen+aa*(np.cos(ang)*rx)[...,None]+bb*(np.sin(ang)*ry)[...,None]
            # wrist bone on the little-finger side
            P+=(-aa)*(0.0045*np.exp(-((T-0.90)/0.05)**2)*np.maximum(-np.cos(ang),0)**3)[...,None]
            return P
        grid('farm'+sd,'arm',ff,lin(9),[0,0.12,0.28,0.46,0.64,0.80,0.89,0.945,1.0],R['farm'+sd],wfa,closed=True,flip=False)
        build_hand(sd,sg)

def build_hand(sd,sg):
    W=J['hand_'+sd]; a,b,c=HAND_AXIS[sd]
    th=-c if sd=='R' else c          # thumb side
    # make sure thumb side points forward/up
    if sd=='R': th=c if np.dot(c,v3(0.5,0,1))>0 else -c
    else: th=c if np.dot(c,v3(0,-1,0.3))>0 else -c
    def L(along,across,up): return W+a*along+th*across+b*up
    hw=lambda V,st:{'hand_'+sd:np.ones(len(V))}
    fw=lambda V,st:{'fingers_'+sd:smoothstep(0.085,0.11,(V-W)@a),'hand_'+sd:1-smoothstep(0.085,0.11,(V-W)@a)}
    # palm
    def palm(S,T):
        al=np.interp(T,[0,0.2,0.5,0.8,0.93,1],[0.000,0.020,0.052,0.080,0.092,0.096])
        wd=np.interp(T,[0,0.2,0.5,0.8,0.93,1],[0.027,0.036,0.043,0.043,0.036,0.012])
        tk=np.interp(T,[0,0.2,0.5,0.8,0.93,1],[0.018,0.017,0.0145,0.0125,0.0085,0.003])
        ang=S*2*math.pi; cs=np.cos(ang); sn=np.sin(ang)
        x=np.sign(cs)*np.abs(cs)**0.7*wd; y=np.sign(sn)*np.abs(sn)**0.8*tk
        P=W+a*al[...,None]+th*x[...,None]+b*y[...,None]
        # thenar pad and knuckle ridge
        P+=(-b)*(0.010*np.exp(-((al-0.035)/0.022)**2)*np.exp(-((x-0.024)/0.015)**2)*(sn<0.2))[...,None]
        P+=b*(0.0035*np.exp(-((al-0.085)/0.009)**2)*np.maximum(sn,0)*(0.5+0.5*np.cos(x*2*math.pi/0.0205)))[...,None]
        return P
    flip = np.dot(np.cross(th,a),b)<0
    grid('palm'+sd,'hand',palm,lin(11),[0,0.22,0.5,0.8,0.93,1.0],R['hand'],hw,closed=True,flip=flip,wrap_uv=(0,0.5,0,0.62))
    # fingers: base across, base along, lengths, radius
    fing=[(0.0295,0.088,0.069,0.0103),(0.0095,0.092,0.077,0.0106),(-0.0108,0.089,0.072,0.0100),(-0.0292,0.082,0.056,0.0088)]
    for i,(ac,al,ln,r) in enumerate(fing):
        curl=[0.18,0.26,0.36,0.46][i] if sd=='R' else [0.22,0.30,0.40,0.52][i]
        pts=[L(al-0.016,ac*0.92,0.000)]
        p=L(al,ac,0.000); pts.append(p); ang=0.0
        for k,seg in enumerate((0.45,0.30,0.25)):
            ang+=curl*(0.35 if k==0 else 0.45)
            d=a*math.cos(ang)-b*math.sin(ang)+th*(ac*0.9)
            p=p+norm(d)*ln*seg; pts.append(p)
        pts[-1]=pts[-1]
        def rad(t,r=r,):
            v=np.interp(t,[0,0.19,0.34,0.50,0.60,0.70,0.79,0.90,0.965,1],[1.06,1.14,0.93,1.03,0.86,0.91,0.84,0.82,0.55,0.12])
            return (r*v, r*v*0.92)
        tube('f%d%s'%(i,sd),'hand',pts,rad,R['hand'],fw,ns=5,nt=7,up=tuple(b),ts=[0,0.22,0.50,0.62,0.80,0.93,1.0],uvw=(0.5+0.125*i,0.5+0.125*(i+1),0,0.62))
    pts=[L(0.012,0.016,-0.004),L(0.036,0.038,-0.010),L(0.060,0.052,-0.012),L(0.082,0.054,-0.014),L(0.100,0.051,-0.017)]
    tube('th'+sd,'hand',pts,lambda t:(np.interp(t,[0,0.25,0.5,0.65,0.76,0.9,0.965,1],[0.016,0.0175,0.0125,0.0128,0.0108,0.0106,0.007,0.0015]),
        np.interp(t,[0,0.25,0.5,0.65,0.76,0.9,0.965,1],[0.013,0.0140,0.0112,0.0114,0.0092,0.0088,0.006,0.0012])),
        R['hand'],hw,ns=6,nt=7,up=tuple(b),ts=[0,0.24,0.48,0.66,0.82,0.95,1.0],uvw=(0.0,0.5,0.64,1.0))

def foot_frame(sd):
    A=J['foot_'+sd]; f=FOOT_DIR[sd]; s=norm(np.cross(f,v3(0,0,1))); return A,f,s

def build_feet():
    for sd in 'LR':
        A,f,s=foot_frame(sd)
        base=v3(A[0],A[1],0)
        wf=lambda V,st,sd=sd:{'foot_'+sd:np.ones(len(V))}
        def shoe(S,T,base=base,f=f,s=s):
            # T: heel -> toe
            al=np.interp(T,[0,0.05,0.18,0.38,0.58,0.78,0.92,1],[-0.062,-0.058,-0.035,0.015,0.065,0.125,0.165,0.176])
            w =np.interp(T,[0,0.05,0.18,0.38,0.58,0.78,0.92,1],[0.001,0.030,0.040,0.040,0.046,0.044,0.033,0.001])
            h =np.interp(T,[0,0.05,0.18,0.38,0.58,0.78,0.92,1],[0.050,0.082,0.095,0.096,0.072,0.050,0.040,0.022])
            ang=S*2*math.pi; cs=np.cos(ang); sn=np.sin(ang)
            x=np.sign(cs)*np.abs(cs)**0.8*w
            zz=np.where(sn>=0, h*0.42+np.abs(sn)**0.8*h*0.58, h*0.42-np.abs(sn)**0.35*h*0.42)
            return base+f*al[...,None]+s*x[...,None]+v3(0,0,1)*zz[...,None]
        flip=False
        grid('shoe'+sd,'shoe',shoe,lin(9),[0,0.05,0.2,0.4,0.6,0.78,0.92,1.0],R['shoe'],wf,closed=True,flip=flip)
        inst=[base+f*0.040-s*0.047+v3(0,0,0.030),base+f*0.038-s*0.030+v3(0,0,0.088),base+f*0.038+v3(0,0,0.101),
              base+f*0.038+s*0.030+v3(0,0,0.088),base+f*0.040+s*0.047+v3(0,0,0.030)]
        ribbon(inst,0.022,(f[0],f[1],0.0),'latch'+sd,'strap',R['strap'],wf,n=6)
        ribbon([base+f*0.047+v3(0,0,0.092),base+f*0.068+v3(0,0,0.093),base+f*0.090+v3(0,0,0.076)],0.040,(0,0,1),'tongue'+sd,'strap',R['strap'],wf,n=4,taper=lambda t:1-0.25*t,cup=0.12)
        for k in (1,-1):
            ribbon([base+f*0.038+v3(0,0,0.103),base+f*0.050+s*k*0.020+v3(0,0,0.108),base+f*0.052+s*k*0.042+v3(0,0,0.080)],0.006,(0,0,1),'sbow'+sd,'strap',R['strap'],wf,n=4)
        knee=J['shin_'+sd]
        def wst(V,st,sd=sd):
            sh=smoothstep(0.08,0.16,V[:,2])
            return {'shin_'+sd:sh,'foot_'+sd:1-sh}
        tube('stock'+sd,'stock',[base+f*(-0.008)+v3(0,0,0.045),A+v3(0,0,0.01),A+(knee-A)*0.28,A+(knee-A)*0.32,A+(knee-A)*0.46],
             lambda t:np.interp(t,[0,0.1,0.22,0.55,0.8,1],[0.037,0.031,0.033,0.054,0.050,0.046]),R['stock'],wst,ns=8,nt=5,
             up=(0,1,0),ts=[0,0.22,0.55,1.0])

# ------------------------------------------------------------------ coif, hair (head-local mm)
def coif_edge(th):
    a=np.abs(np.degrees(th))
    e=np.interp(a,[0,20,38,50,62,74,84,96,112,135,160,180],[70,68,59,45,24,-8,-48,-66,-56,-42,-36,-34])
    return e+np.where(th>0,1.5,-0.5)*np.exp(-((a-45)/30)**2)*2
def coif_pt(th,z,off):
    th=np.asarray(th,float); z=np.asarray(z,float)
    zc=np.clip(z,-70,103)
    r=head.radius(th,zc)
    # ears are covered: cloth bridges them
    a=np.abs(np.degrees(th))
    ear=13.0*np.exp(-((a-93)/24)**2-((zc+14)/36)**2)
    ear=ear+9.0*np.exp(-((a-80)/22)**2-((zc+44)/26)**2)+5.0*np.exp(-((a-45)/35)**2-((zc-82)/22)**2)
    back=34*np.exp(-((a-180)/62)**2-((zc-26)/46)**2)
    # keep the cloth from following the neck in
    low=np.maximum(0,(-zc-18))*0.34*smoothstep(95,125,a)
    r=r+off+ear+back+low
    x=r*np.sin(th); y=-r*np.cos(th)
    top=np.clip((z-92)/22,0,1)
    zz=np.where(z>92, 92+(112+off-92)*np.sin(top*math.pi/2), z)
    k=np.cos(np.clip((z-92)/22,0,1)*math.pi/2)
    k=np.where(z>92,np.maximum(k,0.0),1.0)
    r92x=x; 
    if True:
        r2=head.radius(th,np.minimum(z,92.0))+off+ear+back+low
        x=np.where(z>92, r2*k*np.sin(th), x); y=np.where(z>92, -r2*k*np.cos(th)+ 6*(1-k), y)
    return np.stack([x,y,zz],-1)
def coif_fn(S,T):
    th=-math.pi+S*2*math.pi
    e=coif_edge(th)
    body=np.clip((T-0.16)/0.84,0,1)
    z=e+(113-e)*body
    a=np.abs(np.degrees(th))
    caul=smoothstep(0.30,0.55,body)
    off=6.0+6.0*caul*(0.5+0.5*smoothstep(20,90,a))
    off+=2.4*np.sin(th*19+1)*np.exp(-((body-0.40)/0.14)**2)          # pleated into the band
    off+=1.8*np.sin(th*9+z*0.07)*caul*smoothstep(1,0.7,body)
    off+=2.2*np.sin(z*0.13+a*0.02)*smoothstep(120,175,a)
    off+=3.0*np.sin(th*17)*np.exp(-((z+28)/16)**2)*smoothstep(120,160,a)     # gathers at the nape
    # front hem: a turned-back band standing off the face
    brim=np.clip((0.34-T)/0.18,0,1)*(T>=0.16)
    off=off+7.5*brim-3.0*np.exp(-((body-0.27)/0.05)**2)
    P=coif_pt(th,z,off)
    inner=np.clip((0.16-T)/0.16,0,1)
    if np.any(inner>0):
        ei=e+4*inner
        Q=coif_pt(th,ei,11.5-9.0*inner)
        P=np.where((inner>0)[...,None],Q,P)
    return head_world(P, np.ones(S.shape))
def coif_s():
    d=[-180,-160,-140,-120,-98,-82,-68,-52,-36,-18,0,18,36,52,68,82,98,120,140,160,180]
    return (np.array(d)+180)/360

def hairline_fn(S,T):
    th=np.radians(-84+168*S)
    e=coif_edge(th)
    a=np.abs(np.degrees(th))
    part=np.exp(-(np.degrees(th)/7)**2)
    depth=np.interp(a,[0,12,30,50,62,72,84],[9,14,19,17,16,15,3])
    z=e+3-(depth+3)*(1-T)+1.5*np.sin(S*47)*(T<0.3)+3*part*(1-T)
    r=head.radius(th,z)
    off=0.8+5.2*smoothstep(0.0,0.65,T)+0.9*np.sin(S*63)*smoothstep(0,0.5,T)
    x=r*np.sin(th); y=-r*np.cos(th)
    n=head.normal(th,z,3.0)
    P=np.stack([x,y,head.zwarp(z)],-1)+n*off[...,None]
    return head_world(P,np.ones(S.shape))

def head_bone(V,st): return {'head':np.ones(len(V))}

def lock(side, ctrl, w, name='lock'):
    """a loose strand: control points given as (th_deg, z, off) on the head"""
    pts=[]
    for thd,z,off in ctrl:
        th=math.radians(thd*side)
        r=float(head.radius(th,np.clip(z,-100,100)))
        if z<-60: r=max(r,float(head.radius(th,-40.0))-4)
        p=np.array([(r+off)*math.sin(th), -(r+off)*math.cos(th), float(head.zwarp(z))])
        pts.append(head_world(p,1.0))
    mid=math.radians(ctrl[1][0]*side)
    nrm=HEAD_R@np.array([math.sin(mid),-math.cos(mid),0])
    ribbon(pts,w*1.45,tuple(nrm),name,'lock',R['lock'],head_bone,n=6,taper=lambda t:np.interp(t,[0,0.3,0.75,1],[0.8,1.0,0.6,0.05]),cup=0.28)

def build_head_cloth():
    grid('coif','coif',coif_fn,coif_s(),[0,0.16,0.22,0.34,0.44,0.60,0.76,0.90,1.0],R['coif'],head_bone,closed=True)
    c=PARTS[-1]; k=len(c.V)//(9 if not LOD else len(_sub([0]*9,LODSPEC[LOD]['coif'][1]))); c.V[-k:]=c.V[-k:].mean(0)
    grid('hairline','hair',hairline_fn,lin(19),[0,0.3,0.65,1.0],R['hairline'],head_bone)
    # loose strands at the temples, unequal on purpose
    lock(-1,[(46,55,4),(58,30,5),(63,2,7),(66,-28,9),(60,-52,8),(56,-72,11)],0.0085)
    lock(-1,[(52,46,4),(66,16,7),(72,-18,10),(70,-45,9),(74,-60,10)],0.0050)
    lock(1,[(47,54,4),(61,30,5),(68,8,8),(70,-14,10),(65,-36,9)],0.0065)
    lock(1,[(60,34,4),(74,0,8),(77,-35,11),(71,-62,10),(76,-86,12)],0.0036)
    lock(-1,[(8,70,2.0),(24,66,5),(40,52,6),(55,28,5),(68,10,4)],0.0075,'sweep')
    lock(1,[(12,71,2.0),(28,64,5),(44,49,6),(58,25,5),(70,6,4)],0.0065,'sweep')
    # coif strings: short, loose, one longer than the other
    for s,ln in ((1,0.040),(-1,0.028)):
        a0=head_world(coif_pt(math.radians(87*s),-57,9.5),1.0)
        b=head_world(coif_pt(math.radians(79*s),-70,13),1.0)
        pts=[a0,b,b+v3(-s*0.004,-0.010,-ln*0.45),b+v3(-s*0.014,-0.011,-ln)]
        def w(V,st): return {'head':np.ones(len(V))}
        ribbon(pts,0.0048,(s*0.6,-1,0),'string','coif',R['coif'],w,n=6,uvw=(0.0,0.05,0.3,0.9),taper=lambda t:1+0.3*t)
    # rolled fold of the kerchief round the neck
    pts=[]
    for d in (14,45,85,130,180,230,275,315,346):
        ph=math.radians(d)
        pts.append(torso(1.360-0.004*math.cos(ph)-0.012*max(0,math.cos(ph))**4,ph,0.0015))
    tube('kroll','kerchief',pts,lambda t:0.0042+0.001*np.sin(t*25),(R['kback'][0],R['kback'][1]+96,R['kback'][2],30),torso_weights,ns=4,nt=13)
