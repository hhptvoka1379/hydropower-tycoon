"""Shift, bodice, skirt, petticoat, apron, kerchief, shawl: Joan's own clothes, with what was only hers made a setting."""
import numpy as np, math
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter
import body
from person import me
from clothes import *
from clothes import hems, loc, sleeves, bare_arms, worn
FREE=-SG       # the leg that bears no weight: its knee pushes the cloth

def neckline(phi):
    a=np.abs(np.degrees(phi)); return np.interp(a,[0,20,45,70,90,110,135,180],[1.190,1.205,1.250,1.285,1.265,1.270,1.270,1.270])
def garment_shift(dye='linen',sleeves_='rolled',ease=0.010,low=0.0,to=None,ruffle=0.0,roll=0.013):
    """the linen next to the skin: seen at the breast and as sleeves. low: metres its neck is cut down in front, baring the throat."""
    def fn(S,T):
        phi=-math.pi+S*2*math.pi; bot=neckline(phi)-0.012 if 'bodice' in W else 0.97; top=1.362-low*np.exp(-(np.degrees(phi)/42)**2); P=torso(bot+(top-bot)*T,phi,-0.0005 if 'bodice' in W else 0.004); k=smoothstep(0.80,1.0,T)[...,None]*(low<0.02); return P*(1-k)+neck_ring(phi,-138.0+0*phi,1.6)*k
    grid('chest','shift',fn,lin(25),[0,0.35,0.65,0.82,0.92,1.0] if 'bodice' in W else [0,0.2,0.4,0.6,0.8,0.92,1],torso_weights,px=(128,64) if 'bodice' in W else (256,160),closed=True,lod=((7,2),(6,2)),paint=Paint(dye,hems(lambda S,T:[(1-T)*0.1-0.008]),weave=0.00022,wool=False,bake=0,ao_min=0.9,seed=6))
    if low>0.02: breast(1.362,low)
    bare_arms(sleeves('sh',to or sleeves_,ease,dye,ruffle=ruffle,roll=roll))

def garment_bodice(dye='russet',lace='hide',lace_open=1.0,mends=()):
    """laced over the shift. lace_open: how wide the lacing gapes; 0 closes it."""
    half=lambda z: np.interp(z,[0.99,1.06,1.20],[0.006,0.012,0.024])*lace_open; zz=[1.005,1.042,1.080,1.116,1.152]
    def fn(S,T):
        phi=-math.pi+S*2*math.pi; top=neckline(phi); bot=0.985; z=bot+(top-bot)*np.clip(T/0.93,0,1); off=0.006+0.002*gauss((z-1.03)/0.02)
        off=np.where(T>0.93,0.006-(T-0.93)/0.07*0.009,off); z=np.where(T>0.93,top-(T-0.93)/0.07*0.004,z); P=torso(z,phi,off); u=np.abs(loc(P)[0])
        P[...,1]-=0.0022*np.sin((z-1.0)*150+u*60)*np.exp(-((u-0.06)/0.035)**2)*smoothstep(-0.2,0.6,np.cos(phi)); return P      # pulled by the lacing
    def dec(part,S,T,P,col,h,rg):
        x,_,z=loc(P); phi=-math.pi+S*2*math.pi; front=np.cos(phi)>0.3; ax=np.abs(x)
        col=mix(col,col*0.67,smoothstep(0.55,0.85,fbm(P,18,81))*0.4); col=mix(col,np.clip(col*1.38,0,1),smoothstep(0.55,0.8,fbm(P,30,82))*0.3+np.exp(-((ax-0.065)/0.03)**2-((z-1.18)/0.04)**2)*front*0.25)
        seam=np.zeros(S.shape)
        for a in (-150,-95,-62,-38,38,62,95,150,180,-180): seam=np.maximum(seam,np.exp(-((pdiff(phi,rad(a))*0.13)/0.0016)**2))
        col=mix(col,col*0.55,seam*0.65); h=h-0.0009*seam; col=mix(col,np.clip(col*1.6,0,1),stitch(np.abs(pdiff(phi,rad(44)))*0.13,z)*0.35)
        b=smoothstep(0.010,0.008,neckline(phi)-z); col=mix(col,col*0.51,b*0.8); h=h+b*0.0012
        if lace_open<=0: s=np.exp(-(x/0.0018)**2)*front; return mix(col,col*0.45,s*0.8),h-0.0014*s,rg
        lw=half(z); op=smoothstep(0.0012,-0.0012,ax-lw)*front                                                              # the shift behind the lacing
        sc=cloth_base(P,S,T,C(214,204,180),C(198,188,164),False,83)*(1-0.3*smoothstep(0,1,ax/lw))[...,None]; col=col*(1-op)[...,None]+sc*op[...,None]
        e=np.exp(-((ax-lw-0.0045)/0.0042)**2)*front; col=mix(col,dark(dye,0.52),e*0.75); h=h+e*0.0016-op*0.002+op*0.0006*np.sin(x*900+z*60)
        for z0 in zz:
            for s in (1,-1): col=mix(col,C(36,20,14),smoothstep(0.0045,0.003,np.hypot(x-s*(half(z0)*0.95+0.001),z-z0))*front*0.9)
        return col,h,rg
    ss=(np.array([-180,-145,-112,-90,-65,-42,-24,-8,0,8,24,42,65,90,112,145,180])+180)/360
    grid('bodice','bodice',fn,ss,[0,0.18,0.36,0.56,0.76,0.93,1.0],torso_weights,px=(256,256),closed=True,lod=((11,4),(8,3)),paint=Paint(dye,decos(dec,worn(mends)),weave=0.00026,period=4,seed=5))
    if lace_open>0:
        for i in range(len(zz)-1):
            for s in (1,-1):
                pts=[torso_front(np.array(s*half(z)*(1-2*f)*0.95),np.array(z),0.009+0.0015*(f==0.5)) for f in (0,0.5,1) for z in (zz[i]+(zz[i+1]-zz[i])*f,)]
                ribbon(pts,0.0046,(0,-1,0),'lace','lace',torso_weights,n=3,key='lace',paint=Flat(globals()['dye'](lace)[0]*0.8,0.7,0.25))

