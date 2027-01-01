extends SceneTree
const Design=preload("res://anatomy/design.gd")
var game

func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 call_deferred("run")

func run():
 game.test=true
 game.process_mode=Node.PROCESS_MODE_DISABLED
 game.visible=false
 var scene=game.district
 var args=OS.get_cmdline_user_args()
 if "--scale" in args and "--armed" not in args:args.append("--armed")
 var render=DisplayServer.get_name()!="headless" and args.size()>0 and args[0].ends_with(".png")
 for node in scene.get_children():
  if node is Node3D:node.visible=node==scene.camera or node==scene.sun
 scene.camera.size=7.65 if "--scale" in args else 6.75
 scene.camera.position=Vector3(0,4,14)
 scene.camera.look_at(Vector3(0,4,0))
 scene.camera.environment.background_color=Color("2a3346")
 scene.camera.environment.ambient_light_energy=.81
 scene.sun.rotation_degrees=Vector3(-36,27,0)
 scene.sun.light_energy=1.6
 scene.sun.shadow_enabled=false
 var a=scene.actors[0]
 if "--poses" in args:
  # The city kit and detailed kit can have different string topology.
  for kit in [scene.street_kit,scene.kit]:
   for key in ["item_bow","item_ranger1","item_ranger2","item_ranger3","item_ranger4"]:
    var source=kit[key]
    var bow=scene.HeroMotion.Grasp.Bow.split(source)
    assert(bow!=null and bow.get_surface_count()==source.get_surface_count(),key)
    assert(absf(bow.get_meta("tip")-source.get_aabb().end.y)<.08,key)
  assert(check_mineral_caps(scene,a))
  assert(poses(scene,a,render))
  if render:
   await RenderingServer.frame_post_draw
   var err=root.get_texture().get_image().save_png(args[0])
   assert(err==OK)
  print("Armour poses PASS")
  quit()
  return
 var sizes={}
 var weapons={}
 for i in Design.RACES.size():
  var race=Design.RACES[i]
  for sex in 2:
   var picks=Design.sample(i,sex)
   var job=["warrior","ranger","mage"][(i+sex)%3]
   var form=3
   if "--scale" in args:
    job="tank" if sex==0 else "paladin"
    form=1 if sex==0 else 4
   var d=scene.Wardrobe.sample(job,form,1,0)
   if "--armed" not in args:d.kit[0]=-1
   if "--helmets" not in args:d.kit[1]=-1
   else:d.kit[5]=1
   var bare=d.kit.duplicate()
   bare[2]=-1
   bare[3]=-1
   scene.dress(a,race,sex,job,d.skin,bare,0,picks,d.parts)
   var anatomy=snapshot(a)
   scene.dress(a,race,sex,job,d.skin,d.kit,0,picks,d.parts)
   assert(a.anatomy and a.bib.visible and a.shinR.visible)
   assert(not a.body.visible and not a.stone.visible and not a.guardR.visible)
   assert(snapshot(a)==anatomy and a.Spine.material_overlay!=null)
   assert(a.rig.visible and a.rig.get_parent()==a.Spine)
   if a.get("tassetL") and a.tassetL.visible:assert(a.tassetL.get_parent()==a.ThighL)
   assert(a.plateL.scale.is_equal_approx(a.plateR.scale))
   assert(is_equal_approx(a.plateL.position.x,-a.plateR.position.x))
   assert(a.plateR.get_parent()==a.SleeveR and a.shinR.get_parent()==a.KneeR)
   var inner=a.shinR.position.x+a.shinR.scale.x*a.shinR.mesh.get_aabb().position.x
   assert(a.ThighR.position.x+inner*a.ThighR.scale.x>0.)
   assert(a.main.global_transform.is_equal_approx(a.wristL.global_transform))
   a.amount=0.
   scene.HeroMotion.walk(a)
   if "--armed" in args:scene.HeroMotion.carry(a,0.,0.)
   a.root.rotation=Vector3(0,.39 if sex else -.12,0)
   a.root.position=Vector3((i-3)*1.66,4.25-sex*3.13,0)
   if "--armed" in args:a.root.position.x+=.22
   if "--scale" in args:
    a.root.rotation.y=-.09
    a.root.position.x=(i-3)*1.88+(.15 if sex else 0.)
    # Check all weapon forms without rebuilding a character for each one.
    var figure=scene.Anatomy.Figure.new(a.design)
    var arm=-a.ElbowL.position.y/figure.elbow
    for role in scene.Wardrobe.WEAPONS:
     for n in 4:
      var key="item_"+role+str(n+1)
      var mesh=scene.kit[key]
      var paired=scene.Wardrobe.WEAPONS[role][n] in ["knives","claw","fist"]
      var probe={"main":{"mesh":mesh,"visible":true},"shield":false,"weapon":scene.Wardrobe.WEAPONS[role][n]}
      probe.off=probe.main
      var scale_factor=scene.Anatomy.socket_scale(probe,figure,"L",arm)
      if paired:assert(is_equal_approx(scale_factor,scene.Anatomy.socket_scale(probe,figure,"R",arm)))
      var dimensions=mesh.get_aabb().size*scale_factor*a.ElbowL.global_basis.get_scale()
      if not weapons.has(key):weapons[key]=dimensions
      assert(weapons[key].is_equal_approx(dimensions))
    for item in [a.main,a.off]:
     assert(item.visible)
     var extent=item.mesh.get_aabb().size*item.global_basis.get_scale()
     if not sizes.has(item.mesh):sizes[item.mesh]=extent
     assert(extent.is_equal_approx(sizes[item.mesh]))
     assert(item.global_position.is_equal_approx(item.get_parent().global_position))
    var span=a.SleeveL.global_position.distance_to(a.SleeveR.global_position)
    var chest=a.bib.mesh.get_aabb().size*a.bib.global_basis.get_scale()
    var cap=a.plateR.mesh.get_aabb().size*a.plateR.global_basis.get_scale()
    assert(chest.x/span>.77 and chest.x/span<1.06 and cap.x/span<.76)
    print("%s%d sword %.3f shield %.3f"%[race,sex,sizes[a.main.mesh].y,sizes[a.off.mesh].y])
   a.shade.visible=false
   if not render:continue
   if "--compare" in args:
    if sex!=i%2:continue
    a.root.position.y=1.12
    var equipped_copy=a.root.duplicate()
    scene.add_child(equipped_copy)
    equipped_copy.visible=true
    scene.dress(a,race,sex,job,d.skin,bare,0,picks,d.parts)
    a.root.position.y=4.25
   var copy=a.root.duplicate()
   scene.add_child(copy)
   copy.visible=true
 if "--scale" in args:
  assert(sizes.size()==4)
  print("Uniform weapon sizes: ",weapons.size()," forms on 14 figures")
 var equipped=scene.Wardrobe.sample("warrior",4,2,0)
 var picks=Design.sample(0,0)
 var original=picks.duplicate()
 scene.dress(a,"human",0,"warrior",equipped.skin,equipped.kit,0,picks,equipped.parts)
 scene.HeroMotion.combat(a,equipped.skin,game.IMPACT,game.IMPACT,"",0.,false)
 assert(a.main.visible and a.main.global_transform.is_equal_approx(a.wristL.global_transform))
 assert(a.plateL.global_transform.is_finite() and a.plateR.global_transform.is_finite())
 var initial=[a.bib.transform,a.plateR.transform,a.shinR.transform,a.Hat.transform]
 picks[7]=3
 picks[8]=2
 scene.dress(a,"human",0,"warrior",equipped.skin,equipped.kit,0,picks,equipped.parts)
 assert(a.bib.scale.z>initial[0].basis.get_scale().z)
 var empty=equipped.kit.duplicate()
 empty[2]=-1
 empty[3]=-1
 scene.dress(a,"human",0,"warrior",equipped.skin,empty,0,picks,equipped.parts)
 assert(not a.bib.visible and not a.plateR.visible and not a.shinR.visible)
 assert(a.rig.visible and not a.tassetL.visible)
 assert(not a.shoeL.visible and not a.shoeR.visible)
 scene.dress(a,"human",0,"warrior",equipped.skin,equipped.kit,0,original,equipped.parts)
 for i in 4:assert(initial[i].is_equal_approx([a.bib,a.plateR,a.shinR,a.Hat][i].transform))
 scene.dress(a,"human",0,"warrior",equipped.skin,equipped.kit,0,[1,3,2],equipped.parts)
 assert(not a.anatomy and a.shinR.position.x==0. and a.gorget.scale==Vector3.ONE)
 if render:
  await RenderingServer.frame_post_draw
  var error=root.get_texture().get_image().save_png(args[0])
  assert(error==OK)
 print("Armour PASS")
 quit()

