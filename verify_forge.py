"""Check actual triangle intersections in the editable models using Blender BVH."""
import bpy
from mathutils.bvhtree import BVHTree
def islands(mesh):
    parent=list(range(len(mesh.vertices)))
    def find(k):
        while parent[k]!=k:
            parent[k]=parent[parent[k]]
            k=parent[k]
        return k
    for edge in mesh.edges:
        a,b=edge.vertices
        parent[find(a)]=find(b)
    # Adjacent facets may be split for flat shading. Collapse identical positions.
    prev={}
    vv=[v.co.copy() for v in mesh.vertices]
    for k,v in enumerate(vv):
        key=tuple(round(q,6) for q in v)
        if key in prev:parent[find(k)]=find(prev[key])
        prev[key]=k
    polys={}
    for face in mesh.polygons:
        polys.setdefault(find(face.vertices[0]),[]).append(list(face.vertices))
    trees=[BVHTree.FromPolygons(vv,ps,epsilon=.00005) for ps in polys.values()]
    roots=list(polys)
    for i,tree in enumerate(trees):
        for j in range(i):
            if find(roots[i])!=find(roots[j]) and tree.overlap(trees[j]):
                parent[find(roots[i])]=find(roots[j])
    groups={}
    for k,p in enumerate(vv):groups.setdefault(find(k),[]).append(p)
    return list(groups.values())
count=0
errors=[]
for obj in bpy.context.scene.objects:
    if obj.name.startswith('item_') or obj.name.startswith('mob_') and '__hand' in obj.name:
        groups=islands(obj.data)
        count+=1
        if len(groups)>1:
            errors.append(obj.name)
            print(obj.name,len(groups),[(len(g),tuple(round(x,3) for x in g[0])) for g in groups[:6]])
print('Checked',count)
assert not errors, errors
assert count==106, 'Unexpected mesh count'
from mathutils import Matrix,Vector
def triangles(mesh, transform):
    return BVHTree.FromPolygons([transform @ v.co for v in mesh.vertices],[list(p.vertices) for p in mesh.polygons],epsilon=.00005)
checked=0
items={o.name:triangles(o.data,Matrix.Identity(4)) for o in bpy.context.scene.objects if o.name.startswith("item_")}
for race in ["human","elf","dwarf","beastman","demonkin","dragonkin","olongr"]:
 for side in ["L","R"]:
    mesh=bpy.data.objects["grip_"+race+side].data
    glove=triangles(mesh,Matrix.Identity(4))
    for name,item in items.items():
        assert glove.overlap(item),(race,side,name)
        checked+=1
    for brace in (["rock_bracer0","rock_bracer1"] if race=="olongr" else ["vambrace"]):
        forearm=triangles(bpy.data.objects[brace].data,Matrix.Identity(4))
        for angle in [.43,.81,.95,1.76,1.86]:
            t=Matrix.Translation(Vector((0,-.025,-.274))) @ Matrix.Rotation(angle,4,'X')
            assert forearm.overlap(triangles(mesh,t)),(race,side,brace,angle)
assert checked==868
print('Grip intersections PASS',checked,flush=True)
import bpy
from mathutils.bvhtree import BVHTree
def mesh(o):
 return BVHTree.FromPolygons([o.matrix_world@v.co for v in o.data.vertices],[list(f.vertices) for f in o.data.polygons],epsilon=.001)
for parent in bpy.context.scene.objects:
 if not parent.name.startswith('mob_') or not parent.children:continue
 b=mesh(parent)
 for child in parent.children:
  assert b.overlap(mesh(child)),child.name
print('Monster rest joints PASS',flush=True)
