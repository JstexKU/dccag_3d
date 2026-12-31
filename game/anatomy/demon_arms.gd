extends RefCounted

# Fit a short, tapered plate to the finished deltoid in joint space.
# Cast inward from the lateral side, keeping the skirt inside the muscle.
static func shoulder(g,s):
 var r=g.p.arm*(1.234 if g.female else 1.296)
 var faces=PackedVector3Array()
 for i in range(0,g.indices.size(),3):
  var a=g.vertices[g.indices[i]]
  if a.y< -2.7*r:continue
  faces.append(a)
  faces.append(g.vertices[g.indices[i+1]])
  faces.append(g.vertices[g.indices[i+2]])
 var surface=TriangleMesh.new()
 surface.create_from_faces(faces)
 var center=Vector3(0.,-.088,-.02)
 var contour=[Vector2(.44,0.),Vector2(.27,.44),Vector2(-.18,.59),
  Vector2(-.65,.43),Vector2(-1.16,.06),Vector2(-.76,-.36),
  Vector2(-.28,-.61),Vector2(.19,-.48)]
 var inner=Vector3.ZERO
 var roots=[]
 var rim=[]
 var ridge=Vector3.ZERO
 var samples=[Vector2(-.24,0.)]+contour
 for i in samples.size():
  var point=samples[i]
  var origin=center+Vector3(0.,point.x,point.y)*r
  var hit=surface.intersect_segment(origin+Vector3(s*2.*r,0.,0.),origin)
  if hit.is_empty():
   push_error("Demonkin shoulder projection missed at %s" % point)
   return
  var at=hit.position
  var axis=Vector3(s,.36+point.x*.46,point.y).normalized()
  if i==0:
   inner=at-axis*r*.16
   ridge=at+axis*r*.257
   continue
  roots.append(at-axis*r*.16)
  rim.append(at+axis*r*.043)
 var tint=g.skin.lerp(g.p.shade,.56)
 for i in rim.size():
  var out=(rim[i]+rim[i-1])*.5-inner
  g.face(roots[i-1],roots[i],rim[i],tint.darkened(.17),out,rim[i-1])
  g.face(rim[i-1],rim[i],ridge,tint,Vector3(s,.26,0.))

# Three swept spurs follow the extensor ridge. Start inside the forearm
# and shorten towards the wrist, independently of the elbow angle.
static func forearm(g,s):
 var u=g.p.arm
 var axis=Vector3(.66*s,0.,-.75)
 for i in 3:
  var base=Vector3(0.,-g.forearm_length*(.13+.14*i),0.)
  var r=u*(1.-.115*i)
  g.lock(base+axis*r*.58,base+axis*r*1.22+Vector3.DOWN*r*.37,
   base+axis*r*1.82+Vector3.DOWN*r*1.46,r*.394,g.skin.lerp(g.p.shade,.81),.69,Vector3.RIGHT)
