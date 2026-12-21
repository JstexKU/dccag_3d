extends SceneTree
var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func run():
 var scene=game.district
 var a=scene.actors[0]
 var npc=scene.actors[6]
 var profiles={}
 var review
 if OS.has_environment("DCCAG_LINEAGE"):
  review=load("res://turntable.gd").new()
  review.f=FileAccess.open(OS.get_environment("DCCAG_LINEAGE"),FileAccess.WRITE)
 for sex in 2:
  for race in scene.RACES:
   scene.dress(npc,race,sex,"civil","",[-1,-1,0,0],6)
   scene.dress(a,race,sex,"ranger","",[-1,-1,0,0],0)
   assert(a.physique==npc.physique and a.gait==npc.gait)
   assert(a.Head.mesh==scene.kit["face_"+a.physique])
   assert(npc.Head.mesh==scene.street_kit["face_"+a.physique])
   # Compare the same gait frame. Street and party actors start at different phases.
   for person in [a,npc]:
    person.amount=1.
    person.phase=.65
    person.placed=true
    scene.pose(person,person.root.position,.016)
   for joint in ["Spine","Head","body","SleeveL","ThighR","tail"]:
    assert(a[joint].transform.is_equal_approx(npc[joint].transform),joint)
    assert(a[joint].scale.is_equal_approx(npc[joint].scale),joint)
   var shape=[a.size,a.width,a.Spine.scale.z,a.SleeveR.position.x,a.ThighR.position.x]
   assert(not profiles.has(shape))
   profiles[shape]=true
   if review:
    a.root.visible=true
    a.root.position=Vector3.ZERO
    a.root.rotation=Vector3.ZERO
    a.Spine.rotation=Vector3.ZERO
    a.Head.rotation=Vector3.ZERO
    for side in ["L","R"]:
     a["Thigh"+side].rotation=Vector3.ZERO
     a["Knee"+side].rotation=Vector3.ZERO
    scene.Wardrobe.pose(a.root,"")
    review.emit_meshes(a.root,3.15)
   for job in scene.COMPANY:
    var d=scene.Wardrobe.sample(job,2,1,0)
    scene.dress(a,race,sex,job,d.skin,d.kit,0,null,d.parts)
    assert(a.physique==npc.physique and is_equal_approx(a.Spine.scale.z,npc.Spine.scale.z))
    for k in 8:
     a.phase=k*TAU/8.
     a.amount=1.
     a.placed=true
     scene.pose(a,a.root.position+Vector3.RIGHT*.02,.016)
     assert(a.main.global_transform.is_equal_approx(a.wristL.global_transform))
     assert(a.off.global_transform.is_equal_approx(a.wristR.global_transform))
     assert(a.Head.global_transform.is_finite())
 if review:
  review.f.close()
  review.free()
 assert(profiles.size()==14)
 print("Lineage PASS 14 builds, citizen parity, 140 outfits, 1120 gait samples")
 quit()