SZ=[0.085,0.30,0.55,0.75,0.86,0.93,0.98,1.015]
_hp=body.BO['hips']; _k=1+(_hp-1)*np.array([0.5,0.6,0.8,1,1,0.8,0.3,0.1])
_sa =pc(SZ,np.array([.285,.262,.232,.212,.192,.170,.146,.134])*_k)
_sbf=pc(SZ,np.array([.250,.212,.176,.160,.148,.132,.113,.106])*_k)
_sbb=pc(SZ,np.array([.268,.240,.215,.190,.168,.140,.108,.097])*_k)
SK=dict(tuck=None,hem=0.105,fold=1.3)
def _tk(): return SK['tuck']
def skirt_hem(phi):
    base=SK['hem']+0.012*np.sin(phi*3+1.0)+0.007*np.sin(phi*7+2)-0.015*gauss(pdiff(phi,math.pi)/1.2); t=_tk()
    return base+(t['lift']*np.exp(-(np.abs(pdiff(phi,rad(t['at']+18*np.sign(-t['at']))))/rad(52))**2.2) if t else 0)
def fold_warp(z,q): return q-0.09*np.sin(q*2+1.3)-0.05*np.sin(q*5+0.4)-0.22*np.clip(1.0-z,0,1)*np.sin(q*3)      # the folds wander a little
def folds(z,phi):
    """gathered at the waist, broad and deep toward the hem"""
    q=np.asarray(phi,float)+0*z
    if body.LOD==2: return 0*(q+z)
    for _ in range(12): q=q+0.7*(phi-fold_warp(z,q))
    m=np.sin(q*8+0.6); m=np.where(m>0,np.abs(m)**0.8,-np.abs(m))*(0.65+0.35*np.sin(q*3+2.0)); return 0.040*smoothstep(1.0,0.35,z)*m+0.0050*np.sin(q*24)*np.exp(-((z-0.975)/0.055)**2)
