extends RefCounted

# Atelier exports a continuous string. Champions subdivides it into four
# spans. Keep the end caps, inlays and the original surface order.
static func split(source):
 if source.has_meta("unstrung"):return source.get_meta("unstrung")
 var body=ArrayMesh.new()
 var ends=Vector2.ZERO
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
   var lo=minf(a.y,minf(b.y,c.y))
   var hi=maxf(a.y,maxf(b.y,c.y))
   # Even the shortest quarter-span exceeds .32. Decoration at the
   # tips lies in the same plane but has much shorter edges.
   if hi-lo>.32 and maxf(absf(a.z+.27),maxf(absf(b.z+.27),absf(c.z+.27)))<.012 and maxf(absf(a.x),maxf(absf(b.x),absf(c.x)))<.012:
    ends.x=minf(ends.x,lo)
    ends.y=maxf(ends.y,hi)
   else:
    for j in 3:keep.append(indices[i+j])
  if keep.is_empty():return null
  data[Mesh.ARRAY_INDEX]=keep
  body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
  body.surface_set_material(surface,source.surface_get_material(surface))
 if ends.x>-.65 or ends.y<.65 or absf(ends.x+ends.y)>.002:return null
 body.set_meta("tip",ends.y)
 source.set_meta("unstrung",body)
 return body

static func string_part(parent):
 var node=MeshInstance3D.new()
 var shape=CylinderMesh.new()
 shape.radial_segments=6
 shape.rings=0
 shape.top_radius=.009
 shape.bottom_radius=.009
 shape.height=1.
 shape.material=StandardMaterial3D.new()
 shape.material.albedo_color=Color("e6d6ad")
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

const Arrow=preload("res://arrow.gd")
const LOOSE=.29
const FREE=.32
const DRAW=.31
# Run the shaft beside the riser rather than through its centreline.
const PASS_ANGLE=.156
const SHAFT=Vector3(sin(PASS_ANGLE),0,cos(PASS_ANGLE))

static func pull(a,nock):
 if not a.has("bow_rest"):
  var body=split(a.main.mesh)
  if body==null:return false
  a.bow_rest=a.main.mesh
  a.main.mesh=body
 if not a.has("bow_parts"):
  var root=Node3D.new()
  a.main.add_child(root)
  a.bow_parts=[root,string_part(root),string_part(root),Arrow.mount(root)]
 var parts=a.bow_parts
 parts[0].show()
 var h=a.main.mesh.get_meta("tip")
 span(parts[1],Vector3(0,h,-.27),nock)
 span(parts[2],Vector3(0,-h,-.27),nock)
 # Reuse the same shaft in flight. Spare shafts are used only on
 # attacks that actually have multiple damage targets.
 for i in range(3,parts.size()):parts[i].hide()
 return true

static func flight(a,nock,u,impact,targets):
 if u>impact and not is_equal_approx(u,impact):return
 var parts=a.bow_parts
 var aim=Basis(Vector3.UP,PASS_ANGLE)
 var count=maxi(1,targets.size()) if u>FREE else 1
 for i in count:
  if parts.size()<=3+i:parts.append(Arrow.mount(parts[0]))
  var shaft=parts[3+i]
  shaft.show()
  if u<=FREE:
   shaft.transform=Transform3D(aim,nock)
   continue
  # The tip reaches the target on the gameplay impact frame. A quadratic
  # arc starts tangent to the shaft, so both position and orientation
  # agree with the nocked pose even when the animation skips frames.
  var start=nock+SHAFT*Arrow.LENGTH
  var end=a.main.to_local(targets[i]) if targets else start+SHAFT*8.
  var q=minf(1.,(u-FREE)/(impact-FREE))
  var delta=end-start
  var tangent=SHAFT*delta.length()
  var bend=delta-tangent
  var tip=start+q*(tangent+q*bend)
  var direction=(tangent+2.*q*bend).normalized()
  var basis=Basis(Quaternion(SHAFT,direction))*aim
  shaft.transform=Transform3D(basis,tip-direction*Arrow.LENGTH)
