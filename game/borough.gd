extends Node3D
const Layout=preload("res://capital_layout.gd")
const Formation=preload("res://formation.gd")
var march=[]
var travel_gear=preload("res://travel_gear.gd").new()
var evacuation=preload("res://evacuation.gd").new()
const DOORS=[Vector2(16,11),Vector2(45,11),Vector2(74,11),Vector2(74,25),Vector2(74,39),Vector2(45,39),Vector2(16,39),Vector2(16,25),Vector2(45,25)]
const COLORS=["e06932","3a83b9","d6384a","875dbc","469d65","de9243","257783","b66b81","534861","456c35"]
var camera=Camera3D.new()
var actors=[]
var zoom=16.0
var overview=false
var daily=preload("res://daily.gd").new()
var focus=Vector2(45,26)
var ring=MeshInstance3D.new()
var warm=false

func model(label):
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 var err=doc.append_from_file(ProjectSettings.globalize_path("res://"+label+".glb"),state)
 assert(err==OK)
 return doc.generate_scene(state)

func _ready():
 add_child(herald)
 add_child(ritual)
 ritual.setup()
 add_child(moon_rim)
 moon_rim.omni_range=8.6
 moon_rim.omni_attenuation=1.38
 moon_rim.light_color=Color("afd7fe")
 moon_rim.light_energy=3.45
 capital=model("Capital")
 add_child(capital)
 get_viewport().msaa_3d=Viewport.MSAA_4X
 add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.far=260
 camera.current=true
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("2d3447")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("b6caef")
 env.ambient_light_energy=.62
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 camera.environment=env
 sun=DirectionalLight3D.new()
 add_child(sun)
 sun.rotation_degrees=Vector3(-52,-31,0)
 sun.light_color=Color("ffdfac")
 sun.light_energy=1.65
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=145
 sun.shadow_bias=.032
 sun.shadow_blur=1.6
 var base=model("Walker")
 for i in daily.ACTOR_COUNT:
  var actor=base.duplicate()
  add_child(actor)
  var a={"root":actor,"phase":float(i),"amount":0.0,"placed":false}
  for key in ["Spine","Hat","Head","Beard","Ears","Horns","Pack","SleeveL","SleeveR","ElbowL","ElbowR","ThighL","ThighR","KneeL","KneeR"]:
   var node=actor.find_child(key,true,false)
   assert(node!=null,key)
   a[key]=node
   for slot in node.mesh.get_surface_count():
    var material=node.mesh.surface_get_material(slot)
    if material.resource_name.begins_with("3d82a6"):
     var dye=material.duplicate()
     dye.albedo_color=Color(COLORS[i%10])
     node.set_surface_override_material(slot,dye)
  a.Ears.visible=false
  a.Horns.visible=false
  a.Beard.visible=i%4==1
  a.Hat.visible=i%3!=1
  a.Pack.visible=i<5 or i%4==0
  a.size=1.03 if i<5 else .76+.04*(i%5)
  actor.scale=Vector3.ONE*a.size
  if i>=5:
   a.path=daily.route(i,DOORS)
   a.delay=0.
   a.activity=""
  actors.append(a)
 base.free()
 ring.mesh=TorusMesh.new()
 ring.mesh.inner_radius=.52
 ring.mesh.outer_radius=.61
 var glow=StandardMaterial3D.new()
 glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glow.albedo_color=Color("57ffe5")
 ring.material_override=glow
 add_child(ring)
 print("Capital 3D loaded · ",actors.size()," articulated actors")

func pose(a,p,dt,injury=""):
 var root=a.root
 var gait=a.gait
 var move=p-root.position if a.placed else Vector3.ZERO
 var distance=move.length()
 var turn=0.
 a.placed=true
 root.position=p
 if distance>.0001:
  var yaw=atan2(move.x,move.z)
  turn=clampf(angle_difference(root.rotation.y,yaw),-.34,.34)
  root.rotation.y=lerp_angle(root.rotation.y,yaw,minf(1,dt*14))
  a.phase+=minf(distance/a.size,dt*3.3)*TAU/(4.*gait[0])
 a.amount=move_toward(a.amount,1.0 if distance>.0001 else 0.0,dt*(5. if HeroMotion.free_walk(a) else 8.))
 HeroMotion.walk(a,injury,turn)

func frame(target,trail,offset,dt):
 for i in actors.size():
  var a=actors[i]
  if i>=5:
   daily.citizen(self,a,i,dt)
   if a.root.visible:ArmorFit.Civilian.drape(a)
   continue
  var rank=march.find(i)
  if rank<0:continue
  var p=Formation.street(target,trail,offset,rank)
  if p.y>=2 and p.y<42:
   for row in [12,26,40]:
    if absf(p.y-row)<1.24:
     for center in ([16] if row==12 else ([16,74] if row==26 else [16,45])):
      if absf(p.x-center)<3.8:p.y=maxf(p.y,row+1.1-.22*maxf(0,absf(p.x-center)-2.5))
  p=Layout.ground(p)
  pose(a,Vector3(p.x,a.root.position.y,p.y),dt,game.s.party[i].get("injury",""))
 target=Layout.ground(target)
 ring.position=Vector3(target.x,.09,target.y)
 focus=focus.lerp(target,1-exp(-dt*9)) if warm else target
 warm=true
 camera.size=zoom if not overview else 83
 var aim=Vector3(focus.x,.4,focus.y+zoom*.064) if not overview else Vector3(45,0,35)
 # Look up the north approach without pushing the rear rank under the HUD.
 if not overview and focus.y<5. and absf(focus.x-daily.NORTH_X)<9.:
  var near_gate=(1.-smoothstep(2.,5.,focus.y))*(1.-smoothstep(2.,9.,absf(focus.x-daily.NORTH_X)))
  var lead=minf(5.35,zoom*.335)*near_gate
  for slot in march:
   var delta=actors[slot].root.position-aim
   lead=minf(lead,zoom*.292-delta.z-delta.x*8./23.)
  aim.z-=maxf(0.,lead)
 camera.position=aim+(Vector3(8,43,23) if not overview else Vector3(0,77,18))
 camera.look_at(aim)

func pin(i):
 var pos=Layout.ground(DOORS[i])
 return camera.unproject_position(Vector3(pos.x,1 if overview else 3.2,pos.y))

var capital
var exterior=preload("res://capital_effects.gd").new()
var sun
var kit={}
var street_kit={}
const Monster=preload("res://monster.gd")
var layout={}
var beasts=[]
var pigments=preload("res://appearance.gd").new()
var millinery=JSON.parse_string(FileAccess.get_file_as_string("res://millinery.json"))
const ArmorFit=preload("res://armor_fit.gd")
const Anatomy=preload("res://anatomy/outfit.gd")
const HeroMotion=preload("res://hero_motion.gd")
const Physique=preload("res://physique.gd")
const Wardrobe=preload("res://wardrobe.gd")
var enamels={}
func enamel(src,surface=null):
 if not src is StandardMaterial3D:return src
 var eye=src.resource_name.begins_with("gaze_")
 var tone=src.resource_name.left(6)
 var finish=0
 if tone in ["807590","52657a","504760","344158","9185a4","5d738b"]:finish=1
 elif tone in ["e8a577","f7c395","c27b46","ab74bd","e2946d","f6b08b","bb7246","b56cac","dc8465","f69f82","ae6247","bd65a2"]:finish=2
 elif tone in ["ce6537","ac492c","fb7b43","d15935"]:finish=3
 elif tone in ["543038","be6834","c54a24","49425d","322644","f0b648","e7d5b9","a73823","c8c0c6","d2bde9","767489"]:finish=4
 if surface!=null and not eye:finish=surface
 if src.has_meta("finish"):
  finish=src.get_meta("finish")
  eye=false
 var enchanted=src.get_meta("enchanted",false)
 var key=[eye,finish,enchanted,src.emission,src.albedo_color,src.metallic,src.emission_enabled,src.emission_energy_multiplier]
 if enamels.has(key):return enamels[key]
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://enamel.gdshader")
 var dye=src.albedo_color
 if src.emission_enabled:dye=dye.lerp(src.emission,minf(.27,src.emission_energy_multiplier*.3))
 mat.set_shader_parameter("dye",dye)
 mat.set_shader_parameter("finish",float(finish))
 mat.set_shader_parameter("enchanted",enchanted)
 mat.set_shader_parameter("metal",-1. if eye else src.metallic)
 mat.set_shader_parameter("shine",src.emission_energy_multiplier if src.emission_enabled else 0.)
 enamels[key]=mat
 return mat

var field=Node3D.new()
var lamps=[]
var pool=[]
var cache={}
var stage=""

var fx=[]
var path_history=[]
var last_tile=Vector2.ZERO
var game
const RACES=["human","elf","dwarf","beastman","demonkin","dragonkin","olongr"]

func attach(parent,key,at=Vector3.ZERO):
 var node=MeshInstance3D.new()
 node.mesh=kit[key]
 parent.add_child(node)
 node.position=at
 return node

func contact(parent):
 var shade=MeshInstance3D.new()
 var plane=PlaneMesh.new()
 plane.size=Vector2(1.48,1.08)
 var mat=StandardMaterial3D.new()
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_texture=game.art.halo
 mat.albedo_color=Color(.025,.013,.055,.72)
 plane.material=mat
 shade.mesh=plane
 shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(shade)
 shade.position.y=.044
 return shade

