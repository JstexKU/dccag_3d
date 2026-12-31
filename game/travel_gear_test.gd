extends "res://halls_review.gd"

func check_stowed(a):
 if not a.main.visible:return
 for item in [a.main,a.off]:
  if not item.visible:continue
  assert(item.get_parent()==a.Spine and item.has_node("TravelMount"))
  if a.bib.visible:assert(item.has_node("TravelMount/Suspension"))
  var side="L" if item==a.main else "R"
  assert(item.global_basis.get_scale().is_equal_approx(a["wrist"+side].global_basis.get_scale()))

func check_forms(scene):
 var seen=[]
 var a=scene.actors[0]
 for job in scene.Wardrobe.WEAPONS:
  for form in range(1,5):
   var d=scene.Wardrobe.sample(job,form,1,0)
   if d.skin in seen:continue
   var race_id=seen.size()%scene.RACES.size()
   var race=scene.RACES[race_id]
   var picks=scene.Anatomy.Design.sample(race_id,0)
   scene.dress(a,race,0,job,d.skin,d.kit,0,picks,d.parts)
   var hands=[a.wristL.mesh,a.wristR.mesh]
   var ornament=a.reliefs.main.visible if a.weapon=="bow" else false
   scene.travel_gear.stow(a)
   assert(a.main.visible and a.has("stowed"))
   check_stowed(a)
   if a.weapon=="bow":
    assert(not a.reliefs.main.visible)
    var carrier=a.main.get_node("TravelMount")
    var covered=carrier.mesh
    var socket=a.main.transform
    assert(socket.basis.y.x>0. and socket.basis.y.z>0.)
    assert(covered.get_aabb().size.y>a.main.get_aabb().size.y*.4)
    scene.travel_gear.restore(a,game.t)
    assert(carrier.get_parent()==a.Spine and carrier.transform==socket)
    assert(a.reliefs.main.visible==ornament)
    assert(carrier.mesh!=covered and carrier.has_node("Suspension"))
    scene.travel_gear.finish_draw(a)
    scene.travel_gear.restore(a)
    assert(not is_instance_valid(carrier))
    scene.travel_gear.stow(a)
    assert(a.main.get_node("TravelMount").mesh==covered)
   scene.travel_gear.restore(a)
   assert(a.main.get_parent()==a.wristL and a.off.get_parent()==a.wristR)
   assert(hands==[a.wristL.mesh,a.wristR.mesh])
   seen.append(d.skin)
 print("Weapon families PASS ",seen)

func capture(scene):
 game.visible=false
 scene.ring.visible=false
 var target=Vector3(45,1.,28)
 scene.camera.size=5.8
 for i in 5:
  var a=scene.actors[i]
  a.root.position=Vector3(45+(i-2)*1.75,.05,28)
  a.root.rotation.y=.72
 for i in range(5,scene.actors.size()):scene.actors[i].root.visible=false
 for i in 2:
  scene.camera.position=target+Vector3(0,1.3,3 if i==0 else -2.4)
  scene.camera.look_at(target)
  await RenderingServer.frame_post_draw
  var dir=OS.get_environment("SHOTS").path_join("gear")
  DirAccess.make_dir_recursive_absolute(dir)
  assert(root.get_texture().get_image().save_png(dir.path_join("front.png" if i==0 else "back.png"))==OK)
 game.visible=true

func run():
 game.menu=false
 game.step("new42")
 game.command("city")
 var scene=game.district
 scene.update_world(.016)
 for i in [0,1,2,3,4,41,53]:check_stowed(scene.actors[i])
 if OS.has_environment("SHOTS"):await capture(scene)
 for n in [3,4]:
  game.command("walk"+str(n))
  for step in 160:
   if game.s.visit:break
   game.step("tick")
  assert(game.s.visit and game.s.phase==n)
  scene.hour=14.
  scene.update_world(.016)
  for i in scene.march:check_stowed(scene.actors[i])
  if n==4:
   var trainee=scene.actors[7]
   assert(trainee.main.get_parent()==trainee.wristL)
   scene.hour=23.
   scene.update_world(.016)
   check_stowed(trainee)
   scene.hour=14.
   scene.update_world(.016)
   assert(trainee.main.get_parent()==trainee.wristL)
  game.command("back")
  scene.update_world(.016)
 game.step("new42")
 game.command("go")
 for j in 340:
  if game.s.combat:break
  game.step("tick")
  if not game.s.combat and not game.s.town:
   scene.update_world(.016)
   for i in scene.march:check_stowed(scene.actors[i])
 assert(game.s.combat)
 scene.update_world(.016)
 assert(scene.scene_id=="arena")
 assert(scene.actors[0].has("drawing"))
 game.t+=.17
 scene.update_world(.016)
 for i in 5:
  var a=scene.actors[i]
  assert(a.main.get_parent()==a.wristL and a.off.get_parent()==a.wristR)
  assert(not a.main.has_node("TravelMount"))
  assert(a.main.global_transform.is_finite())
  if a.weapon in scene.travel_gear.BLADES:assert(a.has("sheaths"))
 game.t+=.42
 scene.update_world(.016)
 for i in 5:
  var a=scene.actors[i]
  assert(a.main.transform==Transform3D.IDENTITY and a.off.transform==Transform3D.IDENTITY)
 # Exercise the actual arena -> exploration branch without changing the save.
 game.s.combat=false
 scene.update_world(.016)
 assert(scene.scene_id=="map")
 var first=scene.actors[0]
 assert(first.has("return_pose"))
 game.t+=.16
 scene.update_world(.016)
 var paused=first.main.transform
 assert(first.has("return_pose") and paused.is_equal_approx(Transform3D.IDENTITY))
 scene.update_world(0.)
 assert(first.main.transform.is_equal_approx(paused))
 game.t+=.28
 scene.update_world(.016)
 for i in scene.march:
  check_stowed(scene.actors[i])
  assert(not scene.actors[i].has("drawing") and not scene.actors[i].has("sheaths"))
 print("RETURN PASS")
 game.step("new42")
 game.command("city")
 scene.update_world(.016)
 for i in scene.march:
  check_stowed(scene.actors[i])
  assert(not scene.actors[i].has("sheaths"))
 check_forms(scene)
 print("GEAR PASS town, watch, exploration, combat grips")
 quit()
