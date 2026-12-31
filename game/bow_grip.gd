extends RefCounted

# The foundry exports the string as one long beam. Preserve the bow's
# surface order (including overrides), replacing just its spanning faces.
static func split(source):
 if source.has_meta("unstrung"):return source.get_meta("unstrung")
 var body=ArrayMesh.new()
 var height=0.
 for surface in source.get_surface_count():
  var data=source.surface_get_arrays(surface)
  var vertices=data[Mesh.ARRAY_VERTEX]
  var indices=data[Mesh.ARRAY_INDEX]
  if indices==null or indices.is_empty():indices=range(vertices.size())
  var keep=PackedInt32Array()
  for i in range(0,indices.size(),3):
   var a=vertices[indices[i]]
   var b=vertices[indices[i+1]]
   var c=vertices[indices[i+2]]
   if maxf(absf(a.z+.27),maxf(absf(b.z+.27),absf(c.z+.27)))<.012 and maxf(absf(a.x),maxf(absf(b.x),absf(c.x)))<.012 and maxf(absf(a.y-b.y),absf(a.y-c.y))>1.3:
    height=maxf(height,absf(a.y))
   else:
    for j in 3:keep.append(indices[i+j])
  if keep.is_empty():return null
  data[Mesh.ARRAY_INDEX]=keep
  body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
  body.surface_set_material(surface,source.surface_get_material(surface))
 if height==0.:return null
 body.set_meta("tip",height)
 source.set_meta("unstrung",body)
 return body

static func rod(parent,radius,color,cone=false):
 var node=MeshInstance3D.new()
 var shape=CylinderMesh.new()
 shape.radial_segments=6
 shape.rings=0
 shape.top_radius=0. if cone else radius
 shape.bottom_radius=radius
 shape.height=1.
 shape.material=StandardMaterial3D.new()
 shape.material.albedo_color=Color(color)
 node.mesh=shape
 parent.add_child(node)
 return node

static func span(node,a,b):
 var v=b-a
 node.transform=Transform3D(Basis(Quaternion(Vector3.UP,v.normalized()))*Basis.from_scale(Vector3(1.,v.length(),1.)),(a+b)*.5)

static func clear(a):
 if not a.has("bow_rest"):return
 a.main.mesh=a.bow_rest
 a.erase("bow_rest")
 a.bow_parts[0].hide()

static func pull(a,nock,release):
 if not a.has("bow_rest"):
  var body=split(a.main.mesh)
  if body==null:return false
  a.bow_rest=a.main.mesh
  a.main.mesh=body
 if not a.has("bow_parts"):
  var root=Node3D.new()
  a.main.add_child(root)
  a.bow_parts=[root,rod(root,.009,"e6d6ad"),rod(root,.009,"e6d6ad"),rod(root,.014,"a67341"),rod(root,.042,"9babb0",true)]
 var parts=a.bow_parts
 parts[0].show()
 var h=a.main.mesh.get_meta("tip")
 span(parts[1],Vector3(0,h,-.27),nock)
 span(parts[2],Vector3(0,-h,-.27),nock)
 var end=nock+Vector3.BACK*(1.08+release*1.5)
 parts[3].visible=release<.99
 parts[4].visible=release<.99
 span(parts[3],end-Vector3.BACK*1.08,end)
 span(parts[4],end,end+Vector3.BACK*.105)
 return true
