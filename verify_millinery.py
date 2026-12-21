"""Run from Blender against Atelier.blend. Local space +Y back, Z up."""
exec(open("anatomy.py").read().split("def diagnose")[0])
import bpy,json,csv
from functools import lru_cache
patterns=json.load(open('game/millinery.json'))
@lru_cache(None)
def mesh(name,dy=0,scale=1):
 m=bpy.data.objects[name].data
 vs=[Vector((v.co.x*scale,v.co.y,v.co.z+dy)) for v in m.vertices]
 if name.startswith('diadem_'):
  vs=[v+Vector((0,-.39,.356)) for v in vs]
 fs=[tuple(p.vertices) for p in m.polygons]
 if name.startswith(('mill_','diadem_')) and dy==0 and scale==1:
  assert len(split_mesh(vs,fs))==1,name
 return BVHTree.FromPolygons(vs,fs)
errors=[]
with open('head_fit.csv','w') as f:
 out=csv.writer(f)
 out.writerow(['face','job','form','model','brooch_contact','head_contact','clear_eye_rays_of_6'])
 for race in ['human','elf','dwarf','beastman','demonkin','dragonkin','olongr']:
  for sex in ['0','1']:
   for job,forms in patterns.items():
    for form,style in enumerate(forms,1):
     liner=race in ['dragonkin','dwarf','human'] and style not in ['circlet','tiara','crown','wrap','ribbon','mask']
     face=('helmed_' if liner else 'face_')+race+sex
     name='mill_'+style+('_full' if race in ['human','elf','dwarf'] else '_open')
     dy={'dragonkin':.07,'olongr':.05}.get(race,0)
     if race=="dragonkin" and style in ["circlet","tiara","crown"]:dy=.018
     hat=mesh(name,dy,1.08 if race=='olongr' else 1)
     contact=bool(mesh(name).overlap(mesh('diadem_'+str(form))))
     seat=bool(mesh(face).overlap(hat))
     x,y,z={'dragonkin':(.166,.22,.25),'beastman':(.115,.23,.202),'olongr':(.13,.29,.16)}.get(race,(.111,.24,.174))
     clear=sum(hat.ray_cast(Vector((sign*x,-y,z)),Vector((tilt,-1,.17)))[0] is None for sign in (-1,1) for tilt in (-.31,0,.31))
     row=[face,job,form,name,contact,seat,clear]
     out.writerow(row)
     if not contact or not seat or clear<6:errors.append(row)
print('Head fit errors:',len(errors),errors[:8],flush=True)
assert not errors
