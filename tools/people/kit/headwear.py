"""Hair, beards, and what goes on the head. Everything is laid out on the skull by angle and height in millimetres
(0 degrees is the face, + their left; height 0 is the eyes) and follows the head bone."""
import numpy as np, math
import head, body
from person import me
from body import grid, tube, ribbon, bone, lin, head_world, HEAD_R, v3, norm, rad
from lib import smoothstep, gauss
from body import MAN
from paint import Paint, HAIR, C, mix, fbm, noise, stitch, height_normal, metres_per_texel, patch_field, texel_st, dye, TONES, decos
H=me.hair; W=me.wear; HEAD=bone('head')
def rnd(n=0): return np.random.default_rng(me.seed*13+n)

def on_head(th,z,off,out=None):
    """a point `off` mm outside the skull"""
    th=np.asarray(th,float); z=np.asarray(z,float); zc=np.clip(z,-176,106); P=head.warp(head.skull(th,zc))
    return P+head.normal(th,zc,3.0)*np.asarray(off,float)[...,None]+np.stack([0*z,0*z,z-zc],-1)
def hang(th,z,off):
    """hair that has left the skull and falls straight, clear of the neck"""
    r=np.where(z>-40,head.radius(th,np.maximum(z,-40.0)),np.maximum(head.radius(th,-40.0+0*z)*0.96+(-40-z)*0.05,head.radius(th,np.clip(z,-176,0))+3))
    X=np.stack([(r+off)*np.sin(th),-(r+off)*np.cos(th),head.zwarp(z)],-1); return head.warp(X)

# ------------------------------------------------------------------ where hats sit and hair begins
HATS=dict(      # crown: height; taper: top against bottom; brim: width; side/front/back: how far it drops, degrees; dent; cock: (where, how wide, degrees up)
 slouch=dict(crown=92,taper=0.86,brim=78,side=16,front=4,back=20,dent=13,wave=1.0,cock=(),sit=44,tilt=9),
 round=dict(crown=84,taper=0.92,brim=62,side=6,front=2,back=8,dent=0,wave=0.5,cock=(),sit=46,tilt=8),
 tall=dict(crown=128,taper=0.74,brim=70,side=4,front=0,back=6,dent=4,wave=0.35,cock=(),sit=50,tilt=7),
 cocked=dict(crown=90,taper=0.90,brim=84,side=2,front=-4,back=4,dent=5,wave=0.35,cock=((75,42,58),(-150,45,34)),sit=50,tilt=7),
 straw=dict(crown=72,taper=0.94,brim=92,side=10,front=6,back=12,dent=0,wave=0.8,cock=(),sit=46,tilt=9))
def _hat():
    h=dict(HATS[W['hat'].get('shape','round')]); h.update(dye='felt',band='hide',lean=0.0,wear=0.5,feather=None,feather_at=100); h.update({k:v for k,v in W['hat'].items() if k!='shape'}); return h
def ring(th,h):   # height of the hat's lower edge: tipped back, or to one side (lean, + down over their left)
    return h['sit']-h['tilt']*(1-np.cos(th))-h['lean']*np.sin(th)
from scipy.interpolate import PchipInterpolator
_ce=PchipInterpolator([0,20,38,50,62,74,86,98,114,135,160,180],[71,69,60,46,24,-8,-42,-56,-52,-42,-37,-36])
def coif_edge(th):
    a=np.abs(np.degrees(th)); e=_ce(np.clip(a,0,180))
    return e+np.where(th>0,1.5,-0.5)*np.exp(-((a-45)/30)**2)*2
def hairline(th):
    a=np.abs(np.degrees(th)); l=H['line']; thin=H['style']=='thin'
    return np.interp(a,[0,22,40,55,66,75,83,95,112,140,180],[l,l+(4 if thin else 1),l+(6 if thin else -4),l-(8 if thin else 17),22,-6,-19,-20,-46,-66,-74])
def cover(th):
    """above this the head is hidden for good and needs no polygons"""
    if 'coif' in W: return coif_edge(th)+11
    if 'hat' in W: return ring(th,_hat())+12
    if 'cap' in W: return cap_edge(th)+14
    return hairline(th)+16 if H['style'] not in('none','tucked') else 999+0*th
