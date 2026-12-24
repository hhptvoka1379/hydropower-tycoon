"""The body in its stance, and the pieces everything is made of. Metres on a body 1.6 m tall; +x their left, -y front,
z up. Every surface is a patch fn(S,T) -> points, so it can be painted straight in (S,T). The stance is the bind pose."""
import numpy as np, math
from scipy.interpolate import PchipInterpolator, CubicSpline
from scipy.ndimage import gaussian_filter1d
from person import me
import head
from lib import smoothstep, gauss

def v3(*a): return np.array(a,float)
def norm(a): return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-12)
def pc(xs,ys):
    f=PchipInterpolator(xs,ys,extrapolate=False)
    return lambda x: f(np.clip(x,xs[0],xs[-1]))
def lin(n): return np.linspace(0,1,n)
def pdiff(a,b): return np.angle(np.exp(1j*(a-b)))
def rad(d): return math.radians(d)
def Rz(a): c,s=math.cos(a),math.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1.]])
def Ry(a): c,s=math.cos(a),math.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def Rx(a): c,s=math.cos(a),math.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])

BO,ST=me.body,me.stance
MAN=me.sex=='man'; MUS=BO['muscle']
SIDE={'L':1,'R':-1}; SG=SIDE[ST['weight']]          # the standing leg

# ------------------------------------------------------------------ the line of the body, and where joints fall
_fx=(ST['foot_L'][0]+ST['foot_R'][0])/2; _fy=(ST['foot_L'][1]+ST['foot_R'][1])/2
_sw=SG*ST['sway']; _le=ST['lean']; _sp=BO['stoop']
_CZ=[0.08,0.45,0.86,1.02,1.15,1.30,1.38]
_CX=[0.82*_fx,0.6*0.62*_fx,_sw,0.55*_sw,0.15*_sw,0.0,0.002]
_CY=[0.45*_fy,0.2*_fy,0.008,0.012+0.25*_le,0.016+0.7*_le,0.022+_le,0.024+_le-0.4*_sp]
def cx(z): return np.interp(z,_CZ,_CX)
def cy(z): return np.interp(z,_CZ,_CY)
_st=SG*math.tan(rad(ST['shoulder_tilt'])); _ht=SG*math.tan(rad(ST['hip_tilt']))*(0.35 if MAN else 0.0)
def place(x,y,z):
    """from an upright body to the stance: hips over the standing leg, that shoulder dropped, chest turned"""
    x,y,z=np.broadcast_arrays(np.asarray(x,float),np.asarray(y,float),np.asarray(z,float))
    zz=z-_st*np.clip(x,-0.17,0.17)*smoothstep(1.17,1.30,z)+_ht*x*smoothstep(1.06,0.95,z)*smoothstep(0.62,0.86,z)
    a=rad(ST['twist'])*smoothstep(0.95,1.18,z)
    return np.stack([cx(z)+x*np.cos(a)-y*np.sin(a), cy(z)+x*np.sin(a)+y*np.cos(a), zz],-1)

_yaw,_nod,_tip=[rad(a) for a in ST['head']]
HEAD_C=v3(0.004,-0.004+_le-_sp,1.493+BO['neck_long'])        # eye level, on the skull's axis
NECK_PIV=v3(0.002,0.022+_le-0.5*_sp,1.375)
HEAD_R=Rz(_yaw)@Ry(_tip)@Rx(_nod)
def head_world(Xmm,weight=None):
    """warped head mm -> body metres, with the head's turn. weight: how much of the turn (the neck takes part of it)"""
    k=BO['head']*0.001; X=np.asarray(Xmm,float)*np.array([1.05*k,k,k])+HEAD_C
    w=smoothstep(1.335,1.415,X[...,2]) if weight is None else np.asarray(weight,float)
    X=X+np.stack([0*w,_sp*(1-w),0*w],-1)
    R=(X-NECK_PIV)@HEAD_R.T+NECK_PIV; w=w[...,None]
    return X*(1-w)+R*w

SH=(0.174 if MAN else 0.158)*BO['shoulders']
J=dict(root=v3(0,0,0),hips=v3(cx(0.875),0.012,0.875),spine=v3(cx(1.02),cy(1.02)+0.006,1.02),chest=v3(cx(1.14),cy(1.14)+0.006,1.14),
 neck=v3(0.002,0.022+_le,1.335),head=v3(0.003,0.015+_le-0.9*_sp,1.425+BO['neck_long']))