func setup(owner_game):
 game=owner_game
 add_child(standards)
 add_child(springs)
 springs.visible=false
 layout=JSON.parse_string(FileAccess.get_file_as_string("res://articulation.json"))
 add_child(streetlights)
 streetlights.setup(self)
 for part in capital.find_children("*","MeshInstance3D",true,false):
  exterior.materials(part.mesh,streetlights)
  paint(part.mesh,.14)
 capital.add_child(exterior)
 exterior.setup()
 var src=model("Atelier")
 for mesh in src.find_children("*","MeshInstance3D",true,false):
  kit[mesh.name]=Physique.fit_arm_mesh(mesh.name,mesh.mesh)
 src.free()
 var fittings_set=model("Regalia")
 for piece in fittings_set.find_children("*","MeshInstance3D",true,false):
  kit[piece.name]=Physique.fit_arm_mesh(piece.name,piece.mesh)
 fittings_set.free()
 var hoods=model("Hoods")
 for piece in hoods.find_children("*","MeshInstance3D",true,false):kit[piece.name]=piece.mesh
 hoods.free()
 street_kit=kit.duplicate()
 if OS.get_environment("DCCAG_DETAIL")!="standard" and FileAccess.file_exists("res://Champions.glb"):
  var heroes=model("Champions")
  for part in heroes.find_children("*","MeshInstance3D",true,false):
   assert(kit.has(part.name))
   assert(kit[part.name].get_surface_count()==part.mesh.get_surface_count())
   kit[part.name]=Physique.fit_arm_mesh(part.name,part.mesh)
  heroes.free()
 var halls=model("Rooms")
 for mesh in halls.find_children("*","MeshInstance3D",true,false):
  # Rooms.glb also supplies camp, vault fire, mugs and biome rest sites.
  if mesh.name.begins_with("hall"):continue
  if mesh.name.begins_with("prop_") and mesh.name not in ["prop_mug","prop_flame"]:continue
  kit[mesh.name]=mesh.mesh
 halls.free()
 var fittings=model("Vault")
 for mesh in fittings.find_children("*","MeshInstance3D",true,false):kit[mesh.name]=mesh.mesh
 fittings.free()
 var passage=model("Passages")
 for mesh in passage.find_children("*","MeshInstance3D",true,false):kit[mesh.name]=mesh.mesh
 passage.free()
 var skins=JSON.parse_string(FileAccess.get_file_as_string("res://hides.json"))
 for key in kit:
  if key.begins_with("mob_"):
   var tones=skins[key.trim_prefix("mob_").get_slice("__",0)]
   var mesh=kit[key]
   for slot in mesh.get_surface_count():
    var raw=mesh.surface_get_material(slot)
    mesh.surface_set_material(slot,enamel(raw,tones.get(raw.resource_name.left(6))))
  elif key.begins_with("rest_"):paint(kit[key],.135)
  elif key.begins_with("prop_"):paint(kit[key],.125)
  elif key.begins_with("pillar") or key.begins_with("shard") or key in ["camp","barrel","stairs","chest","shrine"]:paint(kit[key],.12)
 hall=MeshInstance3D.new()
 add_child(hall)
 hall.visible=false
 assert(kit.size()>=126,str(kit.keys()))
 assert(game.SPECIES.size()==38)
 add_child(field)
 for i in actors.size():
  var a=actors[i]
  for part in ["Hat","Pack","Ears","Beard","Horns"]:a[part].visible=false
  a.shade=contact(a.root)
  a.cape=attach(a.Spine,"cape_tank")
  a.tail=attach(a.Spine,"tail_beastman0")
  a.body=attach(a.Spine,"base_human0")
  a.stone=attach(a.Spine,"rock_chest0")
  a.fabric=[]
  for side in ["L","R"]:
   a["cuirass_knee"+side]=attach(a["Knee"+side],"rock_knee0")
   a["guard"+side]=attach(a["Sleeve"+side],"rock_arm0"+side)
   var wrist=attach(a["Elbow"+side],"glove_"+side,Vector3(0,-.274,.025))
   wrist.name="Wrist"+side
   a["wrist"+side]=wrist
   a["main" if side=="L" else "off"]=attach(wrist,"item_blade" if side=="L" else "item_shield")
  a.wristL.rotation.x=.83
  a.wristR.rotation.x=.81
  Wardrobe.mount(self,a)
  a.solids=a.root.find_children("*","MeshInstance3D",true,false)
  a.solids.erase(a.shade)
  a.signature=""
  if i>=5:
   for part in a.solids:part.set_meta("street",true)
 for i in 12:
  var lamp=OmniLight3D.new()
  lamp.omni_range=6
  lamp.light_energy=2.3
  lamp.visible=false
  add_child(lamp)
  lamps.append(lamp)
 print("Atelier · ",kit.size()," meshes")

func put(node,key,tier=0,dye=""):
 node.mesh=street_kit[key] if node.has_meta("street") else kit[key]
 var bonus=int(tier)%10
 var rank=clampi(int(tier/10),0,3)
 for slot in node.mesh.get_surface_count():
  var m=node.mesh.surface_get_material(slot)
  node.set_surface_override_material(slot,null)
  var metal=m.resource_name in ["52617b","c1d9e3","dfa553"]
  if metal or m.resource_name=="3d82a6" or bonus>0:
   var mat=m.duplicate()
   if dye!="" and m.resource_name=="3d82a6":mat.albedo_color=Color(dye)
   if metal:
    mat.metallic=.32
    mat.roughness=.29
    if rank>0:mat.albedo_color=Color(["ffffff","c6d6ef","6ce6d8","d4a0fa"][rank])
   if bonus>0:
    mat.emission_enabled=true
    mat.emission=Color("f9b350") if rank<2 else Color("58ffee")
    mat.emission_energy_multiplier=bonus*.055
   node.set_surface_override_material(slot,mat)

# Upgrade a short campaign palette only for rendering. The save and editor
# keep their original values, including when previewing another outfit.
func dress_hero(a,race,sex,job,weapon,gear,index,picks,details):
 dress(a,race,sex,job,weapon,gear,index,Anatomy.Design.values(race,picks),details)

var citizen_templates={}

func dress_resident(a,race,sex,job,index,tool=""):
 var picks=Anatomy.Design.sample(Anatomy.Design.RACES.find(race),sex)
 Anatomy.Design.Shape.assign(picks,job,sex,hash([race,sex,job]))
 if job=="civil":
  dress_hero(a,race,sex,job,"",[-1,-1,0,0],index,picks,[])
 else:
  var form=maxi(1,Wardrobe.WEAPONS[job].find(tool)+1)
  var outfit=Wardrobe.sample(job,form,1,0)
  if tool=="":outfit.kit[0]=-1
  if job not in ["tank","paladin"]:outfit.kit[1]=-1
  dress_hero(a,race,sex,job,tool,outfit.kit,index,picks,outfit.parts)