def _ring(z,phi,a,b): n=2.2; s,c=np.sin(phi),np.cos(phi); return a*np.sign(s)*np.abs(s)**(2/n),-b*np.sign(c)*np.abs(c)**(2/n)
def skirt_r(z,phi,fold=1.0,off=0.0):
    z=np.asarray(z,float); phi=np.asarray(phi,float); x,y=_ring(z,phi,_sa(z)+off,np.where(np.cos(phi)>=0,_sbf(z),_sbb(z))+off)
    f=folds(z,phi)*fold
    if 'apron' in W: f=f*(1-0.62*np.exp(-(pdiff(phi,0.05)/0.75)**4))
    f=f+0.035*np.exp(-((z-0.46)/0.20)**2)*np.exp(-(pdiff(phi,rad(28*FREE))/0.5)**2)
    if _tk():       # cloth hauled up at the hip: it bunches, and drag folds run down from the tuck
        at=_tk()['at']; g=np.sign(at); d=pdiff(phi,rad(at-14*g)); f=f+0.052*np.exp(-(d/0.75)**2)*np.exp(-((z-0.55+0.12*d*g)/0.085)**2)
        q=pdiff(phi,rad(at)); dz=np.clip(0.97-z,0,None); ang=np.arctan2(q*0.19,dz+0.02)
        f=f+0.012*np.sin(ang*13+0.7)*np.exp(-(q/1.05)**4)*smoothstep(0.02,0.20,dz)*smoothstep(0.75,0.45,dz)+0.028*np.exp(-(q/0.22)**2-((z-0.945)/0.040)**2)
    l=np.maximum(np.hypot(x,y),1e-6); return np.stack([cx(z)+x+x/l*f,cy(z)+y+y/l*f,z],-1)
def garment_skirt(dye='woad',hem=0.105,tuck=None,mends=(),mud_=0.55,px=(512,384)):
    """tuck: dict(at=degrees, lift=metres), hauled up at one side to keep it out of the wet and show what is under it."""
    SK.update(tuck=tuck,hem=hem)
    def fn(S,T):
        q=-math.pi+S*2*math.pi; hz=skirt_hem(q); z=hz+(1.012-hz)*np.clip((T-0.07)/0.93,0,1); P=skirt_r(z,fold_warp(z,q),fold=1.3); inner=np.clip((0.07-T)/0.07,0,1)
        d=norm(P-np.stack([cx(z),cy(z),z],-1)); P=P-d*(0.012*inner)[...,None]; P[...,2]+=0.016*inner; return P
    def dec(part,S,T,P,col,h,rg):
        z=P[...,2]; phi=fold_warp(z,-math.pi+S*2*math.pi); col*=(1+np.clip(folds(z,phi)*8.5,-0.34,0.17)*smoothstep(1.0,0.6,z))[...,None]
        a=phi*13+1.7*np.sin(phi*3.1+0.8)+0.8*np.sin(phi*7.3)+(fbm(P,7,56)-0.5)*1.6                                        # folds falling from the gathers: unequal, widening to the hem
        w=np.sin(a); deep=smoothstep(1.0,0.45,z)*(1-0.55*('apron' in W)*np.exp(-(pdiff(phi,0.05)/0.7)**4)); col*=(1+deep*(0.15*w-0.20*np.clip(-w,0,1)**3))[...,None]; h=h+0.006*w*deep
        g=np.sin(phi*47+2*np.sin(phi*5))*smoothstep(0.86,0.99,z); col*=(1+0.10*g)[...,None]; h=h+0.0012*g; hz=z-skirt_hem(phi)
        m=smoothstep(0.30,0.10,z+0.10*(fbm(P,22,51)-0.5)); col=mix(col,C(104,88,70),m*mud_*smoothstep(0.35,0.8,fbm(P,60,52))+smoothstep(0.035,0.004,hz)*0.8*mud_*(z<0.3))
        col=mix(col,np.clip(col*0.6+0.24,0,1),smoothstep(0.55,0.8,fbm(P,9,53))*0.22); col=mix(col,col*0.60,stitch(hz-0.022,phi*0.25)*0.8)
        if me.skin['smudge']: col=mix(col,globals()['dye'](me.skin['smudge'][0])[1],smoothstep(0.68,0.82,fbm(P,38,54))*np.exp(-((z-0.9)/0.12)**2)*np.exp(-(pdiff(phi,0.6)/0.5)**2)*0.5)
        return col,h-0.0008*stitch(hz-0.022,phi*0.25)+0.0012*(fbm(P,45,55)-0.5)*smoothstep(0.3,0.9,z)+0.0007*np.sin(phi*55+z*9)*np.exp(-((z-0.975)/0.04)**2),rg
    q=(np.arange(-40,41)*math.pi/2-0.6)/8; q=q[(q>-math.pi+0.06)&(q<math.pi-0.06)]; ss=(np.r_[-math.pi,q,math.pi]+math.pi)/(2*math.pi)          # a column on every crest, flank and trough
    grid('skirt','skirt',fn,ss,[0,0.07,0.15,0.28,0.41,0.54,0.66,0.78,0.89,0.95,1.0],hang_weights(0.90,knee=0.32),px=px,closed=True,lod=((19,6),(10,4)),even=True,paint=Paint(dye,decos(dec,worn(mends)),weave=0.0003,period=4,seed=2))
