"""Everything worn below the neck. Each garment is one function: its shape, what it follows, and what is painted on it.
`wear=dict(shirt=dict(open=0.12), ...)` in a person's file calls garment_shirt(open=0.12), and so on, in ORDER."""
import numpy as np, math
import head, body
from person import me
from body import (J,MAN,SIDE,SG,UPPER,FORE,ARM,LEG,FOOT_DIR,ATLAS,PARTS,grid,tube,ribbon,bone,lin,rad,v3,norm,pdiff,pc,cx,cy,place,upright,torso,
 torso_front,torso_weights,hang_weights,arm_weights,leg_weights,arm_r,leg_r,bumpq,head_world)
from lib import smoothstep, gauss
from paint import Paint, Flat, C, mix, fbm, noise, stroke, stitch, cloth_base, dye, decos, mud, faded, mended, buttons, skin_tone, TONES, HAIR, texel_st, patch_field, height_normal, metres_per_texel, add_detail, surface
W=me.wear; MU=body.MUS

def loc(P): return P[...,0]-cx(P[...,2]), P[...,1]-cy(P[...,2]), P[...,2]
def hems(edges,colour=C(160,148,122)):
    """a stitched hem along each line in edges(S,T) (metres from it)"""
    def f(part,S,T,P,col,h,rg):
        for d in edges(S,T):
            col=mix(col,colour,stitch(d,(S+T)*0.2,0.0012,0.007)*0.75); h=h-0.0006*stitch(d,(S+T)*0.2,0.0012,0.007)+0.0008*np.exp(-((d+0.006)/0.005)**2)
        return mix(col,col*0.86,smoothstep(0.55,0.85,fbm(P,24,91))*0.45),h+0.0009*(fbm(P,55,92)-0.5),rg
    return f
def dark(c,k=0.55): return dye(c)[0]*k
def light(c,k=1.35): return np.clip(dye(c)[1]*k,0,1)
def worn(m):
    """the list of mends in a garment's settings: dict(at=(x,y,z), size=, shade=, away=)"""
    return decos(*[mended(**a) for a in m])

# ================================================================== sleeves, for shirts, shifts and coats
UNDER={}      # how far out the shirt sleeve reaches, for the coat sleeve that must go over it
def sleeves(name,to='long',ease=0.010,dye_='linen',px=(128,128),cuff=None,ruffle=0.0,coat=False,mends=(),wool=False,seed=7,folds=1.0,roll=0.013,deco=None):
    """to: 'high' above the elbow, 'rolled' just above it, 'pushed' bunched on the forearm, 'long' to the wrist.
    The cloth lies on the shoulder and hangs from the arm below it. ruffle: metres of fine linen falling over the hand."""
    end=dict(high=0.60*UPPER,rolled=UPPER-0.030,pushed=UPPER+0.42*FORE,long=UPPER+FORE-(0.020 if coat else 0.010))[to]; beg=-0.050
    pair=not mends
    for sd,sg in SIDE.items():
        A=ARM[sd]
        def r_(q,u,sd=sd,A=A):
            c,d,a,b=A.frame(u); n=a*np.cos(np.radians(q))[...,None]+b*np.sin(np.radians(q))[...,None]; below=np.clip(-n[...,2],-0.3,1)
            r=arm_r(sd,q,np.minimum(u,end),MU*0.75); t=(u-UPPER)/FORE
            e=ease*np.interp(u,[-0.05,0.0,0.05,0.13,0.20,UPPER,UPPER+0.10,UPPER+FORE],[0.2,0.35,0.6,0.95,1.0,0.8,1.15,0.9])
            r=r+e*(0.62+0.62*below*smoothstep(0.03,0.12,u))+0.002
            f=0.0052*np.sin(u*118+1.1*np.sin(np.radians(q)))*np.exp(-((u-UPPER)/0.055)**2)*(0.35+0.65*bumpq(q,270,75))       # the bend of the elbow
            f=f+0.0032*np.sin(np.radians(2*q)+u*42+sg)*smoothstep(0.05,0.12,u)*smoothstep(end+0.02,end-0.05,u)              # slack winding round the arm
            f=f+0.0026*np.sin(np.radians(3*q)-u*70)*smoothstep(-0.02,0.03,u)*smoothstep(0.16,0.07,u)                          # drag from the shoulder seam
            if to=='pushed': f=f+0.0085*np.abs(np.sin(u*95+0.7*np.sin(np.radians(q)+sg)))*smoothstep(end-0.13,end-0.04,u)
            if to in('rolled','high'): f=f+0.004*np.sin(u*130+1.4*np.sin(np.radians(2*q)))*smoothstep(end-0.09,end-0.02,u)
            if to=='long' and not coat: f=f+0.010*smoothstep(end-0.10,end-0.045,u)*smoothstep(end-0.018,end-0.035,u)-e*0.75*smoothstep(end-0.045,end-0.012,u)
            r=r+f*folds*min(1,ease/0.008+0.25)
            if coat and sd in UNDER:
                m=np.max([UNDER[sd](q+a,u+b) for a in(-18,0,18) for b in(-0.030,-0.012,0.012,0.030)],0)+0.0125; r=np.maximum(r,m)
            up_=np.clip(n[...,2],0,1); return r*smoothstep(-0.075,0.004,u)-0.0085*up_*smoothstep(0.085,0.0,u)
        if not coat:
            def un(q,u,r_=r_,sd=sd):
                k=0*u+1.0; r=r_(q,np.minimum(u,end))/np.maximum(k,0.05)*(u<end+0.006); a=arm_r(sd,q,np.full(np.shape(u),end),MU*0.6)+roll+0.004
                return np.maximum(r,np.where((u>end-0.050)&(u<end+0.008),a,0)) if to in('rolled','high') else r
            UNDER[sd]=un
        def fn(S,T,A=A,r_=r_):
            t=np.clip((T-0.0)/0.965,0,1); u=beg+(end-beg)*t; q=S*360; r=r_(q,u); r=np.where(T>0.965,r-(T-0.965)/0.035*0.006,r); return A.at(q,u,r)
        hi=(UPPER-beg)/(end-beg)
        ts=[0,0.10,0.19,0.28,0.38,0.52,0.68,0.84,0.965,1.0] if hi>1 else sorted([0,0.035/(end-beg),0.06/(end-beg),0.085/(end-beg),0.12/(end-beg),0.17/(end-beg),0.22/(end-beg)]+[hi-0.11,hi,hi+0.11]+[hi+(0.965-hi)*k for k in ((0.45,0.78) if to=='long' else (0.55,))]+[0.965,1.0])
        def dec(part,S,T,P,col,h,rg):
            col=mix(col,col*0.80,smoothstep(0.5,0.8,fbm(P,20,93))*0.45); w=np.sin(T*30+3*np.sin(S*12.6)+fbm(P,30,94)*5)
            col*=(1+0.07*w*smoothstep(0.35,0.8,T))[...,None]; h=h+0.0018*w*smoothstep(0.35,0.8,T)+0.0012*(fbm(P,45,95)-0.5)
            u=beg+(end-beg)*T; s=np.exp(-((u-0.012)/0.0018)**2); col=mix(col,col*0.62,s*0.6); h=h-0.0009*s              # the armhole seam
            s=np.exp(-((((S*360-172+180)%360-180)*0.0009)/0.0014)**2); col=mix(col,col*0.70,s*0.45); h=h-0.0006*s
            if coat:
                e=bumpq(S*360,90,55)*np.exp(-((u-UPPER)/0.045)**2); col=mix(col,np.clip(col*1.35+0.02,0,1),e*0.5*smoothstep(0.3,0.6,fbm(P,40,96)))      # rubbed at the elbow
            return col,h,rg
        nm=name+'sl'; k=nm if pair else nm+sd
        grid(nm+sd,'sleeve',fn,lin(12 if coat else 13),ts,arm_weights(sd),px=px,key=k,closed=True,lod=((6,5 if to in('long','pushed') else 4),(4,4 if to in('long','pushed') else 3)),
             paint=Paint(dye_,decos(dec,deco,worn(mends)),weave=0.00026 if coat else 0.00022,period=4 if coat else 3,wool=wool,bake=0.75,seed=seed))
        rolled=to in('rolled','high'); cl=0.050 if rolled else (cuff or 0)
        if cl or (to=='long' and not coat):
            if not cl: cl=0.026
            def cf(S,T,A=A,r_=r_,cl=cl):
                q=S*360
                if rolled:
                    u=end-0.046+0.050*np.interp(T,[0,0.2,0.5,0.8,1],[0,0.10,0.45,0.98,0.90]); r=arm_r(sd,q,u*0+end,MU*0.6)+np.interp(T,[0,0.2,0.5,0.8,1],[0.004,roll+0.002,roll+0.0005,roll+0.002,-0.003])
                    r=r+0.0022*np.sin(np.radians(4*q)+T*9+sg)*np.sin(np.pi*T)
                elif coat:    # turned back over the sleeve, standing off it
                    u=end+0.004-(cl+0.004)*np.interp(T,[0,0.08,0.2,0.92,1],[0.10,0,0,1,1]); r=r_(q,np.minimum(u,end))+np.interp(T,[0,0.08,0.2,0.92,1],[-0.004,0.003,0.0055,0.0115,0.004])
                else: u=end-0.024+0.026*T; r=arm_r(sd,q,u*0+end-0.01,MU*0.6)+np.interp(T,[0,0.15,0.85,1],[0.003,0.0055,0.0055,0.001])
                return A.at(q,u,r)
            def cd(part,S,T,P,col,h,rg):
                w=np.sin(T*24+2.5*np.sin(S*12.6)+fbm(P,36,97)*4) if rolled else 0*T; e=np.exp(-((T-(0.86 if coat else 0.2))/0.03)**2)
                return mix(col*(1+0.09*w)[...,None],col*0.6,e*0.35),h+0.0016*w-0.0006*e,rg
            grid(name+'cf'+sd,'sleeve',cf,lin(13),[0,0.2,0.5,0.8,1] if rolled else [0,0.08,0.2,0.92,1] if coat else [0,0.15,0.85,1],arm_weights(sd),px=(128,64),key=name+'cf',closed=True,
                 lod=((7,3),(5,2)) if rolled else ((6,3),None),paint=Paint(dye_,cd,wool=wool,bake=0.7,seed=seed+1))
        if ruffle:
            def rf(S,T,A=A):
                q=S*360; u=end-0.012+ruffle*T; w=np.sin(np.radians(q)*9+T*2+sg); return A.at(q,u,arm_r(sd,q,0*u+end)+0.004+T*(0.017+0.006*w)+0.004*bumpq(q,270,90)*T)
            def rd(part,S,T,P,col,h,rg):
                l=np.sin(S*2*math.pi*42)*np.sin(T*26); g=np.sin(S*2*math.pi*9+T*2); col*=(1+0.10*g+0.12*l*smoothstep(0.5,0.8,T))[...,None]; return col,h+0.0009*g,rg
            grid(name+'rf'+sd,'sleeve',rf,lin(22),[0,0.5,1.0],arm_weights(sd),px=(128,64),key=name+'rf',closed=True,lod=((8,2),None),paint=Paint('white',rd,wool=False,bake=0.6,seed=seed+2))
    return end