func dress(a,race,sex,job,weapon,gear,index,picks=null,details=[]):
 var id=race+str(int(sex))
 if picks==null:picks=pigments.roll(hash([race,int(sex),index]))
 var sig=id+job+weapon+str(a.get("specialty",0))+str(gear)+str(index)+str(picks)+str(details)
 if job=="civil":sig+=scene_id
 if a.signature==sig:return
 HeroMotion.Grasp.reset(a)
 travel_gear.restore(a)
 Anatomy.release_motion(a)
 a.signature=sig
 if a.get("anatomy",false):ArmorFit.clear(a)
 a.anatomy=picks.size()>=16
 a.body.visible=not a.anatomy
 if not a.anatomy and a.has("figure_key"):
  a.erase("figure_key")
  a.erase("design")
  a.Head.position.z=0.
  a.wristL.scale=Vector3.ONE
  a.wristR.scale=Vector3.ONE
 var dye=COLORS[index%10] if job=="civil" else ["4b6884","ad5232","5b3645","4568a8","caad6c","254c94","3a7441","ad3b29","267774","582660"][["tank","warrior","rogue","mage","cleric","paladin","ranger","monk","bard","warlock"].find(job)]
 a.drake=race=="dragonkin"
 a.tail.visible=race in ["beastman","dragonkin"]
 if a.anatomy:
  a.tail.visible=(a.tail.visible or race=="demonkin") and int(picks[15])!=3
 elif a.tail.visible:put(a.tail,"tail_"+id)
 a.cape.visible=job!="civil"
 if a.cape.visible:put(a.cape,("mantle_" if a.tail.visible else "cape_")+job,gear[2],dye)
 var covered=gear[1]>=0 and (job!="civil" or index%3==0)
 var form=clampi(int(gear[5]),1,4) if gear.size()>=8 else 1
 var style=millinery[job][form-1] if millinery.has(job) else ""
 var legendary=details.size()==4 and details[1].get("crown",0)>0
 if legendary:style="circlet"
 var liner=covered and race in ["dragonkin","dwarf","human"] and style not in ["circlet","tiara","crown","wrap","ribbon","mask"]
 if not a.anatomy:
  put(a.Head,("helmed_" if liner else "face_")+id)
  put(a.body,"base_"+id)
  put(a.Spine,("vent_" if a.tail.visible else "coat_")+job,gear[2],dye)
 var stone=race=="olongr" and not a.anatomy
 a.stone.visible=stone
 if stone:put(a.stone,"rock_chest"+str(int(sex)))
 var cut="plate" if job in ["warrior","tank","paladin"] else ("mystic" if job in ["cleric","mage","warlock","bard"] else "trail")
 a.headgear="crown_"+(job if race=="human" else race+"_"+cut)
 a.Hat.scale=Vector3.ONE
 a.Hat.position=Vector3.ZERO
 a.soft_hood=style in ["hood","cowl","leaves"]
 a.Hat.rotation.x=0.
 if a.soft_hood:
  a.headgear="mill_"+style+"_"+race
 elif style!="":
  var split=race in ["elf","beastman","dragonkin","demonkin","olongr"]
  a.headgear="mill_"+style+("_open" if split else "_full")
  if race=="elf" and kit.has("mill_"+style+"_elf"):a.headgear="mill_"+style+"_elf"
  a.Hat.position.y={"dragonkin":.07,"olongr":.05}.get(race,0.)
  if race=="dragonkin" and style in ["circlet","tiara","crown"]:a.Hat.position.y=.018
  if stone:a.Hat.scale.x=1.08
 put(a.Hat,a.headgear,gear[1],dye)
 a.Hat.visible=covered and (not a.anatomy or ArmorFit.HeadFit.show_item(race,style))
 a.Pack.visible=job=="civil" and index%4==0
 for side in ["L","R"]:
  if a.anatomy:
   a["guard"+side].visible=false
   a["cuirass_knee"+side].visible=false
   continue
  put(a["wrist"+side],"grip_"+race+side,gear[2],dye)
  put(a["Knee"+side],"boot_"+job if race=="human" else "shoe_"+race,gear[3],dye)
  put(a["Sleeve"+side],"sleeve_"+job,0,dye)
  a["cuirass_knee"+side].visible=stone
  if stone:put(a["cuirass_knee"+side],"rock_knee"+str(int(sex)),gear[3],dye)
  a["guard"+side].visible=stone
  if stone:put(a["guard"+side],"rock_arm"+str(int(sex))+side,gear[2],dye)
  put(a["Elbow"+side],"rock_bracer"+str(int(sex)) if stone else "vambrace")
  put(a["Thigh"+side],"trouser")
 a.weapon=weapon
 a.rhythm=HeroMotion.RHYTHM[race]
 a.free_gait=HeroMotion.FREE_GAIT[race]
 a.shield=job in ["tank","paladin"]
 var roll=.91 if weapon in ["axe","spell","hammer","mace"] else (.53 if weapon=="bow" else .73)
 a.gripL=Vector3(.83,-1.24 if weapon=="bow" else 0.,roll)
 a.gripR=Vector3(.81,0.,-.78 if weapon in ["claw","knives","fist"] else -.09)
 a.wristL.rotation=a.gripL
 a.wristR.rotation=a.gripR
 a.main.visible=weapon!="" and gear[0]>=0
 if a.main.visible:put(a.main,"item_"+weapon,gear[0])
 a.off.visible=a.main.visible and (a.shield or weapon in ["claw","knives","fist"])
 if a.off.visible:put(a.off,"item_"+(weapon if weapon in ["knives","claw","fist"] else "shield"),gear[0])
 Wardrobe.outfit(self,a,race,job,gear,details)
 Wardrobe.tailor(self,a,race,sex,style,gear,details,picks)
 if legendary:crowns.wear(self,a,race,details[1])
 if not a.anatomy:pigments.apply(a,id,race,picks)
 for node in a.solids:
  if not node.mesh:continue
  for slot in node.mesh.get_surface_count():
   var src=node.get_active_material(slot)
   if src is StandardMaterial3D:node.set_surface_override_material(slot,enamel(src))
 if not a.anatomy:pigments.individual(a,id,race,picks,liner)
 # Branch colours stay local to the worn plates, never change the inventory materials.
 if a.get("specialty",0) and a.bib.visible:
  var tint=Color("4aefdf") if a.specialty==1 else Color("ff9947")
  for piece in [a.plateL,a.plateR]:
   for slot in piece.mesh.get_surface_count():
    var src=piece.get_active_material(slot)
    if src is ShaderMaterial and src.shader==preload("res://enamel.gdshader"):
     var mark=src.duplicate()
     var shade=src.get_shader_parameter("dye")
     mark.set_shader_parameter("dye",shade.lerp(tint,.45 if slot==0 else .22))
     mark.set_meta("branch",a.specialty)
     piece.set_surface_override_material(slot,mark)
 a.fabric=[]
 for node in [a.tail,a.cape]:
  if not node.visible or (a.anatomy and node==a.tail):continue
  node.extra_cull_margin=.55
  for slot in node.mesh.get_surface_count():
   var cloth=node.get_active_material(slot).duplicate()
   cloth.set_shader_parameter("motion_kind",1 if node==a.tail else (2 if a.tail.visible else 3))
   node.set_surface_override_material(slot,cloth)
   a.fabric.append(cloth)
 if a.anatomy:
  a.gait=Physique.WALK[race]
  a.physique=id
  var design=Anatomy.fit(a,race,sex,picks,citizen_templates if job=="civil" else null)
  ArmorFit.apply(a,design,details,gear,job)
  if job=="civil":ArmorFit.civilian(a,index,scene_id)
  Anatomy.ankles(a)
 else:Physique.fit(a,race,sex,job,index)

func surface(b,col):
 var idx=b*4+col
 if not cache.has(idx):
  var k=(b+10)%11
  var img=game.art["land"+str(int(k/4))].get_image()
  var d=img.get_width()/4
  var tile=img.get_region(Rect2i(col*d+4,k%4*d+4,d-8,d-8))
  tile.resize(256,256,Image.INTERPOLATE_LANCZOS)
  tile.generate_mipmaps()
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color("7c7f7d") if col<2 else Color("8c8881")
  mat.albedo_texture=ImageTexture.create_from_image(tile)
  mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  mat.roughness=.56 if b in [1,3,8,9] else .93
  cache[idx]=mat
 return cache[idx]

var crowns=preload("res://hunt_crowns.gd").new()
var sanctum=preload("res://sanctum.gd").new()
var vault=preload("res://vault.gd").new()
var used=0
var light_count=0
func tile(key,p,scale3=Vector3.ONE,mat=null):
 if used==pool.size():pool.append(attach(field,key))
 var obj=pool[used]
 used+=1
 obj.mesh=kit[key]
 obj.visible=true
 obj.position=p
 obj.scale=scale3
 obj.rotation=Vector3.ZERO
 obj.material_override=mat
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 return obj

func shine(p,c,r=5.0):
 if light_count>=lamps.size():return
 var l=lamps[light_count]
 l.position=p
 l.light_color=c
 l.omni_range=r
 l.visible=true
 light_count+=1

const SITE_COLORS={"K":Color("63efd2"),"T":Color("cbe969"),"_":Color("ff687b")}

func build(b,mode,grid,origin,lord=false):
 used=0
 sanctum.begin()
 vault.begin()
 for l in lamps:l.shadow_enabled=false
 light_count=0
 var color=Color(game.LAMPS[b])
 if mode=="map":shine(Vector3(0,2.4,0),Color("ffd596"),6)
 for z in range(-7,8):
  for x in range(-11,12):
   var p=Vector3(x*2,0,z*2)
   var ch=grid[z+7][x+12] if mode=="map" else "."
   if ch==" ":continue
   var k=absi(hash(Vector2i(x+int(origin.x),z+int(origin.y))))%113
   var wall=ch=="#" if mode=="map" else z<=(-2 if x<4 else -3) or abs(x)>=8
   if ch=="%":
    sanctum.fracture(self,p,vault.exposure(mode,grid,x,z),z>=0,b)
    continue
   if ch=="|":
    tile("floor",p,Vector3.ONE,surface(b,0))
    tile("pillar"+str(b),p,Vector3(.91,.42 if z>=0 else .96,.91))
    continue
   if wall:
    var mask=vault.exposure(mode,grid,x,z)
    vault.wall(self,b,p,mask,mode=="map" and z>=0,k,origin+Vector2(x,z),mode)
    continue
   tile("floor",p,Vector3.ONE,surface(b,int(k%4==0))).rotation.y=0. if b in [6,8,9,10] else (k%4)*PI*.5
   if mode!="map" and k%5==1:tile("shard"+str(k%3),p).rotation.y=k*.47
   if mode=="sample":
    if z==2 and abs(x) in [2,3,4]:tile(vault.block(self,b,5,true),p)
    if z==1 and x in [3,-4]:tile("chest" if x==3 else "stairs",p)
   if mode=="map" and SITE_COLORS.has(ch):
    shine(p+Vector3.UP*1.6,SITE_COLORS[ch],3.1)
   if ch in ["V","i","v"]:sanctum.brazier(self,p,ch)
   if ch=="H":
    tile("hearth",p)
    vault.hearth(self,p,k)
   elif ch=="S":
    tile("runegate",p)
    shine(p+Vector3.UP*1.23,Color("ff663a"),3.4)
   elif ch=="K":tile("chest",p)
   if ch in ["$","T",">","<","~","_","o","§","?","*"]:
    tile({"$":"chest","T":"chest",">":"stairs","<":"stairs","o":"barrel"}.get(ch,"shrine"),p)
   if not lord and mode!="map" and abs(x) in [2,5] and z==-1:
    tile("pillar"+str(b),p)
    shine(p+Vector3(0,2.45,.9),color)
 if lord:sanctum.throne(self,b)
 if mode!="map":
  shine(Vector3(-5,2.7,1),Color("a7dafa"),9)
  shine(Vector3(-2,3,-.6),Color("ffb365"),8)
  shine(Vector3(4,3,0),color,8)
 vault.finish(self,color)
 for i in range(used,pool.size()):pool[i].visible=false
 for i in range(light_count,lamps.size()):lamps[i].visible=false