def garment_petticoat(dye='madder',hem=0.108,stripes=True,around=(-130,22)):
    """only what shows is made: around, in degrees, where the skirt is tucked up over it"""
    a0,a1=[(a+180)/360 for a in around]
    def fn(S,T):
        phi=-math.pi+S*2*math.pi; hz=hem+0.008*np.sin(phi*4+0.5)+0.015*smoothstep(0.5,1.0,np.sin(-phi)); z=hz+(0.80-hz)*np.clip((T-0.08)/0.92,0,1); k=np.interp(z,[0.1,0.45,0.8],[0.885,0.865,0.80])
        x,y=_ring(z,phi,_sa(z)*k,np.where(np.cos(phi)>=0,_sbf(z),_sbb(z))*k); f=0.012*np.sin(phi*11+1+0.5*np.sin(phi*3))*smoothstep(0.75,0.2,z)+0.028*np.exp(-((z-0.46)/0.2)**2)*np.exp(-(pdiff(phi,rad(28*FREE))/0.5)**2)
        inner=np.clip((0.08-T)/0.08,0,1); l=np.hypot(x,y); f=f-0.01*inner; return np.stack([cx(z)+x+x/l*f,cy(z)+y+y/l*f,z+0.014*inner],-1)
    def dec(part,S,T,P,col,h,rg):
        z=P[...,2]; col=mix(col,C(112,92,74),smoothstep(0.24,0.10,z)*0.6*fbm(P,40,61)); s=(np.abs(np.sin((z-0.1)*90))<0.3)*smoothstep(0.22,0.14,z)*smoothstep(0.125,0.14,z)*stripes; return mix(col,col*0.60,s*0.7),h,rg
    grid('petti','petti',fn,np.linspace(a0,a1,15),[0,0.08,0.3,0.55,0.8,1.0],hang_weights(0.90,knee=0.32),px=(256,128),lod=((6,3),(5,2)),paint=Paint(dye,dec,weave=0.00028,period=4,bake=0,seed=3))

