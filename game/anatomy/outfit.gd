extends RefCounted
const Grasp=preload("res://grasp.gd")
const HeadFit=preload("res://head_fit.gd")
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
  if mesh.has_meta("knuckles"):result.set_meta("knuckles",mesh.get_meta("knuckles"))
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

# The workshop figure uses head lengths. Map it to the Walker pivots once,
# independently of the chest and leg slots. Armour only reads this pose.
# Match the former adult human height in the city, keeping race proportions.
const WORLD_SCALE=1.95/1.81

static func fit(a,race,sex,picks,templates=null):
 var key=[race,sex,picks,HeadFit.hair_mode(a),a.main.visible,a.off.visible,a.gripL,a.gripR,a.weapon,a.shield,a.main.mesh,a.off.mesh]
 if a.get("figure_key")!=key:
  a.figure_key=key.duplicate(true)
  a.design=Design.new(race,sex,picks)
  build(a,a.design,templates)
 if a.tail.visible:a.fabric.append(a.tail.get_active_material(0))
 return a.design

# World length and source mesh length for a representative item. World
# lengths are rounded means from the 14 workshop figures, independent of
# the current wielder. Other forms keep their relative length differences.
const WEAPON_LENGTH={
 "blade":Vector2(1.,1.46),"thrust":Vector2(1.037,1.52),
 "axe":Vector2(.825,1.30),"hammer":Vector2(.845,1.35),"mace":Vector2(.813,1.35),
 "knives":Vector2(.577,1.04),"dagger":Vector2(.543,1.02),
 "bow":Vector2(1.421,1.86),"spell":Vector2(1.530,2.0),
 "book":Vector2(.483,.72),"song":Vector2(.806,1.27)}

static func socket_scale(a,figure,side,arm):
 var item=a.main if side=="L" else a.off
 if not item.visible:return 1.
 var length=item.mesh.get_aabb().size.y
 # Fist weapons share a transverse grip (.229 units). Keep its world
 # width close to a closed hand, independently of blade length.
 if a.weapon in ["fist","claw"]:
  return .49*(figure.p.heads*arm)/figure.p.h
 var scale_factor=.774
 if length>.01:
  if side=="R" and a.shield:
   scale_factor=(.547+.733*(length-.65))/length
  elif WEAPON_LENGTH.has(a.weapon):
   var ref=WEAPON_LENGTH[a.weapon]
   scale_factor=ref.x*pow(length/ref.y,.60)/length
 var p=figure.p
 return scale_factor*(p.heads*arm)/p.h

static func build(a,p,templates=null):
 var sculpt=Figure.new(p)
 var face=Portrait.new(p)
 var skin=ShaderMaterial.new()
 skin.shader=Figure.Studio
 a.blink=0.
 a.eyes=[skin] if p.race!="olongr" else []
 a.size=p.h*WORLD_SCALE/1.8
 a.width=1.
 a.root.scale=Vector3.ONE*a.size
 # Unarmed townspeople share geometry, never poses or animated materials.
 var key=[p.race,p.female,p.v,HeadFit.hair_mode(a)]
 if templates!=null and templates.has(key):
  for part in templates[key]:
   var node=a[part]
   var entry=templates[key][part]
   node.mesh=entry[0]
   node.position=entry[1]
   node.scale=entry[2]
   var mat=skin
   if part=="tail":
    mat=skin.duplicate()
    mat.set_shader_parameter("tail",true)
   for i in node.mesh.get_surface_count():node.set_surface_override_material(i,mat)
  preload("res://anatomy/carpus.gd").bind(a,sculpt)
  return
 var unit=1.8/p.heads
 var torso=.466/sculpt.length
 a.Spine.position.y=unit*sculpt.hip
 a.Spine.scale=Vector3.ONE*unit/torso
 a.Head.position=Vector3(0,p.heads-1.-sculpt.hip,.108 if p.race in ["beastman","dragonkin"] else .041)*torso
 a.Head.scale=Vector3.ONE*torso
 # The neck belongs to the torso, including under the collar.
 surface(a.Spine,[[sculpt.torso(),scale_at(torso,torso,torso)]],skin)
 surface(a.Head,[[face.head(),Transform3D.IDENTITY],[face.crown(a.Hat.visible,false,HeadFit.hair_mode(a)),Transform3D.IDENTITY]],skin)
 if not face.passages.is_empty():a.Head.mesh.set_meta("passages",face.passages)
 if p.is_tail:
  var tail=skin.duplicate()
  tail.set_shader_parameter("tail",true)
  a.tail.scale=Vector3.ONE
  surface(a.tail,[[sculpt.tail(),scale_at(torso,torso,torso)]],tail)
 for s in [-1,1]:
  var side="L" if s<0 else "R"
  var sleeve=a["Sleeve"+side]
  var elbow=a["Elbow"+side]
  var wrist=a["wrist"+side]
  var arm=-elbow.position.y/sculpt.elbow
  sleeve.position.x=s*sculpt.breadth*torso
  sleeve.scale=Vector3.ONE*torso/arm
  surface(sleeve,[[sculpt.arm(s),scale_at(arm,arm,arm)]],skin)
  surface(elbow,[[sculpt.bracer(s),scale_at(arm,-wrist.position.y/sculpt.forearm,arm)]],skin)
  var closed=a.main.visible if s<0 else a.off.visible
  var rest=Basis.from_euler(a["grip"+side]).inverse()
  var palm=rest*Basis(Vector3.UP,-s*1.148)*arm
  var align=Transform3D(palm,rest*Vector3(0,.002,-.025))
  var handle=socket_scale(a,sculpt,side,arm)
  wrist.scale=Vector3.ONE*handle
  Grasp.pivot(wrist)
  if closed:
   var kind="shield" if s>0 and a.shield else a.weapon
   wrist.mesh=Grasp.mesh(sculpt,s,kind,arm,handle)
   wrist.set_surface_override_material(0,skin)
  else:
   surface(wrist,[[sculpt.hand(s,false),align.scaled(Vector3.ONE/handle)]],skin)
  var leg=a["Thigh"+side]
  var shin=a["Knee"+side]
  var length=.78/sculpt.hip
  leg.position=Vector3(s*sculpt.socket*unit,sculpt.hip*unit,0.)
  leg.scale=Vector3.ONE*unit/length
  var upper=-shin.position.y/(sculpt.hip-sculpt.knee)
  var lower=(.78+shin.position.y)/sculpt.knee
  surface(leg,[[sculpt.leg(s),scale_at(length,upper,length)]],skin)
  var ankle=Vector3.DOWN*lower*(sculpt.knee-.236)
  surface(shin,[[sculpt.shinbone(s),scale_at(length,lower,length)],[sculpt.foot(s),scale_at(length,lower,length,ankle)]],skin)
 preload("res://anatomy/carpus.gd").bind(a,sculpt)
 if templates!=null:
  var parts=["Spine","Head"]
  if p.is_tail:parts.append("tail")
  for side in ["L","R"]:
   for part in ["Sleeve","Elbow","wrist","Thigh","Knee"]:parts.append(part+side)
  var snapshot={}
  for part in parts:
   var node=a[part]
   snapshot[part]=[node.mesh,node.position,node.scale]
  templates[key]=snapshot