def bare_arms(end):
    """skin from where the sleeve stops; hidden wrists get none"""
    for sd in SIDE: body.build_arm(sd,frm=min(end,UPPER+FORE-0.05)-0.045)

# ================================================================== a man's shirt
def neck_ring(phi,zmm,off):
    """a point off the neck, by angle and height on the head's scale; it takes a third of the head's turn"""
    phi=np.asarray(phi,float); zmm=np.asarray(zmm,float)+0*phi; r=head.radius(phi,np.minimum(zmm,-121.0))+np.asarray(off,float)
    return head_world(np.stack([r*np.sin(phi),-r*np.cos(phi),zmm],-1),0*zmm+0.18)
def outside(P,off):
    """pushes points out of the trunk they would sink into"""
    x,y,z=loc(P); phi=np.arctan2(x,-y); 
    for _ in range(4):
        ux,uy,_z=upright(z,phi,off); phi=phi+0.8*pdiff(np.arctan2(x,-y),np.arctan2(ux,-uy))
    r0,r1=np.hypot(x,y),np.hypot(ux,uy); k=np.maximum(1,r1/np.maximum(r0,1e-6)); Q=P.copy(); Q[...,0]=cx(z)+x*k; Q[...,1]=cy(z)+y*k; return Q
def neck_weights(V,st): 
    k=smoothstep(1.330,1.385,V[:,2])*0.75; return {'neck':k,'chest':1-k}
def collar(name,dye_,gap=26,point=0.0,seed=9,px=(256,64),wool=False,deco=None,inner=0.0,reach=15.0,over=0.0085,band=False):
    """a band that stands close round the neck and turns over. band: it only stands, as on a working shirt.
    gap: degrees open at the throat; point: mm longer in front; inner: mm it stands off the neck (more than what is under it);
    reach: how far out it falls, mm; over: metres it lies off the trunk."""
    g=rad(gap); kn=[0,0.22,0.36,0.46,0.58,0.80,0.95,1]
    def fn(S,T):
        phi=g+S*(2*math.pi-2*g); f=np.exp(-((np.degrees(np.abs(pdiff(phi,0)))-gap)/32)**2); side=np.sin(phi)**2
        if band:
            z=np.interp(T,kn,[-166,-148,-134,-126,-125.5,-134,-150,-156])-5*f*smoothstep(0,0.4,T)*smoothstep(1,0.8,T); return neck_ring(phi,z,inner+np.interp(T,kn,[0.2,1.0,1.8,2.8,4.4,5.4,5.6,4.6])+0.7*np.sin(phi*6+T*4))
        z=np.interp(T,kn,[-166,-138,-124,-121,-124,-136,-146,-145])-point*f*smoothstep(0.58,1,T)+11*side*smoothstep(0.58,1,T)*(1-f)-4*f*smoothstep(0.5,0.2,T)
        off=inner+np.interp(T,kn,[0.2,1.2,2.4,4.6,6.8,reach*0.72,reach,reach-2])+0.9*np.sin(phi*7+1)*smoothstep(0.6,1,T); P=neck_ring(phi,z,off)
        Q=outside(P,over+0.0015-0.003*smoothstep(0.95,1.0,T)); k=smoothstep(0.52,0.74,T)[...,None]; return P*(1-k)+Q*k
    def d(part,S,T,P,col,h,rg):
        e=np.minimum(np.minimum(S,1-S)*0.42,(1-T)*0.09); col=mix(col,col*0.66,stitch(e-0.006,(S*0.4+T*0.1),0.0012,0.007)*0.6); h=h+0.0010*np.exp(-((e-0.002)/0.003)**2)
        col=mix(col,col*0.72,np.exp(-((T-0.40)/0.10)**2)*0.5*(0.3+me.skin['dirt'])); return col*(1+0.05*np.sin(S*40+T*5))[...,None],h+0.0008*np.sin(S*40+T*5),rg
    def faces(G,S,T): a=G-np.stack([0*G[...,0]+0.002,0*G[...,0]+cy(1.36),G[...,2]],-1); return a*np.where(T<0.41,-1.0,1.0)[...,None]      # folded: the side toward the neck is the side that shows once it falls
    grid(name,'collar',fn,np.r_[0,np.linspace(0.035,0.965,21),1],kn,neck_weights,px=px,out=faces,lod=((9,4),(5,3)),paint=Paint(dye_,decos(d,deco),wool=wool,bake=0.5,ao_min=0.45,seed=seed))
