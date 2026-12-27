extends RefCounted

const Wardrobe=preload("res://wardrobe.gd")
const Lining=preload("res://lining.gdshader")

static func clear(a):
 a.Spine.material_overlay=null
 a.cape.transform=Transform3D.IDENTITY
 a.gorget.scale=Vector3.ONE
 for side in ["L","R"]:
  for key in ["Sleeve","Elbow","Thigh","Knee"]:
   a[key+side].material_overlay=null
  a["plate"+side].quaternion=Quaternion.IDENTITY
  if a.has("shoe"+side):a["shoe"+side].visible=false
  for key in ["cuff","instep"]:
   a[key+side].transform=Transform3D.IDENTITY

static func lining(part,hem,torso=false):
 var palette=Wardrobe.MATERIALS.get(part.get("material",""),Wardrobe.MATERIALS.iron)
 var mat=ShaderMaterial.new()
 mat.shader=Lining
 mat.set_shader_parameter("fabric",Color(palette[0]).darkened(.32))
 mat.set_shader_parameter("piping",Color(palette[2]))
 mat.set_shader_parameter("hem",hem)
 mat.set_shader_parameter("torso",torso)
 return mat

# Measure only the section under each rigid piece in its parent joint's
# local space. Exclude the neck, hand and toe from the adjacent measurements.
static func section(node,low,high,surface=0):
 var points=node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
 var box=AABB()
 var first=true
 for v in points:
  if v.y<low or v.y>high:continue
  if first:
   box.position=v
   first=false
  else:box=box.expand(v)
 return node.mesh.get_aabb() if first else box

static func civilian(a,color):
 var leather={"material":"raw_leather"}
 var shirt=lining({"material":"linen"},.48,true)
 shirt.set_shader_parameter("fabric",color.darkened(.24))
 shirt.set_shader_parameter("belt",true)
 var sleeves=lining({"material":"linen"},-.23)
 sleeves.set_shader_parameter("fabric",color.darkened(.39))
 var trousers=lining(leather,-.29)
 a.Spine.material_overlay=shirt
 for side in ["L","R"]:
  a["Sleeve"+side].material_overlay=sleeves
  a["Elbow"+side].material_overlay=sleeves
  a["Thigh"+side].material_overlay=trousers
  var knee=a["Knee"+side]
  knee.material_overlay=trousers
  boot(a,side,section(knee,-1.,0.,1),section(knee,-.365,-.289),leather)