func ground(pt):
 var ray=camera.project_ray_origin(pt)
 var dir=camera.project_ray_normal(pt)
 return ray-dir*((ray.y-.07)/dir.y)

# The HUD anchor can be well above a small creature. Aim at the animated
# trunk on a hit, but let a dodging target move away from the original ray.
func shot_target(dst):
 var feet=dst+Vector2.DOWN*45.
 if game.action.a.get("outcome","hit") not in ["miss","dodge"]:
  var line=game.action.lineup
  for i in mini(line.size(),beasts.size()):
   if feet.is_equal_approx(game.foe_pos(i,line.size())) and beasts[i].kind==line[i].type:
    var core=beasts[i].joints.core
    return core.to_global(core.mesh.get_aabb().get_center())
 var foot=ground(feet)
 var rise=camera.unproject_position(foot).y-camera.unproject_position(foot+Vector3.UP).y
 return foot+Vector3.UP*(45./maxf(rise,1.))

func place(a,pt,yaw,amount,scale_factor=1.0):
 a.root.position=ground(pt)
 a.root.rotation=Vector3(0,yaw,0)
 a.root.scale=Vector3(a.width,1,1)*a.size*scale_factor
 a.Spine.rotation=Vector3(0,-.36*amount,0)
 a.Head.rotation=Vector3.ZERO
 for side in ["L","R"]:
  a["Thigh"+side].rotation=Vector3(-.12,0,-.125 if side=="L" else .125)
  a["Knee"+side].rotation.x=.23
  a["Sleeve"+side].rotation.y=0.
  a["Sleeve"+side].rotation.z=-.16 if side=="L" else .16
  a["Sleeve"+side].rotation.x=-.24-amount*(1.34 if side=="L" else .45)
  a["Elbow"+side].rotation.x=-.49
 a.wristL.rotation.x=.95+amount*.75
 a.ElbowL.rotation.x+=.39*amount

func creature(index,h,p,yaw,size,phase=0.0,hurt=0.0,fall=0.0):
 if index>=beasts.size():
  beasts.append(Monster.new())
  add_child(beasts.back())
  var shade=contact(self)
  shade.top_level=true
  fx.append(shade)
 fx[index].visible=true
 fx[index].position=Vector3(p.x,.083,p.z)
 var node=beasts[index]
 node.visible=true
 node.build(h.type,layout[h.type],kit)
 node.disperse(0.)
 node.animate(game.t+int(h.get("pack",index))*.93,phase,h.get("style","bite"),hurt,fall)
 node.position=p
 if h.get("style","")=="spell":node.position.y+=.28*sin(PI*phase)
 node.rotation=Vector3(0,yaw,0)
 var large=h.type=="dragon" or (h.get("lord",0)>0 or h.type.begins_with("mini_"))
 var factor=clampf(1.86/node.height,.73,1.38)*size*(1.31 if large else 1.0)
 node.scale=Vector3(1,1+.019*sin(game.t*3+int(h.get("pack",index))),1)*factor
 if h.type in ["phantom","imp","chrono_phantom","tome_book","scroll_mimic","archive_keeper"]:node.position.y+=.24+.12*sin(game.t*3)
 if h.aspect in game.TINT and not h.get("lord",0):
  if not cache.has(h.aspect):
   var mat=StandardMaterial3D.new()
   mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   mat.albedo_color=Color(game.TINT[h.aspect],.32)
   cache[h.aspect]=mat
  node.coat(cache[h.aspect])
 else:node.coat(null)

 fx[index].scale=Vector3.ONE*factor
var roaming=preload("res://roaming.gd").new()
var scene_id=""
var current_map=""
var marks=[]
var springs=preload("res://springs.gd").new()
var hour=8.0
var lit_windows=[]
var streetlights=preload("res://streetlights.gd").new()
func next_light():
 for next in [5.9,12.,18.1,23.]:
  if next>hour+.02:
   hour=next
   return
 hour=5.9
func is_night():
 return hour>=19. or hour<5.
func period():
 if is_night():return "Ночь"
 if hour<7.:return "Рассвет"
 if hour>=17.:return "Сумерки"
 return "День"
const DAY_SECONDS=720.0
func clock_text():
 var minutes=int(hour*60)
 return "%02d:%02d"%[minutes/60,minutes%60]

# At map scale residents keep their ground contact discs. Avoid redrawing
# their articulated equipment in the shadow pass. Restore exact per-part
# settings before a scene change can reuse a resident in a shop.
var map_casters=[]
func map_shadows(distant):
 if not distant and map_casters.is_empty():return
 if distant:
  if not map_casters.is_empty():return
  for i in range(5,actors.size()):
   for part in actors[i].root.find_children("*","MeshInstance3D",true,false):
    if part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
     map_casters.append(part)
     part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 else:
  for part in map_casters:
   if is_instance_valid(part):part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  map_casters.clear()

func daylight(dt):
 var outside=scene_id in ["town","gate"]
 springs.visible=outside
 camera.environment.ambient_light_color=Color("b6caef")
 sun.rotation_degrees=Vector3(-52,-31,0)
 var high=sin((hour-6.)*PI/12.)
 var day=smoothstep(-.24,.32,high)
 streetlights.update_lights(self,dt,high)
 game.press.material.set_shader_parameter("twilight",1.-day if outside else 0.)
 var amber=1.-smoothstep(.0,.54,absf(high))
 for mat in lit_windows:
  mat.set_shader_parameter("night",streetlights.power if outside else 0.)
 if scene_id.begins_with("hall"):
  var id=int(game.s.phase)
  rooms.tint(self,id)
 if not outside:return
 # Keep the cool fill independent of the warm low sun.
 var sky=Color("6679ab").lerp(Color("b7cef5"),day)
 var morning=smoothstep(-.2,.2,cos((hour-6.)*PI/12.))
 var horizon=Color("ff985e").lerp(Color("ffd69a"),morning)
 camera.environment.ambient_light_color=sky.lerp(horizon,amber*lerpf(.26,.12,morning))
 camera.environment.ambient_light_energy=lerpf(.37,.51,day)
 camera.environment.background_color=Color("101531").lerp(Color("535369"),day)
 sun.light_color=Color("789ada").lerp(Color("ffedcf"),day).lerp(horizon,amber*.88)
 sun.light_energy=.235+.65*day+.22*amber
 sun.rotation_degrees=Vector3(-22.-39.*absf(high),-74.*cos((hour-6.)*PI/12.),0)
 springs.run(dt,day)
 # One shadow map covers the orthographic street camera at either scale.
 if scene_id=="town":
  map_shadows(overview)
  sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 exterior.tick(self,dt,day)

