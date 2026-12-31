extends RefCounted

# A rigid sole rolls along its lower convex envelope. Precompute ankle
# height and horizontal travel in the scaled leg frame at dressing time.
const STEP=.01
const HEEL=18
const TOE=36
var curve=PackedVector2Array()

func _init(points,pivot_y,scale):
 var profile=PackedVector2Array()
 for point in points:
  profile.append(Vector2(point.z*scale.z,(pivot_y-point.y)*scale.y))
 var hull=Geometry2D.convex_hull(profile)
 for i in range(-HEEL,TOE+1):
  var normal=Vector2(sin(i*STEP),cos(i*STEP))
  var height=0.
  for point in hull:height=maxf(height,normal.dot(point))
  curve.append(Vector2(0.,height))
 # No slip at the current contact means dz/dpitch = ankle height.
 for direction in [-1,1]:
  var i=HEEL+direction
  while i>=0 and i<curve.size():
   var previous=curve[i-direction]
   curve[i].x=previous.x+direction*STEP*.5*(previous.y+curve[i].y)
   i+=direction

func offset(pitch):
 var t=clampf(HEEL+pitch/STEP,0.,HEEL+TOE)
 var i=mini(int(t),curve.size()-2)
 return curve[i].lerp(curve[i+1],t-i)