def garment_apron(dye='tow',long=0.36,flour=0.0,patch=True,tie='tow',tie_at=48):
    """linen, tied at the waist over a skirt. flour: 0 to 1."""
    AL,AR=rad(50),rad(-42)
    def fn(S,T):
        b=np.clip((T-0.05)/0.95,0,1); u=np.clip((S-0.035)/0.93,0,1); phi=(AL+AR)/2+(u*2-1)*(AL-AR)/2*np.interp(b,[0,0.55,1],[0.92,0.96,0.80])
        hz=long+0.030*(u-0.5)+0.010*np.sin(u*9)+0.10*np.exp(-(u/0.28)**2); z=hz+(1.005-hz)*b; P=skirt_r(z,phi,fold=0.45,off=0.013+0.006*smoothstep(0.9,0.4,z)); d=norm(P-np.stack([cx(z),cy(z),z],-1))
        wr=0.0045*np.sin(u*26+2*np.sin(b*3))*smoothstep(0.5,1.0,b)+0.011*np.sin(u*13+1+1.5*b)*smoothstep(0.95,0.2,b); e=np.clip((0.035-S)/0.035,0,1)+np.clip((S-0.965)/0.035,0,1)+np.clip((0.05-T)/0.05,0,1); return P+d*(wr-0.009*np.clip(e,0,1))[...,None]
    def dec(part,S,T,P,col,h,rg):
        z=P[...,2]; x=P[...,0]; col=mix(col,col*0.80,smoothstep(0.55,0.85,fbm(P,14,71))*0.45); col=mix(col,C(128,104,76),smoothstep(0.52,0.36,z)*0.35*fbm(P,30,72))
        if flour:
            fl=np.exp(-(((x+0.07)/0.085)**2+((z-0.82)/0.10)**2))*1.3+np.exp(-(((x-0.08)/0.06)**2+((z-0.70)/0.14)**2))*0.8
            for a,b,c,d in ((-0.02,0.76,0.02,0.68),(0.01,0.77,0.045,0.70),(0.035,0.775,0.075,0.715),(-0.05,0.75,-0.02,0.665)): fl=fl+stroke(x,z,[(a,b),(c,d)],0.008)*0.9        # wiped hands
            fl=np.clip(fl*(0.25+0.75*smoothstep(0.30,0.80,fbm(P,45,73)))*(0.55+0.7*noise(P,330,76)),0,1)*0.8+0.45*smoothstep(0.70,0.88,noise(P,300,74))*smoothstep(0.5,0.9,z); col=mix(col,C(238,232,218),fl*0.85*flour); rg=rg+0.08*np.clip(fl,0,1)
        dm=np.minimum(np.minimum(S,1-S)*0.34,T*0.66); col=mix(col,col*0.66,stitch(dm-0.020,(S+T)*0.5)*0.65); col=mix(col,col*0.68,smoothstep(0.012,0.002,dm)*0.35); h=h+np.exp(-((dm-0.010)/0.009)**2)*0.0011-stitch(dm-0.020,(S+T)*0.5)*0.0006
        col*=(1+0.11*np.sin((x-0.01)/0.2*17+1+2.0*(z-0.6))*smoothstep(0.98,0.7,z))[...,None]; col*=(1-0.18*np.exp(-((z-0.985)/0.022)**2)*(0.6+0.4*np.sin(x*260)))[...,None]
        h=h+0.0009*np.exp(-((z-0.62)/0.006)**2)+0.0007*np.exp(-((x-0.01)/0.006)**2)+0.0016*(fbm(P,26,75)-0.5); return col*(1-0.07*np.exp(-((z-0.616)/0.005)**2))[...,None],h,rg         # where it was folded in the chest
    pt=mended((0.075,-0.17,0.55),size=(0.031,0.038),turn=0.12,shade=0.87) if patch else None
    grid('apron','apron',fn,[0,0.035,0.14,0.25,0.36,0.47,0.55,0.66,0.77,0.88,0.965,1.0],[0,0.05,0.16,0.28,0.40,0.52,0.64,0.76,0.87,0.95,1.0],hang_weights(0.90,knee=0.32),px=(256,256),lod=((6,6),(4,4)),push=0.0125,paint=Paint(dye,decos(dec,pt),weave=0.00028,wool=False,seed=4))
    def bf(S,T):
        phi=-math.pi+S*2*math.pi; z=0.992+0.034*T; P=skirt_r(np.minimum(z,1.012),phi,fold=0.3,off=0.017*np.sin(np.pi*np.clip(T,0.08,0.92))**0.5+0.003); P[...,2]=z-0.006*np.cos(phi); m=smoothstep(1.0,1.02,z)[...,None]; return P*(1-m)+torso(np.clip(z,0.985,1.05),phi,0.011)*m
    bd=lambda part,S,T,P,col,h,rg:(mix(mix(col,col*0.66,stitch(np.minimum(T,1-T)*0.04-0.006,S*0.9)*0.7),C(236,229,214),smoothstep(0.6,0.8,fbm(P,50,99))*0.35*flour),h,rg)
    bp=Paint(tie,bd,weave=0.0003,wool=False,bake=0,seed=12); grid('band','band',bf,lin(17),[0,0.2,0.8,1.0],torso_weights,px=(256,32),closed=True,lod=((9,2),None),paint=bp)
    a=rad(tie_at); k=skirt_r(np.array(1.002),np.array(a),fold=0.3,off=0.022)
    for dx,ln in ((0.012,0.17),(0.035,0.13)): ribbon([k]+[skirt_r(np.array(1.0-ln*f),np.array(a+dx*f*4),fold=0.45,off=0.022) for f in (0.33,0.66,1.0)],0.020,(k[0],k[1]-0.1,0),'tail','band',hang_weights(),n=6,key='band',taper=lambda t:1+0.35*t,cup=0.1)
    tube('knot','band',[k+v3(-0.016,0.002,0.001),k+v3(0,-0.004,0.002),k+v3(0.018,0.008,-0.002)],lambda t:0.003+0.011*np.sin(np.pi*np.clip(t,0.02,0.98)),bone('hips'),ns=6,nt=5,key='band')