def hidden(th,z):
    c=z>cover(th)
    if 'coif' in W: c=c|((np.abs(th)>rad(112))&(z>-22))
    elif H['style'] not in('none','tucked'): c=c|(z>hairline(th)+16)
    if {'kerchief','shift'}&set(W): c=c|(z<-137)
    elif MAN: c=c|((z<-150)&(np.abs(th)>rad(75)))      # inside the collar
    if H['style'] in('long','curled'): c=c|((np.abs(th)>rad(88))&(z>-105))
    return c

def paint_roots(col,x,z,th,P3):
    hc=HAIR[H['colour']]; strand=0.6+0.4*noise(np.stack([th*55,z*0.12,th*0],-1),1.0,5); ad=np.abs(np.degrees(th))
    sw=noise(np.stack([th*48+z*0.05,z*0.06,th*0],-1),1.0,62); g=noise(np.stack([th*110,z*0.1,th*0],-1),1.0,63)
    H_=mix(np.ones_like(col)*hc[0],hc[1],smoothstep(0.35,0.75,sw)); H_=mix(H_,hc[3],smoothstep(0.90-0.5*H['grey'],1.02-0.4*H['grey'],g)*0.8)
    if H['style'] in('tucked','none') and 'coif' in W:       # swept up under the linen
        edge=coif_edge(th)
        under=smoothstep(-13,-2,z-edge+3*(noise(P3,300,41)-0.5)+np.interp(ad,[0,40,60,90],[0,0,3,3]))
        col=mix(col,hc[1]*0.88,under*strand*smoothstep(-70,-30,z))
        nape=smoothstep(92,128,ad)*smoothstep(-84,-52,z+10*(noise(P3,260,61)-0.5)+14*smoothstep(150,110,ad))
        return mix(col,H_,nape*(0.75+0.25*smoothstep(0.3,0.6,sw))),under
    if H['style']=='none': return col,0*z
    soft=9 if H['style']=='thin' else 5
    under=smoothstep(-soft,soft*0.6,z-hairline(th)+soft*1.3*(noise(P3,330,41)-0.5)+3*(sw-0.5))
    return mix(col,H_,under*strand*(0.55 if H['style']=='thin' else 0.95)),under

# ------------------------------------------------------------------ hair
def paint_hair(thin=0.0,fade=0.30,across=130,edge=0,soft=1.0):
    """strands running along T. thin: how much scalp shows between them. fade: how softly the edge at T=edge melts into skin"""
    def f(cv,part):
        S,T=texel_st(part.rect); h0,h1,h2,h3=HAIR[H['colour']]; seed=me.seed%23; g=H['grey']
        flow=S*across+(1.6 if H['curl'] else 0.7)*np.sin(T*(4+14*H['curl'])+S*37)
        a=noise(np.stack([flow,T*2.0,0*S],-1),1.0,5+seed); b=noise(np.stack([flow*2.3,T*4.0,0*S],-1),1.0,9+seed); c=noise(np.stack([flow*0.24,T*1.1,0*S],-1),1.0,3+seed)
        col=mix(np.ones(S.shape+(3,))*h0,h1,smoothstep(0.38,0.75,a)); col=mix(col,h3,smoothstep(0.86-0.62*g,1.0-0.5*g,b)*0.85)
        col=mix(col,h2,smoothstep(0.38,0.12,a)*0.75*soft); col*=(0.80+0.42*c)[...,None]
        h=0.0016*(a-0.5)+0.0008*(b-0.5)+0.0022*(c-0.5)
        tt=T if edge==0 else 1-T
        k=np.clip((smoothstep(fade,0.02,tt+0.28*(a-0.5)+0.2*(b-0.5)) if fade>0.03 else 0)+thin*smoothstep(0.44,0.62,noise(np.stack([flow*1.4,T*1.5,0*S],-1),1.0,17+seed)),0,1)
        skin=TONES[me.skin['tone']][0]*(1-0.12*me.skin['sun']); col=mix(col,skin,k*0.85); h=h*(1-k)
        P=part.fn(S,T); dx,dy=metres_per_texel(P)
        cv.put(part.rect,np.clip(col,0,1),height_normal(h,dx,dy),np.full(S.shape,0.50),np.maximum(patch_field(part,part.ao,S,T,part.closed),np.clip(k*1.5,0,1)))
    return f
