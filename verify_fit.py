"""Blender-space contact tests. Match the displacement in game/enamel.gdshader."""
import bpy
from functools import lru_cache
from math import sin,cos,pi
from mathutils.bvhtree import BVHTree

@lru_cache(None)
def geometry(key):
 m=bpy.data.objects[key].data
 return [tuple(v.co) for v in m.vertices],[tuple(f.vertices) for f in m.polygons]

def clamp(x):
 return min(1.,max(0.,x))

@lru_cache(40)
def model(key,frame=-1):
 vertices,faces=geometry(key)
 if frame<0:return BVHTree.FromPolygons(vertices,faces,epsilon=.00005)
 phase=pi*frame/4
 clock=phase*1.41
 drift=1. if frame<8 else .25
 attack=0. if frame<8 else 1.
 def warp(x,y,z):
  if key.startswith("tail_"):
   t=clamp((y-.19)/1.04)
   bend=.22*sin(clock-3*t)+.24*drift*sin(phase-2.6*t)+.23*attack
   return x+t*bend,y-.32*t*bend*bend,z+t*(.055*cos(clock-4*t)+.048*drift)
  t=clamp((.495-z)/.38)
  wave=sin(clock-3.1*t+x*8)
  force=.035+.09*drift+.10*attack
  return (x+t*t*(.028*wave+.055*drift*sin(phase-2.7*t)),
          y+t*t*(force+.024*wave+.041*drift*sin(phase*2.-4*t)),
          z+t*t*(.015+.25*force+.01*wave))
 return BVHTree.FromPolygons([warp(*p) for p in vertices],faces,epsilon=.00005)

count=0
errors=[]
for frame in range(-1,12):
 tails={r+f:model("tail_"+r+f,frame) for r in ["dragonkin","beastman"] for f in "01"}
 for job in ['tank','warrior','rogue','mage','cleric','paladin','ranger','monk','bard','warlock','civil']:
  for key in ["vent_"+job]+([] if job=='civil' else ['mantle_'+job]):
   piece=model(key,frame if key.startswith('mantle_') else -1)
   for race,tail in tails.items():
    count+=1
    if tail.overlap(piece):errors.append((race,key,frame))
print("Tail clearance",count,"checked",len(errors),"failed",errors[:8],flush=True)
assert not errors