func snapshot(a):
 var result=[a.root.scale]
 for joint in ["Spine","Head","Sleeve","Elbow","Thigh","Knee","wrist"]:
  for side in ([""] if joint in ["Spine","Head"] else ["L","R"]):
   var node=a[joint+side]
   result.append([node.transform,node.mesh])
 return result

func poses(scene,a,render):
 scene.camera.size=5.96
 for i in 8:
  var column=i%4
  var race=["human","dwarf","elf","dragonkin","olongr","beastman","demonkin","human"][i]
  var job=["warrior","warrior","ranger","tank"][column]
  var sex=int(i in [2,5,6,7])
  var kit=scene.Wardrobe.sample(job,3,1,0)
  var picks=Design.sample(Design.RACES.find(race),sex)
  scene.dress(a,race,sex,job,kit.skin,kit.kit,0,picks,kit.parts)
  scene.place(a,Vector2.ZERO,[-.37,.78,-.89,.38][column],0.)
  if column==0:
   a.phase=.86
   a.amount=1.
   scene.HeroMotion.walk(a)
   scene.HeroMotion.carry(a,sin(a.phase),0.)
  else:
   scene.HeroMotion.combat(a,["","axe","bow","guard"][column],[0.,.26,.27,.48][column],game.IMPACT,"",0.,false)
  scene.ArmorFit.shoulders(a)
  a.root.position=Vector3((column-1.5)*2.59,4.21-2.95*int(i/4),0)
  a.shade.visible=false
  if column==2:
   # At .27 the string is drawn. Check the nock and both rendered spans.
   var contact=a.wristR.global_position
   assert(a.has("bow_rest") and contact.distance_to(a.main.to_global(scene.HeroMotion.STRING_GRIP+Vector3.FORWARD*.31))<.002)
   for segment in [1,2]:
    assert(contact.distance_to(a.bow_parts[segment].to_global(Vector3.UP*.5))<.002)
  for hand in ["L","R"]:
   var cap=a["plate"+hand]
   var sleeve=a["Sleeve"+hand]
   var anchor=a.Spine.to_local(cap.global_position)-sleeve.position
   assert(anchor.y>=0. and anchor.length()<.13)
   assert((sleeve.quaternion*cap.quaternion*Vector3.UP).y>.36)
   var band=a["instep"+hand]
   var sole=scene.ArmorFit.section(a["Knee"+hand],-1.,0.,1).position.y
   assert((band.transform*band.mesh.get_aabb()).position.y>sole)
  if render:
   var copy=a.root.duplicate()
   scene.add_child(copy)
   copy.visible=true
 return true

