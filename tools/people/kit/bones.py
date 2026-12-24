"""The skull and what lies on it, before any feature: solid shapes joined smoothly, in millimetres.
x to the side (one half, mirrored), y back (- is forward), z up from the level of the eyes. The middle of the ear is near y=+14.
STAGE: 'bone' skull, jaw and neck column; 'flesh' adds the muscles that shape a head; 'face' (the default) is what is built on.
Sizes come from the usual surveys of living adults: see LIVING, and `python3 tools/people/kit/skull.py <name>`, which measures ours against them."""
import os, math, numpy as np
from scipy.interpolate import RectBivariateSpline
from scipy.ndimage import gaussian_filter
from person import me
F=me.face; MAN=me.sex=='man'; STAGE=os.environ.get('CAST_STAGE','face')
# mean and spread (one standard deviation), mm: women, men
LIVING=dict(head_length=((187,6.5),(197,7)),head_breadth=((144,5.5),(152,5.5)),cheekbones=((130,5),(140,5.5)),jaw_corners=((100,6),(110,6.5)),brow_breadth=((102,4.5),(107,5)),
 chin_to_crown=((218,9),(232,9)),nose_root_to_chin=((112,6),(122,6.5)),eyes_from_crown=((0.50,0.02),(0.50,0.02)),ear_to_back=((99,6),(103,7)),neck_breadth=((101,6),(118,7)))

def ell(p,c,r):
    r=np.array(r,float); q=(p-np.array(c,float))/r; k0=np.linalg.norm(q,axis=-1); k1=np.linalg.norm(q/r,axis=-1); return k0*(k0-1)/np.maximum(k1,1e-9)
def cap(p,a,b,ra,rb=None,flat=1.0):
    """a rounded bar from a to b, thick ra at a and rb at b; flat<1 thins it across x"""
    a=np.array(a,float); b=np.array(b,float); s=np.array([1/flat,1,1]); p=p*s; a=a*s; b=b*s; ab=b-a; t=np.clip(((p-a)@ab)/(ab@ab),0,1); return np.linalg.norm(p-a-t[...,None]*ab,axis=-1)-(ra+(((ra if rb is None else rb)-ra)*t))
