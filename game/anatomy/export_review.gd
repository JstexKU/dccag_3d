extends SceneTree
# Export the actual rigid hierarchy, with standard PBR materials for DCC tools.
const Figure=preload("res://anatomy/figure.gd")
const Design=Figure.Design
static func study(i,sex):
 return Design.new(Design.RACES[i],sex,Design.sample(i,sex))

func _initialize():
 var folder=OS.get_environment("DCCAG_FIGURES")
 if folder=="":
  printerr("Set DCCAG_FIGURES to the output directory")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute(folder)
 for i in Design.RACES.size():
  for sex in 2:
   var p=study(i,sex)
   var sculpt=Figure.new(p)
   var model=sculpt.model()
   articulation(model,sculpt)
   var doc=GLTFDocument.new()
   var state=GLTFState.new()
   var path=folder.path_join(p.race+("_f" if sex else "_m")+".glb")
   var err=doc.append_from_scene(model,state)
   if err==OK:err=doc.write_to_filesystem(state,path)
   model.free()
   if err!=OK:
    printerr(error_string(err),path)
    quit(1)
    return
   print("Exported ",path)
 quit()

# Author relative morph targets on the export only. Independent fingers can
# share a single draw call. The game uses its cheaper grip socket for weapons.
static func morph(node,targets):
 var mesh=ArrayMesh.new()
 var base=node.mesh.surface_get_arrays(0)
 var shapes:Array[Array]=[]
 mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
 for key in targets:
  mesh.add_blend_shape(key)
  var shape=[]
  shape.resize(Mesh.ARRAY_MAX)
  shape[Mesh.ARRAY_VERTEX]=targets[key][0]
  shape[Mesh.ARRAY_NORMAL]=targets[key][1]
  shapes.append(shape)
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,shapes)
 mesh.surface_set_material(0,node.mesh.surface_get_material(0))
 node.mesh=mesh

static func articulation(model,sculpt):
 for s in [-1,1]:
  var node=model.find_child("WristL" if s<0 else "WristR",true,false)
  var opened=node.mesh.surface_get_arrays(0)
  var closed=sculpt.hand(s,true).surface_get_arrays(0)
  var n=opened[Mesh.ARRAY_VERTEX].size()
  assert(n==closed[Mesh.ARRAY_VERTEX].size())
  var shapes={}
  for k in 5:
   var delta=PackedVector3Array()
   var normal=PackedVector3Array()
   delta.resize(n)
   normal.resize(n)
   for i in range(sculpt.finger_starts[k],sculpt.finger_starts[k+1]):
    delta[i]=closed[Mesh.ARRAY_VERTEX][i]-opened[Mesh.ARRAY_VERTEX][i]
    normal[i]=closed[Mesh.ARRAY_NORMAL][i]-opened[Mesh.ARRAY_NORMAL][i]
   shapes[["Index","Middle","Ring","Little","Thumb"][k]]=[delta,normal]
  morph(node,shapes)
 var head=model.get_node("Spine/Head")
 var base=head.mesh.surface_get_arrays(0)
 var points=base[Mesh.ARRAY_VERTEX]
 var delta=PackedVector3Array()
 var normal=PackedVector3Array()
 delta.resize(points.size())
 normal.resize(points.size())
 for i in points.size():
  var uv=base[Mesh.ARRAY_TEX_UV][i]
  if uv.x>.5:delta[i]=Vector3.UP*(uv.y-points[i].y)*.97
 morph(head,{"Blink":[delta,normal]})
 if not sculpt.p.is_tail:return
 var tail=model.get_node("Spine/Tail")
 points=tail.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 delta=PackedVector3Array()
 normal=PackedVector3Array()
 delta.resize(points.size())
 normal.resize(points.size())
 for i in points.size():
  var t=smoothstep(.367,2.638,-points[i].z)
  delta[i]=Vector3(-1.36*t,.371*t,-.134*t)
 morph(tail,{"Sweep":[delta,normal]})