def lock(ctrl,w,name='lock',cup=0.28,shape=(0.8,1.0,0.6,0.05),n=6,close=False):
    """one shaped lock: (degrees, height, mm off the skull) from root to tip"""
    pts=[]
    for thd,z,off in ctrl:
        th=rad(thd); p=(on_head if close else hang)(np.array(th),np.array(float(z)),np.array(float(off))); pts.append(head_world(p,1.0))
    mid=rad(ctrl[1][0]); nrm=HEAD_R@np.array([math.sin(mid),-math.cos(mid),0])
    return ribbon(pts,w*1.45,tuple(nrm),name,'lock',HEAD,n=n,taper=lambda t:np.interp(t,[0,0.3,0.75,1],shape),cup=cup,cols=5,px=(128,64),key='lock',paint=paint_hair(0,0.0,17,soft=0.5))

def long_hair():
    vol=H['volume']; L=H['length']; cu=H['curl']; hat='hat' in W or 'cap' in W; sd=me.seed%7
    def fn(S,T):
        th=-math.pi+S*2*math.pi; a=np.abs(np.degrees(th)); e=np.interp(a,[0,30,48,58,68,80,180],[hairline(np.array(0.0)),hairline(np.array(rad(30))),44,12,L+34,L+12,L]); e=e+(8*np.sin(th*8+sd)-7*np.abs(np.sin(th*12+sd))**2)*smoothstep(64,80,a)
        top=np.minimum(cover(th)-7,107.0) if hat else 107.0+0*th; z=e+(top-e)*T; fall=smoothstep(56,72,a); depth=np.clip((34-z)/150,0,1.2)
        full=(vol*(0.35+1.25*np.sin(np.pi*np.clip(depth*0.72+0.14,0,1))))*fall+vol*0.35*(1-fall)*smoothstep(0,0.4,T)
        q=th*8+sd+1.5*np.sin(z*0.052+th*2); wave=cu*(6.5*np.cos(q)+5.5*np.sin(z*0.115+2.6*np.sin(th*4+sd))*(0.6+0.4*np.cos(q)))*smoothstep(24,-20,z)+(1.5+2.0*cu)*np.sin(th*17+z*0.03*cu*4)*smoothstep(0.02,0.2,T)
        off=0.4-2.0*(1-smoothstep(0,0.10,T))*(1-fall)+full*(1-0.7*hat*smoothstep(0.75,1.0,T))+wave*fall; near_=on_head(th,z,off); far=hang(th,z,off); k=smoothstep(-15,-45,z)[...,None]; return head_world(near_*(1-k)+far*k,np.ones(S.shape))
    grid('hair','hair',fn,np.r_[np.arange(0,130,7.5),130,150,180,210,230,np.arange(232.5,361,7.5)]/360,[0,0.05,0.13,0.23,0.33,0.43,0.53,0.64,0.78,1.0] if hat else [0,0.05,0.12,0.20,0.28,0.36,0.44,0.52,0.60,0.70,0.80,0.90,1.0],HEAD,px=(256,256),closed=True,lod=((11,5),(7,3)),paint=paint_hair(0,0.0,60,soft=0.8))
    r=rnd(1); n=H['locks']
    for i in range(n):
        t=(1 if i%2 else -1)*(82+94*(i//2)/max(1,(n-1)//2))+r.uniform(-3,3); z0=r.uniform(-35,10); end=L-r.uniform(2,22); c=[]
        for k,f in enumerate(np.linspace(0,1,9)): zz=z0+(end-z0)*f; d=min(1.2,max(0,(34-zz)/150)); c.append((t+cu*8*f**0.6*math.sin(f*13+i*1.3),zz,vol*(0.35+1.25*math.sin(math.pi*min(1,d*0.72+0.14)))-1.5*(f==0)+1.0+cu*4.5*f**0.6*math.sin(f*13+i*1.3+1.6)))
        lock(c,r.uniform(0.016,0.022),n=9,cup=0.40,shape=(0.20,0.9,1.0,0.04))
def build_hair():
    st=H['style']
    if st=='none': return
    if st=='tucked': return tucked()
    if st in('long','curled'): return long_hair()
    hat='hat' in W or 'cap' in W; vol=H['volume']; thin=0.75 if st=='thin' else 0.0
    a_=lambda th: np.abs(np.degrees(th))
    def shell(S,T):
        th=-math.pi+S*2*math.pi; e=hairline(th)-2; top=np.minimum(cover(th)-7,107.0) if hat else 107.0+0*th
        tip=np.abs(np.sin(th*11+1.3*np.sin(th*3+me.seed)))**1.5; e=e-(5+9*smoothstep(100,130,a_(th)))*tip*(st!='thin' or True); z=e+(top-e)*T; a=np.abs(np.degrees(th))
        full=smoothstep(0.0,0.4,T)*(0.45+0.55*smoothstep(50,120,a))*vol
        full=full*(1-0.65*hat*smoothstep(0.6,1.0,T)); lump=1.2*np.sin(th*7+me.seed)*np.sin(T*5+th*3)+0.8*np.sin(S*63)*smoothstep(0,0.5,T)
        part=-2.5*np.exp(-((np.degrees(th)-H['part'])/9)**2)*smoothstep(0.1,0.4,T)*(st!='thin')
        off=-1.4+2.1*smoothstep(0,0.10,T)+full+(lump*smoothstep(0.05,0.4,T)+part)*(0.4 if st=='thin' else 1.0)
        return head_world(on_head(th,z,off),np.ones(S.shape))
    p=grid('hair','hair',shell,lin(45),[0,0.10,0.24,0.50,1.0] if hat else [0,0.08,0.20,0.36,0.55,0.75,0.90,1.0],HEAD,px=(256,128),closed=True,
           lod=((9,3),(6,2)),paint=paint_hair(thin,0.34 if st!='thin' else 0.55))
    if p is not None and not hat: k=len(np.unique(p.st[:,0])); p.V[-k:]=p.V[-k:].mean(0)
    r=rnd(1); n=H['locks']; L=H['length']; hatz=(lambda t: float(ring(rad(t),_hat()))-4) if 'hat' in W else (lambda t: float(cap_edge(rad(t)))-4) if 'cap' in W else (lambda t: 46.0)
    if True:       # short and thin: the ends break the edge at temples and nape
        for i in range(n):
            sd=1 if i%2 else -1; t=sd*(r.uniform(66,82) if i%5==0 else r.uniform(112,178)); e=float(hairline(rad(t)))
            z0=min(e+r.uniform(18,34),hatz(t)); end=min(e-r.uniform(4,16),L+r.uniform(-8,8)) if abs(t)>100 else e-r.uniform(2,9); o=vol*0.55
            c=[(t+sd*r.uniform(-1.5,1.5)*k,z0+(end-z0)*k/3,(0.5+o,1.4+o,1.0+o*0.7,0.8+o*0.4+r.uniform(0,1.6))[k]) for k in range(4)]
            lock(c,r.uniform(0.013,0.019),n=6,shape=(0.35,1.0,0.80,0.03),cup=0.20,close=True)
    for c in H['wisps']: lock(c[1],c[0],'wisp')

def tucked():
    """a woman's hair drawn back under linen, with what has worked loose"""
    if 'coif' in W: edge=coif_edge
    else: edge=lambda th: hairline(th)+26
    def fn(S,T):
        th=np.radians(-84+168*S); e=edge(th); a=np.abs(np.degrees(th)); part=np.exp(-(np.degrees(th)/7)**2)
        depth=np.interp(a,[0,12,30,50,62,72,84],[9,14,19,17,16,15,3])
        z=e+3-(depth+3)*(1-T)+1.5*np.sin(S*47)*(T<0.3)+3*part*(1-T)
        off=-1.8+2.3*smoothstep(0,0.16,T)+5.5*smoothstep(0.05,0.65,T)+0.9*np.sin(S*63)*smoothstep(0,0.5,T)
        return head_world(on_head(th,z,off),np.ones(S.shape))
    grid('hairline','hair',fn,lin(19),[0,0.3,0.65,1.0],HEAD,px=(256,64),lod=((7,2),None),paint=paint_hair(0,0.34,130))
    for c in H['wisps']: lock(c[1],c[0],'wisp')

# ------------------------------------------------------------------ beards
def build_beard():
    b=dict(length=22,thick=8,moustache=1.0,cheeks=1.0,colour=H['colour']); b.update(W['beard'])
    from head import mouth_open_delta
    def top(th):
        a=np.abs(np.degrees(th)); return np.interp(a,[0,12,20,30,42,60,76,84],[-86,-87,-85,-74,-62,-44,-24,-12])
    def fn(S,T):
        th=np.radians(-82+164*S); a=np.abs(np.degrees(th)); t0=top(th); z1=-104-b['length']*np.exp(-(a/42)**2)-6
        z=t0+(z1-t0)*T; zc=np.maximum(z,-103)
        off=b['thick']*(smoothstep(0,0.45,T)*(0.45+0.55*np.exp(-(a/45)**2)))+0.5+1.3*np.sin(S*52+T*3)*smoothstep(0.1,0.6,T)
        P=on_head(th,zc,off)+np.stack([0*z,0*z,z-zc],-1); under=np.clip((T-0.9)/0.1,0,1)
        P[...,1]+=10*np.clip(-103-z,0,60)/40*0.35; P=P+np.stack([-P[...,0]*0.06*T,0*T,2.0*np.sin(S*61)*T],-1)
        return head_world(P,np.ones(S.shape))
    def pnt(cv,part):
        keep=H['colour']; H['colour']=b['colour']; paint_hair(0,0.30,64)(cv,part); H['colour']=keep
    p=grid('beard','hair',fn,lin(15),[0,0.12,0.30,0.52,0.76,1.0],HEAD,px=(256,128),lod=((7,3),(5,2)),paint=pnt)
    if p is not None:
        th=np.radians(-82+164*p.st[:,0]); z=top(th)+(-112-top(th))*p.st[:,1]
        p.mopen=mouth_open_delta(np.stack([head.radius(th,z)*np.sin(th),-head.radius(th,z)*np.cos(th),head.zwarp(z)],-1))*0.001@HEAD_R.T
    if b['moustache']:
        for s in (1,-1):
            c=[(s*1.5,-57.5,2),(s*9,-59,3.4),(s*17,-65,3.6),(s*24,-75,3.6),(s*27,-86,4.0)]
            pts=[head_world(on_head(np.array(rad(t)),np.array(z),np.array(o*b['moustache'])),1.0) for t,z,o in c]; nrm=HEAD_R@np.array([s*0.25,-1,0.1])
            ribbon(pts,0.0135*b['moustache'],tuple(nrm),'moustache','lock',HEAD,n=6,cup=0.30,taper=lambda t:np.interp(t,[0,0.3,0.7,1],[0.65,1.0,0.75,0.12]),px=(128,64),key='mous',paint=pnt)

# ------------------------------------------------------------------ hats and caps
_ct=PchipInterpolator([0,0.25,0.50,0.62,0.74,0.86,1],[0,0.42,0.80,0.92,0.985,1.0,0.99]); _cs=PchipInterpolator([0,0.25,0.50,0.62,0.74,0.86,1],[1,0.985,0.955,0.90,0.74,0.42,0.0])
def build_hat():
    h=_hat(); up=v3(0,math.sin(rad(h['tilt'])),math.cos(rad(h['tilt']))); vol=2.5+min(H['volume'],9)*0.45
    sd=me.seed; soft=h['wear']
    def base(th): return on_head(th,ring(th,h),0*th+vol+1.5)
    C0=head.warp(np.array([0,8.0,h['sit']-h['tilt']]))
    def crown(S,T):
        th=-math.pi+S*2*math.pi; B=base(th); t=_ct(T); s=_cs(T)*(1-(1-h['taper'])*t)
        Q=C0+(B-C0)*s[...,None]+up*(h['crown']*t)[...,None]
        x=Q[...,0]; Q=Q-up*(h['dent']*np.exp(-(x/20)**2)*smoothstep(0.55,0.85,T)*(1+0.25*np.sin(Q[...,1]*0.05)))[...,None]
        w=soft*smoothstep(0.02,0.4,T); e=norm(B-C0)
        Q=Q+e*(w*(4.0*np.sin(2*th+sd)*np.sin(T*4.2+0.6)+2.4*np.sin(3*th+T*6+sd*2))*(1-smoothstep(0.7,1,T)))[...,None]
        return head_world(Q+np.array([5.0,0,0])*(soft*np.sin(sd)*t*t)[...,None],np.ones(S.shape))
    def brim(S,T):
        th=-math.pi+S*2*math.pi; B=base(th); e=B-C0; e=e*np.array([1,1,0]); e=norm(e); q=np.interp(T,[0,0.46,0.5,0.54,1],[0,0.985,1.0,0.985,0])
        c_=np.cos(th); drop=h['side']*np.sin(th)**2+np.where(c_>0,h['front'],h['back'])*c_**2
        lift=0*th
        for at,wide,deg in h['cock']: lift=lift+deg*np.exp(-(body.pdiff(th,rad(at))/rad(wide))**4)
        drop=drop-lift+h['wave']*(5.5*np.sin(3*th+sd)+4*np.sin(5*th+sd*1.7)); w=h['brim']*(1+0.05*h['wave']*np.sin(2*th+sd))
        a=np.radians(drop)*(0.45+0.75*q); r=w*q
        P=B+e*(r*np.cos(a))[...,None]-np.array([0,0,1.0])*(r*np.sin(a))[...,None]
        n=norm(np.stack([e[...,0]*np.sin(a),e[...,1]*np.sin(a),np.cos(a)],-1)); thick=np.interp(T,[0,0.46,0.5,0.54,1],[-1.8,-1.6,0,1.6,1.8])
        return head_world(P+n*thick[...,None]+np.array([0,0,1.0])*(3.0*(1-q)**4)[...,None]*(T>0.5)[...,None],np.ones(S.shape))
    strw=h['dye']=='straw'
    def felt(part,S,T,P,col,h_,rg):
        n=fbm(P,24,131); col=mix(col,col*0.68,smoothstep(0.45,0.75,n)*0.6); col=mix(col,np.clip(col*1.45+0.03,0,1),smoothstep(0.55,0.8,fbm(P,11,132))*0.4*(0.4+soft))
        if strw:
            pl=np.sin(T*2*math.pi*(9 if part.name=='crown' else 14)); br=np.sin(S*2*math.pi*64+pl*1.6); col*=(1+0.12*pl+0.08*br)[...,None]; h_=h_+0.0012*pl+0.0004*br
        else: h_=h_+0.0010*(fbm(P,60,133)-0.5)+0.0004*noise(P,420,134)
        if part.name=='crown':
            bnd=smoothstep(0.155,0.145,T+0.006*np.sin(S*31)); bc=dye(h['band'])[0]
            col=mix(col,dye('soot')[0],np.exp(-((T-0.17)/0.05)**2)*0.35*soft+smoothstep(0.30,0.16,T+0.16*fbm(P,30,135))*0.35*soft)    # sweat come through
            col=mix(col,bc*(0.85+0.3*fbm(P,50,136))[...,None],bnd); col=mix(col,bc*0.45,np.exp(-((T-0.150)/0.006)**2)*0.8); h_=h_+0.0018*bnd
            col=mix(col,dye('earth')[1]*1.25,smoothstep(0.5,1.0,T)*smoothstep(0.45,0.7,fbm(P,26,137))*0.35*soft)
        else:
            e=np.exp(-((T-0.5)/0.016)**2); col=mix(col,np.clip(col*1.5,0,1),e*0.5*soft); col*=(1-0.30*smoothstep(0.5,0.44,T))[...,None]
            col=mix(col,dye('earth')[1]*1.2,smoothstep(0.54,0.7,T)*smoothstep(0.5,0.75,fbm(P,30,138))*0.3*soft)
        return col,h_,rg
    pt=lambda s:Paint(h['dye'],felt,weave=0.00005,rough=0.95,bake=0.8,seed=s)
    p=grid('crown','hat',crown,lin(29),[0,0.15,0.32,0.48,0.58,0.67,0.76,0.87,1.0],HEAD,px=(256,128),closed=True,lod=((9,4),(6,3)),paint=pt(31))
    if p is not None: k=len(np.unique(p.st[:,0])); p.V[-k:]=p.V[-k:].mean(0)
    grid('brim','hat',brim,lin(43),[0,0.24,0.46,0.5,0.54,0.77,1.0],HEAD,px=(256,128),closed=True,lod=((11,4),(8,3)),paint=pt(32))
    if h['feather']:
        th0=rad(h['feather_at']); q=math.copysign(1,h['feather_at']); b=on_head(np.array(th0),ring(np.array(th0),h),np.array(vol+6.0)); g=[head_world(b+np.array([x*q,y,z]),1.0) for x,y,z in ((0,-34,8),(7,-14,48),(12,22,92),(18,72,116),(24,122,100),(27,152,62))]
        def fp(part,S,T,P,col,h_,rg): r=np.sin((T*70)+np.abs(S-0.5)*26); return col*(1+0.16*r)[...,None],h_+0.0008*r,rg
        ribbon(g,0.058,(q,0.1,0.35),'feather','lock',HEAD,n=12,cols=5,cup=0.24,taper=lambda t:np.interp(t,[0,0.12,0.45,0.8,1],[0.15,0.7,1.05,1.0,0.25]),px=(64,128),paint=Paint(h['feather'],fp,bake=0))

def cap_edge(th):
    c=W['cap']; a=np.abs(np.degrees(th)); return np.interp(a,[0,30,60,90,120,150,180],[52,50,38,16,-6,-20,-26])+c.get('sit',0)-c.get('lean',0)*np.sin(th)
def build_cap():
    """a knitted cap with a rolled edge; slouch: how far the bag of it falls back, mm"""
    c=dict(dye='walnut',slouch=22,button=True); c.update(W['cap']); vol=2+min(H['volume'],9)*0.4
    def fn(S,T):
        th=-math.pi+S*2*math.pi; e=cap_edge(th); b=np.clip((T-0.24)/0.76,0,1); z=e+(107-e)*b; a=np.abs(np.degrees(th))
        roll=np.interp(T,[0,0.06,0.13,0.20,0.24,1],[1.0,6.5,9.0,6.5,3.0,3.0])
        P=on_head(th,z+np.interp(T,[0,0.06,0.13,0.20,0.24],[2,-2,5,12,8])*(T<0.24),vol+roll+c['slouch']*0.5*np.sin(np.pi*np.clip(b*0.9,0,1))**1.5*smoothstep(60,150,a)+1.4*np.sin(th*6+z*0.05)*b*(1-b)*4)
        k=smoothstep(0.35,1,b)[...,None]; return head_world(P+np.array([4.0,c['slouch'],6.0])*k,np.ones(S.shape))
    def knit(part,S,T,P,col,h,rg):
        rib=np.sin(S*2*math.pi*58); st=np.sin(T*2*math.pi*46+np.abs(rib)*2); k=T<0.24
        return col*(1+0.10*np.where(k,rib,st))[...,None],h+0.0009*np.where(k,rib,0.8*st),rg
    p=grid('cap','hat',fn,lin(33),[0,0.06,0.13,0.20,0.25,0.42,0.62,0.82,1.0],HEAD,px=(256,128),closed=True,lod=((10,5),(7,3)),paint=Paint(c['dye'],knit,rough=0.95,seed=33))
    if p is not None: k=len(np.unique(p.st[:,0])); p.V[-k:]=p.V[-k:].mean(0)

# ------------------------------------------------------------------ a woman's linen cap
def coif_pt(th,z,off):
    """cloth over the head: it bridges the ears, holds the knot of hair behind, and does not go in with the neck"""
    th=np.asarray(th,float); z=np.asarray(z,float); a=np.abs(np.degrees(th)); zc=np.clip(z,-18,106); P=on_head(th,zc,np.asarray(off,float)*0+off)
    ear=12.0*np.exp(-((a-94)/26)**2-((z+12)/34)**2)+7.0*np.exp(-((a-82)/24)**2-((z+42)/26)**2)+3.5*np.exp(-((a-45)/35)**2-((z-80)/24)**2)
    knot=30*np.exp(-((a-180)/66)**2-((z-24)/50)**2); out=ear+knot-np.maximum(-18-z,0)*0.16
    return P+np.stack([np.sin(th)*out,-np.cos(th)*out,z-zc],-1)
def build_coif():
    c=dict(dye='white',strings=(0.040,0.028)); c.update(W['coif'])
    def fn(S,T):
        th=-math.pi+S*2*math.pi; e=coif_edge(th); b=np.clip((T-0.16)/0.84,0,1); z=e+(106-e)*b; a=np.abs(np.degrees(th)); caul=smoothstep(0.30,0.55,b)
        off=7.5+5.0*caul*(0.5+0.5*smoothstep(20,90,a))+2.4*np.sin(th*19+1)*np.exp(-((b-0.40)/0.14)**2)          # pleated into the band
        off+=1.8*np.sin(th*9+z*0.07)*caul*smoothstep(1,0.7,b)+2.2*np.sin(z*0.13+a*0.02)*smoothstep(120,175,a)
        off+=3.0*np.sin(th*17)*np.exp(-((z+28)/16)**2)*smoothstep(120,160,a)                                   # gathers at the nape
        off=off+7.5*np.clip((0.34-T)/0.18,0,1)*(T>=0.16)-1.5*np.exp(-((b-0.27)/0.05)**2)                         # the turned-back front
        inner=np.clip((0.16-T)/0.16,0,1); P=np.where((inner>0)[...,None],coif_pt(th,e+4*inner,11.5-9.0*inner),coif_pt(th,z,off))
        return head_world(P,np.ones(S.shape))
    def deco(part,S,T,P,col,h,rg):
        col=mix(col,C(188,174,146),smoothstep(0.55,0.85,fbm(P,26,96))*0.35); band=(T-0.36)*0.16
        col=mix(col,C(150,138,114),stitch(band,S*0.55,0.0014,0.008)*0.8+np.exp(-(((T-0.405)*0.16)/0.002)**2)*0.35)
        col=mix(col,C(162,150,126),stitch((T-0.19)*0.14,S*0.55,0.001,0.006)*0.7)
        col*=(1-0.13*np.exp(-((T-0.40)/0.045)**2)*(0.5+0.5*np.sin(S*2*math.pi*19+1)))[...,None]
        h=h-0.001*np.exp(-(band/0.002)**2)+0.0011*np.sin(S*2*math.pi*38+3*fbm(P,30,97))*np.exp(-((T-0.45)/0.08)**2)+0.001*(fbm(P,50,98)-0.5)
        return col,h,rg
    ss=(np.r_[np.arange(-180,-100,10.0),np.arange(-100,101,9.0909),np.arange(110,181,10.0)]+180)/360
    p=grid('coif','coif',fn,ss,[0,0.10,0.16,0.22,0.30,0.38,0.48,0.58,0.68,0.78,0.87,0.94,1.0],HEAD,px=(256,256),closed=True,lod=((13,6),(8,4)),paint=Paint(c['dye'],deco,weave=0.00018,wool=False,bake=0.45,seed=11))
    k=len(np.unique(p.st[:,0])); p.V[-k:]=p.V[-k:].mean(0)
    for s,ln in ((1,c['strings'][0]),(-1,c['strings'][1])):
        th=rad(88*s); e=float(coif_edge(np.array(th))); a0=head_world(coif_pt(th,e+7,9.0),1.0); b=head_world(coif_pt(th,e-1,10.5),1.0); low=lambda d,o: head_world(hang(np.array(th*0.985),np.array(e-1-d),np.array(o)),1.0); j=b-low(0,10.5)
        ribbon([a0,b,low(ln*330,9.5)+j*0.7,low(ln*700,6.5)+j*0.35,low(ln*1080,5.0)],0.0052,(s*0.9,-0.5,0),'string','coif',HEAD,n=9,key='coif',uvw=(0.0,0.05,0.3,0.9),taper=lambda t:1+0.3*t)

def build():
    build_hair()
    for k,f in (('beard',build_beard),('coif',build_coif),('hat',build_hat),('cap',build_cap)):
        if k in W: f()