def over_all():
    """how far out the body and its sleeves reach, by angle and height, with cloth bridging the hollows: for what is laid over the shoulders"""
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    from scipy.interpolate import RectBivariateSpline
    V=[];F=[]; n=0
    for p in PARTS:
        if p.kind in('skin','eye','lash','dark','hair','lock','coif','hat','ear','lace','hand','arm'): continue
        V+=[tuple(v) for v in p.V]; F+=[[i+n for i in f] for f in p.F]; n+=len(p.V)
    bvh=BVHTree.FromPolygons(V,F); phis=np.linspace(-math.pi,math.pi,97); zs=np.linspace(0.86,1.37,52); R0=np.zeros((52,97))
    for i,z in enumerate(zs):
        for j,p in enumerate(phis):
            d=Vector((math.sin(p),-math.cos(p),0)); o=Vector((float(cx(z)),float(cy(z)),z)); h=bvh.ray_cast(o+d*0.6,-d,0.6); R0[i,j]=(h[0]-o).length if h[0] else 0.05
    for i in range(50,-1,-1): R0[i]=np.maximum(R0[i],R0[i+1]-0.004*(zs[i]>1.0))                                         # it does not go in again under the shoulder
    G=gaussian_filter(R0,(2.0,2.4),mode=('nearest','wrap')); R=gaussian_filter(np.maximum(R0*0.985,G),(0.9,1.1),mode=('nearest','wrap')); s=RectBivariateSpline(zs,phis,R,kx=1,ky=1); return lambda z,phi: s.ev(z,phi)
def drape_weights(arm):
    def w(V,st):
        t=torso_weights(V,st); x,z=V[:,0]-cx(V[:,2]),V[:,2]; k=smoothstep(body.SH*0.62,body.SH*1.20,np.abs(x))*smoothstep(1.352,1.29,z)*arm*0.72; o={b:v*(1-k) for b,v in t.items()}
        o['upperarm_L']=k*(x>0); o['upperarm_R']=k*(x<0); lo=o.pop('hips'); o['spine']=o['spine']+lo; return o
    return w
def garment_kerchief(dye='unbleached',long=1.262,point=0.085,cross=1.125,mends=(),ease=0.0130):
    """over the shoulders, a point behind, the ends crossed on the breast and tucked in. long: its edge at the sides. cross: height where the ends meet."""
    R=over_all(); edge=lambda z: np.interp(z,[cross,cross+0.05,1.28,1.352],[-7,4,21,34])
    def fn(S,T):
        s=np.clip((S-0.02)/0.96,0,1); t=np.clip((T-0.05)/0.95,0,1); a0=s*360; a0=np.where(a0>180,360-a0,a0); low=np.interp(a0,[0,14,40,75,110,140,180],[cross,cross+0.018,long-0.045,long,long-0.006,long-0.030,long-point]); top=np.interp(a0,[0,40,90,180],[1.348,1.353,1.356,1.359])
        z=low+(top-low)*t; g=edge(z); ph=np.radians(g+s*(360-2*g)); a=np.degrees(np.minimum(ph,2*math.pi-ph)); sd=np.where(s<0.5,1.0,-1.0); p=pdiff(ph,0)
        fo=np.sin(a*0.20+(1.36-z)*58+sd)*smoothstep(1.0,0.8,t)*(0.35+0.65*smoothstep(80,20,a))+0.7*np.sin(a*0.13-(1.36-z)*40)*smoothstep(70,130,a)*(1-t)        # gathered toward the crossing, slack behind
        e=np.clip((0.02-S)/0.02,0,1)+np.clip((S-0.98)/0.02,0,1)+np.clip((0.05-T)/0.05,0,1); r=R(z,p)+ease+0.0034*fo+0.0055*(sd>0)*smoothstep(34,12,a)+0.0045*smoothstep(75,45,a)*smoothstep(0.75,0.45,t)-0.0050*np.clip(e,0,1)-0.0165*smoothstep(0.86,1.0,t)+0.005*np.exp(-((t-0.84)/0.09)**2)+0.0095*np.exp(-((a-85)/30)**2)
        P=np.stack([cx(z)+np.sin(p)*r,cy(z)-np.cos(p)*r,z],-1); k=smoothstep(0.74,1.0,t)[...,None]*0.93; return P*(1-k)+neck_ring(p,-139.0+0*p,9.0-8.0*smoothstep(0.90,1,t))*k
    def dec(part,S,T,P,col,h,rg):
        d=np.minimum(np.minimum(S,1-S)*0.95,T*0.15); col=mix(col,col*0.70,stitch(d-0.012,S*0.9+T*0.2,0.0012,0.007)*0.7); h=h+0.0009*np.exp(-((d-0.005)/0.004)**2); a=np.minimum(S,1-S)
        w=np.sin(a*95+T*9+3*fbm(P,18,88)); k=smoothstep(0.24,0.08,a); col*=(1+0.10*w*k)[...,None]; return mix(col,col*0.85,smoothstep(0.5,0.8,fbm(P,14,89))*0.4),h+0.0014*w*k,rg
    q=np.array([0,0.02,0.05,0.08,0.115,0.15,0.18,0.21,0.24,0.27,0.30,0.34,0.38,0.42,0.46,0.5]); ss=np.r_[q,(1-q[:-1])[::-1]]
    grid('kerch','kerchief',fn,ss,[0,0.05,0.18,0.32,0.46,0.60,0.74,0.87,1.0],drape_weights(1.0),px=(512,96),lod=((13,4),(9,3)),paint=Paint(dye,decos(dec,worn(mends)),weave=0.00026,wool=False,bake=0.6,ao_min=0.6,seed=8))