ROUND=11.5 if W.get('shirt',{}).get('cravat') else 3.5      # mm: what is already wound round the neck under a jerkin or a coat
def vee(phi,top,open_,wide=25):
    a=np.abs(np.degrees(phi)); return top-open_*np.clip(1-a/wide,0,1)**0.85
def garment_shirt(dye='linen',open=0.11,sleeves_='rolled',ease=0.010,collar_=True,point=8,cravat=None,ruffle=0.0,mends=(),px=(256,256),roll=0.013,to=None):
    """open: metres the throat stands open (0 is tied shut). sleeves_: see sleeves(). cravat: a dye, for the neat."""
    top=1.373; over='jerkin' in W; blouse=0.004 if over else 0.014
    def fn(S,T):
        phi=-math.pi+S*2*math.pi; t=np.clip(T/0.97,0,1); zt=vee(phi,top,open); z=0.955+(zt-0.955)*t
        off=0.0065+blouse*np.exp(-((z-1.030)/0.032)**2)-0.0115*smoothstep(1.010,0.988,z)
        q=phi+0.12*np.sin(z*40); deep=smoothstep(1.20,1.05,z)
        off=off+(0.0036*np.sin(q*13+1)+0.0022*np.sin(q*23+z*30))*deep*(1-0.6*over)+0.0024*np.sin(np.abs(pdiff(phi,0))*7-z*48)*smoothstep(1.12,1.24,z)*smoothstep(1.33,1.27,z)
        off=np.where(T>0.97,off-(T-0.97)/0.03*0.007,off); P=torso(z,phi,off); return P
    def dec(part,S,T,P,col,h,rg):
        x,y,z=loc(P); phi=-math.pi+S*2*math.pi; col=mix(col,col*0.82,smoothstep(0.5,0.8,fbm(P,16,93))*0.45)
        w=np.sin(phi*17+3*np.sin(z*22)+3*fbm(P,14,94)); d=smoothstep(1.24,1.04,z); col*=(1+0.07*w*d)[...,None]; h=h+0.0020*w*d+0.0011*(fbm(P,45,95)-0.5)
        zt=vee(phi,top,open); e=zt-z; fr=np.abs(np.degrees(phi))<24; col=mix(col,col*0.68,stitch(e-0.007,z,0.0012,0.007)*fr*0.7); h=h+0.0010*np.exp(-((e-0.003)/0.004)**2)
        x=phi*0.13; slit=np.exp(-(x/0.0016)**2)*(np.abs(phi)<1)*smoothstep(1.09,1.10,z)*(z<zt); col=mix(col,col*0.42,slit*0.85); h=h-0.0012*slit
        ys=np.exp(-((np.abs(x)-0.090-0.02*(z-1.3))/0.0016)**2)*smoothstep(1.25,1.26,z); col=mix(col,col*0.72,ys*0.35)
        sweat=np.exp(-(x/0.05)**2-((z-1.27)/0.06)**2)*0.25+np.exp(-((np.abs(x)-0.16)/0.03)**2-((z-1.21)/0.04)**2)*0.5; col=mix(col,col*np.array([0.80,0.76,0.66]),np.clip(sweat,0,1)*(0.3+me.skin['dirt']))
        return col,h,rg
    deg=np.array([-180,-150,-122,-98,-80,-62,-44,-25,-12,0,12,25,44,62,80,98,122,150,180])
    grid('shirt','shirt',fn,(deg+180)/360,[0,0.14,0.32,0.52,0.70,0.85,0.97,1.0],torso_weights,px=px,closed=True,lod=((10,5),(6,3)),paint=Paint(dye,decos(dec,worn(mends)),weave=0.00022,wool=False,seed=6))
    if open>0.02: breast(top,open)
    if collar_: collar('shcol',dye,gap=26 if open>0.03 else 8,point=point,band=collar_=='band')
    if cravat: neckcloth(cravat)
    return bare_arms(sleeves('sh',to or sleeves_,ease,dye,ruffle=ruffle,roll=roll))
def breast(top,open_):
    """the skin at the open throat, running up into the neck; collar-bones, and the brown the sun has made of it"""
    z0=top-open_-0.030
    def fn(S,T):
        phi=np.radians(-35+70*S); z=z0+(1.352-z0)*np.minimum(T/0.72,1); P=torso(z,phi,-0.0035); x=np.abs(loc(P)[0])
        nk=neck_ring(np.radians(-58+116*S),-172+44*np.clip((T-0.60)/0.40,0,1),-1.0); k=smoothstep(0.50,1.0,T)[...,None]
        P=P*(1-k)+nk*k; bone_=0.0055*np.exp(-((P[...,2]-(1.322+0.10*x))/0.0075)**2)*smoothstep(0.008,0.03,x)*(1-smoothstep(0.7,0.95,T)); P[...,1]-=bone_; return P
    def pnt(cv,part):
        S,T=texel_st('breast'); P,nb=surface(part,S,T,False,0.9); x,y,z=loc(P); x=x; K=me.skin; col,n2,n3=skin_tone(P,140); sun=np.clip((z-(z0+0.03))/0.10,0,1)
        col=mix(col,TONES['pale'][0],(1-sun)*0.5*(1-0.4*K['sun'])); col=mix(col,C(158,92,70),sun*K['sun']*0.45); ax=np.abs(x)
        b=np.exp(-((z-(1.322+0.10*ax))/0.008)**2)*smoothstep(0.008,0.03,ax); under=np.exp(-((z-(1.306+0.10*ax))/0.007)**2)*smoothstep(0.01,0.03,ax); pit=np.exp(-(x/0.011)**2-((z-1.330)/0.012)**2)
        mid=np.exp(-(x/0.006)**2)*smoothstep(1.30,1.27,z); col*=(1+0.10*b-0.17*under-0.25*pit-0.10*mid)[...,None]; h=0.0009*b-0.0010*under-0.0012*mid+0.00012*(n2-0.5)
        old=smoothstep(0.7,1.4,K['lines']); wr=np.abs(np.sin(z*330+6*np.sin(x*40)+3*n2)); col*=(1-0.07*old*(wr<0.25))[...,None]; h=h-0.0003*old*(wr<0.25)
        if MAN: hr=noise(P*np.array([1,1,0.35]),900,141); k=smoothstep(0.60,0.80,hr)*np.exp(-(x/0.035)**2)*smoothstep(1.315,1.27,z); col=mix(col,HAIR[me.hair['colour']][3 if me.hair['grey']>0.5 else 1],k*0.5)
        dx,dy=metres_per_texel(P); cv.put('breast',np.clip(col,0,1),add_detail(nb,height_normal(h,dx,dy)),np.full(S.shape,0.56),np.clip(0.35+0.7*patch_field(part,part.ao,S,T,False),0,1))
    grid('breast','skin',fn,lin(11),[0,0.25,0.46,0.62,0.76,0.88,1.0],torso_weights,px=(128,128),out=(0,-1,0.2),lod=((5,3),None),paint=pnt)
