"""Check actual Blender surfaces at the child-to-parent transforms exported by pose_contacts.gd."""
import bpy, json, os, csv
from mathutils import Matrix,Vector
from mathutils.bvhtree import BVHTree
conv=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
poses=json.load(open(os.environ['DCCAG_POSES']))
assert len(poses)==38
states='idle walk chase attack hurt block fall'.split()
def geometry(o):
 return [v.co.copy() for v in o.data.vertices],[tuple(f.vertices) for f in o.data.polygons]
def tree(v,f):
 return BVHTree.FromPolygons(v,f,epsilon=.000005)
total=0
fails=0
with open('contacts.csv','w') as stream:
 writer=csv.writer(stream)
 writer.writerow(['species','joint','parent','tested','misses','first_miss'])
 for name,links in poses.items():
  parents={}
  for key,frames in links.items():
   assert len(frames)==12*len(states)
   child=bpy.data.objects['mob_'+name+'__'+key]
   parent=child.parent
   if parent.name not in parents:parents[parent.name]=tree(*geometry(parent))
   surface=parents[parent.name]
   v,f=geometry(child)
   missed=[]
   candidates=[]
   for n,a in enumerate(frames):
    m=conv @ Matrix([a[j:j+3]+[int(j==9)] for j in range(0,12,3)]).transposed() @ conv.transposed()
    # Previous intersecting edges often still touch. Otherwise query all polygons.
    def touches():
     for x,y in candidates:
      p=m@x
      d=m@y-p
      if d.length>0 and surface.ray_cast(p,d.normalized(),d.length)[0] is not None:return True
     return False
    if not touches():
     hits=tree([m@x for x in v],f).overlap(surface)
     if not hits:missed.append(states[n//12]+str(n%12))
     candidates=[]
     for j,_ in hits[::max(1,len(hits)//24)]:
      for k,p in enumerate(f[j]):candidates.append((v[p],v[f[j][k-1]]))
   if missed:print(name,key,len(missed),missed[:4],flush=True)
   writer.writerow([name,key,parent.name,len(frames),len(missed),next(iter(missed),'')])
   total+=len(frames)
   fails+=len(missed)
print('Contact samples',total,'misses',fails,flush=True)
assert total==290*84 and not fails