func update_world(dt):
 if rooms.leaving(self,dt):return
 evacuation.restore()
 var leaving=scene_id=="arena" and game.preview<0 and not game.s.combat
 var grips=null
 if leaving:
  grips={}
  for i in mini(5,game.s.party.size()):
   var actor=actors[i]
   if actor.root.visible and game.s.party[i].hp>0 and not actor.has("drawing"):
    grips[i]=travel_gear.departing(actor)
 for actor in actors:HeroMotion.Grasp.reset(actor)
 if not game.menu and game.preview<0 and game.book<0:
  hour=fposmod(hour+dt*game.speed*24./DAY_SECONDS,24.)
 refresh_stage(dt)
 ritual.frame(self)
 moon_rim.visible=scene_id=="arena"
 if moon_rim.visible:moon_rim.position=ground(Vector2(233,456))+Vector3.UP*3.1
 combat_light()
 var screen=game.press.material
 screen.set_shader_parameter("crypt",1. if scene_id in ["arena","map","sample"] else 0.)
 screen.set_shader_parameter("vigil",1. if scene_id in ["chapel","exhibit","observatory"] else 0.)
 screen.set_shader_parameter("clock",game.t)
 screen.set_shader_parameter("crisis",.48 if scene_id=="arena" and game.s.journey.warning!="" else 0.)
 cutaway()
 update_standards()
 if standards.visible:
  for post in standards.get_children():post.get_child(3).rotation.x=-.14+.09*sin(game.t*2.+post.position.x)
 daylight(dt)
 for i in actors.size():
  var a=actors[i]
  if not a.root.visible:continue
  var training=scene_id=="hall4" and indoor_count==10 and i in [7,9]
  if leaving and scene_id=="map" and grips.has(i):
   travel_gear.put_away(a,game.t,grips[i])
  if training:
   travel_gear.restore(a)
  elif scene_id in ["town","map","rest","camp","gate","chapel","observatory"] or scene_id.begins_with("hall"):
   if not a.has("return_pose"):travel_gear.stow(a)
  if training or scene_id=="exhibit":
   if a.main.visible:HeroMotion.Grasp.constrain(a,"L")
   if a.off.visible:HeroMotion.Grasp.constrain(a,"R")
  # Never skin a prop grip. In town only bind pedestrians as they start
  # walking, then keep the same skeleton across short pauses.
  if scene_id in ["town","map"] and HeroMotion.free_walk(a) and (i<5 or a.amount>.01):
   Anatomy.hands(a)
  var walk=a.amount if scene_id in ["town","map"] or scene_id.begins_with("hall") else 0.
  var beat=sin(a.phase)*walk
  var sway=sin(game.t*2.3+i*.72)
  var attack=absf(a.Spine.rotation.y) if scene_id=="arena" else 0.
  a.Pack.rotation.x=-.07-.065*absf(beat)
  a.Pack.rotation.z=beat*.064
  a.Hat.rotation.x=0. if a.anatomy or a.soft_hood else .022*beat+.009*sway
  if i<5:
   var awake=scene_id=="gate" or game.s.party[i].hp>0
   var blink=HeroMotion.blink(game.t,i) if awake and not a.stone.visible else 0.
   if blink>0. and scene_id=="arena" and game.is_attacker(true,i):
    var u=game.progress()
    blink*=1.-smoothstep(0.,.18,u)*(1.-smoothstep(.65,.97,u))
   if blink!=a.blink:
    for eye in a.eyes:eye.set_shader_parameter("blink",blink)
    a.blink=blink
   if scene_id in ["town","map","gate"] and awake:
    HeroMotion.idle(a,game.t,i,1.-walk)
  elif scene_id=="town":
   # Keep citizen gestures from daily.gd, including working and greeting.
   a.Spine.rotation.x+=.016*sin(game.t*2.+a.phase)
   a.Head.rotation.x+=.019*sin(game.t*2.7+a.phase)
  if scene_id in ["town","map","gate"]:
   carry(a,beat,sway)
   if i<5 and scene_id!="gate":
    HeroMotion.condition_pose(a,game.s.party[i],game.t,i)
  if a.has("return_pose"):travel_gear.draw(a,game)
  var movement=Vector4(game.t*2.8+i*1.31,a.phase,walk,attack)
  for cloth in a.fabric:cloth.set_shader_parameter("motion",movement)
 evacuation.apply(self)
 for a in actors:
  if a.root.visible:ArmorFit.shoulders(a)

func carry(a,beat,sway):
 HeroMotion.carry(a,beat,sway)

var reliquary
var observatory
var night_hall
var spark=StandardMaterial3D.new()
var moon_rim=OmniLight3D.new()
var lit_actors=[]
var herald=preload('res://herald.gd').new()
var ritual=preload('res://ritual.gd').new()

func combat_light():
 for a in lit_actors:
  for mesh in a.solids:mesh.material_overlay=null
 lit_actors.clear()
 if scene_id!="arena" or game.action.is_empty() or game.preview>=0:return
 var u=game.progress()
 var hit=clampf((u-game.IMPACT)/.28,0.,1.)
 var amount=sin(hit*PI)
 if amount<=0.:return
 var tone=Color(1.,.72,.42)
 var critical=game.action.a.get("critical",false) or game.action.get("finish",false) or game.action.get("ascended",false) or game.action.get("sunder",false)
 for kind in game.action.wounds.values():
  if game.signs.TONES.has(kind):
   critical=true
   tone=game.signs.TONES[kind]
   break
 spark.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 spark.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 spark.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 spark.albedo_color=Color(tone,amount*(.68 if critical else .41))
 for i in 5:
  if game.action.before[i].hp>game.s.party[i].hp:
   lit_actors.append(actors[i])
   for mesh in actors[i].solids:mesh.material_overlay=spark
 for j in game.action.lineup.size():
  if j<beasts.size() and game.action.wounds.has(int(game.action.lineup[j].id)):
   beasts[j].coat(spark)
 if critical and game.impacts:
  camera.size*=1.-(.064 if game.action.get("finish",false) else .031)*amount
  camera.h_offset=sin(hit*TAU*1.6)*.064*amount
  camera.v_offset=cos(hit*TAU*1.8)*.047*amount