# Both shoulders must clear the hard mineral ridges. At full draw the
# string arm crosses the chest and has a different roll from the bow arm.
func check_mineral_caps(scene,a):
 var kit=scene.Wardrobe.sample("ranger",2,1,0)
 for sex in 2:
  var picks=Design.sample(Design.RACES.find("olongr"),sex)
  scene.dress(a,"olongr",sex,"ranger",kit.skin,kit.kit,0,picks,kit.parts)
  scene.place(a,Vector2.ZERO,0.,0.)
  scene.HeroMotion.combat(a,"bow",.27,game.IMPACT,"",0.,false)
  scene.ArmorFit.shoulders(a)
  for side in ["L","R"]:
   var sleeve=a["Sleeve"+side]
   var cap=a["plate"+side]
   assert(cap.visible and sleeve.material_override.get_shader_parameter("fitted_limb"))
   var surface=TriangleMesh.new()
   assert(surface.create_from_faces(sleeve.mesh.get_faces()))
   var faces=cap.transform*cap.mesh.get_faces()
   for i in range(0,faces.size(),3):
    for j in 3:
     assert(surface.intersect_segment(faces[i+j],faces[i+(j+1)%3]).is_empty(),side)
  var bare=kit.kit.duplicate()
  bare[2]=-1
  scene.dress(a,"olongr",sex,"ranger",kit.skin,bare,0,picks,kit.parts)
  assert(a.SleeveL.material_override==null and a.SleeveR.material_override==null)
  assert(a.ElbowL.get_active_material(0).get_shader_parameter("sleeve_hem")==1.)
 return true
