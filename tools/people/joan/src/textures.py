import os as _os
_ROOT=_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
import sys, os, time
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from lib import reset
import build, paint
from PIL import Image
OUT=_ROOT+'/out'
def make():
    reset(); parts=build.build_all()
    t=time.time()
    paint.vertex_ao(parts)
    alb,nrm,orm=paint.paint_all()
    Image.fromarray(alb).save(OUT+'/joan_albedo.png')
    Image.fromarray(nrm).save(OUT+'/joan_normal.png')
    Image.fromarray(orm).save(OUT+'/joan_orm.png')
    print('textures in',time.time()-t)
if __name__=='__main__': make()
