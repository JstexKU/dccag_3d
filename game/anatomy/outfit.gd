extends RefCounted
const Figure=preload("res://anatomy/figure.gd")
const Portrait=preload("res://anatomy/portrait.gd")
const Design=preload("res://anatomy/design.gd")

# Bind the generated parts in joint-local space. Never rescale a wrist or
# move a shoulder to fit a mesh. Gameplay reaches and weapon sockets stay intact.
static func surface(node,parts,material):
 var result=ArrayMesh.new()
 for part in parts:
  var mesh=part[0]
  if not mesh:continue
  var tr=part[1]
  var data=mesh.surface_get_arrays(0)
  data[Mesh.ARRAY_VERTEX]=tr*data[Mesh.ARRAY_VERTEX]
  var normals=data[Mesh.ARRAY_NORMAL]
  var transform=tr.basis.inverse().transposed()
  for i in normals.size():normals[i]=(transform*normals[i]).normalized()
  data[Mesh.ARRAY_NORMAL]=normals
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
  result.surface_set_material(result.get_surface_count()-1,mesh.surface_get_material(0))
 node.mesh=result
 for i in result.get_surface_count():node.set_surface_override_material(i,material)

static func scale_at(x,y,z,at=Vector3.ZERO):
 return Transform3D(Basis.from_scale(Vector3(x,y,z)),at)

static func fit(a,race,sex,picks):
 a.anatomy=picks.size()>=Design.LABELS.size()
 a.body.visible=true
 a.gorget.scale=Vector3.ONE
 if not a.anatomy:return
 var p=Design.new(race,sex,picks)
 var sculpt=Figure.new(p)
 var face=Portrait.new(p)
 var surface_mat=ShaderMaterial.new()
 surface_mat.shader=Figure.Studio
 a.size*=p.h/Design.FRAME[race][0]/(.952 if sex else 1.)
 a.width*=lerpf(1.,p.mass,.62)*lerpf(1.,p.muscle,.33)
 a.root.scale=Vector3(a.width,1.,1.)*a.size
 var trunk=a.Spine.scale.y
 var depth=a.Spine.scale.z
 # Leave room for the class collar. At combat distance the face is
 # deliberately a little larger than in the orthographic anatomy study.
 a.gorget.scale=Vector3(.929,.916,.929)
 a.Head.position.y+=.043 if a.bib.visible else .0
 var unit=(a.Spine.position.y+a.Head.position.y*trunk)/(p.heads-1.)
 if a.bib.visible:unit*=1.164
 var size=Vector3(unit/a.width,unit/trunk,unit/depth)
 a.Head.scale=size
 a.Hat.scale*=1.83
 a.Hat.position=a.Hat.position*1.83+Vector3(0,.067,-.043)
 # Bridge the chin to the collar even when the head turns under a hood.
 var neck=p.skull*(.789 if race in ["dwarf","dragonkin","olongr"] else .649)
 if p.shared_anatomy:neck=p.head_width*(.55 if p.female else .62)
 face.loft([[-.487,neck*1.216,neck*1.074,-.068],[-.17,neck,neck,-.063],[.189,neck,neck*1.136,-.057]],p.skin,12)
 var head=face.head()
 var crown=face.crown(a.Hat.visible)
 surface(a.Head,[[head,Transform3D.IDENTITY],[crown,Transform3D.IDENTITY]],surface_mat)
 a.eyes=[surface_mat] if race!="olongr" else []
 if p.is_tail:
  var tail_mat=ShaderMaterial.new()
  tail_mat.shader=Figure.Studio
  tail_mat.set_shader_parameter("tail",true)
  var tail_transform=scale_at(size.x,size.y,unit,Vector3(0.,-.015,-.137))
  surface(a.tail,[[sculpt.tail(),tail_transform]],tail_mat)
  a.fabric.append(tail_mat)
 # The fitted torso and bare limbs occupy only uncovered armour slots.
 # Boots, gloves, blades, cloaks and armour keep their original joint hierarchy.
 if not a.bib.visible:
  a.body.visible=false
  var torso=scale_at(.275/p.width,.466/sculpt.length,.329)
  surface(a.Spine,[[sculpt.torso(),torso]],surface_mat)
  for s in [-1,1]:
   var side="L" if s<0 else "R"
   surface(a["Sleeve"+side],[[sculpt.arm(s),scale_at(.324,.286/sculpt.elbow,.324)]],surface_mat)
   surface(a["Elbow"+side],[[sculpt.bracer(s),scale_at(.313,.274/sculpt.forearm,.313)]],surface_mat)
   if p.shared_anatomy and not a.main.visible:
    # Fit the bare, relaxed palm in the wrist's rest frame. The wrist also
    # carries the weapon, so its transform is never part of this adjustment.
    var rest=Basis.from_euler(a["grip"+side]).inverse()
    var palm=rest*Basis(Vector3.UP,-s*1.148)*minf(.268,unit)
    var align=Transform3D(palm,rest*Vector3(0,.002,-.025))
    surface(a["wrist"+side],[[sculpt.hand(s),align]],surface_mat)
 for s in [-1,1]:
  var side="L" if s<0 else "R"
  if not a["shin"+side].visible:
   var y=.42/sculpt.knee
   var lower=scale_at(.343,y,.37)
   var ankle=scale_at(.343,y,.37,Vector3.DOWN*(.42-y*.236))
   surface(a["Thigh"+side],[[sculpt.leg(s),scale_at(.348,.36/(sculpt.hip-sculpt.knee),.361)]],surface_mat)
   surface(a["Knee"+side],[[sculpt.shinbone(s),lower],[sculpt.foot(s),ankle]],surface_mat)
