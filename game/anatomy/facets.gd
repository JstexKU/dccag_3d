extends RefCounted
# In head units, Y up, Z forward. One indexed, vertex-coloured surface per joint.
# Outward normals are explicit so mirroring a cheek or thumb also flips its winding.
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colours=PackedColorArray()
var indices=PackedInt32Array()
var uv=PackedVector2Array()
var zone=Vector2.ZERO

func face(a:Vector3,b:Vector3,c:Vector3,tint:Color,out:Vector3,d=null):
 var normal=(b-a).cross(c-a)
 if normal.length_squared()<1e-14:return
 normal=normal.normalized()
 var flip=normal.dot(out)<0.
 if flip:normal=-normal
 var idx=vertices.size()
 vertices.append(a)
 vertices.append(b)
 vertices.append(c)
 if d!=null:vertices.append(d)
 for i in range(idx,vertices.size()):
  colours.append(tint)
  normals.append(normal)
  uv.append(zone)
 indices.append(idx)
 indices.append(idx+(1 if flip else 2))
 indices.append(idx+(2 if flip else 1))
 if d!=null:
  indices.append(idx)
  indices.append(idx+(2 if flip else 3))
  indices.append(idx+(3 if flip else 2))

func cap(loop,origin,tint,out):
 for j in loop.size():face(origin,loop[j-1],loop[j],tint,out)

func link(prev,ring,mid,tint):
 for j in ring.size():
  var a=prev[j-1]
  var b=prev[j]
  var c=ring[j]
  var d=ring[j-1]
  var out=(a+b+c+d)*.25-mid
  face(a,b,c,tint,out,d)

# Sections [height, half width, half depth, forward offset, lateral offset].
func loft(rows,tint,n=12,square=1.):
 var prev=[]
 var old=Vector3.ZERO
 for i in rows.size():
  var r=rows[i]
  var pos=Vector3(r[4] if r.size()>4 else 0.,r[0],r[3] if r.size()>3 else 0.)
  var ring=[]
  for j in n:
   var a=TAU*j/n
   var x=sin(a)
   var z=cos(a)
   ring.append(pos+Vector3(signf(x)*pow(absf(x),square)*r[1],0.,signf(z)*pow(absf(z),square)*r[2]))
  var color=tint[i] if tint is Array else tint
  if i==0:cap(ring,pos,color,Vector3.DOWN)
  else:link(prev,ring,(pos+old)*.5,color)
  old=pos
  prev=ring
 cap(prev,old,tint[-1] if tint is Array else tint,Vector3.UP)

# Parallel transport keeps a flat lock or scale from flipping on a curved spine.
func sweep(path,widths,tint,flat=1.,n=7,axis=Vector3.BACK):
 var prev=[]
 for i in path.size():
  var q=path[i]
  var dir=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
  if absf(dir.dot(axis))>.96:axis=Vector3.UP if absf(dir.y)<.8 else Vector3.RIGHT
  var across=dir.cross(axis).normalized()
  axis=across.cross(dir).normalized()
  var ring=[]
  var w=widths[i]
  for j in n:
   var a=TAU*j/n
   ring.append(q+w*(cos(a)*across+sin(a)*flat*axis))
  var color=tint[i] if tint is Array else tint
  if i==0:cap(ring,q,color,-dir)
  else:link(prev,ring,(q+path[i-1])*.5,color)
  if i==path.size()-1:cap(ring,q,color,dir)
  prev=ring

func lock(a,b,c,r,color,flat=.52,axis=Vector3.BACK):
 sweep([a,a*.25+b*.65+c*.10,a*.06+b*.46+c*.48,c],[r*.64,r,r*.68,.003],color,flat,6,axis)

func oval(p,r,c,n=8):
 loft([[p.y-r.y,r.x*.35,r.z*.35,p.z,p.x],[p.y-r.y*.53,r.x*.86,r.z*.86,p.z,p.x],
  [p.y,r.x,r.z,p.z,p.x],[p.y+r.y*.62,r.x*.79,r.z*.79,p.z,p.x],
  [p.y+r.y,r.x*.29,r.z*.29,p.z,p.x]],c,n)

func shield(loop,ridge,c,out=Vector3.BACK):
 cap(loop,ridge,c,out)

func finish():
 assert(not vertices.is_empty())
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=vertices
 arr[Mesh.ARRAY_NORMAL]=normals
 arr[Mesh.ARRAY_COLOR]=colours
 arr[Mesh.ARRAY_TEX_UV]=uv
 arr[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.roughness=.83
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.surface_set_material(0,mat)
 vertices.clear()
 normals.clear()
 colours.clear()
 indices.clear()
 uv.clear()
 zone=Vector2.ZERO
 return mesh
