extends RefCounted

# Socket motion is fixed before this pass. Frame columns are the transverse,
# proximal and palmar axes in elbow space. Lengths are in Walker units.
const MaterialCode=preload("res://anatomy/forearm.gdshader")
const Rig=preload("res://anatomy/hand_rig.gd")

static func bind(a,sculpt):
 var wrists=[]
 a.carpus=wrists
 for s in [-1,1]:
  var side="L" if s<0 else "R"
  var e=a["Elbow"+side]
  var w=a["wrist"+side]
  var arm=-e.position.y/sculpt.elbow
  var scale=arm*sculpt.p.palm
  var extent=Vector2(.38,.268)*scale
  if sculpt.uses_hand_rig():
   var fit=Rig.fit(sculpt.p,s).abs()*arm
   extent=Vector2(.334*fit.x,.242*fit.z)
  var mat=ShaderMaterial.new()
  mat.shader=MaterialCode
  mat.set_shader_parameter("wrist_size",extent)
  mat.set_shader_parameter("glove",Color.TRANSPARENT)
  mat.set_shader_parameter("length_arm",-w.get_meta("joint",w.position).y)
  mat.set_shader_parameter("side",float(s))
  e.set_surface_override_material(0,mat)
  var rest=Basis.from_euler(a["grip"+side]).inverse()
  var free=Transform3D(rest*Basis(Vector3.UP,-s*1.148),rest*Vector3(0,.002,-.025))
  var closed=Basis(Vector3.UP,-s*PI*.5)*Basis(Vector3.BACK,s*PI*.5)
  wrists.append([mat,free,closed,Transform3D.IDENTITY,null,null,null,w,e])

# Keep the anatomical palm basis continuous when switching from a relaxed
# hand to an open grip mesh, whose origin is at the handle.
static func enter_grip(a,side):
 if not a.has("carpus"):return
 var entry=a.carpus[0 if side=="L" else 1]
 var w:MeshInstance3D=entry[7]
 w.quaternion*= (entry[1].basis*entry[2].inverse()).get_rotation_quaternion()

static func update(a):
 if not a.has("carpus"):return
 for entry in a.carpus:
  var w:MeshInstance3D=entry[7]
  var elbow:MeshInstance3D=entry[8]
  var sleeve=elbow.material_overlay
  var glove=w.material_override
  var mesh=w.mesh
  var changed=sleeve!=entry[4]
  if changed:
   entry[4]=sleeve
   if sleeve:
    for key in ["length_arm","side","wrist_size"]:
     sleeve.set_shader_parameter(key,entry[0].get_shader_parameter(key))
  if glove!=entry[5]:
   entry[5]=glove
   var dye=Color.TRANSPARENT
   if glove is ShaderMaterial and glove.shader==preload("res://enamel.gdshader"):
    dye=glove.get_shader_parameter("dye").srgb_to_linear()
   elif glove is ShaderMaterial and glove.shader==preload("res://dragon_glove.gdshader"):
    dye=glove.get_shader_parameter("leather")
   entry[0].set_shader_parameter("glove",dye)
  var socket:Transform3D=w.transform
  if not changed and mesh==entry[6] and socket.is_equal_approx(entry[3]):continue
  entry[3]=socket
  entry[6]=mesh
  var frame:Transform3D=socket.orthonormalized()
  if mesh.has_meta("offset"):
   frame.origin-=frame.basis*mesh.get_meta("offset")
   frame.basis*=entry[2]
  else:frame*=entry[1]
  entry[0].set_shader_parameter("palm",frame)
  if sleeve:sleeve.set_shader_parameter("palm",frame)
