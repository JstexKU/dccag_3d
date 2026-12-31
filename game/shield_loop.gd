extends RefCounted

const Relief=preload("res://relief.gd")
# Rear grip posts shared by escutcheon() and kite(), in shield coordinates.
const POST=.113
const HALF_WIDTH=.021
const HIDE=.008

static func fit(a):
 if not a.shield or not a.off.visible:return
 var hand=a.wristR.mesh
 if hand.get_meta("grasp","")!="shield":return
 if not hand.has_meta("keeper"):
  hand.set_meta("keeper",build(hand.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]))
 if not a.has("keeper"):
  a.keeper=MeshInstance3D.new()
  a.keeper.name="ShieldKeeper"
  a.off.add_child(a.keeper)
 a.keeper.mesh=hand.get_meta("keeper")
 a.keeper.material_override=Relief.paint(["75422c","c38e55","caa055",1])
 a.keeper.show()

# A taut strap follows the convex envelope of the back of the hand.
# Sample once when dressing. The grip and hand share a rigid socket.
static func build(vertices):
 var m=Relief.new()
 var samples=PackedVector2Array([Vector2(0,-POST),Vector2(0,POST)])
 for v in vertices:
  if v.x>0. and absf(v.z)<HALF_WIDTH+.016:
   samples.append(Vector2(v.x+.004,v.y))
 var path=[]
 for p in Geometry2D.convex_hull(samples):
  if p.x>0.:path.append(p)
 path.sort_custom(func(a,b):return a.y<b.y)
 path.push_front(Vector2(0,-POST))
 path.append(Vector2(0,POST))
 var last=[]
 for i in path.size():
  var p=path[i]
  var t=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
  var n=Vector3(t.y,-t.x,0)
  var center=Vector3(p.x,p.y,.036 if i==0 or i==path.size()-1 else -.006)
  var dz=Vector3.BACK*HALF_WIDTH
  var ring=[center-dz,center-dz+n*HIDE,center+dz+n*HIDE,center+dz]
  if i:
   for j in 4:m.quad(last[j-1],last[j],ring[j],ring[j-1],0 if j%2==0 else 1)
  last=ring
 for s in [-1,1]:
  var pin=Vector3(0,s*POST,.036)
  m.bar(pin-Vector3.UP*.021,pin+Vector3.UP*.021,.024,2)
 return m.finish()
