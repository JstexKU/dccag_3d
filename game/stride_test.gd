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
 var route=preload("res://roaming.gd").new()
 var pack={"type":"rat","pack":1}
 var other={"type":"rat","pack":2}
 for speed in [1,3]:
  for manual in [true,false]:
   route.tracks.clear()
   var a=route.sample(pack,Vector2(4,4),Vector2.ZERO,0.,speed,manual)
   var b=route.sample(other,Vector2(4,5),Vector2.ZERO,0.,speed,manual)
   var delta=(.135 if manual else .28)/speed/16.
   for i in 16:
    route.sample(other,Vector2(4,5),Vector2.RIGHT,delta,speed,manual)
    route.sample(pack,Vector2(5,4),Vector2.RIGHT,delta,speed,manual)
    assert(is_equal_approx(a.pos.x,4+(i+1)/16.))
    assert(b.pos==Vector2(4,5) and b.weight==0.)
    var frozen=a.duplicate()
    route.sample(pack,Vector2(5,4),Vector2.RIGHT,0.,speed,manual)
    assert(frozen==a)
   route.sample(pack,Vector2(5,4),Vector2.ZERO,.25,speed,manual)
   assert(a.weight==0.)
 var tested=0
 for i in game.SPECIES.size():
  var kind=game.SPECIES[i]
  scene.creature(0,{"type":kind,"aspect":""},Vector3.ZERO,0.,1.)
  var body=scene.beasts[0]
  var finishes=[]
  for link in body.joints.values():
   for slot in link.mesh.get_surface_count():
    finishes.append(link.get_active_material(slot).get_shader_parameter("finish"))
  assert(finishes.max()>0.,str(kind))
  for chase in [false,true]:
   for step in 24:
    body.animate(0.,0.,game.STYLES[i],0.,0.)
    var old=body.joints.core.transform
    body.travel(step/24.,1.,chase)
    assert(body.joints.core.transform!=old,str(kind))
    for link in body.joints.values():assert(link.global_transform.is_finite())
    if body.joints.has("kneeL"):
     assert(body.joints.kneeL.get_parent()==body.joints.legL)
    tested+=1
 game.menu=false
 game.command("go")
 var visible_moves=0
 for tick in 360:
  game.step("tick")
  if game.s.combat or game.s.town or game.camping():continue
  scene.update_world(.035)
  for tr in scene.roaming.tracks.values():
   if tr.weight>0 and tr.pos!=tr.target:visible_moves+=1
  scene.update_world(.28)
  if visible_moves>=3:break
 assert(visible_moves>0)
 print("Moving packs on map ",visible_moves)
 print("STRIDE PASS ",tested)
 for player in game.find_children("*","AudioStreamPlayer",true,false):player.stop()
 await process_frame
 await process_frame
 quit()
