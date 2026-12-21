"""Blender-space connectivity of each independently moving monster mesh."""
from mathutils import Vector
from mathutils.bvhtree import BVHTree
def split_mesh(vertices,faces):
    parents=list(range(len(vertices)))
    def find(i):
        while parents[i]!=i:
            parents[i]=parents[parents[i]]
            i=parents[i]
        return i
    seen={}
    for i,v in enumerate(vertices):
        key=tuple(round(x,6) for x in v)
        if key in seen:parents[i]=seen[key]
        else:seen[key]=i
    for face in faces:
        i=find(face[0])
        for k in face[1:]:
            if k!=i:parents[find(k)]=i
    groups={}
    for k,f in enumerate(faces):groups.setdefault(find(f[0]),[]).append(k)
    roots=list(groups)
    def tree(ids):
        remap={}
        local=[[remap.setdefault(v,len(remap)) for v in faces[k]] for k in ids]
        return BVHTree.FromPolygons([vertices[v] for v in remap],local,epsilon=.000005)
    trees=[tree(groups[i]) for i in roots]
    for i,a in enumerate(roots):
        for j in range(i):
            b=roots[j]
            if find(a)!=find(b) and trees[i].overlap(trees[j]):parents[find(b)]=find(a)
    out={}
    for a in roots:out.setdefault(find(a),[]).extend(groups[a])
    return sorted(out.values(),key=len,reverse=True)
def diagnose():
    import bpy
    total=0
    loose=0
    import csv
    out=open("components.csv","w")
    report=csv.writer(out)
    report.writerow(["mesh","connected_groups","extra_groups"])
    for obj in bpy.context.scene.objects:
        if not obj.name.startswith('mob_'):continue
        vs=[v.co.copy() for v in obj.data.vertices]
        fs=[tuple(p.vertices) for p in obj.data.polygons]
        groups=split_mesh(vs,fs)
        total+=1
        loose+=len(groups)-1
        report.writerow([obj.name,len(groups),len(groups)-1])
        if len(groups)>1:
            print(obj.name[4:],len(groups)-1,[(len(g),obj.data.materials[obj.data.polygons[g[0]].material_index].name,tuple(round(x,3) for x in vs[fs[g[0]][0]])) for g in groups[1:5]],flush=True)
    out.close()
    print('Checked',total,'loose',loose,flush=True)
    assert total==328 and loose==0
if __name__=='__main__':diagnose()
