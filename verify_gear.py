"""Audit rigid assemblies in the source Blender file, including detachable gear."""
exec(open("anatomy.py").read().split("def diagnose")[0])
import bpy,csv
out=open("gear_contacts.csv","w")
report=csv.writer(out)
report.writerow(["part","islands"])
failed=[]
for obj in bpy.context.scene.objects:
 if not obj.name.startswith(('item_','bib_','pauldron_','diadem_','greave_','badge_','grip_','crown_','boot_','shoe_','vambrace','sleeve_')):continue
 vs=[v.co.copy() for v in obj.data.vertices]
 fs=[tuple(p.vertices) for p in obj.data.polygons]
 groups=split_mesh(vs,fs)
 report.writerow([obj.name,len(groups)])
 if len(groups)>1:
  print(obj.name,len(groups),[(len(g),obj.data.materials[obj.data.polygons[g[0]].material_index].name,tuple(round(x,3) for x in vs[fs[g[0]][0]])) for g in groups[1:4]],flush=True)
  failed.append(obj.name)
out.close()
print('Failures',len(failed),flush=True)
assert len(list(csv.reader(open("gear_contacts.csv"))))==191
from functools import lru_cache
@lru_cache(maxsize=60)
def surface(name,x=0.,y=0.,z=0.):
 m=bpy.data.objects[name].data
 shift=Vector((x,-z,y))
 return BVHTree.FromPolygons([v.co+shift for v in m.vertices],[tuple(p.vertices) for p in m.polygons],epsilon=.000005)
checked=0
def joint(part,base,offset=(0.,0.,0.)):
 global checked
 checked+=1
 if not surface(part,*offset).overlap(surface(base)):
  print("Missing",part,base,offset,flush=True)
  failed.append(part)
for k,job in enumerate(['tank','warrior','rogue','mage','cleric','paladin','ranger','monk','bard','warlock']):
 group='heavy' if k in [0,1,5] else 'light' if k in [3,7,9] else 'medium'
 for n in range(1,5):
  for stone in (False,True):
   joint('bib_'+group+str(n),'coat_'+job,(0,0,.044 if stone else 0))
   for s in [-1,1]:
    joint('pauldron_'+group+str(n)+('L' if s<0 else 'R'),'sleeve_'+job,(s*(.106 if stone else .049),0,0))
  for race in ['human','elf','beastman','dragonkin','demonkin','dwarf','olongr']:
   joint('greave_'+group+str(n),'boot_'+job if race=='human' else 'shoe_'+race,(0,0,.06 if race=='olongr' else 0))
  for symbol in ['titan','fury','mana','vampirism']:joint('badge_'+symbol,'bib_'+group+str(n))
print('Mounted',checked,'misses',len(failed),flush=True)
assert not failed
for n in range(1,5):
 for race,h,depth in [('dwarf',.312,.311),('elf',.331,.312),('beastman',.296,.294),('demonkin',.338,.316),('dragonkin',.359,.295),('olongr',.339,.349)]:
  for shape in ['plate','trail','mystic']:
   joint('diadem_'+str(n),'crown_'+race+'_'+shape,(0,h,depth))
 for job in ['tank','warrior','rogue','mage','cleric','paladin','ranger','monk','bard','warlock']:
  h,d=(.336,.316) if job in ['warrior','tank','paladin'] else (.333,.379) if job=='mage' else (.415,.219) if job in ['rogue','warlock','ranger'] else (.33,.352) if job=="bard" else (.299,.279)
  joint('diadem_'+str(n),'crown_'+job,(0,h,d))
print('All mounts',checked,'misses',len(failed),flush=True)
assert not failed
