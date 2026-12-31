extends RefCounted

static func surface(g):
 var faces=PackedVector3Array()
 for i in g.indices:faces.append(g.vertices[i])
 var hull=TriangleMesh.new()
 hull.create_from_faces(faces)
 return hull

# Project every corner into the same local surface as the ridge.
static func scute(g,hull,center,horizontal,vertical,normal,tint,depth=.057):
 var points=[]
 for uv in [Vector2(-1,.15),Vector2(-.52,.8),Vector2(.58,.65),Vector2(1,.03),Vector2(.18,-.9),Vector2(-.66,-.48),Vector2.ZERO]:
  var at=center+horizontal*uv.x+vertical*uv.y
  var hit=hull.intersect_segment(at+normal*2,at-normal*2)
  if hit.is_empty():return
  points.append(hit.position+normal*.012)
 var ridge=points.pop_back()+normal*.042
 g.panel(points,ridge,tint,normal,depth)

static func back(g):
 for i in g.vertices.size():
  var v=g.vertices[i]
  var t=v.y/g.length
  var x=absf(v.x)/g.breadth
  var rear=smoothstep(.04,.31,-v.z)
  var blade=exp(-pow((x-.51)/.27,2.)-pow((t-.86)/.13,2.))
  var trap=exp(-pow((t-1.08+.14*x)/.081,2.))
  g.vertices[i].z-=rear*(.083*blade+.051*trap)
 # Rebuild normals only on posterior faces affected by the new volumes.
 var sums=PackedVector3Array()
 sums.resize(g.vertices.size())
 for k in range(0,g.indices.size(),3):
  var a=g.indices[k]
  var b=g.indices[k+1]
  var c=g.indices[k+2]
  var n=(g.vertices[c]-g.vertices[a]).cross(g.vertices[b]-g.vertices[a])
  for j in [a,b,c]:sums[j]+=n
 for i in g.vertices.size():
  if g.vertices[i].z<-.04 and g.vertices[i].y>g.length*.52 and sums[i].length_squared()>0.:
   g.normals[i]=sums[i].normalized()
 var hull=surface(g)
 for side in [-1,1]:
  for row in 3:
   var x=.26+.20*row
   var center=Vector3(side*g.breadth*x,g.length+.040-.063*row,0.)
   scute(g,hull,center,Vector3(side*.16,-.042,0),Vector3.UP*.096,Vector3.FORWARD,g.skin.lerp(g.light,.21-.045*row))

static func arm(g,side,radius):
 var hull=surface(g)
 var normal=Vector3(side,0,-.24).normalized()
 for row in 3:
  var center=Vector3(0,-.045-.125*row,-.018)
  scute(g,hull,center,Vector3(.24*side,0,1).normalized()*radius*(.72-.08*row),Vector3.UP*radius*(.47-.025*row),normal,g.skin.lerp(g.light,.31-.066*row))