def join(a,b,k): h=np.clip(0.5+0.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def cut(a,b,k): h=np.clip(0.5-0.5*(a+b)/k,0,1); return a*(1-h)-b*h+k*h*(1-h)      # b taken out of a

def bone(p):
    m=1.0 if MAN else 0.0; W=F['head_wide']; L=F['head_long']; sl=F['slope']; br=F['brow']; ck=F['cheek']; jw=F['jaw']
    d=ell(p,(0,17,29),((68+1.5*m)*W,(82+1.0*m)*L,81))                                               # the brain-case
    d=join(d,ell(p,(0,46,18),(60*W,61*L,58)),18); d=join(d,ell(p,(31*W,30,46),(31*W,44,38)),26)                                                       # the back of the head
    d=join(d,ell(p,(0,-20+sl*0.5,34),(54*W,63.5-sl*0.6,60)),20)                                        # the forehead
    b0=2.0-m; d=join(d,cap(p,(0,-77+b0,15),(20,-76+b0,18),5.0+br*0.45),9); d=join(d,cap(p,(20,-76+b0-br*0.35,18),((45.5+2*m)*W,-56,13),5.2+br*0.40,4.8),10)          # brow ridge, round to the corner of the socket
    d=join(d,ell(p,(0,-40,-28),(35,42,38)),14)                                                         # the upper jaw
    d=join(d,ell(p,(0,-48,-61),(25,36.5,23)),12)                                                       # the arch of the teeth
    d=join(d,cap(p,(33,-64,-23),((51.5+3*m)*W+ck*0.6,-40,-17),8.5,8.0),10); d=join(d,cap(p,((51.5+3*m)*W+ck*0.6,-40,-17),((56+4*m)*W+ck,-14,-13),8.0,5.0),8); d=join(d,cap(p,((56+4*m)*W+ck,-14,-13),((55+4*m)*W,12,-12),5.0),8)      # cheekbone, and its bar back to the ear
    d=join(d,cap(p,((45.5+2*m)*W,-56,13),(48.5*W+2*m,-52,-14),4.6),7)                                                # outer rim of the socket
    d=cut(d,ell(p,(31,-86,-1 if STAGE=='bone' else 4.5),(18.5,(3.0 if STAGE!='bone' else 38)+F['deep'],15.0-0.6*m if STAGE=='bone' else 11.5)),7 if STAGE=='bone' else 10)                                # the socket
    g=(37.0+6.0*m)*jw; gz=-66-4*m-F['jaw_low']; cy=-F['chin']*0.6
    jawd=cap(p,(52*W,9,-20),(g,2,gz),8.0,7.6+m,0.8)                                                      # up to the hinge
    jawd=join(jawd,cap(p,(g,2,gz),(26+2.5*m,-46,-86),7.6+m,9.2,0.9),8)                                    # along the jaw
    jawd=join(jawd,cap(p,(26+2.5*m,-46,-86),(8+F['chin_wide']+2*m,-70+cy,-92.5),9.6,11.0),9)            # to the chin
    jawd=join(jawd,cap(p,(0,-71+cy,-91.5),(7+F['chin_wide']+2*m,-71+cy,-92.5),11.8+0.6*m),7)
    return join(d,jawd,9)
def neck(p):
    n=me.body['neck']; c=F['cords']; m=1.0 if MAN else 0.0; d=cap(p,(0,18-3*(1-m),-60),(0,25-4*(1-m),-200),41.5*n,43*n,1.0)
    d=join(d,cap(p,(17,56-4*(1-m),-34),(43*n,57-5*(1-m),-198),17-3*(1-m),19*n-2*(1-m)),20-4*(1-m))                                               # the back of the neck, spreading to the shoulders
    d=join(d,cap(p,(0,-16-F['apple']*0.2,-112),(0,-8,-172),13.0,11),14)                                  # the windpipe
    d=join(d,cap(p,(48,24,-44),(30*n,-3,-120),9.0,7.0+c*0.7),17-c*2); d=join(d,cap(p,(30*n,-3,-120),(10,-23,-182),7.0+c*0.7,5.5+c*0.5),17-c*2)     # the cord from behind the ear to the pit of the throat
    if F['apple']: d=join(d,ell(p,(0,-22-F['apple']*0.5,-132),(10,11,14)),12)
    return d
def flesh(p,d):
    h=F['hollow']; f=F['fat']; jw=F['jaw']; W=F['head_wide']; m=1.0 if MAN else 0.0
    d=join(d,ell(p,(46.5*W,-14,16),(16,31,36)),18)                                                     # the temple muscle
    d=join(d,ell(p,((37+5*m)*jw,-5,-36-2*m),(14.0+f,25,34+2*m)),18); d=join(d,ell(p,(44,20,-46),(11,15,28)),16)                                      # the chewing muscle and the gland before the ear: the side plane of the face
    d=join(d,ell(p,(27-h*1.5,-37+h*3.5,-43),(27+f-h*1.2,33.5+f,40)),20)                                  # the cheek
    d=join(d,ell(p,(0,-46,-65),(25,40.0,26)),16)                                                       # the ring of muscle at the mouth
    d=join(d,ell(p,(0,-24,-91),(30+f,36,13.5+f)),16)                                                    # under the chin
    return d
def solid(p):
    d=bone(p)
    if STAGE!='bone': d=flesh(p,d)
    return join(d,neck(p),20 if STAGE!='bone' else 7)

def zwarp(v): return np.interp(v,[-200,-176,-130,-109,-95,-72,-52,-38,-12,0,200],[-200,-176,-128,-102,-89,-68,-49,-35.8,-11.5,0,200])     # the plan's heights to true ones
def _rays(th,v):
    """the plan: level rays up to the brow, then fanning over the crown"""
    e=np.arcsin(np.clip((v-20)/88.0,0,0.9995)); k=np.clip((v-20)/50.0,0,1); k=k*k*(3-2*k)
    O=np.stack([0*v,10.0*k,zwarp(np.minimum(v,20.0))],-1); return O,np.stack([np.sin(th)*np.cos(e),-np.cos(th)*np.cos(e),np.sin(e)],-1)
def cast(O,D,far=150.0):
    r=np.full(O.shape[:-1],far)
    for _ in range(70): r=r-solid(np.abs((O+D*r[...,None])*[1,0,0])+(O+D*r[...,None])*[0,1,1])*0.85
    return r
_th=np.radians(np.arange(0,180.1,1.5)); _v=np.r_[np.arange(-176,107.5,1.5),108.0]
_T,_V=np.meshgrid(_th,_v); _O,_D=_rays(_T,_V); _R=cast(_O,_D)
def _smooth(R,s): return gaussian_filter(np.concatenate([R[:,:0:-1],R,R[:,-2::-1]],1),(s,s),mode='nearest')[:,R.shape[1]-1:2*R.shape[1]-1]
def _skin(R,V,s=1.0):
    """skin and fat bridge what lies under them: hollows fill a little, everything rounds; the edge of the jaw stays"""
    if STAGE=='bone': return _smooth(R,0.8*s)
    a=np.degrees(_th)[None]; g=_smooth(np.maximum(R,_smooth(R,6.0*s)*0.992),3.3*s); b=1/(1+np.exp((V-4)/3.0))/(1+np.exp((-84-V)/3.0))/(1+np.exp((a-112)/8.0)); low=1/(1+np.exp((V+84)/3.0)); return _smooth(R,1.3*s)*(1-b)*(1-low)+g*b+_smooth(R,1.7*s)*(1-b)*low
_ray=RectBivariateSpline(_v,_th,_skin(_R,_V),kx=3,ky=3)
_z2=np.arange(-176,106.1,2.0); _T2,_Z2=np.meshgrid(_th,_z2); _R2=cast(np.stack([0*_Z2,0*_Z2,_Z2],-1),np.stack([np.sin(_T2),-np.cos(_T2),0*_T2],-1))
_lev=RectBivariateSpline(_z2,_th,_skin(np.clip(_R2,3,None),_Z2,0.75),kx=1,ky=3)
def skull(th,v):
    """the point of the plan (angle, height) on the head without features"""
    th,v=np.broadcast_arrays(np.asarray(th,float),np.asarray(v,float)); O,D=_rays(th,v); return O+D*_ray.ev(np.clip(v,-176,108),np.abs(th))[...,None]
def level(th,z):
    """distance from the axis at a true height"""
    th,z=np.broadcast_arrays(np.asarray(th,float),np.asarray(z,float)); return _lev.ev(np.clip(z,-176,106),np.abs(np.angle(np.exp(1j*th))))
def measure():
    """our own head against the living, in true mm (the body's scale taken in)"""
    k=me.scale*me.body['head']; g=np.linspace(0,math.pi,721); W=F['wide']*1.05
    half=lambda z,y0,y1: max([float(level(t,z)*math.sin(t)) for t in g if y0<=-float(level(t,z))*math.cos(t)<=y1] or [0])*W
    front=max(float(level(0.0,z)) for z in range(5,40,3)); back=max(float(level(math.pi,z)) for z in range(-20,60,4)); crown=float(skull(0.0,108.0)[2]); chin=min(zz for zz in np.arange(-115,-80,0.5) if float(level(0.0,zz))>62)
    L=F['long']; chin=chin*L; j=-66-4*MAN-F['jaw_low']
    return dict(head_length=(front+back)*k,head_breadth=2*k*max(half(z,-20,70) for z in (20,30,40,50)),cheekbones=2*k*max(half(z,-60,0) for z in (-24,-18,-12)),jaw_corners=2*k*half(j,-25,8),brow_breadth=2*k*half(18,-72,-45) if STAGE=='bone' else None,chin_to_crown=(crown-chin)*k,
      nose_root_to_chin=(5-chin)*k,eyes_from_crown=crown/(crown-chin),ear_to_back=(back-14)*k,neck_breadth=2*k*half(-135,-30,60))