def neckcloth(dye_='white',length=0.13):
    """a cravat: wound round, the ends falling in front"""
    def fn(S,T):
        phi=S*2*math.pi; return neck_ring(phi,-150+44*T+3*np.sin(phi*2),np.interp(T,[0,0.2,0.5,0.8,1],[2,9,10.5,9,2])+1.4*np.sin(T*13+2*np.sin(phi)))
    def d(part,S,T,P,col,h,rg): w=np.sin(T*17+2.2*np.sin(S*6.3+1)); return col*(1+0.10*w)[...,None],h+0.0014*w,rg
    grid('ncloth','collar',fn,lin(15),[0,0.2,0.5,0.8,1.0],neck_weights,px=(256,64),closed=True,lod=((8,3),(5,2)),paint=Paint(dye_,d,wool=False,bake=0.4,seed=41))
    p0=neck_ring(np.array(0.0),-140.0,12.0); y=lambda x,z,o: torso_front(np.array(x),np.array(z),o)
    for i,(dx,ln,o) in enumerate(((0.012,length,0.026),(-0.010,length*0.82,0.031))):
        pts=[p0+v3(dx*0.2,-0.003*i,0.006),p0+v3(dx*0.6,-0.008,-0.014),y(dx,1.30,o),y(dx*1.6,1.335-ln*0.75,o-0.004),y(dx*2.1,1.335-ln,o-0.006)]
        ribbon(pts,0.030,(0,-1,0.15),'crav%d'%i,'collar',torso_weights,n=7,cup=0.16,taper=lambda t:np.interp(t,[0,0.12,0.5,1],[0.55,0.7,1.1,1.75]),px=(64,128),key='crav',lod=((2,3),None),
               paint=Paint(dye_,lambda part,S,T,P,col,h,rg:(col*(1+0.12*np.sin(S*22+T*3)-0.10*(np.sin(T*160)*np.sin(S*30)>0.3)*(T>0.72))[...,None],h+0.0012*np.sin(S*22+T*3),rg),wool=False,bake=0,seed=42))

# ================================================================== breeches, stockings, shoes, boots
KNEE=UPPER*0+LEG['L'].len[0]
def garment_breeches(dye='brown',full=1.0,below=0.050,mends=(),fly=True,ribbons=None,px=(128,256),mud_=0.25,band=None):
    """gathered to a waistband and to a band under the knee. full: how much cloth. ribbons: a dye, for loops at the knee."""
    mends=list(mends)
    for sd,sg in SIDE.items():
        A=LEG[sd]; L1=A.len[0]; u1=L1+below; u0=-0.160; H=J['thigh_'+sd]
        def fn(S,T,sg=sg,A=A,sd=sd,u1=u1):
            q=S*360; t=np.clip((T-0.03)/0.97,0,1); u=u1+(u0-u1)*t
            puff=np.interp(u1-u,[0,0.018,0.030,0.065,0.13,0.25,0.36,0.6],[0.0065,0.0085,0.0090,0.0180,0.0225,0.0190,0.0150,0.012])*np.where(u1-u>0.03,full,1)
            g=np.sin(np.radians(q)*11+sg)*0.0012*np.exp(-((u1-u-0.052)/0.026)**2)+0.0050*np.sin(np.radians(q)*3+u*17+sg)*smoothstep(0.05,0.14,u1-u)*smoothstep(0.42,0.30,u1-u)
            g=g+0.0046*np.sin(u*115+1.5*np.sin(np.radians(q)))*bumpq(q,90,60)*np.exp(-((u-L1)/0.045)**2)                       # crumpled behind the knee
            r=leg_r(sd,q,u)+puff+g*min(1,full); r=np.where(T<0.03,r-(0.03-T)/0.03*0.007,r); P=A.at(q,u,r)
            z=0.840-np.minimum(u,0.10); qq=np.where(q>270,q-360,q); inner=(qq>90); phi=np.radians(np.where(inner,0,90+np.clip(qq,-90,90)))*sg
            wz=smoothstep(0.985,0.965,z); off=0.0085+0.010*full*wz*(0.7+0.5*smoothstep(0.2,-0.8,np.cos(phi)))+(0.0030*np.sin(phi*26)*np.exp(-((z-0.955)/0.022)**2)+0.0024*np.sin(np.abs(phi)*6+z*46)*smoothstep(0.97,0.85,z))*full
            X=place(*upright(z,phi,off)); B=place(*upright(z,0*phi+math.pi,off)); F=place(*upright(z,0*phi,off)); k=np.clip((qq-90)/180,0,1)[...,None]
            X=np.where(inner[...,None],B*(1-k)+F*k,X); m=smoothstep(0.125,-0.035,u)[...,None]
            sag=0.012*full*np.exp(-((u-0.07)/0.05)**2)*bumpq(q,180,70); P=P-v3(sg,0,0)*(sag*0.4)[...,None]; P[...,2]-=sag
            return P*(1-m)+X*m
        def dec(part,S,T,P,col,h,rg,sg=sg,sd=sd,A=A,u1=u1):
            q=S*360; u=u1+(u0-u1)*T; x,y,z=loc(P); w=np.sin(np.radians(q)*5+4*fbm(P,11,161)+u*14); d=smoothstep(0,0.10,u1-u-0.03); col*=(1+0.09*w*d)[...,None]; h=h+0.0024*w*d
            o=np.exp(-((((q+180)%360-180)*0.0013)/0.0016)**2); col=mix(col,col*0.6,o*0.6); h=h-0.0010*o                    # the outer seam
            bd=smoothstep(0.024,0.022,u1-u); e=np.exp(-((u1-u-0.024)/0.0018)**2); col=mix(col,(dark(band,1.0) if band else col*0.90),bd*0.8); col=mix(col,col*0.45,e*0.75); h=h+0.0012*bd-0.0012*e
            g=np.sin(np.radians(q)*34+2*np.sin(np.radians(q)*5)); k=np.exp(-((u1-u-0.045)/0.022)**2)+np.exp(-((z-0.950)/0.022)**2)*(u<0); col*=(1+0.13*g*k)[...,None]; h=h+0.0010*g*k
            wb=smoothstep(0.972,0.975,z)*(u<0); e=np.exp(-((z-0.973)/0.0016)**2)*(u<0); col=mix(col,col*0.5,e*0.7); h=h+0.0011*wb
            if fly: f=np.exp(-((x-0.004)/0.0016)**2)*(y<0)*smoothstep(0.85,0.87,z); col=mix(col,col*0.42,f*0.8); h=h-0.0012*f; s=stitch(x-0.017,z,0.0011,0.007)*(y<0)*smoothstep(0.86,0.88,z); col=mix(col,col*0.6,s*0.5)
            rub=np.exp(-((u-L1)/0.06)**2)*bumpq(q,270,50)+0.8*np.exp(-((u+0.0)/0.07)**2)*bumpq(q,100,50); col=mix(col,np.clip(col*1.32+0.02,0,1),rub*0.45*smoothstep(0.3,0.65,fbm(P,34,162)))      # knees and seat rubbed pale
            return col,h,rg
        bt=[A.at(np.array(sg*0+12.0),np.array(u1-0.012),leg_r(sd,np.array(12.0),np.array(u1-0.012))+0.006)] ; bt+= [torso_front(np.array(0.004),np.array(zz),0.016) for zz in (0.955,0.925,0.895)] if fly else []
        own=[m for m in mends if (m['at'][0]>cx(m['at'][2]))==(sg>0)]
        ss=np.array([0,28,56,78,90,128,180,232,270,282,304,332,360])/360
        grid('breech'+sd,'breech',fn,ss,[0,0.03,0.085,0.16,0.31,0.50,0.68,0.84,1.0],leg_weights(sd),px=px,closed=True,lod=((7,6),(5,4)),
             cull=lambda v: v[2]>0.875 and abs(v[0]-cx(v[2]))<0.010,paint=Paint(dye,decos(dec,worn(own),buttons(bt,0.0058),mud(0.62,0.35*(mud_*2)) if mud_ else None),weave=0.0003,period=4,seed=15))
        if ribbons:
            c=A.at(np.array(8.0),np.array(u1-0.010),leg_r(sd,np.array(8.0),np.array(u1-0.01))+0.010)
            for i,(a,b) in enumerate(((0.020,0.016),(-0.020,0.014),(0.010,-0.034),(-0.012,-0.040))):
                f=FOOT_DIR[sd]; ribbon([c,c+f*a*0.7+v3(sg*0.008,0,b*0.7),c+f*a+v3(sg*0.004,0,b)] if i>1 else [c,c+f*a+v3(sg*0.006,0,b),c+f*a*1.3+v3(sg*0.006,0,-0.002),c],0.011,(sg,0,0),'bow%d%s'%(i,sd),'lace',bone('shin_'+sd),n=5,px=(32,32),key='bow',paint=Flat(globals()['light'](ribbons,1.0),0.6,0.15))
