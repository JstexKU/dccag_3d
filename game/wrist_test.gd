extends SceneTree

const Design=preload("res://anatomy/design.gd")
const Figure=preload("res://anatomy/figure.gd")
const Grasp=preload("res://grasp.gd")

# Sample all five digits on a short cylindrical section in socket units.
# A vertex check alone does not bound the gap under a whole triangle.
func _initialize():
 var samples=0
 var worst=0.
 var deepest=0.
 for i in Design.RACES.size():
  for sex in 2:
   var p=Design.new(Design.RACES[i],sex,Design.sample(i,sex))
   var f=Figure.new(p)
   for side in [-1.,1.]:
    for kind in ["blade","axe","spell","bow","shield"]:
     var mesh=Grasp.mesh(f,side,kind,.28/f.elbow,.74)
     var arrays=mesh.surface_get_arrays(0)
     var pos=arrays[Mesh.ARRAY_VERTEX]
     var ids=arrays[Mesh.ARRAY_INDEX]
     var start=f.finger_starts
     var r=Grasp.RADII.get(kind,.046)
     assert(start.size()==6 and mesh.get_meta("offset").is_finite())
     for j in 5:
      var gap=1.
      for index in range(start[j],start[j+1]):
       var v=pos[index]
       assert(v.is_finite())
       if absf(v.y)<.14:gap=minf(gap,Vector2(v.x,v.z).length()-r)
      assert(gap>-.00001)
      worst=maxf(worst,gap)
      samples+=1
     for k in range(0,ids.size(),3):
      var v=(pos[ids[k]]+pos[ids[k+1]]+pos[ids[k+2]])/3.
      if absf(v.y)<.14:deepest=maxf(deepest,r-Vector2(v.x,v.z).length())
 assert(samples==700 and worst<.002 and deepest<.003)
 print("Wrist samples ",samples," max pad gap ",worst," deepest face centre ",deepest)
 quit()