func refresh_stage(dt):
 camera.h_offset=0.
 camera.v_offset=0.
 var s=game.s
 var gallery=game.preview>=0
 var mode=("arena" if game.show_arena else "sample") if gallery else ("gate" if game.start else ("town" if s.town else ("arena" if s.combat else "map")))
 if game.menu and game.start and not gallery:mode="camp"
 if game.book>=0:mode="book"
 if game.deciding():mode="observatory" if game.at_tale() else "chapel"
 if game.camping() or (gallery and game.camp_preview):mode="rest"
 var b=game.preview if gallery else (0 if s.town else game.biome())
 if game.city_ui.opened:mode="exhibit"
 if game.hunt.showing(game):mode="court"
 crowns.hide()
 var outdoors=mode in ["town","gate"]
 if mode=="town" and s.visit:mode="hall"+str(int(s.phase))
 var inside=mode.begins_with("hall")
 var changed=scene_id!=mode
 var returning_to_map=scene_id in ["rest","exhibit"] and mode=="map"
 if changed:
  var draw_at=game.t if mode=="arena" and not gallery and s.combat else -1.
  for a in actors:
   Anatomy.reset_motion(a)
   Anatomy.release_hands(a)
   travel_gear.restore(a,draw_at)
  for l in lamps:l.shadow_enabled=false
  if scene_id=="town":
   map_shadows(false)
   sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
  if scene_id.begins_with("hall"):
   sun.shadow_enabled=rooms.previous_shadow
   sun.directional_shadow_mode=rooms.previous_mode
  sun.directional_shadow_max_distance=42 if mode in ["sample","arena","map"] else 145
  if scene_id=="rest":
   for k in 5:actors[k].signature=""
  daily.trio.clear()
  daily.procession=0.
  daily.performing=false
  rooms.clear()
  game.press.material.set_shader_parameter("heat",Vector3.ZERO)
  roaming.tracks.clear()
  scene_id=mode
  capital.visible=outdoors and not inside
  if outdoors:
   for part in capital.find_children("*","MeshInstance3D",true,false):
    part.visible=mode=="town" or part.name in ["Ward8","Promenades"]
  hall.visible=inside or mode in ["camp","rest"]
  field.visible=not outdoors and not hall.visible and mode not in ["chapel","exhibit","observatory"]
  if mode=="exhibit" and not night_hall:
   night_hall=preload("res://night_hall.gd").new()
   add_child(night_hall)
   night_hall.setup(self)
  if night_hall:night_hall.visible=mode=="exhibit"
  if mode=="chapel" and not reliquary:
   reliquary=preload("res://reliquary.gd").new()
   add_child(reliquary)
   reliquary.setup(self)
  if reliquary:reliquary.visible=mode=="chapel"
  if mode=="observatory" and not observatory:
   observatory=preload("res://observatory.gd").new()
   add_child(observatory)
   observatory.setup(self)
  if observatory:observatory.visible=mode=="observatory"
  warm=false
  for i in actors.size():
   var a=actors[i]
   a.root.visible=i<5 or mode=="town"
   a.placed=false
   a.amount=0
   if i>=5 and mode=="town":
    if (i>=41 and i<45) or (i>=daily.WATCH and i<daily.TRAVELLER):dress_resident(a,RACES[i%7],i%2,"tank",i,"blade")
    else:dress_resident(a,RACES[i%7],i%2,"civil",i)
   if i<17:
    a.Head.rotation=Vector3.ZERO
    a.shade.visible=true
    a.shade.position.y=.044
    a.root.rotation=Vector3.ZERO
    a.Spine.rotation=Vector3.ZERO
    a.wristL.rotation.x=.83
    for side in ["L","R"]:
     a["Thigh"+side].rotation.z=0
     a["Sleeve"+side].rotation.y=0.
     a["Sleeve"+side].rotation.z=-.16 if side=="L" else .16
  if outdoors:
   for l in lamps:l.visible=false
   light_count=0
  camera.environment.background_color=Color("222437") if outdoors else Color("070915")
  if mode not in ["rest","exhibit"] and not returning_to_map:path_history.clear()
  stage=""
 march=Formation.order(s.party)
 for i in 5:
  if mode=="exhibit" and i>0:
   actors[i].root.visible=false
   continue
  var h=game.city_ui.displayed if mode=="exhibit" else s.party[i]
  var a=actors[i]
  a.specialty=int(h.get("path",0))
  var outfit=h.gear+h.forms
  if game.start and game.edit_mode and game.hide_hat and game.slot==i:outfit[1]=-1
  var outfit_colors=game.city_ui.pigments if mode=="exhibit" else game.looks[i]
  var attire=h.wardrobe
  if mode=="court" and s.hunt.stage=="reward" and game.hunt.wearer==i:
   attire=h.wardrobe.duplicate(true)
   attire[1]={"crown":s.hunt.mark,"bound":s.hunt.bound,"category":"light","material":"iron","upgrade":0}
   outfit[1]=0
  if game.start and game.edit_mode and game.details_page and game.preview_linen and game.slot==i:
   dress_hero(a,h.race,h.sex,h["class"],"",[-1,-1,-1,-1],i,outfit_colors,[])
  else:
   dress_hero(a,h.race,h.sex,h["class"],h.skin,outfit,i,outfit_colors,attire)
  a.root.visible=Formation.visible_in(h,mode)
  if not a.root.visible:a.placed=false
  a.root.scale=Vector3(a.width,1,1)*a.size
  a.wristL.rotation=a.gripL
  a.wristR.rotation=a.gripR
 herald.visible=false
 for mob in beasts:mob.visible=false
 for shade in fx:shade.visible=false
 marks.clear()
 ring.visible=mode=="town"
 sun.light_energy=1.6 if outdoors else .84
 sun.light_color=Color("ffdfac") if outdoors else Color(game.AMBIENT[b]).lerp(Color.WHITE,.43)
 camera.environment.ambient_light_energy=.63 if outdoors else .46
 if mode=="court":
  crowns.tableau(self,game,b)
  return
 if mode=="exhibit":
  night_hall.exhibit(self,game.city_ui,changed)
  return
 if mode in ["chapel","observatory"]:
  if changed:
   for l in lamps:l.visible=false
   light_count=0
   for x in [-2.3,2.3]:shine(Vector3(x,1.21,.68),Color("ff9b50"),4.3)
   shine(Vector3(0,2.26,1.42),Color("ff751b"),5.21)
   shine(Vector3(0,5.1,-.38),Color("81beed"),6.)
   lamps[3].light_energy=3.1
  if mode=="observatory":observatory.present(self,game.t)
  else:reliquary.frame(self,game.t,s.vigil.stage=="spoils")
  return
 if mode in ["camp","rest"]:
  var resting=mode=="rest"
  var room_key="rest_"+str(b) if resting else "camp"
  if changed or hall.mesh!=kit[room_key]:
   hall.mesh=kit[room_key]
   for l in lamps:l.visible=false
   light_count=0
   shine(Vector3(0,1.43,0),Color("ff993f"),6)
   shine(Vector3(0,3,-3),Color(game.LAMPS[b]) if resting else Color("608aff"),8)
   for x in [-3.56,3.56]:shine(Vector3(x,1.8,-1.17),Color("ffae51"),3.2)
  lamps[0].light_energy=4.2+.38*sin(game.t*8)+.22*cos(game.t*13)
  sun.light_color=Color(game.AMBIENT[b]).lerp(Color.WHITE,.28) if resting else Color("929cff")
  sun.light_energy=.46
  camera.environment.ambient_light_energy=.26
  camera.size=8.35 if mode=="rest" else 7.15
  var focus_camp=Vector3(-2.01,.71,0)
  if mode=="rest":focus_camp=Vector3(0,1.16 if b in [8,9,10] else .83,.03)
  camera.position=focus_camp+Vector3(1.16*sin(game.t*.14),9,15)
  camera.look_at(focus_camp)
  for rank in march.size():
   var i=march[rank]
   var a=actors[i]
   var center_rank=rank-(march.size()-1)*.5
   var angle_camp=center_rank*.945
   var pos=Vector3(2.38*sin(angle_camp),.04,-2.16*cos(angle_camp))
   if mode=="rest":
    angle_camp=center_rank*1.12
    var z=lerpf(-2.6,-1.34,absf(center_rank)) if absf(center_rank)<=1 else lerpf(-1.34,.97,absf(center_rank)-1.)
    pos=Vector3(2.67*sin(angle_camp),.04,z)
   place(a,camera.unproject_position(pos),atan2(-pos.x,-pos.z) if resting else -angle_camp*.79,0)
   if mode=="rest":
    for hand in ["L","R"]:
     a["Thigh"+hand].rotation.x=-1.37
     a["Knee"+hand].rotation.x=1.44
    a.root.position.y=-.31*a.size
    a.shade.position.y=.37*a.size
    var breath=sin(game.t*1.75+i)
    a.SleeveL.rotation.x=-.64-.19*breath if i in [0,3] else -.38
    a.SleeveR.rotation.x=-.49+.12*breath
    a.ElbowR.rotation.x=-1.24-.29*sin(game.t*.87) if i==2 else -.66
    a.Head.rotation.x=.07*breath+.09
   a.Head.rotation.y=.17*sin(game.t*.88+i)
   a.Spine.rotation.x=.034*sin(game.t*1.6+i)
  return
 if mode=="book":
  for i in 5:actors[i].root.visible=false
  if stage!="book":
   build(0,"arena",[],Vector2.ZERO)
   stage="book"
  var frame=Monster.book_frame(game.SPECIES[game.book])
  camera.size=frame.x
  var target=Vector3(0,frame.y,0)
  camera.position=target+Vector3(0,3.8,13)
  camera.look_at(target)
  var u=game.demo_time()
  var h={"type":game.SPECIES[game.book],"aspect":"","style":game.STYLES[game.book]}
  creature(0,h,Vector3(0,.073,0),game.turn,1.12,u if game.demo==1 else 0.0,sin(u*PI) if game.demo==2 else 0.0,smoothstep(.12,.77,u) if game.demo==3 else 0.0)
  if game.demo==4:beasts[0].travel((game.t-game.demo_start)*1.95,1.,false)
  sun.light_energy=1.74
  sun.light_color=Color("ffe2c9")
  return
 if inside:
  room(int(s.phase),dt,changed)
  return
 if mode=="town":
  frame(game.street(s)+game.town_offset,game.trail,game.town_offset,dt)
  return
 var origin=Vector2(s.x,s.y)
 if not outdoors:
  var lord=mode=="arena" and (gallery or s.vigil.stage=="hunt")
  var signature=mode+str(b)+("lord" if lord else "")
  if mode=="map":signature+=str(origin)+str(s.grid.hash())
  if signature!=stage:
   stage=signature
   if mode=="sample":
    var sample=game.bridge("sample "+str(b+1))
    build(b,"map",sample.grid,Vector2(sample.x,sample.y))
   else:build(b,mode,s.grid,origin if mode=="map" else Vector2.ZERO,lord)
  sun.light_energy=.53
  camera.environment.ambient_light_energy=.45 if mode=="arena" else .34
  vault.pulse(self,game.t)
  sanctum.pulse(self,mode,game.t,origin)
 var aim=Vector3.ZERO
 var angle=Vector3(3.2,15,12)
 camera.size=11.2
 var offset=game.slide/Vector2(82,65)
 if mode=="gate":
  aim=Vector3(45,.94,25.65)
  angle=Vector3(.65,7,15)
  camera.size=6.75 if not game.edit_mode else 4.98
 elif mode in ["sample","map"]:
  camera.size=16.5
  angle=Vector3(8,18,12)
  if mode=="map":aim=Vector3(-offset.x*2,0,-offset.y*2)
 camera.position=aim+angle
 camera.look_at(aim)
 if mode=="gate":
  for i in 5:
   var a=actors[i]
   a.root.visible=not game.edit_mode or game.slot==i
   var pt=Vector2(327,447) if game.edit_mode else Vector2(214+213*i,501+abs(i-2)*9)
   place(a,pt,game.hero_angle if game.edit_mode else -.10+.19*sin(game.t*.64+i),0.0)
  return
 if mode=="arena":
  if not gallery:
   var line=s.enemies
   if not game.action.is_empty() and game.progress()<.82:line=game.action.lineup
   if line:
    for i in line.size():
     var h=line[i]
     var pt=game.foe_pos(i,line.size())
     var attack=game.is_attacker(false,h.id)
     var at=game.attack_pos(pt) if attack else pt
     var u=game.progress()
     var hurt=0.0
     var fall=0.0
     if u<.82 and not game.action.is_empty():
      var wounded=game.action.get("wounds",{}).has(int(h.id))
      var aimed=game.action.a.get("enemy",-1)==h.id
      if wounded or aimed:
       hurt=sin(PI*clampf((u-.42)/.34,0,1))
       if not s.enemies or not s.enemies.any(func(e):return e.id==h.id):
        fall=smoothstep(.48,.81,u)
     var boss=(h.get("lord",0)>0 or h.type.begins_with("mini_")) or h.type=="dragon"
     var angle_to_party=-.82 if boss and not attack else -1.11
     if h.get("lord",0)>0 and not attack:angle_to_party=-.42
     creature(i,h,ground(at),angle_to_party,.57 if line.size()>6 else (.77 if line.size()>3 else .92),u if attack else 0.0,hurt,fall)
     var body=beasts[i]
     if h.get("hunter",0)>0 and fall<.5:crowns.haunt(self,body,int(h.hunter),s.hunt.get("bound",false),false)
     if hurt>0 and (game.action.a.get("critical",false) or game.action.get("finish",false)):
      body.rotation.z-=.26*hurt
      body.position.y+=.21*hurt
      body.position.x+=.37*hurt
     body.position.x+=hurt*.28
     if hurt>0 and game.action.a.get("outcome","") in ["miss","dodge"]:
      body.position.z-=hurt*.51
      body.rotation.y+=hurt*.66
      body.position.x-=hurt*.28
     elif hurt>0 and game.action.a.get("outcome","")=="block":
      body.rotation.y-=.38*hurt
      body.position.y-=.11*hurt
      if body.joints.has("armR"):body.joints.armR.rotation.x-=.95*hurt
     if h.get("lord",0)>0:
      herald.visible=true
      herald.display(self,body,h,fall)
      if fall>0.:
       body.disperse(fall,herald.tint)
       fx[i].scale*=maxf(.001,1.-fall)
   for i in 5:
    var h=s.party[i]
    var pt=game.hero_pos(i)
    var active=game.is_attacker(true,i)
    if active:pt=game.attack_pos(pt)
    var target=not game.action.is_empty() and game.action.a.get("victim",-1)==i
    var u=game.progress()
    var recoil=sin(PI*clampf((u-.39)/.42,0,1)) if target else 0.
    var result=game.action.a.get("outcome","hit") if target else ""
    pt+=Vector2(-51,16)*recoil if result=="dodge" else Vector2(-13,0)*recoil
    var a=actors[i]
    var style=game.action.a.style if active else ""
    var shots=game.action.targets.map(shot_target) if style=="bow" else []
    var yaw=1.41
    if shots:
     var ray=shots[0]-ground(pt)
     yaw=lerp_angle(yaw,atan2(ray.x,ray.z),smoothstep(.0,.19,u)*(1.-smoothstep(.54,.96,u)))
    place(a,pt,yaw,0.)
    var critical=game.action.get("a",{}).get("critical",false)
    if h.hp>0:HeroMotion.idle(a,game.t,i,.58)
    if a.specialty and not game.action.is_empty() and u<1.:
     for event in s.get("events",[]):
      if event.Source==-1-i and event.Kind==h.paths[a.specialty-1].Name:
       var beat=sin(PI*clampf((u-.39)/.56,0.,1.))
       a.Spine.rotation.y+=(.27 if a.specialty==1 else -.34)*beat
       a.root.position.y-=.075*beat
       if event.Kind in ["Воздаяние","Шквал"]:a.root.position.x+=.43*beat
       break
    HeroMotion.combat(a,style,u,game.IMPACT,result,recoil,critical,shots)
    travel_gear.draw(a,game)
    actors[i].shade.visible=h.hp>0
    if h.hp<=0:
     var falling=game.action.has("before") and game.action.before[i].hp>0
     a.root.rotation.z=1.49*(smoothstep(.47,.91,u) if falling else 1.)
  else:
   for i in 5:place(actors[i],game.hero_pos(i),1.41,0.0,.9)
   for i in 3:
    creature(i,{"type":game.SPECIES[[0,4,6,9,12,15,18,21,24,27,30][b]+i],"aspect":""},ground(game.foe_pos(i,3)),-1.11,.87)
  return
 if mode=="sample":
  for i in 5:
   var p=Vector3((i-2)*1.32,0,1.66 if i%2 else 1.29)
   place(actors[i],camera.unproject_position(p),.37,0)
  return
 if path_history.is_empty() or origin.distance_to(last_tile)>1.5:path_history=[origin]
 if path_history.front()!=origin:path_history.push_front(origin)
 if path_history.size()>7:path_history.pop_back()
 var delta_world=origin-last_tile
 last_tile=origin
 for rank in march.size():
  var a=actors[march[rank]]
  if delta_world.length()>0:a.root.position-=Vector3(delta_world.x*2,0,delta_world.y*2)
  var point=Formation.dungeon(origin,path_history,offset,rank)
  var rel=(point-origin)*2
  pose(a,Vector3(rel.x,a.root.position.y,rel.y),dt,s.party[march[rank]].get("injury",""))
  a.root.position.y+=.043
 var m=0
 var seen_packs={}
 for y in 15:
  for x in 25:
   var ch=s.grid[y][x]
   if ch in [" ",".","#","|","v","i","V"]:continue
   var pos=Vector3((x-12)*2,.1,(y-7)*2)
   var icon=ch
   if ch=="!":
    var mob=s.sightings.get(str(y*25+x))
    if not mob:continue
    var tile=origin+Vector2(x-12,y-7)
    var tr=roaming.sample(mob,tile,origin,dt,game.speed,s.manual)
    seen_packs[int(mob.pack)]=true
    var rel=(tr.pos-origin)*2.
    pos=Vector3(rel.x,.1,rel.y)
    creature(m,mob,pos,tr.yaw,.79)
    beasts[m].travel(tr.cycle,tr.weight,mob.chasing)
    m+=1
    icon=str(int(mob.count))
   if icon!="":marks.append([camera.unproject_position(pos+Vector3.UP*1.7),icon,SITE_COLORS.get(ch,game.GOLD)])

 for id in roaming.tracks.keys():
  if not seen_packs.has(id):roaming.tracks.erase(id)