def garment_stockings(dye='moorit',slack=0.4,garter=None,rib=True,px=(128,192),mud_=0.4):
    """slack 0 is pulled up smooth, 1 is round the ankles. garter: a dye, tied under the knee."""
    boots='boots' in W; top=0.0 if MAN else -0.02
    for sd,sg in SIDE.items():
        A=LEG[sd]; L1,L2=A.len; beg=L1+(0.030 if MAN else -0.01); end=L1+L2+0.030
        def fn(S,T,A=A,sd=sd,sg=sg,L1=L1,L2=L2,beg=beg,end=end):
            q=S*360; u=beg+(end-beg)*T; t=(u-L1)/L2; r=leg_r(sd,q,u)+0.0022
            w=np.sin(u*165+1.3*np.sin(np.radians(q)+sg)+0.6*np.sin(np.radians(2*q))); lo=smoothstep(0.52,0.80,t)*smoothstep(1.06,0.97,t)
            return A.at(q,u,r+slack*(0.0065*np.maximum(w,-0.2)*lo+0.0040*lo+0.0022*np.sin(u*90+np.radians(q))*smoothstep(0.2,0.5,t)*smoothstep(0.8,0.6,t)))
        def dec(part,S,T,P,col,h,rg,A=A,sd=sd,beg=beg,end=end):
            q=S*360; u=beg+(end-beg)*T
            if rib: r=np.sin(S*2*math.pi*34); h=h+0.0008*r+0.0003*np.sin(T*330)*np.abs(r); col*=(1+0.08*r)[...,None]
            f=leg_r(sd,q,u); from scipy.ndimage import gaussian_filter as G; k=G(f,(1,6),mode=('nearest','wrap'))-G(f,(5,22),mode=('nearest','wrap')); col*=(1+np.clip(k*70*MU,-0.16,0.10))[...,None]
            cl=np.exp(-((((q-0+180)%360-180)*0.0009)/0.0016)**2)*smoothstep(0.55,0.62,T); return mix(col,col*0.6,cl*0.6),h,rg
        grid('stock'+sd,'stock',fn,lin(13),[0,0.14,0.28,0.44,0.62,0.80,1.0] if MAN else [0,0.25,0.5,0.8,1.0],leg_weights(sd,False),px=px,key='stock',closed=True,lod=((6,4),(4,3)) if MAN else ((5,2),(4,2)),paint=Paint(dye,decos(dec,mud(0.26,mud_)),weave=0.0002,period=3,bake=0.8,seed=13))
        if garter and MAN:
            def gf(S,T,A=A,sd=sd,L1=L1): q=S*360; u=L1+0.062+0.013*T+0.002*np.sin(np.radians(q)); return A.at(q,u,leg_r(sd,q,u)+np.interp(T,[0,0.3,0.7,1],[0.002,0.0065,0.0065,0.002]))
            grid('garter'+sd,'lace',gf,lin(9),[0,0.3,0.7,1.0],leg_weights(sd,False),px=(64,32),key='garter',closed=True,paint=Flat(globals()['dye'](garter)[0],0.8,0.12))
def foot_frame(sd):
    A=J['foot_'+sd]; f=FOOT_DIR[sd]; return v3(A[0],A[1],0),f,norm(np.cross(f,v3(0,0,1)))
def shoe_shape(sd,k,square,high):
    base,f,s=foot_frame(sd)
    def fn(S,T):
        kn=[0,0.05,0.18,0.38,0.58,0.78,0.92,0.985,1]
        al=np.interp(T,kn,[-0.062,-0.058,-0.035,0.015,0.065,0.125,0.162+0.006*square,0.174,0.176])*k; w=np.interp(T,kn,[0.001,0.030,0.040,0.040,0.046,0.044,0.034+0.007*square,0.015+0.022*square,0.001])*(0.5+0.5*k)
        hh=np.interp(T,kn,[0.050,0.082,0.095,0.096,0.072,0.050,0.040,0.031+0.004*square,0.022])*np.where(T<0.4,1+0.10*high,1); a=S*2*math.pi; c,n=np.cos(a),np.sin(a); x=np.sign(c)*np.abs(c)**0.8*w
        zz=np.where(n>=0,hh*0.42+np.abs(n)**0.8*hh*0.58,hh*0.42-np.abs(n)**0.35*hh*0.42); arch=0.006*np.exp(-((T-0.36)/0.07)**2)*(n<-0.4); return base+f*al[...,None]+s*x[...,None]+v3(0,0,1)*(zz+arch)[...,None]
    return fn
def shoe_deco(wear_=0.6):
    def f(part,S,T,P,col,h,rg):
        z=P[...,2]; sole=smoothstep(0.016,0.010,z); heel=sole*0+smoothstep(0.030,0.026,z)*(T<0.24)
        col=mix(col,col*0.5,np.clip(sole+heel,0,1)); col=mix(col,np.clip(col*1.7,0,1),smoothstep(0.55,0.8,fbm(P,70,101))*0.45*(1-sole)*wear_)
        col=mix(col,dye('earth')[1]*1.35,(smoothstep(0.75,1.0,T)*0.3*fbm(P,120,102)+smoothstep(0.035,0.015,z)*0.45*smoothstep(0.3,0.6,fbm(P,60,105)))*wear_); w=np.exp(-((z-0.017)/0.002)**2); col=mix(col,np.clip(col*1.6,0,1),w*0.5)
        c=np.exp(-((T-0.62)/0.07)**2)*np.sin(T*230+4*fbm(P,60,103)); seam=np.exp(-((T-0.30)/0.006)**2)*(z>0.018); col=mix(col,col*0.5,seam*0.7)
        return col*(1+0.08*c)[...,None],h+0.0007*c+0.001*w+0.0005*(fbm(P,160,104)-0.5)-0.0008*seam,rg-0.12*(1-wear_)
    return f
