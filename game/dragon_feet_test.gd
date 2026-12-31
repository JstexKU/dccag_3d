extends SceneTree
const Figure=preload("res://anatomy/figure.gd")
const Design=Figure.Design

const Roll=preload("res://anatomy/sole_roll.gd")
var samples=0
var clearance=INF

func supported(points,side):
 var heel=false
 var pads=[false,false,false]
 var tips=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
 for v in points:
  if not v.is_finite() or v.y<-.2361:return false
  if v.z<-.06 and v.y<-.234:heel=true
  if v.z<.445:continue
  var digit=1 if absf(v.x)<.115 else (0 if v.x*side<0. else 2)
  if v.y<-.234:pads[digit]=true
  if v.z>tips[digit].z:tips[digit]=v
 if not heel or false in pads:return false
 if tips[1].z<=maxf(tips[0].z,tips[2].z):return false
 for tip in tips:
  if tip.y<=-.236 or tip.z<.704:return false
  clearance=minf(clearance,tip.y+.236)
 # Allow the lifted claws to reach the plane on push-off. Measure
 # the same convex envelope as the roll utility at every sample.
 var roll=Roll.new(points,0.,Vector3.ONE)
 for i in range(-Roll.HEEL,Roll.TOE+1):
  var pitch=i*Roll.STEP
  var normal=Vector3(0.,cos(pitch),-sin(pitch))
  var lowest=INF
  for v in points:lowest=minf(lowest,v.dot(normal))
  if absf(lowest+roll.offset(pitch).y)>.00001:return false
  samples+=1
 return true

func _initialize():
 for sex in 2:
  var picks=Design.sample(Design.RACES.find("dragonkin"),sex)
  for mass in 4:
   picks[7]=mass
   var f=Figure.new(Design.new("dragonkin",sex,picks))
   var left=f.foot(-1)
   var right=f.foot(1)
   var a=left.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
   var b=right.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
   if a.size()!=b.size() or not aligned(left) or not aligned(right):
    printerr("Invalid paw mesh ",[sex,mass])
    quit(1)
    return
   for i in a.size():
    if not a[i].is_equal_approx(b[i]*Vector3(-1,1,1)):
     printerr("Asymmetric feet ",[sex,mass,i])
     quit(1)
     return
   if not supported(a,-1) or not supported(b,1):
    printerr("Invalid dragon footprint ",[sex,mass])
    quit(1)
    return
 print("Dragon feet PASS ",samples," samples, minimum standing claw clearance ",clearance)
 quit()

func aligned(mesh):
 var data=mesh.surface_get_arrays(0)
 var p=data[Mesh.ARRAY_VERTEX]
 var n=data[Mesh.ARRAY_NORMAL]
 var index=data[Mesh.ARRAY_INDEX]
 for i in range(0,index.size(),3):
  var a=index[i]
  var b=index[i+1]
  var c=index[i+2]
  var face=(p[c]-p[a]).cross(p[b]-p[a])
  if face.dot(n[a]+n[b]+n[c])<=0.:return false
 return true
