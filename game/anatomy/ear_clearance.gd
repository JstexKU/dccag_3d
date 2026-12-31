extends RefCounted

# A convex clearance volume in head units. Sample the actual pinna including
# its inner fur, so asymmetric ears and head widths share the same fitting.
static func bounds(points):
 var planes=[]
 for n in [Vector3.LEFT,Vector3.DOWN,Vector3.FORWARD,Vector3.BACK,Vector3.UP,Vector3.RIGHT,
  Vector3(-1,-1,0),Vector3(-1,0,-1),Vector3(-1,0,1),Vector3(1,0,1),
  Vector3(1,0,-1),Vector3(0,-1,-1),Vector3(0,-1,1),Vector3(-1,1,0),
  Vector3(-1,-1,1),Vector3(-1,-1,-1),Vector3(-1,1,1),Vector3(-1,1,-1)]:
  var axis=n.normalized()
  var d=-INF
  for v in points:d=maxf(d,axis.dot(v))
  planes.append(Plane(axis,d+.0015))
 return planes

static func split(g,a,b,t):
 var i=g.vertices.size()
 g.vertices.append(g.vertices[a].lerp(g.vertices[b],t))
 g.normals.append(g.normals[a].lerp(g.normals[b],t).normalized())
 g.colours.append(g.colours[a].lerp(g.colours[b],t))
 g.uv.append(g.uv[a].lerp(g.uv[b],t))
 return i

static func emit(g,polygon):
 for j in range(2,polygon.size()):
  var a=polygon[0]
  var b=polygon[j-1]
  var c=polygon[j]
  var u=g.vertices[b]-g.vertices[a]
  var v=g.vertices[c]-g.vertices[a]
  if u.cross(v).length_squared()<1e-13:continue
  g.indices.append(a)
  g.indices.append(b)
  g.indices.append(c)

static func separated(planes,a,b,c,side):
 for plane in planes:
  var n=plane.normal
  n.x*=side
  if n.dot(a)>plane.d and n.dot(b)>plane.d and n.dot(c)>plane.d:return true
 return false

static func trim(g,ears):
 var source=g.indices
 g.indices=PackedInt32Array()
 for i in range(0,source.size(),3):
  var a=source[i]
  var b=source[i+1]
  var c=source[i+2]
  var va=g.vertices[a]
  var vb=g.vertices[b]
  var vc=g.vertices[c]
  var side=-1. if va.x+vb.x+vc.x<0. else 1.
  var planes=ears[int(side>0.)]
  if maxf(va.y,maxf(vb.y,vc.y))<.64 or separated(planes,va,vb,vc,side):
   g.indices.append(a)
   g.indices.append(b)
   g.indices.append(c)
   continue
  var poly=[a,b,c]
  for plane in planes:
   var n=plane.normal
   n.x*=side
   var low=INF
   var high=-INF
   for idx in poly:
    var dist=n.dot(g.vertices[idx])-plane.d
    low=minf(low,dist)
    high=maxf(high,dist)
   if high<=0.:continue
   if low>=0.:
    emit(g,poly)
    break
   var inside=[]
   var outside=[]
   var prev=poly[-1]
   var start=n.dot(g.vertices[prev])-plane.d
   for idx in poly:
    var end=n.dot(g.vertices[idx])-plane.d
    if start*end<0.:
     var cut=split(g,prev,idx,start/(start-end))
     inside.append(cut)
     outside.append(cut)
    if end<=0.:inside.append(idx)
    if end>=0.:outside.append(idx)
    prev=idx
    start=end
   emit(g,outside)
   poly=inside

 # Pack only points still referenced by the trimmed triangles.
 var used=PackedInt32Array()
 used.resize(g.vertices.size())
 for idx in g.indices:used[idx]=1
 var count=0
 for i in used.size():
  if not used[i]:continue
  used[i]=count
  if count!=i:
   g.vertices[count]=g.vertices[i]
   g.normals[count]=g.normals[i]
   g.colours[count]=g.colours[i]
   g.uv[count]=g.uv[i]
  count+=1
 for i in g.indices.size():g.indices[i]=used[g.indices[i]]
 g.vertices.resize(count)
 g.normals.resize(count)
 g.colours.resize(count)
 g.uv.resize(count)