def garment_shoes(dye='hide',size=None,square=0.0,buckle=None,heel=0.0,wear=0.6,tie='leather'):
    """latchet shoes: a strap over the tongue, tied, or with a buckle (a dye for the metal). square: toes, for the fashionable."""
    k=size or (1.10 if MAN else 1.0)
    for sd in SIDE:
        base,f,s=foot_frame(sd); wf=bone('foot_'+sd)
        grid('shoe'+sd,'shoe',shoe_shape(sd,k,square,0.0),lin(9),[0,0.05,0.22,0.42,0.62,0.80,0.92,0.985,1.0],wf,px=(256,128),key='shoe',closed=True,lod=((6,5),(4,3)),paint=Paint(dye,shoe_deco(wear),weave=0.00006,rough=0.55,bake=0,seed=14))
        fl=Flat(globals()['dye'](dye)[0]*0.92,0.55,0.2); q=lambda a,b,z:(base+f*a*k+s*b*(0.5+0.5*k)+v3(0,0,z))
        ribbon([q(0.040,-0.047,0.030),q(0.038,-0.030,0.088),q(0.038,0,0.101),q(0.038,0.030,0.088),q(0.040,0.047,0.030)],0.022,(f[0],f[1],0.0),'latch'+sd,'strap',wf,n=6,px=(64,64),key='strap',paint=fl)
        ribbon([q(0.047,0,0.092),q(0.068,0,0.093),q(0.090,0,0.076)],0.040,(0,0,1),'tongue'+sd,'strap',wf,n=4,taper=lambda t:1-0.25*t,cup=0.12,px=(64,64),key='strap',paint=fl)
        if buckle: ribbon([q(0.041,-0.016,0.106),q(0.041,0,0.110),q(0.041,0.016,0.106)],0.022,(f[0]*0.4,f[1]*0.4,1),'buckle'+sd,'lace',wf,n=3,px=(32,32),key='buckle',paint=Flat(globals()['dye'](buckle)[1],0.35,0.2))
        else:
            for m in (1,-1): ribbon([q(0.038,0,0.103),q(0.050,m*0.020,0.108),q(0.052,m*0.042,0.080)],0.006,(0,0,1),'sbow'+sd,'strap',wf,n=4,px=(64,64),key='strap',paint=fl)
def garment_boots(dye='hide',size=None,high=0.62,turn=0.05,ease=0.010,square=0.2,wear=0.7,px=(128,192)):
    """high: up the shin, 1 is the knee. turn: metres of top folded down."""
    k=size or (1.12 if MAN else 1.02)
    for sd,sg in SIDE.items():
        grid('shoe'+sd,'shoe',shoe_shape(sd,k,square,1.0),lin(9),[0,0.05,0.2,0.4,0.6,0.78,0.92,1.0],bone('foot_'+sd),px=(256,128),key='shoe',closed=True,lod=((6,5),(4,3)),paint=Paint(dye,shoe_deco(wear),weave=0.00006,rough=0.55,bake=0,seed=14))
        A=LEG[sd]; L1,L2=A.len; top=L1+L2*(1-high)
        def fn(S,T,A=A,sd=sd,L1=L1,L2=L2,top=top,sg=sg):
            q=S*360; tn=turn/(L1+L2+0.03-top+turn); d=np.where(T<tn,turn*(1-T/tn),(T-tn)*(L1+L2+0.03-top)/(1-tn)); u=top+d
            r=leg_r(sd,q,u*0.6+0.4*(L1+L2*0.45))+ease+0.0045*np.sin(u*120+1.4*np.sin(np.radians(q)+sg))*smoothstep(L1+L2*0.45,L1+L2*0.72,u)+np.where(T<tn,0.0085+0.004*(1-T/tn),0)
            return A.at(q,u,r)
        tn=turn/(L1+L2+0.03-top+turn)
        def dec(part,S,T,P,col,h,rg):
            e=np.exp(-((T-tn)/0.012)**2); col=mix(col,np.clip(col*1.5,0,1),(T<tn)*0.30+0.3*e); s=np.exp(-((((S*360-90+180)%360-180)*0.001)/0.0016)**2)*(T>tn); col=mix(col,col*0.5,s*0.7)
            w=np.sin(T*70+3*np.sin(S*6.3)+5*fbm(P,30,163))*smoothstep(0.5,0.8,T); return mix(col*(1+0.10*w)[...,None],np.clip(col*1.6,0,1),smoothstep(0.55,0.8,fbm(P,60,164))*0.35*wear),h+0.0012*w-0.0008*s,rg
        grid('boot'+sd,'shoe',fn,lin(11),[0,tn*0.5,tn]+[tn+(1-tn)*a for a in (0.2,0.42,0.62,0.78,0.9,1.0)],leg_weights(sd,False),px=px,key='boot',closed=True,lod=((6,5),(4,3)),paint=Paint(dye,decos(dec,mud(0.30,0.6)),weave=0.00006,rough=0.58,bake=0.8,seed=16))

# ================================================================== over the shirt
HIP=dict(a=0.16,f=0.12,b=0.20)
def column(z,phi,off,flare=1.0):
    """the trunk, going on below the hips as hanging cloth: what coats, jerkins and aprons are cut to"""
    z=np.asarray(z,float); phi=np.asarray(phi,float); zc=np.maximum(z,0.86); d=np.maximum(0.86-z,0)*flare; x,y,_=upright(zc,phi,off)
    s,c=np.sin(phi),np.cos(phi); x=x+np.sign(s)*np.abs(s)**0.8*d*HIP['a']; y=y-np.sign(c)*np.abs(c)**0.8*d*np.where(c>0,HIP['f'],HIP['b']); return place(x,y,z)
def gap_phi(z,w): 
    """the angle at which the front edge stands w metres from the middle"""
    a=body._ta(np.maximum(z,0.86)); return np.arcsin(np.clip(np.clip(w,0,None)/a,0,0.98)**1.25)