var hall
var walk=Vector2.ZERO
var contact_id=-1
var indoor_count=0
var cursor_goal=Vector2.ZERO
var entrance=0.0
const JOBS=["bard","mage","cleric","civil","paladin","warrior","rogue","warlock","tank"]
const COMPANY=["tank","ranger","monk","mage","rogue","paladin","bard","warlock","warrior","cleric"]
const LOADOUT=["blade","bow","fist","spell","knives","blade","song","spell","axe","hammer"]

func meet(id):
 contact_id=id
 cursor_goal=Vector2(0,-.14) if id==5 else Vector2(signf(actors[id].root.position.x)*2.58,1.05)
 game.chat=""

func room_click(screen):
 for i in range(5,6+indoor_count):
  if not actors[i].root.visible:continue
  var center=camera.unproject_position(actors[i].Spine.global_position)
  if center.distance_to(screen)<59:
   meet(i)
   return
 var p=ground(screen)
 contact_id=-1
 cursor_goal=Vector2(clampf(p.x,-2.62,2.62),clampf(p.z,-.14,3.8))
 game.chat=""

var rooms=preload("res://interiors.gd").new()
func room(n,dt,changed):
 if changed:
  hall.mesh=null
  rooms.enter(self,n)
  if n==3:game.city_ui.set_tables(game)
  walk=Vector2(0,3.4)
  entrance=game.t
  cursor_goal=Vector2(0,1.36) if game.s.manual else Vector2(0,.29)
  contact_id=-1
  indoor_count=0
  dress_resident(actors[5],RACES[[1,0,1,0,4,2,3,5,6][n]],int(n in [0,2,3,6,7]),JOBS[n],n)
 var count=daily.guests(n,hour)
 if n==3:count=daily.show_time(self,count,dt)
 if count!=indoor_count:
  if contact_id>=6+count:contact_id=-1
  if n==3 and count<8 and indoor_count==8:daily.trio.clear()
  for j in range(count,indoor_count):actors[6+j].root.visible=false
  for j in range(indoor_count,count):
   var a=actors[6+j]
   if n==3 and j<game.city_ui.guests.size():
    var h=game.city_ui.guests[j]
    a.placed=false
    var casual=h.gear+h.forms
    casual[0]=-1
    dress_hero(a,h.race,h.sex,h["class"],h.skin,casual,6+j,game.city_ui.colors_for(game,h),h.wardrobe)
    continue
   var job="civil"
   var tool=""
   if n==8:job="tank"
   if n==4:
    job=["tank","warrior","paladin","monk","ranger","mage","bard","rogue","cleric","warlock"][j]
    if j in [1,3]:tool=["blade","axe","blade","fist"][j]
   if n==3 and j==5:job="bard"
   a.placed=false
   dress_resident(a,RACES[(j+2*n)%7],j%2,job,6+j,tool)
   if n==3 and j>=5:daily.trio.equip(a,j-5)
  indoor_count=count
 rooms.frame(self,n,game.t)
 camera.size=13.36+.44*(1-smoothstep(0,.64,game.t-entrance))
 var aim=Vector3(0 if game.s.manual else 2.71,1.79,.19)
 camera.position=aim+Vector3(1.05,13,16)
 camera.look_at(aim)
 sun.light_energy=.78
 sun.light_color=Color("ffdfc5")
 if not game.s.manual:walk=walk.move_toward(cursor_goal,dt*3.1)
 if not game.trading and game.s.manual:
  var dir=game.prefs_ui.move_axis()
  if dir.length()>.1:
   contact_id=-1
   cursor_goal=(walk+dir*.24).clamp(Vector2(-2.62,-.14),Vector2(2.62,3.8))
   game.chat=""
  walk=walk.move_toward(cursor_goal,dt*4.4)
  if walk==cursor_goal and contact_id>=5:
   if contact_id==5:
    game.trading=true
    game.cue("ward",-18)
   elif n==3 and contact_id-6<game.city_ui.guests.size():
    game.city_ui.at_table.call_deferred(game,contact_id-6)
   else:game.talk(n,contact_id-6)
   contact_id=-1
 for i in range(6+indoor_count):
  var rank=march.find(i) if i<5 else -1
  if i<5 and rank<0:continue
  var a=actors[i]
  var j=i-6
  var side=-1 if j%2==0 else 1
  var phase=game.t*1.76+i*1.85
  if i>=5:a.root.visible=true
  var p=Vector3(walk.x,a.root.position.y,walk.y)
  var yaw=PI
  if rank>0:
   p=Formation.companion(rank)
   yaw=PI+.18*signf(p.x)
  elif i==5:
   p=Vector3(0,.05,-3.05 if n==4 else -2.23)
   yaw=.22*sin(phase*.4)
  elif j>=0:
   p=Vector3(side*3.79,.05,1.96)
   yaw=-side*1.15
   if n==2:p=Vector3(side*3.01,.05,2.16)
   if n==4:p=Vector3.ZERO
   if n==3:p=Vector3(side*(3.80 if j<2 else 6.90),.72-a.Spine.position.y*a.size,.30)
   if n==3 and j>=2:yaw=side*-1.54
   if n==3 and j<2:yaw=side*1.54
  if n==3 and j>=5 and daily.to_stage(self,a,j,dt):continue
  if j>=0 and (n in [1,5,6,7] or (n==0 and j==2) or (n==3 and j==4)):
   daily.visit(self,a,n,j,dt)
   continue
  if rank==0:
   if not a.placed:a.root.rotation.y=yaw
   pose(a,p,dt)
   a.root.position.y+=.065
   if a.amount<.1:a.root.rotation.y=lerp_angle(a.root.rotation.y,PI if walk.x==0 else signf(walk.x)*1.45,dt*7)
   continue
  a.root.position=p
  a.root.rotation.y=yaw
  a.Head.rotation=Vector3(0,.23*sin(phase*.54),0)
  a.Spine.rotation=Vector3(.037*sin(phase),0,0)
  var work=maxf(0.,sin(phase*(1.73 if n==5 else 1.)))
  if i==5:
   a.Spine.rotation.x+=[.19,.28,-.05,.17,.27,.12,.23,.09,.04][n]*work
   a.Head.rotation.x=.16*work
   a.Spine.rotation.y=.17*cos(phase)
  for hand in ["L","R"]:
   var sitting=n==3 and j>=0 and j<4
   if sitting:daily.seat_legs(a,hand,1.)
   else:
    a["Thigh"+hand].rotation.x=-.07
    a["Knee"+hand].rotation.x=.14
   a["Sleeve"+hand].rotation.x=-.19-.5*maxf(0,sin(phase)) if hand=="L" else -.15
   a["Elbow"+hand].rotation.x=-.49-(1.4*maxf(0,sin(phase)) if hand=="L" and sitting else 0)
   if hand=="L" and sitting:
    a.wristL.rotation.x=.83
   if i==5:
    var gesture=[.53,.39,1.36,.71,.86,.54,.42,1.12,.93][n]
    if hand=="L" or n in [2,6,7]:
     a["Sleeve"+hand].rotation.x=-.26-gesture*work
     a["Elbow"+hand].rotation.x=-.64-.38*cos(phase)
  if i>=5:daily.workshop(self,a,n,j,phase)
  if rank>0:daily.companion(a,n,rank,game.t)
  if n==4 and j>=0:
   daily.guild(a,j,side,game.t,indoor_count==10)
   if j==0:rooms.service.trace_route(a,game.t)
   if j==2:rooms.service.follow_route(a,game.t)
  if n==3 and j>=0:daily.tavern(a,j,game.t,game.song_beat())
  if n==3 and j<4 and i>=5:
   rooms.service.table(a,j,game.t,rooms.pulse)
   if j>=0 and indoor_count>=4:
    var meal=fposmod(game.t/(7.3+.49*j)+.31*j,1.)
    daily.exchange(a,game.t+1.6*(j%2),j>=2,1.-smoothstep(.06,.32,minf(meal,1.-meal)))
  if n==0 and i>=5:
   rooms.service.shop(a,j,game.t,rooms.pulse)
 ring.visible=true
 ring.position=Vector3(walk.x,.14,walk.y)

