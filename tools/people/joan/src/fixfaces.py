"""Blender's glTF exporter samples the NLA shape-key tracks wrongly (blinks came out as zero),
so write the true blink / mouth / smile values straight into the GLB."""
import json,struct,numpy as np
def fix(path,rig,P):
    d=bytearray(open(path,'rb').read()); n=struct.unpack('<I',d[12:16])[0]
    j=json.loads(d[20:20+n]); base=28+n
    def span(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]
        assert a['componentType']==5126 and 'byteStride' not in v
        o=base+v.get('byteOffset',0)+a.get('byteOffset',0)
        return o, a['count']*dict(SCALAR=1,VEC3=3,VEC4=4)[a['type']]
    for an in j['animations']:
        fn=rig.ANIMS[an['name']][0]
        for c in an['channels']:
            if c['target']['path']!='weights': continue
            s=an['samplers'][c['sampler']]
            o,k=span(s['input']); t=np.frombuffer(bytes(d[o:o+4*k]),np.float32)
            mesh=j['meshes'][j['nodes'][c['target']['node']]['mesh']]
            names=mesh['extras']['targetNames']
            W=np.array([[fn(P,float(x-t[0]))[3][nm] for nm in names] for x in t],np.float32)
            o,k=span(s['output']); assert k==W.size
            d[o:o+4*k]=W.tobytes()
            a=j['accessors'][s['output']]; assert 'min' not in a or len(a['min'])==1
            print('face keys',an['name'],dict(zip(names,W.max(0).round(2).tolist())))
    open(path,'wb').write(d)