def front_edge(open_): return lambda z: np.interp(z,[0.45,0.80,1.00,1.15,1.30],[open_[3],open_[2],open_[1],open_[0],open_[0]*1.1])
def garment_jerkin(dye='leather',long=0.90,open=(0.0,0.0,0.004,0.02),neck=0.10,buttons_='hide',n=9,off=0.0150,lace=False,binding=None,mends=(),px=(256,256),wear=0.5,flare=1.0,leather=None):
    """a sleeveless jerkin or waistcoat. long: height of its lower edge. open: half the gap at chest, waist, hip, hem (metres). neck: depth of the V."""
    g=front_edge(open); shut=max(open[:2])<0.006; leather=(dye in('leather','buff','hide')) if leather is None else leather
    top=lambda a: np.interp(a,[0,24,44,62,76,90,104,118,140,180],[1.356-neck,1.358-neck*0.35,1.364,1.350,1.300,1.262,1.300,1.350,1.370,1.371])
    def fn(S,T):
        s=np.clip((S-0.022)/0.956,0,1); t=np.clip((T-0.03)/0.94,0,1); z=long+(1.30-long)*t; p0=gap_phi(z,g(z)); phi=p0+s*(2*math.pi-2*p0); zt=top(np.abs(np.degrees(pdiff(phi,0)))); z=long+(zt-long)*t
        o=off+0.004*np.exp(-((z-0.99)/0.03)**2)+0.0165*smoothstep(1.0,0.94,z)+0.0045*smoothstep(1.24,1.30,z)+0.0022*np.sin(phi*9+z*26)*smoothstep(1.16,1.05,z)*(0.3 if leather else 1)
        e=np.clip((0.022-S)/0.022,0,1)+np.clip((S-0.978)/0.022,0,1)+np.clip((0.03-T)/0.03,0,1)+np.clip((T-0.97)/0.03,0,1); return column(z,phi,o-0.007*np.clip(e,0,1)+(0.0035*(S>0.5) if shut else 0),flare)
    def dec(part,S,T,P,col,h,rg):
        x,y,z=loc(P); phi=S*2*math.pi; sd=np.minimum(S,1-S)*0.95; e=np.minimum(np.minimum(sd-0.021,(T-0.03)*0.4),(0.97-T)*0.4); bc=dark(binding,1.0) if binding else col*0.62
        b=smoothstep(0.0095,0.0075,e); col=mix(col,bc,b*(0.85 if binding else 0.30)); h=h+0.0010*b; col=mix(col,col*0.55,stitch(e-0.0115,S+T,0.0011,0.006)*0.7)
        for a in (-108,-64,64,108): s=np.exp(-((pdiff(phi,rad(a))*0.15)/0.0016)**2); col=mix(col,col*0.55,s*0.7); h=h-0.0010*s
        s=np.exp(-((pdiff(phi,math.pi)*0.12)/0.0016)**2); col=mix(col,col*0.55,s*0.7); h=h-0.0010*s
        if leather:
            cr=np.abs(noise(P,95,171)-0.5); col=mix(col,np.clip(col*1.6,0,1),smoothstep(0.05,0.0,cr)*0.35*wear+smoothstep(0.55,0.85,fbm(P,16,172))*0.30*wear); h=h-0.0005*smoothstep(0.05,0,cr)+0.0004*(fbm(P,190,173)-0.5); rg=rg-0.28
        col=mix(col,col*0.62,smoothstep(0.5,0.8,fbm(P,13,174))*0.35*wear); return col,h,rg
    bs=[]
    if buttons_: bs=[column(np.array(z),np.array(gap_phi(np.array(z),g(z)+0.010)),off+0.002,flare) for z in np.linspace(1.340-neck,max(long+0.03,0.93),n)]
    deg=np.array([0,25,44,62,80,98,122,150,180]); ss=np.r_[deg,(360-deg[:-1])[::-1]]/360; ss=np.r_[0,0.022,(0.022+0.956*ss)[1:-1],0.978,1]
    grid('jerkin','jerkin',fn,ss,[0,0.03,0.19,0.38,0.57,0.77,0.97,1.0],hang_weights(0.97,0.93,0.73),px=px,lod=((11,5),(7,3)),paint=Paint(dye,decos(dec,worn(mends),buttons(bs,0.0062,buttons_ or 'hide',(-1,0,0))),weave=0.00006 if leather else 0.0003,period=4,rough=0.9,seed=18))
def garment_coat(dye='ochre',long=0.62,flare=1.0,open=(0.055,0.070,0.085,0.12),buttons_='hide',n=8,cuff=0.0,collar_=0.0,off=0.0,pockets=0.80,sleeves_='long',ease=0.019,
                 mends=(),elbows=(),faded_=0.5,mud_=0.4,trim=None,vents=True,px=(512,256),lapel=0.0):
    """Comes off in warm weather. long: height of the hem. open: half the gap at chest, waist, hip and hem. cuff: metres turned back.
    collar_: 0 none, 1 an ordinary turned one. trim: a dye for edges and buttonholes. elbows: patches on the sleeves."""
    body.LAYER='coat'; base=0.0195+off+(0.0150 if "jerkin" in W else 0); g=front_edge(open)
    top=lambda a: np.interp(a,[0,30,50,75,100,130,180],[1.318,1.332,1.358,1.369,1.371,1.372,1.373])
    def fn(S,T):
        s=np.clip((S-0.018)/0.964,0,1); t=np.clip((T-0.025)/0.955,0,1); z=long+(1.35-long)*t; p0=gap_phi(z,g(z)); phi=p0+s*(2*math.pi-2*p0); zt=top(np.abs(np.degrees(pdiff(phi,0)))); z=long+(zt-long)*t; a=np.abs(np.degrees(pdiff(phi,0)))
        o=base+0.0125*np.exp(-((z-1.02)/0.05)**2)+0.010*smoothstep(1.0,0.93,z); low=smoothstep(0.98,0.68,z)
        o=o+0.013*low*np.sin(phi*7+1.2*np.sin(phi*2+1)+me.seed)*(0.5+0.5*smoothstep(50,110,a))+0.0032*np.sin(phi*11+z*24)*smoothstep(1.20,1.05,z)*(1-low)
        o=o+0.0040*np.sin(a*0.11-z*62)*np.exp(-((a-92)/34)**2-((z-1.20)/0.07)**2)                                         # pulls from the armhole
        o=o+0.010*low*np.exp(-((a-16)/16)**2)                                                                               # the front skirts swing out
        e=np.clip((0.018-S)/0.018,0,1)+np.clip((S-0.982)/0.018,0,1)+np.clip((0.025-T)/0.025,0,1)+np.clip((T-0.98)/0.02,0,1)
        P=column(z,phi,o-0.0085*np.clip(e,0,1),flare); P[...,2]+=0.012*np.clip((0.025-T)/0.025,0,1)+0.008*np.sin(phi*3+me.seed)*smoothstep(0.35,0,T); return P
    def dec(part,S,T,P,col,h,rg):
        x,y,z=loc(P); phi=S*2*math.pi; sd=np.minimum(S,1-S)*1.15; e=np.minimum(np.minimum(sd-0.020,(T-0.025)*0.7),(0.98-T)*0.7); tc=dark(trim,1.0) if trim else col*0.58
        b=smoothstep(0.0085,0.0065,e); col=mix(col,tc,b*(0.9 if trim else 0.25)); h=h+0.0012*b; col=mix(col,col*0.55,stitch(e-0.0125,S*1.2+T*0.8,0.0013,0.009)*0.75); h=h-0.0006*stitch(e-0.0125,S*1.2+T*0.8,0.0013,0.009)
        for a in (92,-92,180): 
            s=np.exp(-((pdiff(phi,rad(a))*0.17)/0.0018)**2); col=mix(col,col*0.5,s*0.75); h=h-0.0012*s
            if vents: v=np.exp(-((pdiff(phi,rad(a))*0.20)/0.0032)**2)*smoothstep(0.90,0.88,z); col=mix(col,col*0.30,v*0.85); h=h-0.0022*v
        if pockets:
            for sx in (1,-1):
                u=np.abs(pdiff(phi,rad(52*sx)))*0.18; w=z-pockets-0.10*pdiff(phi,rad(52*sx))*sx*0.18; ins=(u<0.050)&(w<0.004)&(w>-0.036); ed=np.exp(-(np.maximum(u-0.050,np.maximum(w-0.004,-0.036-w))/0.0020)**2)
                h=h+ins*0.0016; col=mix(col,col*0.45,ed*0.75); col=mix(col,col*0.55,stitch(np.maximum(u-0.044,np.maximum(w+0.002,-0.030-w)),u+w,0.0011,0.007)*ins*0.6); col*=(1-0.22*np.exp(-((w+0.042)/0.006)**2)*(u<0.052))[...,None]
        w=np.sin(phi*19+3*np.sin(phi*4)+4*fbm(P,9,181)); d=smoothstep(0.95,0.68,z); col*=(1+0.09*w*d)[...,None]; h=h+0.0022*w*d
        col=mix(col,col*0.70,smoothstep(0.48,0.8,fbm(P,10,182))*0.40); r=smoothstep(0.03,0.0,sd-0.02)*smoothstep(0.3,0.6,fbm(P,40,183)); return mix(col,np.clip(col*1.25,0,1),r*0.35),h,rg
    bs=[]
    if buttons_: 
        for sx in (1,-1): bs+=[column(np.array(z),np.array(sx*gap_phi(np.array(z),g(z)+0.012)),base+0.004,flare) for z in np.linspace(1.285,0.93,n)]
    p0=math.degrees(float(gap_phi(np.array(1.24),g(1.24)))); deg=np.array([p0,44,62,80,98,122,150,180.0]); ss=(np.r_[deg,(360-deg[:-1])[::-1]]-p0)/(360-2*p0); ss=np.r_[0,0.018,(0.018+0.964*ss)[1:-1],0.982,1]      # the same columns as the shirt under it, so neither cuts through the other
    k=(1.02-long)/(1.34-long); ts=[0,0.025]+[0.025+0.955*a for a in (k*0.33,k*0.66,k,k+(1-k)*0.26,k+(1-k)*0.50,k+(1-k)*0.70,k+(1-k)*0.86)]+[0.98,1]
    grid('coat','coat',fn,ss,ts,hang_weights(0.97,0.93,0.73),px=px,lod=((11,6),(7,4)),push=0.004,paint=Paint(dye,decos(dec,worn(mends),faded(faded_),mud(long+0.16,mud_) if mud_ else None,buttons(bs,0.0066,buttons_ or 'hide',(-1,0,0)) if bs else None),weave=0.0003,period=4,seed=21))
    if collar_: collar('cocol',dye,gap=32,point=9,inner=ROUND+4.0,reach=17+14*(collar_-1),over=base+0.0050,wool=True,deco=lambda part,S,T,P,col,h,rg:(col*0.93,h,rg),seed=24)
    sleeves('co',sleeves_,ease,dye,px=(128,256),cuff=cuff or None,coat=True,wool=True,mends=elbows,seed=22,deco=faded(faded_))
    body.LAYER=''
