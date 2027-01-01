extends RefCounted

const Wardrobe=preload("res://wardrobe.gd")
const Lining=preload("res://lining.gdshader")

const CoveredFoot=preload("res://covered_foot.gdshader")
const HeadFit=preload("res://head_fit.gd")
const HoodDrape=preload("res://hood_drape.gd")
const Limbs=preload("res://limb_gear.gd")
const Cut=preload("res://armour_cut.gd")
const Civilian=preload("res://civilian_clothes.gd")

static func clear(a):
 if a.has("keeper"):a.keeper.hide()
 Civilian.clear(a)
 a.diadem.scale=Vector3.ONE
 if a.has("hat_band"):a.hat_band.hide()
 if a.has("pelerine"):a.pelerine.hide()
 Cut.clear(a)
 a.Spine.material_overlay=null
 a.cape.transform=Transform3D.IDENTITY
 a.gorget.scale=Vector3.ONE
 for side in ["L","R"]:
  for key in ["Sleeve","Elbow","Thigh","Knee"]:
   a[key+side].material_overlay=null
  if a.drake or a.design.race=="olongr":
   a["Sleeve"+side].material_override=null
   a["Thigh"+side].material_override=null
   a["Elbow"+side].get_active_material(0).set_shader_parameter("sleeve_hem",1.)
  a["plate"+side].quaternion=Quaternion.IDENTITY
  if a.has("shoe"+side):
   a["shoe"+side].hide()
   var knee=a["Knee"+side]
   if knee.has_meta("bare_leg"):
    var bare=knee.get_meta("bare_leg")
    for surface in 2:knee.set_surface_override_material(surface,bare[surface])
    knee.remove_meta("bare_leg")
  # Stowing can copy the glove to the open palm's surface override.
  var hand=a["wrist"+side]
  if hand.material_override and hand.get_surface_override_material(0)==hand.material_override:
   hand.set_surface_override_material(0,a.Spine.get_active_material(0))
  hand.material_override=null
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

# On the steep return faces of a scute an enlarged copy of the skin
# intersects the original. Use a single cloth surface on covered limbs.
# The elbow material already tracks the wrist and the opening of the glove.
static func dress_scales(a):
 if not a.drake and a.design.race!="olongr":return
 var covered=["Sleeve","Thigh"] if a.drake else ["Sleeve"]
 for side in ["L","R"]:
  for key in covered:
   var node=a[key+side]
   var cloth=node.material_overlay
   if cloth:
    cloth.set_shader_parameter("fitted_limb",true)
    node.material_override=cloth
    node.material_overlay=null
  var elbow=a["Elbow"+side]
  var sleeve=elbow.material_overlay
  if sleeve:
   var arm=elbow.get_active_material(0)
   arm.set_shader_parameter("sleeve_hem",sleeve.get_shader_parameter("hem"))
   arm.set_shader_parameter("sleeve_colour",sleeve.get_shader_parameter("fabric"))
   arm.set_shader_parameter("sleeve_trim",sleeve.get_shader_parameter("piping"))
   elbow.material_overlay=null

static func civilian(a,index,scene):
 var look=Civilian.outfit(index,scene)
 var colors=Civilian.DYES[look[1]]
 Civilian.wear(a,look,section)
 var leather={"material":"raw_leather"}
 var shirt=lining({"material":"linen"},.48,true)
 shirt.set_shader_parameter("fabric",Color(colors[0]))
 shirt.set_shader_parameter("belt",true)
 if Civilian.low_collar(a,look[0]):
  shirt.set_shader_parameter("neck",.104)
  shirt.set_shader_parameter("span",absf(a.SleeveL.position.x))
 var sleeves=lining({"material":"linen"},-.23)
 sleeves.set_shader_parameter("fabric",Color(colors[1]).darkened(.14))
 var trousers=lining(leather,-.29)
 trousers.set_shader_parameter("fabric",Color(colors[3]))
 a.Spine.material_overlay=shirt
 for side in ["L","R"]:
  a["Sleeve"+side].material_overlay=sleeves
  a["Elbow"+side].material_overlay=sleeves.duplicate()
  a["Thigh"+side].material_overlay=trousers
  var knee=a["Knee"+side]
  knee.material_overlay=trousers
  boot(a,side,section(knee,-1.,0.,1),section(knee,-.365,-.289),leather)
 dress_scales(a)