static func release_hands(a):
 if not a.has("digits"):return
 for side in a.digits:
  var wrist=a["wrist"+side]
  a.digits[side].release(wrist)
  wrist.mesh=a.unrigged[side]
 a.erase("digits")
 a.erase("unrigged")

static func reset_motion(a):
 if a.has("ankles"):
  for ankle in a.ankles.values():
   if ankle.has("material"):ankle.material.set_shader_parameter("ankle_basis",Basis.IDENTITY)
   if ankle.has("shoe"):ankle.shoe.transform=ankle.rest
 if a.has("digits"):
  for hand in a.digits.values():hand.relax(0.,0.)

static func release_motion(a):
 reset_motion(a)
 release_hands(a)
 a.erase("ankles")

static func hands(a):
 if not a.anatomy or a.has("digits") or a.has("contacts") or a.has("drawing"):return
 if not a.has("stowed") and (a.main.visible or a.off.visible):return
 var sculpt=Figure.new(a.design)
 a.digits={}
 a.unrigged={}
 for s in [-1,1]:
  var side="L" if s<0 else "R"
  var wrist=a["wrist"+side]
  var arm=-a["Elbow"+side].position.y/sculpt.elbow
  var rest=Basis.from_euler(a["grip"+side]).inverse()
  var align=Transform3D(rest*Basis(Vector3.UP,-s*1.148)*arm,rest*Vector3(0,.002,-.025))
  var rig=preload("res://anatomy/hand_rig.gd").new(a.design,s,wrist.mesh.get_meta("knuckles",[]))
  a.unrigged[side]=wrist.mesh
  rig.bind_free_hand(wrist,align.scaled(Vector3.ONE/wrist.scale))
  a.digits[side]=rig

static func ankles(a):
 var sculpt=Figure.new(a.design)
 a.ankles={}
 for side in ["L","R"]:
  var node=a["Knee"+side]
  var pivot=(.78+node.position.y)*-1.*(sculpt.knee-.236)/sculpt.knee
  var ankle={"length":-pivot}
  var points
  if a.has("shoe"+side) and a["shoe"+side].visible:
   var shoe=a["shoe"+side]
   ankle.shoe=shoe
   ankle.rest=shoe.transform
   points=shoe.transform*shoe.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  else:
   var material=node.get_active_material(1).duplicate()
   material.set_shader_parameter("ankle_y",pivot)
   material.set_shader_parameter("ankle_basis",Basis.IDENTITY)
   node.set_surface_override_material(1,material)
   ankle.material=material
   points=node.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
  ankle.roll=preload("res://anatomy/sole_roll.gd").new(points,pivot,a["Thigh"+side].scale)
  a.ankles[side]=ankle