def garment_leather_apron(dye='buff',long=0.44,bib=0.0,wide=72,off=0.030,tie='hide',wear=0.7,px=(256,256)):
    """a workman's apron, tied at the waist. bib: metres it rises over the chest."""
    top=1.000+bib
    def fn(S,T):
        t=np.clip((T-0.03)/0.97,0,1); z=long+(top-long)*t; wd=np.interp(z,[long,0.80,1.0,1.02,top+0.001],[wide*0.92,wide,wide*0.86,wide*(0.72 if bib else 0.86),30 if bib else wide*0.86]); s=np.clip((S-0.025)/0.95,0,1)*2-1; phi=np.radians(s*wd)
        o=off+0.010*smoothstep(0.98,0.88,z)-0.010*smoothstep(1.02,1.12,z)+0.006*np.sin(s*5+z*6+1)*smoothstep(0.95,0.6,z); e=np.clip((0.025-S)/0.025,0,1)+np.clip((S-0.975)/0.025,0,1)+np.clip((0.03-T)/0.03,0,1); return column(z,phi,o-0.006*np.clip(e,0,1),0.75)
    def dec(part,S,T,P,col,h,rg):
        z=P[...,2]; cr=np.abs(noise(P,60,191)-0.5); col=mix(col,col*0.55,smoothstep(0.45,0.8,fbm(P,14,192))*0.5*wear+smoothstep(0.035,0,cr)*0.3); col=mix(col,np.clip(col*1.5,0,1),smoothstep(0.6,0.85,fbm(P,40,193))*0.3*wear)
        sc=np.zeros(S.shape); r=np.random.default_rng(me.seed)
        for _ in range(14): a,b=r.uniform(0.15,0.85),r.uniform(0.1,0.8); an=r.uniform(-1,1); sc=np.maximum(sc,stroke(S,T,[(a,b),(a+0.05*an,b+r.uniform(0.03,0.09))],0.004))
        col=mix(col,np.clip(col*1.7,0,1),sc*0.5); d=np.minimum(np.minimum(S,1-S)*0.4,T*0.55); return mix(col,col*0.6,smoothstep(0.012,0.002,d)*0.4),h-0.0005*sc+0.0005*(fbm(P,150,194)-0.5),rg-0.25
    grid('lapron','apron',fn,[0,0.025,0.14,0.28,0.42,0.5,0.58,0.72,0.86,0.975,1],[0,0.03,0.18,0.34,0.52,0.70,0.86,1.0],hang_weights(0.95,0.90,0.60),px=px,lod=((6,5),(4,3)),push=0.012,paint=Paint(dye,decos(dec,mud(long+0.12,0.4)),weave=0.00005,seed=25))
    def bf(S,T): phi=-math.pi+S*2*math.pi; return column(0.985+0.024*T,phi,np.interp(T,[0,0.2,0.8,1],[off-0.004,off+0.004,off+0.004,off-0.006]))
    grid('band','band',bf,lin(17),[0,0.2,0.8,1.0],torso_weights,px=(256,32),closed=True,lod=((9,2),None),paint=Paint(tie,None,weave=0.0001,rough=0.7,bake=0,seed=26))
def garment_belt(dye='hide',buckle='weld',off=0.024,z=0.985,px=(256,32)):
    """a strap round the waist, over whatever is there"""
    def bf(S,T): phi=-math.pi+S*2*math.pi; return column(z+0.026*T,phi,np.interp(T,[0,0.15,0.85,1],[off-0.006,off,off,off-0.006]))
    def d(part,S,T,P,col,h,rg):
        x,y,_=loc(P); fr=y<0; o=np.maximum(np.abs(x)-0.016,np.abs(T-0.5)*0.026-0.012); ring_=smoothstep(0.0,-0.001,o)*smoothstep(-0.0055,-0.0045,o)*fr; col=mix(col,globals()['dye'](buckle)[1],ring_)
        s=stitch((0.5-np.abs(T-0.5))*0.026-0.004,S,0.0009,0.005); return mix(col,col*0.5,s*0.6),h+0.0018*ring_-0.0004*s,np.where(ring_>0.5,0.35,rg)
    grid('belt','band',bf,lin(15),[0,0.15,0.85,1.0],torso_weights,px=px,closed=True,lod=((9,2),(6,2)),paint=Paint(dye,d,weave=0.00005,rough=0.6,bake=0,seed=27))

# ================================================================== dressing
ORDER=['stockings','shoes','boots','shirt','shift','breeches','petticoat','skirt','bodice','jerkin','apron','leather_apron','belt','kerchief','coat','shawl']
ONHEAD=['hat','cap','coif','beard']
def build():
    import womens
    names={n:getattr(womens,'garment_'+n,None) or globals().get('garment_'+n) for n in ORDER}
    odd=[k for k in W if k not in names and k not in ONHEAD]
    if odd: raise SystemExit(f'{me.name}.wear: nothing is called {odd}. There are: {", ".join(ORDER+ONHEAD)}')
    if 'skirt' in W: womens.SK.update(tuck=W['skirt'].get('tuck'),hem=W['skirt'].get('hem',0.105))
    for n in ORDER:
        if n in W: names[n](**W[n])
    for sd in ('R','L'): body.build_hand(sd)
