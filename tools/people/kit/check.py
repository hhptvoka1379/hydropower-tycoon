"""python3 tools/people/kit/check.py <name>   measures the file the game loads against "Every figure" in handoff/cast/COMMON.md: ok or FAIL, line by line"""
import sys, os, json, struct, math; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy
from mathutils.bvhtree import BVHTree
from mathutils import Vector
PEOPLE=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); MODELS=os.path.normpath(PEOPLE+'/../../godot/models')
BONES='root hips spine chest neck head eye_L eye_R clav_L clav_R upperarm_L upperarm_R forearm_L forearm_R hand_L hand_R fingers_L fingers_R thigh_L thigh_R shin_L shin_R foot_L foot_R'.split()
bad=0
def say(ok,what):
    global bad; bad+=not ok; print(('ok   ' if ok else 'FAIL ')+what)
def quat(q): x,y,z,w=np.moveaxis(np.asarray(q,float),-1,0); return np.stack([np.stack([1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],-1),np.stack([2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],-1),np.stack([2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)],-1)],-2)
def about(axis,deg): axis=np.array(axis,float)/np.linalg.norm(axis); s=math.sin(math.radians(deg)/2); return quat(np.r_[axis*s,math.cos(math.radians(deg)/2)])
class Glb:
    """just enough of a .glb: meshes, skin and animation, in the file's own axes (y up, facing +z)"""
    def __init__(s,path):
        d=open(path,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; s.j=json.loads(d[20:20+n]); s.b=d[28+n:]; s.size=len(d); s.N=s.j['nodes']; s.id={x.get('name'):i for i,x in enumerate(s.N)}
        s.up={c:i for i,x in enumerate(s.N) for c in x.get('children',[])}; sk=s.j['skins'][0]; s.joints=sk['joints']; s.ibm=s.acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); s.sheet=s.j['asset'].get('extras',{}).get('sheet',{})
        s.anim={a['name']:[(s.N[c['target']['node']].get('name'),c['target']['path'],s.acc(a['samplers'][c['sampler']]['input']),s.acc(a['samplers'][c['sampler']]['output'])) for c in a['channels']] for a in s.j['animations']}
    def acc(s,i):
        a=s.j['accessors'][i]; v=s.j['bufferViews'][a['bufferView']]; t={5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]; k=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16)[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0)
        r=np.frombuffer(s.b,t,a['count']*k,o); return r.reshape(-1,k) if k>1 else r
    def mesh(s,name):
        p=s.j['meshes'][s.N[s.id[name]]['mesh']]['primitives'][0]; a=p['attributes']; w=s.acc(a['WEIGHTS_0']).astype(float); w=w/255 if w.max()>1.5 else w; return dict(v=s.acc(a['POSITION']).astype(float),n=s.acc(a['NORMAL']).astype(float),uv=s.acc(a['TEXCOORD_0']),j=s.acc(a['JOINTS_0']).astype(int),w=w,f=s.acc(p['indices']).reshape(-1,3).astype(int))
    def pose(s,anim=None,t=0.0,more=None):
        """joint matrices. more: {bone: 3x3 turn in the world} laid over it, as the game does"""
        L={}
        for i,x in enumerate(s.N): L[i]=[np.array(x.get('translation',[0,0,0]),float),np.array(x.get('rotation',[0,0,0,1]),float),np.array(x.get('scale',[1,1,1]),float)]
        for name,path,ts,v in s.anim.get(anim,[]):
            if path=='weights': continue
            k=min(max(np.searchsorted(ts,t+ts[0],side='right')-1,0),len(ts)-2); f=np.clip((t+ts[0]-ts[k])/(ts[k+1]-ts[k]),0,1); a,b=v[k].astype(float),v[k+1].astype(float); b=-b if path=='rotation' and a@b<0 else b; q=a*(1-f)+b*f; L[s.id[name]][dict(translation=0,rotation=1,scale=2)[path]]=q/np.linalg.norm(q) if path=='rotation' else q
        G={}
        def world(i):
            if i not in G:
                T,R,S=L[i]; M=np.eye(4); M[:3,:3]=quat(R)*S; M[:3,3]=T; P=world(s.up[i]) if i in s.up else np.eye(4); W=P@M; nm=s.N[i].get('name')
                if more and nm in more: W[:3,:3]=more[nm]@W[:3,:3]
                G[i]=W
            return G[i]
        return {s.N[i]['name']:world(i) for i in s.joints}
    def skin(s,m,P):
        A=np.stack([P[s.N[i]['name']]@s.ibm[k] for k,i in enumerate(s.joints)]); B=np.einsum('vk,vkab->vab',m['w'],A[m['j']]); n=np.einsum('vab,vb->va',B[:,:3,:3],m['n'])
        return np.einsum('vab,vb->va',B[:,:3,:3],m['v'])+B[:,:3,3],n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