_tw=Rz(rad(ST['twist']))
for sd,sg in SIDE.items():
    J['clav_'+sd]=place(sg*0.03,-0.007,1.31); J['upperarm_'+sd]=place(sg*SH,-0.003,1.275 if MAN else 1.278)
    J['thigh_'+sd]=v3(cx(0.84)+sg*0.085,0.010,0.840+sg*SG*0.085*math.tan(rad(ST['hip_tilt'])))
    J['foot_'+sd]=v3(ST['foot_'+sd][0],ST['foot_'+sd][1],0.089)
FOOT_DIR={sd:v3(sg*math.sin(rad(ST['foot_'+sd][2])),-math.cos(rad(ST['foot_'+sd][2])),0) for sd,sg in SIDE.items()}
def bend(a,b,l1,l2,pole):
    """the joint between a and b: elbow or knee, bulging toward pole. b comes nearer if it is out of reach."""
    d=b-a; L=np.linalg.norm(d); u=d/L; L=min(L,(l1+l2)*0.997); b=a+u*L
    q=(l1*l1-l2*l2+L*L)/(2*L); h=math.sqrt(max(l1*l1-q*q,0))
    p=norm(pole-u*np.dot(pole,u)); return a+u*q+p*h,b
UPPER,FORE,THIGH,SHIN=0.256,0.238,0.392,0.374
HAND_AXIS={}      # along the fingers, back of the hand, their cross
for sd,sg in SIDE.items():
    k=ST['knees']
    J['shin_'+sd]=v3(*k[0 if sg>0 else 1]) if k else bend(J['thigh_'+sd],J['foot_'+sd],THIGH,SHIN,FOOT_DIR[sd])[0]
    a=ST['arm_'+sd]
    J['forearm_'+sd],J['hand_'+sd]=bend(J['upperarm_'+sd],v3(*a['hand']),UPPER,FORE,v3(*a['elbow']))
    f=norm(v3(*a['fingers'])); b=v3(*a['back']); b=norm(b-f*np.dot(f,b)); HAND_AXIS[sd]=(f,b,np.cross(f,b))
def thumb_side(sd): return HAND_AXIS[sd][2]*(1 if sd=='L' else -1)

# ------------------------------------------------------------------ parts, patches, sheet of paint
class Part:
    def __init__(s,name,kind,V,F,UV,rect,weights,st=None,fn=None,N=None,paint=None):
        s.name,s.kind,s.V,s.F,s.UV,s.rect,s.weights,s.st,s.fn,s.N,s.paint=name,kind,V,F,UV,rect,weights,st,fn,N,paint
        s.layer=LAYER; s.closed=False
PARTS=[]
LOD=0
LAYER=''          # 'coat' while building what comes off in warm weather
ATLAS={}          # name on the sheet -> (w,h) asked for
RECT={}           # name on the sheet -> (x,y,w,h) once packed
def sheet(key,px):
    if key not in ATLAS: ATLAS[key]=px
    return key
