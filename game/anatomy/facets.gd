extends RefCounted
# In head units, Y up, Z forward. One indexed, vertex-coloured surface per joint.
# Outward normals are explicit so mirroring a cheek or thumb also flips its winding.
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colours=PackedColorArray()
var indices=PackedInt32Array()
var uv=PackedVector2Array()
var zone=Vector2.ZERO
var centered_quads=false

func face(a:Vector3,b:Vector3,c:Vector3,tint:Color,out:Vector3,d=null):
 # Both diagonals contribute on warped, mirrored rings around the eyes
 # and shoulders. The original profiles retain their flat triangle normals.
 var normal=(b-a).cross(c-a)
 var alternate=false
 if centered_quads and d!=null:
  var first=normal
  normal=(c-a).cross(d-b)
  # A concave quad can fold back along AC. Change only the indices,
  # keeping the vertex order used by grip poses and eyelid attributes.
  if normal.dot(first)<0. or normal.dot((c-a).cross(d-a))<0.:
   alternate=normal.dot((b-a).cross(d-a))>0. and normal.dot((c-b).cross(d-b))>0.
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
 if alternate:
  triangle(idx,idx+1,idx+3,flip)
  triangle(idx+1,idx+2,idx+3,flip)
  return
 triangle(idx,idx+1,idx+2,flip)
 if d!=null:
  triangle(idx,idx+2,idx+3,flip)

func triangle(a,b,c,flip):
 indices.append(a)
 indices.append(b if flip else c)
 indices.append(c if flip else b)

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

# Insert a curved section between neighbouring muscle landmarks. Limit
# each radius to its interval so cuffs, joint caps and hems keep their fit.
func limb(rows,tint,n,square=1.,profile=null):
 var sections=[rows[0]]
 var tones=[tint[0] if tint is Array else tint]
 for i in range(1,rows.size()):
  var left=rows[i-1]
  var right=rows[i]
  var tone=tint[i] if tint is Array else tint
  if right[0]-left[0]>.065:
   var mid=[(left[0]+right[0])*.5]
   for j in range(1,5):
    var a=left[j] if j<left.size() else 0.
    var b=right[j] if j<right.size() else 0.
    var prev=rows[maxi(0,i-2)]
    var next=rows[mini(i+1,rows.size()-1)]
    var value=cubic_interpolate(a,b,prev[j] if j<prev.size() else 0.,next[j] if j<next.size() else 0.,.5)
    mid.append(clampf(value,minf(a,b),maxf(a,b)))
   sections.append(mid)
   tones.append(tone)
  sections.append(right)
  tones.append(tone)
 loft(sections,tones,n,square,profile)

# Sections [height, half width, half depth, forward offset, lateral offset].
func loft(rows,tint,n=12,square=1.,profile=null,open_top=false,open_bottom=false):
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
   var point=pos+Vector3(signf(x)*pow(absf(x),square)*r[1],0.,signf(z)*pow(absf(z),square)*r[2])
   if profile!=null:point=profile.call(point,x,z,r[1])
   ring.append(point)
  # A profiled end can move off the original axis. Keep the cap fan
  # centred within its own section, including on mirrored limbs.
  if profile!=null and (i==0 or i==rows.size()-1):
   pos=Vector3.ZERO
   for point in ring:pos+=point
   pos/=ring.size()
  var color=tint[i] if tint is Array else tint
  if i==0:
   if not open_bottom:cap(ring,pos,color,Vector3.DOWN)
  else:link(prev,ring,(pos+old)*.5,color)
  old=pos
  prev=ring
 # A following surface can continue on these exact vertices.
 if not open_top:cap(prev,old,tint[-1] if tint is Array else tint,Vector3.UP)
 return prev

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

# Snapshot only the indexed faces already emitted. Project new details
# onto this surface without hitting earlier plates in the same pass.
func surface_hull(first_index=0):
 var faces=PackedVector3Array()
 for i in range(first_index,indices.size()):faces.append(vertices[indices[i]])
 var hull=TriangleMesh.new()
 var ok=hull.create_from_faces(faces)
 assert(ok)
 return hull

func finish(pattern=null):
 assert(not vertices.is_empty())
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=vertices
 arr[Mesh.ARRAY_NORMAL]=normals
 arr[Mesh.ARRAY_COLOR]=colours
 arr[Mesh.ARRAY_TEX_UV]=uv
 if pattern!=null:arr[Mesh.ARRAY_TEX_UV2]=pattern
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

# Only blend within one anatomical surface. Keep part boundaries and intentional
# creases hard even where the positions of two independent meshes coincide.
func soften(first:int,strength:float):
 var sums={}
 for i in range(first,vertices.size()):
  var v=vertices[i]
  sums[v]=sums.get(v,Vector3.ZERO)+normals[i]
 for i in range(first,vertices.size()):
  var n=normals[i]
  var average=sums[vertices[i]].normalized()
  normals[i]=n.lerp(average,smoothstep(.45,.87,n.dot(average))*strength).normalized()

# A ribbon of corresponding samples, for open contours such as lips and hems.
func ribbon(a,b,color,out=Vector3.BACK):
 for i in range(1,a.size()):
  var tint=color[i] if color is Array else color
  # The two sides of the sclera meet at each canthus.
  if a[i-1]==b[i-1]:face(a[i-1],a[i],b[i],tint,out)
  elif a[i]==b[i]:face(a[i-1],a[i],b[i-1],tint,out)
  else:face(a[i-1],a[i],b[i],tint,out,b[i-1])