def garment_shawl(dye='fleece',long=1.02,point=0.12,ease=0.011,border=None,fringe=True,pin='weld',px=(512,256)):
    """Comes off in warm weather. Laid over whatever is there, sleeves and all: shoulders, upper arms, a point behind, the ends crossed
    in front and pinned. long: height of its lower edge at the sides. point: how much lower it comes behind."""
    body.LAYER='coat'; g=rad(4); R=over_all()
    def fn(S,T):
        s=np.clip((S-0.015)/0.97,0,1); t=np.clip((T-0.04)/0.96,0,1); phi=(g+s*(2*math.pi-2*g)); ph=pdiff(phi,0); a=np.abs(np.degrees(ph)); low=long-point*np.exp(-((a-180)/52)**2)+0.05*np.exp(-(a/30)**2)
        top=np.interp(a,[0,20,45,90,180],[1.262,1.300,1.350,1.360,1.366]); z=low+(top-low)*t; r=R(z,ph)+ease+0.0055*np.sin(a*0.16+z*34*np.sign(ph)+(ph>0))*smoothstep(0,0.35,t)*smoothstep(1.0,0.7,t)+0.006*np.sin(ph*11+z*9)*(1-t)
        e=np.clip((0.015-S)/0.015,0,1)+np.clip((S-0.985)/0.015,0,1)+np.clip((0.04-T)/0.04,0,1); r=r-0.007*np.clip(e,0,1)+0.007*(ph>0)*np.exp(-(a/24)**2)-0.010*smoothstep(0.86,1.0,t); return np.stack([cx(z)+np.sin(ph)*r,cy(z)-np.cos(ph)*r,z],-1)
    bc=globals()['dye'](border)[0] if border else None
    def dec(part,S,T,P,col,h,rg):
        d=np.minimum(np.minimum(S,1-S)*1.2,T*0.30); wv=np.sin(T*2*math.pi*60)*np.sin(S*2*math.pi*180); h=h+0.0005*wv; col*=(1+0.05*wv)[...,None]
        if border:
            for a,b in ((0.030,0.0045),(0.044,0.0020)): col=mix(col,bc,np.exp(-((d-a)/b)**4)*0.85)
        if fringe: k=smoothstep(0.018,0.010,d); f=np.sin((S*1.3+T*0.5)*2*math.pi*95); col*=(1-0.35*k*(f<-0.1))[...,None]; h=h+0.0012*k*f
        q=np.sin(S*34+4*fbm(P,8,201)+T*3); return mix(col*(1+0.08*q)[...,None],col*0.75,smoothstep(0.5,0.8,fbm(P,12,202))*0.4),h+0.0018*q,rg
    ss=np.r_[0,0.015,np.linspace(0.055,0.945,17),0.985,1]
    grid('shawl','coat',fn,ss,[0,0.04,0.20,0.38,0.56,0.74,0.88,1.0],drape_weights(0.85),px=px,lod=((11,5),(7,3)),push=0.006,paint=Paint(dye,decos(dec,buttons([fn(np.array(0.985),np.array(0.80))],0.008,pin) if pin else None),weave=0.00035,period=4,bake=0.8,seed=28))
    body.LAYER=''
