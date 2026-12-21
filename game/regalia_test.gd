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
 var review
 if OS.has_environment("DCCAG_REGALIA"):
  review=load("res://turntable.gd").new()
  review.f=FileAccess.open(OS.get_environment("DCCAG_REGALIA"),FileAccess.WRITE)
 var checked=0
 for sex in 2:
  for race in scene.RACES:
   for job in scene.COMPANY:
    for form in range(1,5):
     var d=scene.Wardrobe.sample(job,form,form-1,0)
     scene.dress(a,race,sex,job,d.skin,d.kit,0,[1,3,2,form-1,form-1,form-1],d.parts)
     for key in ["gorget","cuffL","cuffR","instepL","instepR","temple"]:
      var n=a[key]
      assert(n.mesh==scene.kit[key.trim_suffix("L").trim_suffix("R")+"_"+race] or (key=="temple" and not n.visible))
      if key!="temple":assert(n.visible)
      assert(n.global_transform.is_finite())
     assert(a.main.global_transform.is_equal_approx(a.wristL.global_transform))
     assert(a.off.global_transform.is_equal_approx(a.wristR.global_transform))
     checked+=1
   var empty=scene.Wardrobe.sample("ranger",1,1,0)
   for i in range(1,4):empty.kit[i]=-1
   scene.dress(a,race,sex,"ranger",empty.skin,empty.kit,0,[1,2,3],empty.parts)
   for key in ["gorget","cuffL","cuffR","instepL","instepR","temple"]:assert(not a[key].visible)
   if review:
    var job="ranger" if sex else "paladin"
    var d=scene.Wardrobe.sample(job,1,1,0)
    d.kit[0]=-1
    scene.dress(a,race,sex,job,d.skin,d.kit,0,[1,3,2],d.parts)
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
 if review:
  review.f.close()
  review.free()
 assert(checked==560)
 print("Regalia PASS ",checked," sets, grip transforms and removal")
 quit()
