extends SceneTree
# Export the actual rigid hierarchy, with standard PBR materials for DCC tools.
const Figure=preload("res://anatomy/figure.gd")
const Design=Figure.Design
static func study(i,sex):
 return Design.new(Design.RACES[i],sex,Design.sample(i,sex))

func _initialize():
 var folder=OS.get_environment("DCCAG_FIGURES")
 var race=OS.get_environment("DCCAG_RACE")
 var variant=OS.get_environment("DCCAG_SEX")
 var ear=OS.get_environment("DCCAG_EAR")
 if (race!="" and race not in Design.RACES) or variant not in ["","m","f"] or (ear!="" and (race!="elf" or ear not in ["0","1","2","3"])):
  printerr("Invalid DCCAG_RACE, DCCAG_SEX or DCCAG_EAR")
  quit(1)
  return
 if folder=="":
  printerr("Set DCCAG_FIGURES to the output directory")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute(folder)
 for i in Design.RACES.size():
  if race!="" and race!=Design.RACES[i]:continue
  for sex in 2:
   var suffix="f" if sex else "m"
   if variant!="" and variant!=suffix:continue
   var p=study(i,sex)
   if ear!="":
    var picks=p.v.duplicate()
    picks[4]=int(ear)
    p=Design.new(p.race,sex,picks)
    suffix+="_ear"+ear
   var sculpt=Figure.new(p)
   var model=sculpt.model()
   articulation(model,sculpt)
   var doc=GLTFDocument.new()
   var state=GLTFState.new()
   var path=folder.path_join(p.race+"_"+suffix+".glb")
   var err=doc.append_from_scene(model,state)
   if err==OK:err=doc.write_to_filesystem(state,path)
   model.free()
   if err!=OK:
    printerr(error_string(err),path)
    quit(1)
    return
   print("Exported ",path)
 quit()

# ArrayMesh encodes normals as unit vectors, even when given a zero delta.
# Store full target poses and let the glTF exporter subtract the base. This
# keeps the resting fingers and unblinking parts of the face unchanged.
static func morph(node,targets):
 var mesh=ArrayMesh.new()
 var base=node.mesh.surface_get_arrays(0)
 var shapes:Array[Array]=[]
 mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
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
  assert(opened[Mesh.ARRAY_VERTEX].size()==closed[Mesh.ARRAY_VERTEX].size())
  var shapes={}
  for k in 5:
   var pose=opened[Mesh.ARRAY_VERTEX].duplicate()
   var normals=opened[Mesh.ARRAY_NORMAL].duplicate()
   for i in range(sculpt.finger_starts[k],sculpt.finger_starts[k+1]):
    pose[i]=closed[Mesh.ARRAY_VERTEX][i]
    normals[i]=closed[Mesh.ARRAY_NORMAL][i]
   shapes[["Index","Middle","Ring","Little","Thumb"][k]]=[pose,normals]
  morph(node,shapes)
 var head=model.get_node("Spine/Head")
 var base=head.mesh.surface_get_arrays(0)
 var blink=base[Mesh.ARRAY_VERTEX].duplicate()
 for i in blink.size():
  var uv=base[Mesh.ARRAY_TEX_UV][i]
  if uv.x>.5:blink[i].y=lerpf(blink[i].y,uv.y,.97)
  if uv.x>1.5:blink[i].z+=.014
 morph(head,{"Blink":[blink,base[Mesh.ARRAY_NORMAL]]})
 if not sculpt.p.is_tail:return
 var tail=model.get_node("Spine/Tail")
 base=tail.mesh.surface_get_arrays(0)
 var sweep=base[Mesh.ARRAY_VERTEX].duplicate()
 for i in sweep.size():
  var t=smoothstep(.367,2.638,-sweep[i].z)
  sweep[i]+=Vector3(-1.36*t,.371*t,-.134*t)
 morph(tail,{"Sweep":[sweep,base[Mesh.ARRAY_NORMAL]]})