def pack(size=1024):
    """lays everything on one sheet, on a 32 px grid. If it will not go, the largest cloth gives up a little and we try again."""
    g=size//32; want={k:list(v) for k,v in ATLAS.items()}
    def lay(order):
        free=np.ones((g,g),bool); out={}
        for key in order:
            w,h=want[key]; cw,ch=-(-w//32),-(-h//32); at=next(((x,y) for y in range(g-ch+1) for x in range(g-cw+1) if free[y:y+ch,x:x+cw].all()),None)
            if at is None: return None
            free[at[1]:at[1]+ch,at[0]:at[0]+cw]=False; out[key]=(at[0]*32,at[1]*32,w,h)
        return out,1-free.mean()
    for _ in range(60):
        for f in (lambda k:(-max(want[k]),-want[k][0]*want[k][1],k),lambda k:(-want[k][1],-want[k][0],k),lambda k:(-want[k][0]*want[k][1],k),lambda k:(-want[k][0],-want[k][1],k)):
            r=lay(sorted(want,key=f))
            if r: RECT.clear(); RECT.update(r[0]); return r[1]
        k=max((k for k in want if k not in('head','hand')),key=lambda k:want[k][0]*want[k][1]); m=0 if want[k][0]>=want[k][1] else 1; want[k][m]-=32
        if want[k][m]<64: break
    raise SystemExit('the paint sheet cannot hold all this')

def _sub(a,n): return np.interp(np.linspace(0,len(a)-1,n),np.arange(len(a)),a)
def grid(name,kind,fn,ss,ts,weights,px=(64,64),key=None,closed=False,out=None,wrap_uv=(0,1,0,1),lod=None,even=False,push=0.0,paint=None,cull=None):
    """One patch. ss, ts: where its columns and rows fall. px: its size on the paint sheet (key: share another's).
    lod: ((columns,rows) for LOD1, the same for LOD2 or None), or None to leave it out far off.
    out: which way is outside (a vector) when it is not simply away from the body's axis. paint: see paint.Paint."""
    key=sheet(key or name,px); ss=np.asarray(ss,float); ts=np.asarray(ts,float)
    if LOD:
        spec=lod[LOD-1] if lod else None
        if spec is None: return None
        ss=lin(spec[0]) if even else _sub(ss,spec[0]); ts=_sub(ts,spec[1])
    S,T=np.meshgrid(ss,ts); V=fn(S,T); nt,ns=S.shape
    ncol=ns-1 if closed else ns
    if closed: V=V[:,:-1]
    G=V
    if out is None:
        if closed: ref=G-G.mean(1,keepdims=True)
        else: ref=G-np.stack([cx(G[...,2]),cy(G[...,2]),G[...,2]],-1)
    elif callable(out): ref=out(G,S[:,:ncol],T[:,:ncol])
    else: ref=np.broadcast_to(np.asarray(out,float),G.shape)
    V=V.reshape(-1,3).copy(); ref=ref.reshape(-1,3); F=[]; UV=[]; way=0.0
    u0,u1,w0,w1=wrap_uv
    for j in range(nt-1):
        for i in range(ns-1):
            f=[j*ncol+i, j*ncol+(i+1)%ncol, (j+1)*ncol+(i+1)%ncol, (j+1)*ncol+i]
            if cull is not None and all(cull(V[k]) for k in f): continue
            uv=[(ss[i],ts[j]),(ss[i+1],ts[j]),(ss[i+1],ts[j+1]),(ss[i],ts[j+1])]
            way+=np.dot(np.cross(V[f[2]]-V[f[0]],V[f[3]]-V[f[1]]),ref[f].mean(0))
            F.append(f); UV.append([(u0+(u1-u0)*p[0], w0+(w1-w0)*p[1]) for p in uv])
    if way<0: F=[f[::-1] for f in F]; UV=[u[::-1] for u in UV]
    st=np.stack([S[:,:ncol].ravel(),T[:,:ncol].ravel()],1)
    W=weights(V,st) if callable(weights) else weights
    if LOD and push: V=V+norm(ref*np.array([1,1,0.0]))*push*(1 if LOD==1 else 2.4)   # coarse chords cut into what they cover
    p=Part(name,kind,V,F,UV,key,W,st=st,fn=fn,paint=paint); p.closed=closed; PARTS.append(p); return p

def _spline(P):
    P=np.array(P,float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; t/=t[-1]
    if len(P)==2: P=np.array([P[0],(P[0]+P[1])/2,P[1]]); t=np.array([0,0.5,1])
    return CubicSpline(t,P,bc_type='natural')
def ribbon(path,width,normal,name,kind,weights,n=8,cols=3,taper=None,uvw=(0,1,0,1),cup=0.0,px=(64,64),key=None,lod=None,paint=None):
    """a flat or slightly cupped strip along a line of points; normal: which way it faces"""
    sp=_spline(path); nn=norm(np.array(normal,float))
    def f(S,T):
        c=sp(T); d=norm(sp(T,1)); side=norm(np.cross(d,np.broadcast_to(nn,d.shape))); nrm=norm(np.cross(side,d))
        w=width*(taper(T) if taper else 1.0+0*T); u=(S-0.5)*2
        return c+side*(u*w*0.5)[...,None]+nrm*(cup*(1-u*u)*w)[...,None]
    return grid(name,kind,f,lin(cols) if cup else lin(2),lin(n),weights,px=px,key=key,out=nn,wrap_uv=uvw,lod=lod,paint=paint)
def tube(name,kind,path,r,weights,ns=8,nt=10,up=(0,0,1),ts=None,uvw=(0,1,0,1),ripple=None,px=(64,64),key=None,lod=None,paint=None):
    """a round thing along a line of points; r(t) gives one radius or a pair"""
    sp=_spline(path); up=np.array(up,float)
    def f(S,T):
        c=sp(T); d=norm(sp(T,1)); a=norm(np.cross(np.broadcast_to(up,d.shape),d)); b=np.cross(d,a)
        q=r(T); rx,ry=(q if isinstance(q,tuple) else (q,q)); ang=S*2*math.pi
        if ripple is not None: m=1+ripple(ang,T); rx=rx*m; ry=ry*m
        return c+a*(np.cos(ang)*rx)[...,None]+b*(np.sin(ang)*ry)[...,None]
    return grid(name,kind,f,lin(ns+1),lin(nt) if ts is None else ts,weights,closed=True,wrap_uv=uvw,px=px,key=key,lod=lod,paint=paint)

# ------------------------------------------------------------------ what follows which bone
def bone(b): return lambda V,st: {b:np.ones(len(V))}
def torso_weights(V,st):
    x,z=V[:,0],V[:,2]
    h=1-smoothstep(0.93,1.04,z); c=smoothstep(1.08,1.18,z); sp=np.clip(1-h-c,0,1)
    n=smoothstep(1.33,1.37,z); c=c*(1-n); k=SH/0.158
    wl=smoothstep(0.09*k,0.19*k,x)*smoothstep(1.19,1.29,z)*0.6; wr=smoothstep(0.09*k,0.19*k,-x)*smoothstep(1.19,1.29,z)*0.6
    return dict(hips=h,spine=sp,chest=c*(1-wl-wr),neck=n,clav_L=c*wl,clav_R=c*wr)
def hang_weights(follow=0.95,top=0.88,low=0.56,knee=0.7):
    """cloth hung from the waist: hips at the top, then whichever leg is nearer"""
    def f(V,st):
        x,z=V[:,0],V[:,2]
        lo=smoothstep(top,low,z)*follow; side=smoothstep(-0.09,0.09,x-cx(z)); k=smoothstep(0.52,0.36,z)*knee
        sp=smoothstep(0.97,1.03,z)*0.5; up=1-smoothstep(1.03,1.08,z)
        if z.max()>1.05:
            t=torso_weights(V,st); o={b:w*(1-up) for b,w in t.items()}
        else: o={}; up=np.ones(len(V))
        def add(b,w): o[b]=o.get(b,0)+w*up
        add('hips',(1-lo)*(1-sp)); add('spine',(1-lo)*sp)
        add('thigh_L',lo*side*(1-k)); add('shin_L',lo*side*k); add('thigh_R',lo*(1-side)*(1-k)); add('shin_R',lo*(1-side)*k)
        return o
    return f

# ------------------------------------------------------------------ torso
TZ=[0.80,0.88,0.96,1.01,1.05,1.10,1.15,1.19,1.23,1.27,1.30,1.325,1.345,1.37,1.385]
if MAN:
    _a =[.166,.164,.150,.141,.139,.146,.156,.164,.170,.175,.176,.164,.124,.066,.058]
    _bf=[.112,.114,.112,.106,.105,.112,.123,.130,.128,.115,.095,.075,.060,.050,.047]
    _bb=[.122,.130,.112,.100,.099,.108,.119,.126,.127,.121,.111,.096,.079,.062,.058]
else:
    _a =[.176,.166,.138,.130,.128,.134,.143,.150,.153,.160,.163,.149,.106,.056,.052]
    _bf=[.130,.128,.110,.102,.100,.108,.120,.126,.112,.092,.076,.062,.052,.048,.046]
    _bb=[.150,.140,.098,.090,.090,.098,.108,.114,.115,.110,.102,.090,.074,.058,.055]
_z=np.array(TZ); _c=smoothstep(1.08,1.19,_z)*smoothstep(1.36,1.30,_z); _w=np.exp(-((_z-1.03)/0.06)**2); _h=smoothstep(0.98,0.90,_z)
_wide=1+(BO['shoulders']-1)*smoothstep(1.15,1.28,_z)*smoothstep(1.37,1.33,_z)
_ta =pc(TZ,np.array(_a)*_wide*(1+(BO['chest']-1)*_c*0.6)*(1+(BO['waist']-1)*_w)*(1+(BO['hips']-1)*_h)+0.35*BO['belly']*np.exp(-((_z-1.02)/0.07)**2))
_tbf=pc(TZ,np.array(_bf)*(1+(BO['chest']-1)*_c)*(1+(BO['waist']-1)*_w)*(1+(BO['hips']-1)*_h)+BO['belly']*np.exp(-((_z-1.03)/0.075)**2))
_tbb=pc(TZ,np.array(_bb)*(1+(BO['chest']-1)*_c)*(1+(BO['waist']-1)*_w)*(1+(BO['hips']-1)*_h)+0.012*_c*(_sp>0.01))
def _front(x,z):
    """breasts, or the plates of a man's chest"""
    if not MAN: return 0.026*BO['bust']*(np.exp(-(((x-0.064)/0.056)**2+((z-1.178)/0.052)**2))+np.exp(-(((x+0.064)/0.056)**2+((z-1.174)/0.052)**2)))
    ax=np.abs(x); return 0.012*MUS*np.exp(-((ax-0.075)/0.055)**2-((z-1.222)/0.042)**2)-0.004*MUS*np.exp(-(x/0.014)**2-((z-1.20)/0.06)**2)
def _back(x,z):
    if not MAN: return 0*x
    ax=np.abs(x); return 0.010*MUS*np.exp(-((ax-0.085)/0.045)**2-((z-1.225)/0.05)**2)-0.006*MUS*np.exp(-(x/0.02)**2-((z-1.12)/0.12)**2)
def upright(z,phi,off=0.0):
    z=np.asarray(z,float); phi=np.asarray(phi,float); n=2.5; s,c=np.sin(phi),np.cos(phi)
    x=(_ta(z)+off)*np.sign(s)*np.abs(s)**(2/n); b=np.where(c>=0,_tbf(z),_tbb(z))+off
    y=-b*np.sign(c)*np.abs(c)**(2/n)
    return x,y-_front(x,z)*smoothstep(0,0.6,c)+_back(x,z)*smoothstep(0,0.6,-c),z
def torso(z,phi,off=0.0):
    """the trunk's own surface, `off` metres outside the skin. phi: 0 front, + to their left"""
    return place(*upright(z,phi,off))
def torso_front(x,z,off=0.0):
    """the front of the trunk by x and z instead of angle"""
    x=np.asarray(x,float); z=np.asarray(z,float); u=np.clip(x/_ta(z),-0.995,0.995)
    y=-_tbf(z)*(1-np.abs(u)**2.5)**(1/2.5)-_front(x,z)*np.sqrt(np.clip(1-u**4,0,1))-off
    return place(x,y,z)

# ------------------------------------------------------------------ limbs
class Limb:
    """An arm or a leg as a bent line with a frame that means the same on both sides:
    q = 0 outer side, 90 back, 180 inner side, 270 front (degrees). u = metres down the limb from its top joint."""
    def __init__(s,pts,outer,start=0.0,end=0.0):
        pts=[np.asarray(p,float) for p in pts]; s.len=[np.linalg.norm(b-a) for a,b in zip(pts,pts[1:])]
        d0=norm(pts[1]-pts[0]); d1=norm(pts[-1]-pts[-2]); L=sum(s.len)
        u=np.arange(-start,L+end+0.005,0.01); brk=np.r_[0,np.cumsum(s.len)]
        P=np.stack([np.interp(u,brk,[p[i] for p in pts]) for i in range(3)],1)
        P=np.where((u<0)[:,None],pts[0]+d0*u[:,None],P); P=np.where((u>L)[:,None],pts[-1]+d1*(u-L)[:,None],P)
        s.sp=CubicSpline(u,gaussian_filter1d(P,1.6,axis=0,mode='nearest')); s.lo,s.hi=u[0],u[-1]; s.outer=norm(np.asarray(outer,float))
        s.sg=1.0
    def frame(s,u):
        u=np.clip(u,s.lo,s.hi); c=s.sp(u); d=norm(s.sp(u,1)); a=norm(s.outer-d*np.sum(d*s.outer,-1,keepdims=True))
        b=np.cross(d,a)*s.sg; return c,d,a,b
    def at(s,q,u,r):
        c,d,a,b=s.frame(u); q=np.radians(q); return c+(a*np.cos(q)[...,None]+b*np.sin(q)[...,None])*np.asarray(r)[...,None]
    def angle(s,vec,u):
        c,d,a,b=s.frame(np.array(float(u))); return math.degrees(math.atan2(np.dot(vec,b),np.dot(vec,a)))
def bumpq(q,qc,w): return np.exp(-(((np.asarray(q)-qc+180)%360-180)/w)**2)
def oval(q,rx,ry): q=np.radians(q); return 1/np.sqrt((np.cos(q)/rx)**2+(np.sin(q)/ry)**2)

ARM,LEG,THUMB={}, {}, {}
for sd,sg in SIDE.items():
    S_,E_,W_=J['upperarm_'+sd],J['forearm_'+sd],J['hand_'+sd]
    h=np.cross(norm(E_-S_),norm(W_-E_)); lat=-sg*h if np.linalg.norm(h)>0.04 else v3(sg,0.3,0)
    a=Limb([S_,E_,W_],lat,start=0.06,end=0.03); a.sg=1.0
    # b must point to the back of the elbow
    if np.dot(a.frame(np.array(UPPER))[3],E_-(S_+W_)/2)<0: a.sg=-1.0
    ARM[sd]=a; t=a.angle(thumb_side(sd),UPPER+FORE); THUMB[sd]=(t+230)%360-230
    f=FOOT_DIR[sd]; o=np.cross(v3(0,0,1),f)*sg
    l=Limb([J['thigh_'+sd],J['shin_'+sd],J['foot_'+sd]],o,start=0.20,end=0.05); l.sg=1.0
    if np.dot(l.frame(np.array(0.3))[3],-f)<0: l.sg=-1.0
    LEG[sd]=l

def arm_r(sd,q,u,muscle=None):
    """radius of the bare arm. Forearm: the thumb-side bellies, the flexors inside, the extensors behind, the ulna's edge,
    the elbow, and cords and bone at the wrist; they wind round with the hand."""
    M=MUS if muscle is None else muscle; q=np.asarray(q,float); u=np.asarray(u,float)
    t=(u-UPPER)/FORE; qt=THUMB[sd]; w=smoothstep(-0.1,0.85,t); k=BO['arms']
    qo=qt*smoothstep(0.15,0.95,t)
    rx=np.interp(t,[-1.1,-0.95,-0.7,-0.4,-0.15,0,0.12,0.3,0.55,0.8,0.93,1.05],[.040,.044,.042,.0395,.038,.0385,.040,.0395,.0335,.0262,.0268,.0275])
    ry=np.interp(t,[-1.1,-0.95,-0.7,-0.4,-0.15,0,0.12,0.3,0.55,0.8,0.93,1.05],[.040,.046,.045,.0425,.0375,.0365,.037,.0355,.0290,.0212,.0195,.0190])
    r=oval(q-qo,rx,ry)*k
    def b(qc,wd,amp,tc,tw,side=2): return amp*bumpq(q,qc,wd)*np.exp(-np.abs((t-tc)/tw)**side)
    lineB=-30+(qt+30)*w; lineE=48+(qt+90-48)*w; lineF=-160+(qt-90+160)*w; lineU=92+(qt+180-92)*w
    m=b(lineB,34,.0085,.17,.24)+b(lineE,30,.0055,.30,.26)+b(lineF,46,.0080,.25,.27)
    m=m-b((lineB+lineE)/2,13,.0030,.32,.26)-b(lineU,15,.0036,.38,.33)-b((lineB+lineF)/2,15,.0026,.36,.24)
    m=m+b(-30,42,.0100,-.80,.26)+b(270,44,.0085,-.42,.23)+b(80,48,.0075,-.55,.27)-b(10,15,.0036,-.45,.20)-b(180,16,.0036,-.45,.24)
    r=r+m*M*1.25*k
    r=r+b(90,24,.0060,-.02,.075)-b(270,34,.0030,-.01,.06)+b(178,20,.0025,-.03,.06)          # elbow, crease
    r=r+b(qt+145,30,.0042,.90,.05)+M*(b(qt-82,7,.0022,.88,.16,4)+b(qt-98,6,.0018,.86,.16,4)+b(qt+20,8,.0016,.93,.10,4))
    return r
def leg_r(sd,q,u):
    """radius of the bare leg from hip to ankle: two calf heads (the inner one lower), shin, knee-cap, ankle bones"""
    M=MUS; q=np.asarray(q,float); u=np.asarray(u,float); L1,L2=LEG[sd].len; t=np.where(u<L1,(u-L1)/L1,(u-L1)/L2)
    r=np.interp(t,[-1,-.75,-.4,-.12,0,.10,.30,.5,.7,.85,.95,1.1],[.086,.082,.068,.054,.050,.047,.0455,.040,.0305,.0272,.0285,.032])*BO['legs']
    def b(qc,wd,amp,tc,tw): return amp*bumpq(q,qc,wd)*np.exp(-((t-tc)/tw)**2)
    r=r+(b(132,44,.0125,.31,.20)+b(52,40,.0100,.26,.18)-b(92,11,.0035,.36,.14)+b(-20,40,.0040,.33,.22))*M*1.2
    r=r+b(288,16,.0030,.45,.35)+b(90,20,.0050,.90,.14)-b(45,24,.0025,.82,.14)-b(135,24,.0025,.82,.14)
    r=r+b(270,38,.0070,.0,.09)-b(90,40,.0030,.02,.07)+b(0,24,.0060,.97,.045)+b(180,24,.0060,.94,.045)
    return r
def arm_weights(sd):
    a=ARM[sd]; S_,E_,W_=J['upperarm_'+sd],J['forearm_'+sd],J['hand_'+sd]; ua,fa=norm(E_-S_),norm(W_-E_)
    def f(V,st):
        t=((V-S_)@ua)/UPPER; bis=norm(ua+fa); e=(V-E_)@bis; w=(V-W_)@fa
        sh=smoothstep(0.35,0.0,t)*0.6*(e<0); fo=smoothstep(-0.040,0.040,e); hd=smoothstep(-0.030,0.022,w)*0.8
        return {'clav_'+sd:sh*0.55,'chest':sh*0.45,'upperarm_'+sd:(1-sh)*(1-fo),'forearm_'+sd:fo*(1-hd),'hand_'+sd:fo*hd}
    return f
def leg_weights(sd,hip=True):
    H,K,A=J['thigh_'+sd],J['shin_'+sd],J['foot_'+sd]
    def f(V,st):
        z=V[:,2]; kn=smoothstep(K[2]+0.045,K[2]-0.045,z); an=smoothstep(0.125,0.070,z)
        hp=smoothstep(H[2]-0.115,H[2]+0.045,z) if hip else 0*z
        return {'hips':hp,'thigh_'+sd:(1-hp)*(1-kn),'shin_'+sd:(1-hp)*kn*(1-an),'foot_'+sd:(1-hp)*kn*an}
    return f

# ------------------------------------------------------------------ bare arms and hands
def build_arm(sd,frm=None,mirror=None):
    """the skin from `frm` metres down the arm (default: just above the elbow) to the hand"""
    a=ARM[sd]; end=UPPER+FORE+0.012; frm=UPPER-0.03 if frm is None else frm
    def ff(S,T): u=frm+(end-frm)*T; q=S*360; return a.at(q,u,arm_r(sd,q,u))
    m=(UPPER-0.03-frm)/(end-frm)
    ts=[0,0.12,0.24,0.38,0.54,0.72,0.86,0.94,1.0] if frm<UPPER+0.10 else [0,0.4,0.75,1.0]
    if m>0.02: ts=list(np.linspace(0,m,3 if m<0.3 else 4))[:-1]+[m+(1-m)*t for t in ts]
    from paint import paint_arm
    p=grid('arm'+sd,'arm',ff,lin(15),ts,arm_weights(sd),px=(128,192),closed=True,lod=((6,4),(5,3)),paint=paint_arm(sd,frm,end))
    return p
def build_hand(sd):
    W=J['hand_'+sd]; a,b,_=HAND_AXIS[sd]; th=thumb_side(sd); k=BO['hands']; arm=ST['arm_'+sd]; sp=arm['spread']
    def L(along,across,up): return W+(a*along+th*across+b*up)*k
    hw=bone('hand_'+sd)
    def fw(V,st): f=smoothstep(0.085*k,0.11*k,(V-W)@a); return {'fingers_'+sd:f,'hand_'+sd:1-f}
    def palm(S,T):
        al=np.interp(T,[0,0.2,0.5,0.8,0.93,1],[0.000,0.020,0.052,0.080,0.092,0.096])
        wd=np.interp(T,[0,0.2,0.5,0.8,0.93,1],[0.027,0.036,0.043,0.043,0.036,0.012])
        tk=np.interp(T,[0,0.2,0.5,0.8,0.93,1],[0.018,0.017,0.0145,0.0125,0.0085,0.003])
        ang=S*2*math.pi; cs,sn=np.cos(ang),np.sin(ang)
        x=np.sign(cs)*np.abs(cs)**0.7*wd; y=np.sign(sn)*np.abs(sn)**0.8*tk
        P=a*al[...,None]+th*x[...,None]+b*y[...,None]
        P=P+(-b)*(0.010*np.exp(-((al-0.035)/0.022)**2)*np.exp(-((x-0.024)/0.015)**2)*(sn<0.2))[...,None]      # ball of the thumb
        P=P+b*(0.0035*np.exp(-((al-0.085)/0.009)**2)*np.maximum(sn,0)*(0.5+0.5*np.cos(x*2*math.pi/0.0205)))[...,None]   # knuckles
        return W+P*k
    from paint import paint_hand
    grid('palm'+sd,'hand',palm,lin(13),[0,0.12,0.25,0.42,0.60,0.76,0.86,0.94,1.0],hw,px=(256,256),key='hand',closed=True,wrap_uv=(0,0.5,0,0.62),
         lod=((6,4),(4,3)),paint=paint_hand)
    fing=[(0.0295,0.088,0.069,0.0103),(0.0095,0.092,0.077,0.0106),(-0.0108,0.089,0.072,0.0100),(-0.0292,0.082,0.056,0.0088)]
    c=arm['curl']; curls=c if isinstance(c,(list,tuple)) else [c*m for m in (0.6,0.87,1.2,1.53)]
    for i,(ac,al,ln,r) in enumerate(fing):
        pts=[L(al-0.016,ac*0.92,0.0)]; p=L(al,ac,0.0); pts.append(p); ang=0.0
        for n,seg in enumerate((0.45,0.30,0.25)):
            ang+=curls[i]*(0.35 if n==0 else 0.45)*(1.0 if n<2 else 0.75)
            p=p+norm(a*math.cos(ang)-b*math.sin(ang)+th*(ac*0.9*sp))*ln*seg*k; pts.append(p)
        def rd(t,r=r):
            v=np.interp(t,[0,0.19,0.34,0.50,0.60,0.70,0.79,0.90,0.965,1],[1.06,1.14,0.93,1.03,0.86,0.91,0.84,0.82,0.55,0.12])
            return (r*v*k,r*v*0.92*k)
        tube('f%d%s'%(i,sd),'hand',pts,rd,fw,ns=7,up=tuple(b),ts=[0,0.20,0.42,0.60,0.80,0.93,1.0],key='hand',uvw=(0.5+0.125*i,0.5+0.125*(i+1),0,0.62),lod=((4,3),None))
    q=arm['thumb']      # 0 beside the hand, 1 folded across the palm
    pts=[L(0.012,0.016,-0.004),L(0.036,0.038-0.010*q,-0.010-0.008*q),L(0.060,0.052-0.024*q,-0.012-0.018*q),L(0.082,0.054-0.036*q,-0.014-0.026*q),L(0.100,0.051-0.046*q,-0.017-0.030*q)]
    tx=[0,0.25,0.5,0.65,0.76,0.9,0.965,1]
    tube('th'+sd,'hand',pts,lambda t:(np.interp(t,tx,[0.016,0.0175,0.0125,0.0128,0.0108,0.0106,0.007,0.0015])*k,np.interp(t,tx,[0.013,0.0140,0.0112,0.0114,0.0092,0.0088,0.006,0.0012])*k),
        hw,ns=8,up=tuple(b),ts=[0,0.18,0.36,0.54,0.66,0.80,0.92,0.97,1.0],key='hand',uvw=(0.0,0.5,0.64,1.0),lod=((4,3),None))