static func apply(a,p,parts,gear,job=""):
 preload("res://shield_loop.gd").fit(a)
 if a.Hat.visible:
  var item=parts[1] if parts.size()==4 else {}
  var palette=Wardrobe.relief_palette(item,p.race,true)
  HeadFit.fit(a,p,section,palette)
 a.cape.visible=a.cape.visible and a.bib.visible
 if parts.size()!=4:return
 var fitted=Limbs.CUTS.has(job)
 var leg_cut=clampi(int(gear[7]),1,4) if gear.size()>=8 and a.shinR.visible else 1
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
   a["cap_span"+side]=sleeve.mesh.get_aabb().size.x
   var plate=a["plate"+side]
   var fit=span_arm*.5*(1.37 if heavy else 1.20)/radius
   # Limit the crest width independently of the depth of the sleeve.
   var width=plate.mesh.get_aabb().size.x*sleeve.scale.x
   var target=sockets*(.54 if heavy else .45)
   fit.x=clampf(lerpf(fit.x,target/width,.52),fit.x*.84,fit.x*1.16)
   plate.scale=Vector3(fit.x,(fit.x+fit.z)*.55,fit.z)
   plate.position=Vector3((-.12 if side=="L" else .12)*span_arm.x,.007,shoulder.get_center().z)
   if p.race=="olongr":
    # Set the lining just above the highest crystal, independently of width.
    var crown=plate.mesh.get_aabb().end.y*plate.scale.y
    plate.position.y=maxf(plate.position.y,shoulder.end.y+.015-crown)
   a["cap_rest"+side]=plate.position
   var forearm=section(elbow,-.248,-.174)
   var cuff=a["cuff"+side]
   var cuff_width=cuff.mesh.get_aabb().size.x
   cuff.scale=Vector3(forearm.size.x*1.14/cuff_width,1.,forearm.size.z*1.14/cuff_width)
   cuff.position=Vector3(forearm.get_center().x,0,forearm.get_center().z)
  var chest_cut=clampi(int(gear[6]),1,4) if gear.size()>=8 else 1
  Cut.fit(a,parts[2],chest_cut,section,job,leg_cut)
  # Tailoring changes the shared fabric first. Each wrist then needs its own frame.
  for side in ["L","R"]:
   var fore=a["Elbow"+side]
   if fore.material_overlay==sleeves:fore.material_overlay=sleeves.duplicate()
  if fitted:Limbs.arms(a,parts[2],chest_cut,job)
 elif a.main.visible:
  Cut.unarmoured(a,section,leg_cut)
 var kind=HeadFit.style(a)
 if kind in HeadFit.HOODS:HoodDrape.fit(a,kind,parts,section)
 # With no tunic the leg slot still supplies its own trousers.
 if not a.bib.visible and a.shinR.visible:
  for side in ["L","R"]:Cut.breeches(a,side,leg_cut,section)
 if not a.shinR.visible:
  dress_scales(a)
  return
 var hose=lining(parts[3],-.29)
 var trousers=["38313b","283343","452b2b","2a3835"][leg_cut-1]
 hose.set_shader_parameter("fabric",Color(trousers).srgb_to_linear() if a.drake or (job=="monk" and Cut.Robes.applies(a,job)) else Color(trousers))
 hose.set_shader_parameter("piping",Color("785238"))
 for side in ["L","R"]:
  var leg=a["Thigh"+side]
  var knee=a["Knee"+side]
  leg.material_overlay=hose
  knee.material_overlay=hose
  var ankle=section(knee,-.365,-.289)
  var foot=section(knee,-1.,0.,1)
  if fitted or Cut.Robes.applies(a,job):
   Limbs.legs(a,side,parts[3],leg_cut,job,foot)
   boot(a,side,foot,ankle,parts[3],job,leg_cut)
   continue
  var calf=section(knee,-.27,.0)
  var shin=a["shin"+side]
  var width=minf(calf.size.x*1.16,2.*absf(leg.position.x)/leg.scale.x-.004)
  shin.scale=Vector3(width/shin.mesh.get_aabb().size.x,.98,calf.size.z*1.16/shin.mesh.get_aabb().size.z)
  shin.position=Vector3(0,0,calf.get_center().z)
  # The instep mesh is a closed band around the ankle. Its front jewel
  # must clear the foot, but the back rim must not follow the toes.
  var instep=a["instep"+side]
  var bounds=instep.mesh.get_aabb()
  var ankle_y=foot.end.y+.015
  var height=minf(.84,(ankle_y-foot.position.y-.012)/(-bounds.position.y+bounds.get_center().y))
  instep.scale=Vector3(ankle.size.x*1.27/bounds.size.x,height,ankle.size.z*1.34/bounds.size.x)
  instep.position=Vector3(ankle.get_center().x,ankle_y-height*bounds.get_center().y,ankle.get_center().z)

  boot(a,side,foot,ankle,parts[3])

 dress_scales(a)

