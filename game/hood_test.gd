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
 if OS.has_environment("DCCAG_HOODS"):
  review=load("res://turntable.gd").new()
  review.f=FileAccess.open(OS.get_environment("DCCAG_HOODS"),FileAccess.WRITE)
 var checked=0
 for sex in 2:
  for race in scene.RACES:
   for form in [1,3,4]:
    var job="ranger"
    var d=scene.Wardrobe.sample(job,form,1,0)
    d.kit[0]=-1
    scene.dress(a,race,sex,job,d.skin,d.kit,0,[1,3,2],d.parts)
    assert(a.Hat.visible and not a.diadem.visible and not a.temple.visible)
    assert(a.Hat.mesh==scene.kit["mill_"+scene.millinery[job][form-1]+"_"+race])
    assert(a.Hat.get_parent()==a.Head and a.Hat.rotation.is_zero_approx())
    for i in a.Head.mesh.get_surface_count():assert(a.Head.get_active_material(i).get_shader_parameter("under_hood"))
    var equipped=d.kit[1]
    d.kit[1]=-1
    scene.dress(a,race,sex,job,d.skin,d.kit,0,[1,3,2],d.parts)
    assert(not a.Hat.visible)
    for i in a.Head.mesh.get_surface_count():assert(not a.Head.get_active_material(i).get_shader_parameter("under_hood"))
    d.kit[1]=equipped
    scene.dress(a,race,sex,job,d.skin,d.kit,0,[1,3,2],d.parts)
    checked+=1
    if not review or form!=int(OS.get_environment("HOOD_FORM"+str(sex)) if OS.has_environment("HOOD_FORM"+str(sex)) else "1"):continue
    a.root.scale=Vector3(a.width,1,1)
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
 assert(checked==42)
 print("Hoods PASS ",checked," fittings")
 quit()
