"""Intersect actual weapons and shields with faces and headwear in motion_test poses."""
import bpy, json, os, numpy as np
from mathutils.bvhtree import BVHTree
from functools import cache
from collections import Counter

@cache
def geometry(key):
    mesh=bpy.data.objects[key].data
    v=np.array([p.co[:] for p in mesh.vertices])
    f=[tuple(p.vertices) for p in mesh.polygons]
    return v,f,v.min(0),v.max(0)

@cache
def head_tree(key):
    v,f,*_=geometry(key)
    return BVHTree.FromPolygons(v.tolist(),f)

conv=np.array([[1,0,0],[0,0,-1],[0,1,0]])
@cache
def edge_bound(w):
    v,f,*_=geometry(w)
    return max(np.linalg.norm(np.ptp(v[list(face)],axis=0)) for face in f)

def crosses(w,h,values):
    a=np.reshape(values,(4,3))
    v,f,*_=geometry(w)
    _,_,low,high=geometry(h)
    p=v@(conv@a[:3]@conv.T)+conv@a[3]
    if np.any(p.max(0)<low) or np.any(p.min(0)>high):
        return False
    inside=np.flatnonzero(((p>=low)&(p<=high)).all(1))
    if not len(inside) and np.min(np.linalg.norm((p-np.clip(p,low,high)),axis=1))>edge_bound(w):return False
    return bool(head_tree(h).overlap(BVHTree.FromPolygons(p.tolist(),f)))

errors=Counter()
count=0
with open(os.environ['DCCAG_CONTACTS']) as data:
    for row in data:
        pose,w,h,values=json.loads(row)
        if crosses(w,h,values):
            print("Contact",pose,w,h,round(values[9],3),flush=True)
            errors[pose,w,h]+=1
        count+=1
print('Head clearance',count,'intersections',sum(errors.values()),flush=True)
for err,n in errors.items():
    print(*err,n,flush=True)
assert count==5880 and not errors