# Separate leather upper and welt, fitted to the foot rather than the shin.
static func boot(a,side,foot,ankle,part,job="",cut=1):
 var key="shoe"+side
 if not a.has(key):
  a[key]=MeshInstance3D.new()
  a["Knee"+side].add_child(a[key])
 var shoe=a[key]
 var knee=a["Knee"+side]
 # A node overlay also draws over the separately animated toes. Restrict
 # the trouser pass to the shin, keeping shared skin materials untouched.
 if not knee.has_meta("bare_leg"):
  knee.set_meta("bare_leg",[knee.get_surface_override_material(0),knee.get_surface_override_material(1)])
  var shin
  if a.drake:
   # The scutes have steep return faces. An expanded second pass cuts
   # across them. Dress the actual calf surface up to the boot instead.
   shin=knee.material_overlay
   shin.set_shader_parameter("fitted_limb",true)
  else:
   shin=knee.get_active_material(0).duplicate()
   shin.next_pass=knee.material_overlay
  knee.material_overlay=null
  knee.set_surface_override_material(0,shin)
  var covered=ShaderMaterial.new()
  covered.shader=CoveredFoot
  knee.set_surface_override_material(1,covered)
 shoe.transform=Transform3D.IDENTITY
 var form=preload("res://anatomy/facets.gd").new()
 var palette=Wardrobe.MATERIALS.get(part.get("material",""),Wardrobe.MATERIALS.iron)
 var upper=Color(palette[0]).darkened(.35).srgb_to_linear()
 var sole=Color("2a1d24").srgb_to_linear()
 var trim=Color(palette[2]).srgb_to_linear()
 var toe=upper
 var vamp=upper.lightened(.12)
 if job!="":
  var col=Limbs.colors(part,job)
  upper=col[3]
  toe=col[0]
  vamp=col[1] if job in ["warrior","tank","paladin"] else col[0].darkened(.23)
  trim=col[2] if cut>=3 and job!="rogue" else col[3]
  if Limbs.WRAPS.has(job):
   toe=upper.lerp(col[0],.15)
   vamp=toe.lightened(.044)
   trim=Color(Cut.Robes.BORDER[job]).darkened(.35).srgb_to_linear()
 if a.drake:
  var plated=part.get("category","")=="heavy"
  preload("res://dragon_boot.gd").build(form,-1. if side=="L" else 1.,foot,ankle,upper,sole,trim,toe,vamp,plated)
  shoe.position=Vector3.UP*foot.position.y
 else:
  var w=foot.size.x*.62*(1.035 if job!="" else 1.)
  var z=foot.size.z*.57*(1.03 if job!="" else 1.)
  var h=foot.size.y
  var heel=ankle.get_center().z-foot.get_center().z
  form.loft([[-.006,w*.96,z],[.004,w,z],[.011,w,z],
   [.015,w*.98,z*.99],[h*.62,w*.96,z*.97],
   [h*.78,w*.88,z*.83,heel*.32],[h*.98,w*.81,z*.57,heel*.77],
   [h+.015,ankle.size.x*.56,ankle.size.z*.56,heel]],
   [sole,sole,trim,sole,toe,vamp,upper,upper],16,.63)
  shoe.position=Vector3(foot.get_center().x,foot.position.y,foot.get_center().z)
 shoe.mesh=form.finish()
 shoe.set_surface_override_material(0,a.Spine.get_active_material(0))
 shoe.visible=true

# Shoulder caps float on straps. As the upper arm rises, let the cap slide
# upwards while its outer crest stays aligned with the torso.
static func shoulders(a):
 if a.get("anatomy",false):preload("res://anatomy/carpus.gd").update(a)
 if a.has("belt_load"):preload("res://belt_fit.gd").clear_path(a)
 if a.has("lower_mounts"):
  Cut.Plates.adjust_straps(a)
 if a.has("poleynL") and a.poleynL.visible:
  for side in ["L","R"]:
   a["poleyn"+side].quaternion=Quaternion.IDENTITY.slerp(a["Knee"+side].quaternion,.5)
 if not a.get("anatomy",false) or not a.bib.visible:return
 if a.has("skirt") and a.skirt.visible:Civilian.drape(a)
 for side in ["L","R"]:
  var arm=a["Sleeve"+side]
  var cap=a["plate"+side]
  if cap.mesh.has_meta("armband"):continue
  var inverse=arm.quaternion.inverse()
  var down=arm.quaternion*Vector3.DOWN
  var lift=smoothstep(.10,1.35,1.-down.dot(Vector3.DOWN))
  var fitted=cap.mesh.has_meta("leather_cap") or cap.mesh.has_meta("fitted_plate")
  if fitted:
   # The outer edge can ride up with an abducted arm. Crossing the
   # chest must not drag that edge underneath the deltoid.
   var side_sign=-1. if side=="L" else 1.
   var lateral=maxf(0.,down.x*side_sign)
   var pitch=-down.z*(.68+.21*lift)
   var roll=side_sign*(.61*lateral+.31*lift)
   var swing=Quaternion(Vector3.BACK,roll)*Quaternion(Vector3.RIGHT,pitch)
   cap.quaternion=inverse*swing
   var slide=Vector3(side_sign*.34,.57,down.z*.28)*lift*a["cap_span"+side]
   if a.design.race=="olongr":
    # The mineral ridge turns with the joint. Keep the cap centred over
    # the pivot and lift along its own normal rather than across the ridge.
    var travel=lerpf(.39,.17,smoothstep(.35,.8,down.z))
    # The arm drawing across the chest needs room at the inner lip.
    var inward=smoothstep(.15,.55,-down.x*side_sign)
    travel=lerpf(travel,.35,inward)
    var rise=lerpf(.068,.12,inward)*lift*a["cap_span"+side]
    slide=slide*travel+swing*Vector3.UP*rise
   cap.position=inverse*(a["cap_rest"+side]+slide.limit_length(.107))
   continue
  cap.quaternion=Quaternion.IDENTITY.slerp(inverse,.73*lift)
  cap.position=inverse*(a["cap_rest"+side]+Vector3.UP*.042*lift)