var fine_pixels=true
func switch_art():
 fine_pixels=not fine_pixels

var city_paints=[]
var cut_centres=PackedVector2Array()
func cutaway():
 var points=PackedVector2Array()
 if scene_id=="town" and not overview and not march.is_empty():
  # The street shader always takes five centres. Pad with the leader.
  for rank in 5:
   var p=actors[march[rank] if rank<march.size() else march[0]].root.position
   points.append(Vector2(p.x,p.z))
 if points==cut_centres:return
 cut_centres=points
 for mat in city_paints:
  mat.set_shader_parameter("street_view",not points.is_empty())
  if not points.is_empty():mat.set_shader_parameter("walkers",points)

var dyes={}
func paint(mesh,grain):
 for slot in mesh.get_surface_count():
  var src=mesh.surface_get_material(slot)
  if not src is StandardMaterial3D or src.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or src.albedo_texture:continue
  var id=[src,grain]
  if not dyes.has(id):
   var mat=ShaderMaterial.new()
   mat.shader=preload("res://pigment.gdshader")
   var base_color=src.albedo_color
   if is_equal_approx(grain,.14):
    var grey=base_color.get_luminance()
    base_color=base_color.lerp(Color(grey,grey,grey),.26).darkened(.085)
   mat.set_shader_parameter("dye",base_color)
   var emission=src.emission*src.emission_energy_multiplier if src.emission_enabled else Color.BLACK
   mat.set_shader_parameter("fire",emission)
   if src.emission_enabled:lit_windows.append(mat)
   var pigment=src.resource_name.left(6)
   var surface_kind=0
   if grain>.1:
    if pigment=="ffbe58" and is_equal_approx(grain,.14):surface_kind=7
    elif pigment in ["ff6628","ffbe58"] and is_equal_approx(grain,.135):surface_kind=6
    elif pigment in ["923d34","bc5134","28606a","374962","763751","596967","b22d32","344a7b","ae4728","613c70","454555","96512b","3c9082"]:surface_kind=1
    elif is_equal_approx(grain,.14) and pigment in ["a03838","9e503d","674257","865032","91493b","814337","60635a","4c5968","61706b","784347","546766","865043","775449"]:surface_kind=1
    elif pigment in ["452f35","835038"]:surface_kind=2
    elif pigment in ["bd4924","e98126","c97c1b","efb635","365e46","6c9445","872738","bf4031","65734b"]:surface_kind=3
    elif pigment in ["40bdd2","86eaff","54ffed"]:surface_kind=4
    elif pigment in ["ba9a7d","b59a86","c7ac97","d7bc9d","c4aa93","bda38d","97898a"]:surface_kind=5
   if is_equal_approx(grain,.14):
    mat.set_shader_parameter("exterior",true)
    if pigment in ["857d76","786d61","b2a08c","bdb299","c8b699","685f60","bfae97","c3b39e"]:surface_kind=5
    elif pigment in ["d5be9e","c6a37f","b78567","cbb7a4","e7d5bb","c6b89e"]:surface_kind=8
    elif pigment in ["755443","af8656","906442","8e6650"]:surface_kind=2
   mat.set_shader_parameter("surface_kind",surface_kind)
   if is_equal_approx(grain,.14):city_paints.append(mat)
   mat.set_shader_parameter("grain",.081 if is_equal_approx(grain,.14) else grain)
   dyes[id]=mat
  mesh.surface_set_material(slot,dyes[id])


# Pairs of guild standards appear at the thresholds used by the militia.
var standards=Node3D.new()
var patronage=-1
func standard_part(base,at,dimensions,colour,angle=0.):
 var part=MeshInstance3D.new()
 var shape=BoxMesh.new()
 shape.size=dimensions
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(colour)
 if colour=="ffcd65":
  mat.metallic=.55
  mat.emission_enabled=true
  mat.emission=Color("80521d")
 shape.material=mat
 part.mesh=shape
 base.add_child(part)
 part.position=at
 part.rotation.z=angle

func update_standards():
 standards.visible=scene_id=="town"
 if not standards.visible:return
 var investment=int(game.s.journey.investment)
 if patronage==investment:return
 patronage=investment
 for old in standards.get_children():
  standards.remove_child(old)
  old.queue_free()
 var stages=[1,200,800,2500,6000,12000]
 for i in stages.size():
  if patronage<stages[i]:break
  var door=DOORS[[4,8,1,5,2,6][i]]
  for side in [-1,1]:
   var post=Node3D.new()
   standards.add_child(post)
   post.position=Layout.place(Vector3(door.x+side*3.1,0,door.y+.24))
   standard_part(post,Vector3(0,2,0),Vector3(.09,4,.09),"573135")
   standard_part(post,Vector3(0,3.8,0),Vector3(1.48,.09,.13),"ffcd65")
   standard_part(post,Vector3(0,4.07,0),Vector3(.24,.24,.2),"ffcd65",PI/4)
   var cloth=Node3D.new()
   post.add_child(cloth)
   cloth.position=Vector3(0,3.8,.09)
   standard_part(cloth,Vector3(0,-.8,0),Vector3(1.16,1.58,.045),["922950","127379","573893","943623","265682","2b6243"][i])
   for x in [-.5,.5]:standard_part(cloth,Vector3(x,-.8,.03),Vector3(.046,1.58,.04),"ffcd65")
   standard_part(cloth,Vector3(0,-.83,.04),Vector3(.51,.51,.04),"ffcd65",PI/4)
   standard_part(cloth,Vector3(0,-.83,.07),Vector3(.29,.29,.04),"273145",PI/4)
   standard_part(cloth,Vector3(0,-.83,.1),Vector3(.13,.13,.04),"ffcd65",PI/4)