static func apply(a,p,parts):
 if a.Hat.visible:
  var contour=p.skull/p.FRAME[p.race][6]
  var radius=p.skull/.39
  var rise=1.18 if a.soft_hood and p.race=="olongr" else 1.03
  a.Hat.scale*=Vector3(1.77*radius,1.81*rise,1.76*contour)
  a.Hat.position+=Vector3(0,.085,-.043)
  if p.race in ["beastman","dragonkin","olongr"] and not a.soft_hood:a.Hat.position.y+=.065
  if a.headgear.begins_with("mill_wizard"):a.Hat.position.y+=.05
 a.cape.visible=a.cape.visible and a.bib.visible
 if parts.size()!=4:return
 if a.bib.visible:
  var chest=section(a.Spine,.21,.465)
  var heavy=parts[2].get("category","")=="heavy"
  var room=1.10 if heavy else 1.045
  var span=chest.size.x*.5
  var front=chest.end.z*room
  a.Spine.material_overlay=lining(parts[2],.485,true)
  # Wide winged forms must leave room for the arm sockets.
  var sockets=absf(a.SleeveR.position.x-a.SleeveL.position.x)
  var chest_width=minf(span*room/.275,sockets*1.04/a.bib.mesh.get_aabb().size.x)
  a.bib.scale=Vector3(chest_width,.94,front/.252)
  a.bib.position=Vector3(0,.014,.006)
  a.gorget.scale=Vector3(.94,.94,.96)
  var drop=a.cape.mesh.get_aabb().size.y*a.Spine.scale.y
  var length=minf(1.,(a.Spine.position.y+.466*a.Spine.scale.y-.23)/drop)
  a.cape.scale=Vector3(span/.275,length,-chest.position.z/.19)
  a.cape.position.y=.466-length*a.cape.mesh.get_aabb().end.y
  var sleeves=lining(parts[2],-.235)
  var left=section(a.SleeveL,-.095,.13)
  var right=section(a.SleeveR,-.095,.13)
  var span_arm=left.size.max(right.size)
  var radius=maxf(-a.plateL.mesh.get_aabb().position.z,-a.plateR.mesh.get_aabb().position.z)
  for side in ["L","R"]:
   var sleeve=a["Sleeve"+side]
   var elbow=a["Elbow"+side]
   sleeve.material_overlay=sleeves
   elbow.material_overlay=sleeves
   var shoulder=left if side=="L" else right
   var plate=a["plate"+side]
   var fit=span_arm*.5*(1.37 if heavy else 1.20)/radius
   # Limit the crest width independently of the depth of the sleeve.
   var width=plate.mesh.get_aabb().size.x*sleeve.scale.x
   var target=sockets*(.54 if heavy else .45)
   fit.x=clampf(lerpf(fit.x,target/width,.52),fit.x*.84,fit.x*1.16)
   plate.scale=Vector3(fit.x,(fit.x+fit.z)*.55,fit.z)
   plate.position=Vector3((-.12 if side=="L" else .12)*span_arm.x,.007,shoulder.get_center().z)
   a["cap_rest"+side]=plate.position
   var forearm=section(elbow,-.248,-.174)
   var cuff=a["cuff"+side]
   var cuff_width=cuff.mesh.get_aabb().size.x
   cuff.scale=Vector3(forearm.size.x*1.14/cuff_width,1.,forearm.size.z*1.14/cuff_width)
   cuff.position=Vector3(forearm.get_center().x,0,forearm.get_center().z)
 if not a.shinR.visible:return
 var hose=lining(parts[3],-.29)
 for side in ["L","R"]:
  var leg=a["Thigh"+side]
  var knee=a["Knee"+side]
  leg.material_overlay=hose
  knee.material_overlay=hose
  var calf=section(knee,-.27,.0)
  var shin=a["shin"+side]
  var width=minf(calf.size.x*1.16,2.*absf(leg.position.x)/leg.scale.x-.004)
  shin.scale=Vector3(width/shin.mesh.get_aabb().size.x,.98,calf.size.z*1.16/shin.mesh.get_aabb().size.z)
  shin.position=Vector3(0,0,calf.get_center().z)
  # The instep mesh is a closed band around the ankle. Its front jewel
  # must clear the foot, but the back rim must not follow the toes.
  var instep=a["instep"+side]
  var bounds=instep.mesh.get_aabb()
  var ankle=section(knee,-.365,-.289)
  var foot=section(knee,-1.,0.,1)
  var ankle_y=foot.end.y+.015
  var height=minf(.84,(ankle_y-foot.position.y-.012)/(-bounds.position.y+bounds.get_center().y))
  instep.scale=Vector3(ankle.size.x*1.27/bounds.size.x,height,ankle.size.z*1.34/bounds.size.x)
  instep.position=Vector3(ankle.get_center().x,ankle_y-height*bounds.get_center().y,ankle.get_center().z)

  boot(a,side,foot,ankle,parts[3])

# Separate leather upper and welt, fitted to the foot rather than the shin.
static func boot(a,side,foot,ankle,part):
 var key="shoe"+side
 if not a.has(key):
  a[key]=MeshInstance3D.new()
  a["Knee"+side].add_child(a[key])
 var shoe=a[key]
 var form=preload("res://anatomy/facets.gd").new()
 var palette=Wardrobe.MATERIALS.get(part.get("material",""),Wardrobe.MATERIALS.iron)
 var upper=Color(palette[0]).darkened(.35).srgb_to_linear()
 var sole=Color("2a1d24").srgb_to_linear()
 var trim=Color(palette[2]).srgb_to_linear()
 var w=foot.size.x*.62
 var z=foot.size.z*.57
 var h=foot.size.y
 var heel=ankle.get_center().z-foot.get_center().z
 form.loft([[-.006,w*.96,z],[.004,w,z],[.011,w,z],
  [.015,w*.98,z*.99],[h*.62,w*.96,z*.97],
  [h*.78,w*.88,z*.83,heel*.32],[h*.98,w*.81,z*.57,heel*.77],
  [h+.015,ankle.size.x*.56,ankle.size.z*.56,heel]],
  [sole,sole,trim,sole,upper,upper.lightened(.12),upper,upper],16,.63)
 shoe.mesh=form.finish()
 shoe.position=Vector3(foot.get_center().x,foot.position.y,foot.get_center().z)
 shoe.set_surface_override_material(0,a.Spine.get_active_material(0))
 shoe.visible=true

# Shoulder caps float on straps. As the upper arm rises, let the cap slide
# upwards while its outer crest stays aligned with the torso.
static func shoulders(a):
 if not a.get("anatomy",false) or not a.bib.visible:return
 for side in ["L","R"]:
  var arm=a["Sleeve"+side]
  var cap=a["plate"+side]
  var inverse=arm.quaternion.inverse()
  var lift=smoothstep(.10,1.35,1.-(arm.quaternion*Vector3.DOWN).dot(Vector3.DOWN))
  cap.quaternion=Quaternion.IDENTITY.slerp(inverse,.73*lift)
  cap.position=inverse*(a["cap_rest"+side]+Vector3.UP*.042*lift)
