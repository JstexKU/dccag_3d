extends "res://halls_review.gd"
const Fit=preload("res://head_fit.gd")
const Design=preload("res://anatomy/design.gd")

func run():
 var scene=game.district
 var a=scene.actors[0]
 var seen={}
 # Use real character picks. The older head_test covers the legacy meshes.
 for job in scene.millinery:
  for i in 4:
   var style=scene.millinery[job][i]
   if seen.has(style):continue
   var race_id=seen.size()%Design.RACES.size()
   var sex=seen.size()%2
   var race=Design.RACES[race_id]
   var picks=Design.sample(race_id,sex)
   var kit=scene.Wardrobe.sample(job,i+1,1,0)
   kit.kit[0]=-1
   kit.kit[2]=-1
   kit.kit[3]=-1
   scene.dress(a,race,sex,job,kit.skin,kit.kit,0,picks,kit.parts)
   assert(a.anatomy and a.Hat.visible==Fit.show_item(race,style))
   seen[style]=true
   if not a.Hat.visible:
    assert(Fit.hair_mode(a)=="" and not a.diadem.visible and not a.temple.visible)
    continue
   assert(Fit.style(a)==style)
   if Fit.bespoke(race,style):
    assert(a.Hat.mesh!=scene.kit[a.headgear] and not a.diadem.visible)
    assert(a.Hat.mesh.get_aabb().size.y>.26)
    continue
   var anchor=a.Hat.transform*Vector3(0,.35,0)
   assert(anchor.y>=.65 and anchor.y<.85 and a.Hat.transform.is_finite())
   assert(a.Hat.get_parent()==a.Head and a.Hat.scale.x>0.)
   if style in Fit.HOODS:
    assert(not a.diadem.visible and not a.temple.visible)
    assert(a.pelerine.visible and a.pelerine.get_parent()==a.Spine)
    assert(a.pelerine.mesh.get_aabb().size.x>absf(a.SleeveL.position.x))
   elif a.has("pelerine"):assert(not a.pelerine.visible)
   if a.has("hat_band"):assert(a.hat_band.visible==(not a.soft_hood and (a.headgear.ends_with("_open") or a.headgear.ends_with("_elf"))))
 # The elf hood and open elf helmets share a filename suffix.
 var elf=Design.RACES.find("elf")
 for job in ["tank","ranger"]:
  var hood=scene.Wardrobe.sample(job,1,1,0)
  scene.dress(a,"elf",0,job,hood.skin,hood.kit,0,Design.sample(elf,0),hood.parts)
  assert(a.hat_band.visible==(job=="tank"))
 var picks=Design.sample(0,1)
 var kit=scene.Wardrobe.sample("mage",1,1,0)
 var head
 for form in [2,4,1,2,-1]:
  kit.kit[5]=maxi(form,1)
  kit.kit[1]=0 if form>0 else -1
  scene.dress(a,"human",1,"mage",kit.skin,kit.kit,0,picks,kit.parts)
  assert(Fit.hair_mode(a)=={2:"band",4:"hood",1:"hat",-1:""}[form])
  if form==2:
   assert(a.Head.mesh.get_surface_count()==2)
   if head:assert(a.Hat.transform.is_equal_approx(head))
   head=a.Hat.transform
 assert(not a.Hat.visible and not a.diadem.visible)
 assert(check_openings(scene,a))
 assert(check_special(scene,a))
 print("Head fit PASS ",seen.size()," styles and re-equipping")
 quit()

func check_openings(scene,a):
 var kit=scene.Wardrobe.sample("ranger",1,1,0)
 for n in [0,2,3]:kit.kit[n]=-1
 var previous
 for race in ["demonkin","dragonkin","olongr","human"]:
  var picks=Design.sample(Design.RACES.find(race),1)
  for size in [2,3]:
   picks[14]=size
   if race=="olongr":picks[13]=3
   scene.dress(a,race,1,"ranger",kit.skin,kit.kit,0,picks.duplicate(),kit.parts)
   var mat=a.Hat.get_active_material(0)
   if race=="human":
    assert(mat.shader==preload("res://enamel.gdshader"))
    assert(not a.Head.mesh.has_meta("passages"))
    break
   var points=a.Head.mesh.get_meta("passages")
   var expected=30 if race=="olongr" else (12 if size==2 else 9)
   assert(points.size()==2*expected,"%s form %d, got %d samples"%[race,size,points.size()])
   assert(mat.shader==Fit.pierced and mat.get_shader_parameter("segment_count")==expected)
   assert(mat.get_shader_parameter("faceted")==(race=="olongr"))
   assert(mat.get_shader_parameter("to_head").is_equal_approx(a.Hat.transform))
   assert(mat!=previous)
   previous=mat
 print("Head openings PASS: long and broken horns, crystal clusters, ordinary material")
 return true

func check_special(scene,a):
 for race in ["dragonkin","demonkin","beastman","olongr"]:
  var picks=Design.sample(Design.RACES.find(race),1)
  picks[14]=2
  for job in ["tank","mage","ranger","tank"]:
   var kit=scene.Wardrobe.sample(job,1,1,0)
   var before=kit.duplicate(true)
   scene.dress(a,race,1,job,kit.skin,kit.kit,0,picks,kit.parts)
   assert(kit==before)
   assert(a.pelerine.visible==(job=="ranger"))
   if job=="mage" or (race=="olongr" and job=="tank"):
    assert(not a.Hat.visible and not a.diadem.visible and not a.temple.visible)
    assert(not a.Head.mesh.has_meta("passages"))
   elif job=="tank":
    assert(a.Hat.visible and a.Hat.mesh!=scene.kit[a.headgear])
    assert(not a.reliefs.Hat.visible and not a.temple.visible and not a.diadem.visible)
    assert(a.Hat.get_active_material(0).shader!=Fit.pierced)
   else:assert(a.Hat.visible and a.soft_hood)
 return true