def join(ms):
    o=0; F=[]
    for m in ms: F.append(m['f']+o); o+=len(m['v'])
    return {k:np.concatenate([m[k] for m in ms]) for k in('v','n','uv','j','w')}|dict(f=np.concatenate(F))
def pieces(g,m):
    """connected pieces, named after where they are painted"""
    key=np.round(m['v'],5); _,w=np.unique(key,axis=0,return_inverse=True); w=w.ravel(); p=np.arange(w.max()+1)
    def find(a):
        while p[a]!=a: p[a]=p[p[a]]; a=p[a]
        return a
    for f in m['f']: a,b,c=(find(w[i]) for i in f); p[b]=a; p[find(c)]=find(a)
    r=np.array([find(i) for i in w]); names=np.full(len(r),'?',object); kinds=np.full(len(r),'?',object)
    for k,(x,y,ww,h,kind,layer) in g.sheet.items(): q=(m['uv'][:,0]*1024>=x)&(m['uv'][:,0]*1024<x+ww)&((1-m['uv'][:,1])*1024>=y)&((1-m['uv'][:,1])*1024<y+h); names[q]=k; kinds[q]=kind
    return r,names,kinds
def main(name):
    T=name.capitalize(); path=f'{os.environ.get("CAST_OUT") or MODELS}/{name}.glb'; g=Glb(path); has=lambda n: n in g.id; coat=has(f'{T}_coat_LOD0'); tri=lambda n: len(g.mesh(n)['f']) if has(n) else 0; tot=[tri(f'{T}_LOD{i}')+tri(f'{T}_coat_LOD{i}') for i in range(3)]
    say(4000<=tot[0]<=9000,f'LOD0 has {tot[0]} triangles, coat {tri(f"{T}_coat_LOD0")} of them (4000 to 9000)'); say(1100<=tot[1]<=1900,f'LOD1 has {tot[1]} (about 1500)'); say(250<=tot[2]<=560,f'LOD2 has {tot[2]} (about 400)')
    say(g.size<2.5e6,f'{g.size/1e6:.2f} MB (under 2.5)'); say(sorted(g.N[i]['name'] for i in g.joints)==sorted(BONES),'24 bones, by Joan\'s names'); say(len(g.j['materials'])==1 and len(g.j['images'])==3,f'{len(g.j["materials"])} material, {len(g.j["images"])} pictures')
    say(set(g.j['meshes'][g.N[g.id[T+'_LOD0']]['mesh']].get('extras',{}).get('targetNames',[]))=={'blink','mouth_open','smile'},'shapes: blink, mouth_open, smile'); say(set(g.anim)=={'idle','walk','talk'},'animations: '+', '.join(sorted(g.anim)))
    for an in('idle','talk'): wv=[v.reshape(-1,3).max(0) for n,p,t,v in g.anim[an] if p=='weights']; say(bool(wv) and wv[0].max()>0.9,f'the face moves in {an}')
    ms=[g.mesh(T+'_LOD0')]+([g.mesh(T+'_coat_LOD0')] if coat else []); m=join(ms); nb=len(ms[0]['v']); R,names,kinds=pieces(g,m); V0,N0=g.skin(m,g.pose()); say(abs(V0[:,1].min())<0.006,f'stands on the ground (lowest point {V0[:,1].min()*1000:.0f} mm)'); toes=V0[names=='shoe']; print(f'     height {V0[:,1].max():.2f} m')
    # walking: the sole must keep pace with the ground
    fj=MODELS+'/figures.json'; speed=json.load(open(fj)).get(name,{}).get('walk',0) if os.path.exists(fj) else 0
    ts=next(t for n,p,t,v in g.anim['walk'] if p=='rotation'); dur=float(ts[-1]-ts[0]); n=int(round(dur*60)); foot={s:np.isin(names,['shoe'])&(m['j'][np.arange(len(m['j'])),m['w'].argmax(1)]==[g.N[i]['name'] for i in g.joints].index('foot_'+s)) for s in 'LR'}; W=[g.skin(m,g.pose('walk',dur*i/n))[0] for i in range(n+1)]; slide={}; lowest=0
    for s,q in foot.items():
        d=0; adv=0; c=0
        for a,b in zip(W,W[1:]):
            y=a[q][:,1]; i=y.argmin(); lowest=min(lowest,y[i])
            if y[i]<0.004 and b[q][i,1]<0.005:      # on the ground, not arriving
                    st=b[q][i]-a[q][i]; adv+=-st[2]; c+=1; d+=math.hypot(st[2]+speed*dur/n,st[0])
        slide[s]=(d,adv/max(c,1)*n/dur)
    v=np.mean([x[1] for x in slide.values()]); say(abs(v-speed)<0.06 and speed>0,f'walks {v:.2f} m a second; figures.json says {speed}'); say(max(x[0] for x in slide.values())<0.03,'feet slide '+' and '.join(f'{x[0]*100:.1f}' for x in slide.values())+' cm a step (under 3)'); say(lowest>-0.012,f'soles go {-lowest*1000:.0f} mm into the ground at most')
    # does anything poke through what covers it?
    skip=np.isin(kinds,['lash','dark','eye','lace','strap']); FF=[f for f in m['f']]; comp=R[m['f'][:,0]]; fk=kinds[m['f'][:,0]]
    def meant(a,b):      # seams that lie in one another by design: a sleeve in its armhole, a cuff on its arm, a wrist in its hand
        a,b=sorted((a.rstrip('LR'),b.rstrip('LR'))); return (a,b) in {('arm','hand'),('shcf','shsl'),('arm','shcf'),('arm','shsl'),('shirt','shsl'),('chest','shsl'),('coat','cosl'),('cocf','cosl'),('shoe','stock'),('boot','shoe'),('jerkin','shsl'),('hair','lock'),('arm','shrf'),('shcf','shrf'),('breast','shirt'),('head','breast'),('hand','shrf'),('bodice','shsl'),('hair','ncloth'),('lock','ncloth')}
    name_of={}
    for i,r in enumerate(R): name_of.setdefault(r,names[i])
    def look(V,N,cov,idx,sel,knee=False):
        bvh=BVHTree.FromPolygons([Vector(x) for x in V],[f.tolist() for f in m['f'][sel]]); C=comp[sel]; out=[]
        def ray(o,d,far,own):
            o=Vector(o); d=Vector(d); left=far
            for _ in range(5):
                h=bvh.ray_cast(o,d,left)
                if h[0] is None: return None
                if C[h[2]]!=own: return C[h[2]],(h[1].dot(d)),far-left+h[3]
                o=h[0]+d*1e-4; left-=h[3]+1e-4
        for i in idx:
            if cov is None: h=ray(V[i]+N[i]*2e-4,N[i],0.05,R[i]); out.append(h[0] if h else -1)
            else:
                if ray(V[i],N[i],0.12,R[i]) is None:
                    h=ray(V[i],-N[i],0.05,R[i])
                    if h and h[0]==cov[i] and h[2]>0.004 and not meant(names[i],name_of[cov[i]]) and (names[i].rstrip('LR'),name_of[cov[i]].rstrip('LR')) not in {('skirt','petti'),('cosl','shsl'),('cosl','shirt')} and not (knee and kinds[i]=='hand'): out.append((i,h[2]))
        return out
    walkers=[('walk',f/12) for f in range(12)]; tests=[(a,dict(anim=a,t=x*dur if a=='walk' else x)) for a,x in walkers+[('idle',x) for x in(0.7,2,2.7,4,5.9,6.6)]+[('talk',x) for x in(0.6,1.1,1.6,2.1)]]; X=lambda b: g.pose()[b][:3,3]
    for s,sg in(('L',1),('R',-1)):
        u=X('forearm_'+s)-X('upperarm_'+s); u/=np.linalg.norm(u); to=np.array([sg*0.97,0.0,0.25]); to/=np.linalg.norm(to); tests.append((f'{s} arm level',dict(more={'upperarm_'+s:about(np.cross(u,to),math.degrees(math.acos(np.clip(u@to,-1,1))))}))); f=X('shin_'+s); ax=[1.0,0,0]; tests.append((f'{s} knee at 80',dict(more={'thigh_'+s:about(ax,-45),'shin_'+s:about(ax,80)}))); tests.append((f'head 50 to the {s}',dict(more={'neck':about([0,1,0],sg*15),'head':about([0,1,0],sg*35)})))
    rep={}
    for layer in((True,False) if coat else (True,)):
        vis=np.ones(len(m['v']),bool); vis[nb:]=layer; sel=np.nonzero(vis[m['f'][:,0]]&~np.isin(fk,['lash','dark','eye','lace']))[0]; idx=np.nonzero(vis&~skip)[0]; cov=np.full(len(m['v']),-1); cov[idx]=look(V0,N0,None,idx,sel); hid=idx[cov[idx]>=0]
        for what,kw in tests:
            V,N=g.skin(m,g.pose(**kw)); hits=look(V,N,cov,hid,sel,'knee' in what); key=(what,layer); o=rep.setdefault(key,[0,0,{}])
            for i,d in hits: c=f'{names[i]} through {names[np.nonzero(R==cov[i])[0][0]]}'; o[2][c]=max(o[2].get(c,0),d)
            o[0]=max(o[0],len(hits)); o[1]=max([o[1]]+[d for _,d in hits])
    for (what,layer),(cnt,deep,why) in rep.items(): w=', '.join(f'{k} {v*1000:.0f} mm' for k,v in sorted(why.items(),key=lambda a:-a[1])[:4]); say(cnt<=2 and deep<0.012 or deep<0.005,f'{what}{"" if layer or not coat else ", coat off"}: {cnt} points poke through'+(f' ({w})' if w else ''))
    # hands sunk in clothes, measured from the cloth outward
    cl=np.nonzero(np.isin(fk,['skirt','apron','breech','coat','jerkin','bodice','shirt','band']))[0]; h=np.nonzero(kinds=='hand')[0]
    for what in('idle','walk','talk'):
        worst=0
        for x in((0,2.7,5.9) if what=='idle' else (0,0.25,0.5,0.75) if what=='walk' else (0,0.7,1.2,2.2)):
            V,_=g.skin(m,g.pose(what,x*dur if what=='walk' else x)); b=BVHTree.FromPolygons([Vector(p) for p in V],[f.tolist() for f in m['f'][cl]])
            c=V[np.isin(kinds,['breech','skirt','coat','jerkin'])]; c=c[c[:,1]>0.5*V0[:,1].max()].mean(0)
            for i in h:       # sunk is: going straight out from the body it still meets the outside of some cloth
                d=Vector((V[i][0]-c[0],0,V[i][2]-c[2])); L=d.length; d.normalize(); q=b.ray_cast(Vector(V[i])+d*0.001,d,0.06)
                if q[0] is not None and q[1].dot(d)>0.3 and L>0.05: worst=max(worst,q[3])
        say(worst<0.012,f'hands in {what}: {worst*1000:.0f} mm into the clothes at most')
    print('all good' if not bad else f'{bad} FAIL'); return bad
if __name__=='__main__':
    if len(sys.argv)<2: raise SystemExit(__doc__)
    sys.exit(main(sys.argv[1]))
